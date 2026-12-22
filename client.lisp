(in-package #:cl-slurm-rest)

(define-condition slurm-error (error)
  ((operation :initarg :operation :reader error-operation)))

(define-condition transport-error (slurm-error)
  ((cause :initarg :cause :reader error-cause))
  (:report (lambda (c s) (format s "Transport failed for ~S." (error-operation c)))))

(define-condition tls-error (transport-error) ()
  (:report (lambda (c s) (format s "TLS setup or verification failed for ~S." (error-operation c)))))

(define-condition credential-error (slurm-error) ()
  (:report (lambda (c s) (format s "No usable JWT for ~S." (error-operation c)))))
(define-condition http-error (slurm-error)
  ((status :initarg :status :reader error-status)
   (headers :initarg :headers :reader error-headers)
   (body :initarg :body :reader error-body))
  (:report (lambda (c s) (format s "HTTP ~D for ~S." (error-status c) (error-operation c)))))

(define-condition authentication-error (http-error) ())
(define-condition authorization-error (http-error) ())

(define-condition api-error (slurm-error)
  ((errors :initarg :errors :reader api-errors)
   (warnings :initarg :warnings :reader api-warnings)
   (response :initarg :response :reader error-response))
  (:report (lambda (c s) (format s "Slurm returned ~D error(s) for ~S."
                               (length (api-errors c)) (error-operation c)))))

(define-condition response-error (slurm-error)
  ((cause :initarg :cause :reader error-cause))
  (:report (lambda (c s) (format s "Unexpected response for ~S." (error-operation c)))))

(defstruct (client (:constructor %make-client) (:print-object print-client))
  (url nil :read-only t)
  (auth-headers nil :read-only t)
  (token-provider nil :read-only t)
  (token-header nil :read-only t)
  (connect-timeout 10 :read-only t)
  (read-timeout 30 :read-only t)
  (transport nil :read-only t))

(defun print-client (client stream)
  (print-unreadable-object (client stream :type t :identity t)))

(defun client-base-url (client)
  "Return a copy of the client's base URL."
  (copy-seq (client-url client)))
(defun valid-header-name-p (name)
  (and (stringp name) (plusp (length name))
       (every (lambda (ch) (or (char<= #\a ch #\z) (char<= #\A ch #\Z) (char<= #\0 ch #\9)
                              (find ch "!#$%&'*+-.^_`|~"))) name)))

(defun valid-header-value-p (value)
  (and (stringp value)
       (every (lambda (ch) (or (eql ch #\Tab) (char<= #\Space ch #\~))) value)))

(defun check-credential (value)
  (when (and value (not (and (valid-header-value-p value) (plusp (length value)))))
    (error "Expected a nonempty HTTP credential without control characters.")))

(defun valid-token-p (value)
  (and (stringp value) (plusp (length value))
       (every (lambda (char) (char<= #\! char #\~)) value)))
(defun normalize-base-url (url)
  (unless (and (stringp url)
               (every (lambda (ch) (and (< 32 (char-code ch) 127) (not (find ch "?#\\")))) url))
    (error "Expected an absolute HTTP(S) base URL without a query or fragment."))
  (let ((uri (handler-case (quri:uri url) (error () nil))))
    (unless (and uri (member (quri:uri-scheme uri) '("http" "https") :test #'equal)
                 (quri:uri-host uri) (plusp (length (quri:uri-host uri)))
                 (not (quri:uri-userinfo uri)))
      (error "Expected an absolute HTTP(S) base URL without user info.")))
  (copy-seq (string-right-trim "/" url)))

(defun check-timeout (timeout)
  (unless (and (realp timeout) (plusp timeout)) (error "Expected a positive timeout in seconds.")))

(defun dexador-transport (method url headers content connect-timeout read-timeout mode
                          &key ca-file certificate-file key-file)
  (handler-case
      (dexador:request url :method method :headers headers
                      :content content
                      :connect-timeout connect-timeout :read-timeout read-timeout
                      :max-redirects 0 :proxy nil :insecure nil :verbose nil
                      :ca-path ca-file :ssl-cert-file certificate-file :ssl-key-file key-file
                      ;; A fresh connection prevents Dexador from retrying a write on a stale socket.
                      :use-connection-pool nil :keep-alive nil
                      :want-stream (eq mode :stream) :force-binary (eq mode :stream)
                      :force-string (not (eq mode :stream)))
    (dexador:http-request-failed (c)
      (values (dexador:response-body c) (dexador:response-status c)
              (dexador:response-headers c)))))

(defun tls-file (path label)
  (when path
    (or (handler-case
            (let ((file (uiop:file-exists-p path)))
              (when file
                (with-open-file (input file :element-type '(unsigned-byte 8))
                  (unless (eq :eof (read-byte input nil :eof))
                    (uiop:native-namestring file)))))
          (error () nil))
        (error "~A must be a readable, nonempty file." label))))

(defun make-tls-transport (&key ca-file certificate-file key-file)
  "Return a verified HTTPS transport. CA-FILE overrides the default trust store.
Bodyless GETs with a client certificate use curl to avoid Content-Length: 0."
  (unless (eq (not (null certificate-file)) (not (null key-file)))
    (error "Supply both a client certificate and a private key."))
  (let ((ca (tls-file ca-file "CA bundle"))
        (certificate (tls-file certificate-file "Client certificate"))
        (key (tls-file key-file "Client private key")))
    (lambda (method url headers content connect-timeout read-timeout mode)
      (unless (equal "https" (quri:uri-scheme (quri:uri url)))
        (error "The TLS transport requires an HTTPS URL."))
      (if (and certificate (eq method :get) (null content))
          (curl-bodyless-get url headers connect-timeout read-timeout mode ca certificate key)
          (dexador-transport method url headers content connect-timeout read-timeout mode
                             :ca-file ca :certificate-file certificate :key-file key)))))

(defun make-client (&key (base-url "http://127.0.0.1:6820") user-name user-token bearer-token
                         token-provider (token-scheme :slurm)
                         (connect-timeout 10) (read-timeout 30) (transport #'dexador-transport))
  "Create a client. TOKEN-PROVIDER, if supplied, is called without arguments before each request."
  (check-credential user-name)
  (dolist (token (list user-token bearer-token))
    (when (and token (not (valid-token-p token))) (error "Expected a nonempty JWT string.")))
  (check-type token-scheme (member :slurm :bearer))
  (check-type transport function)
  (when token-provider
    (unless (functionp token-provider) (error "TOKEN-PROVIDER must be a function.")))
  (when (or (and user-token bearer-token)
            (and token-provider (or user-token bearer-token))
            (and user-name (not (or user-token (and token-provider (eq token-scheme :slurm))))))
    (error "Choose one JWT source. USER-NAME is for Slurm token authentication only."))
  (check-timeout connect-timeout)
  (check-timeout read-timeout)
  (%make-client :url (normalize-base-url base-url)
                :connect-timeout connect-timeout :read-timeout read-timeout :transport transport
                :token-provider token-provider
                :token-header (ecase token-scheme (:slurm "X-SLURM-USER-TOKEN") (:bearer "Authorization"))
                :auth-headers (append (when bearer-token (list (cons "Authorization" (concatenate 'string "Bearer " bearer-token))))
                                      (when user-token (list (cons "X-SLURM-USER-TOKEN" (copy-seq user-token))))
                                      (when user-name (list (cons "X-SLURM-USER-NAME" (copy-seq user-name)))))))

(defun request-headers (client custom content operation)
  (let ((result (append (list (cons "Accept" "application/json"))
                        (when content (list (cons "Content-Type" "application/json"))))))
    (dolist (header custom)
      (unless (and (consp header) (valid-header-name-p (car header))
                   (valid-header-value-p (cdr header)))
        (error "Invalid HTTP header name or value."))
      (when (or (assoc (car header) result :test #'string-equal)
                (member (car header) '("authorization" "proxy-authorization" "x-slurm-user-token"
                                       "x-slurm-user-name" "host" "connection" "content-length"
                                       "content-type" "transfer-encoding") :test #'string-equal))
        (error "Duplicate or reserved HTTP header."))
      (push header result))
    (dolist (header (client-auth-headers client))
      (push (cons (car header) (copy-seq (cdr header))) result))
    (when (client-token-provider client)
      (let ((token (handler-case (funcall (client-token-provider client))
                     (error () (error 'credential-error :operation operation))))
            (name (client-token-header client)))
        (unless (valid-token-p token) (error 'credential-error :operation operation))
        (push (cons name (if (string= name "Authorization")
                             (concatenate 'string "Bearer " token)
                             (copy-seq token))) result)))
    result))

(defun escape-parameter (value &key path allow-empty)
  (let ((text (etypecase value (string value) (integer (format nil "~D" value)))))
    (when (and (zerop (length text)) (not allow-empty)) (error "Empty request parameter."))
    (when (and path (member text '("." "..") :test #'equal)) (error "Invalid path segment."))
    (quri:url-encode text :encoding :utf-8)))

(defun render-path (template bindings)
  (with-output-to-string (out)
    (loop for start = 0 then (1+ end)
          for open = (position #\{ template :start start)
          for end = (and open (position #\} template :start open))
          do (write-string template out :start start :end open)
          while open
          do (let ((wire (subseq template (1+ open) end)))
               (write-string (escape-parameter (cdr (assoc wire bindings :test #'equal)) :path t) out)))))

(defun request-url (client path path-bindings query-bindings)
  (with-output-to-string (out)
    (write-string (client-url client) out)
    (write-string (render-path path path-bindings) out)
    (loop for (wire value allow-empty) in query-bindings
          for prefix = #\? then #\&
          do (format out "~C~A=~A" prefix (quri:url-encode wire :encoding :utf-8)
                     (escape-parameter value :allow-empty allow-empty)))))

(defun decode-response (text schema operation)
  (let ((wire (handler-case (parse-json text)
                (error (c) (error 'response-error :operation operation :cause c)))))
    ;; Every success response in the pinned Slurm spec is a JSON object.
    (unless (hash-table-p wire)
      (error 'response-error :operation operation :cause nil))
    (let ((errors (gethash "errors" wire)))
      (cond ((and (array-value-p errors) (plusp (length errors)))
             (error 'api-error :operation operation :errors errors
                               :warnings (gethash "warnings" wire) :response wire))
            ((not (or (null errors) (eq errors json-null) (array-value-p errors)))
             (error 'response-error :operation operation :cause nil))))
    (handler-case (convert-value wire schema :decode)
      (error (c) (error 'response-error :operation operation :cause c)))))

(defun tls-condition-p (condition)
  ;; CL+SSL may report failed verification through separate private hierarchies.
  (or (curl-tls-error-p condition)
      (typep condition '(or cl+ssl:ssl-error-verify cl+ssl:ssl-error-initialize))
      (some (lambda (name)
              (let ((class (find-symbol name :cl+ssl)))
                (and class (find-class class nil) (typep condition class))))
            '("SSL-ERROR" "HOSTNAME-VERIFICATION-ERROR"))))
(defun perform-operation (client operation method path path-bindings query-bindings
                          body body-p body-schema response-schema headers request-timeout response-mode)
  (check-type client client)
  (check-type response-mode (member :model :raw :stream))
  (when request-timeout (check-timeout request-timeout))
  (let* ((content (when body-p (encode-json body body-schema)))
         (url (request-url client path path-bindings query-bindings))
         (headers (request-headers client headers content operation)))
    (multiple-value-bind (text status response-headers)
        (handler-case (funcall (client-transport client) method url headers content
                              (or request-timeout (client-connect-timeout client))
                              (or request-timeout (client-read-timeout client)) response-mode)
          (error (c)
            (error (if (tls-condition-p c) 'tls-error 'transport-error)
                   :operation operation :cause c)))
      (unless (<= 200 status 299)
        (when (streamp text) (close text) (setf text nil))
        (error (case status (401 'authentication-error) (403 'authorization-error) (otherwise 'http-error))
               :operation operation :status status :headers response-headers :body text))
      (values (if (eq response-mode :model) (decode-response text response-schema operation) text)
              status response-headers))))

(defmacro define-operation (name method path doc parameters body-schema body-required response-schema)
  (let* ((paths (remove-if-not (lambda (parameter) (eq (third parameter) :path)) parameters))
         (queries (remove-if-not (lambda (parameter) (eq (third parameter) :query)) parameters))
         (required (remove-if-not #'fourth queries))
         (optional (remove-if #'fourth queries))
         (body (when body-schema '(body nil body-p))))
    `(progn
       (defun ,name (client ,@(mapcar #'first paths) ,@(mapcar #'first required)
                     &key ,@(mapcar #'first optional) ,@(when body (list body))
                     headers request-timeout (response-mode :model))
         ,doc
         ,@(when body-required '((unless body-p (error "This operation requires :BODY."))))
         (perform-operation client ',name ,method ,path
                            (list ,@(loop for (var wire) in paths collect `(cons ,wire ,var)))
                            (append (list ,@(loop for (var wire nil nil empty) in required
                                                  collect `(list ,wire ,var ,empty)))
                                    ,@(loop for (var wire nil nil empty) in optional
                                            collect `(when ,var (list (list ,wire ,var ,empty)))))
                            ,(when body 'body) ,(when body 'body-p) ',body-schema ',response-schema
                            headers request-timeout response-mode))
       (export ',name))))
