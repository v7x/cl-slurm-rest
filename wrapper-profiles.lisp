(in-package #:slurm-wrapper)

(defstruct (settings (:print-object print-settings))
  (mode :read :read-only t)
  (profile :environment :read-only t)
  (output :human-readable :read-only t)
  (max-bytes 4096 :read-only t)
  (profiles '((:environment)) :read-only t))

(defun print-settings (settings stream)
  (print-unreadable-object (settings stream :type t :identity t)))

(defun settings-profile-names (settings)
  "Return the available profile names in declaration order."
  (mapcar #'car (settings-profiles settings)))

(defun profile-options (settings name)
  (cdr (or (assoc name (settings-profiles settings)) (invalid "Unknown Slurm profile."))))

(defun profile-session (settings name &key (getenv #'uiop:getenv) transport)
  "Construct the named session. Read JWTs only when making a request.
TRANSPORT, if supplied, must be a trusted transport or a test fixture."
  (let ((options (profile-options settings name)))
    (flet ((connect (&rest arguments)
             (apply #'make-session :transport transport arguments)))
      (if (eq name :environment)
          (environment-session :getenv getenv :make-session #'connect)
          (let ((auth (getf options :auth :gateway-mtls)))
            (handler-case
                (apply #'connect :auth auth
                       :token-provider (when (eq auth :direct-jwt) (environment-token-provider getenv))
                       (alexandria:remove-from-plist options :auth :ping-format))
              (error () (invalid "Invalid :profiles connection. Check :base-url, :auth and associated files and settings."))))))))

(defun profile-arguments (settings name descriptor arguments)
  "Apply the profile ping format only when the caller omitted FORMAT."
  (let ((options (profile-options settings name)))
    (if (and (equal "system" (operation-domain descriptor))
             (member (operation-name descriptor) '("ping" "health" "version" "capabilities") :test #'equal)
             (not (get-properties arguments '(:format))))
        (list* :format (getf options :ping-format :native) arguments)
        arguments)))

(defun check-settings-keys (options allowed)
  (unless (and (listp options) (evenp (length options))) (invalid "Expected setting/value pairs."))
  (loop with seen = nil for (key) on options by #'cddr do
    (unless (member key allowed)
      (invalid (format nil "Unknown or incompatible setting. Expected one of ~{~S~^, ~}." allowed)))
    (when (member key seen) (invalid (format nil "Duplicate setting ~S." key)))
    (push key seen)))

(defun profile-base-url-p (url)
  ;; A proxy prefix is fine. The client appends the route and version itself.
  (handler-case
      (let ((path (or (quri:uri-path (quri:uri url)) "")))
        (loop for part in (uiop:split-string (quri:url-decode path) :separator "/")
              never (or (member part '("slurm" "slurmdb" "openapi" "openapi.json") :test #'string-equal)
                        (and (> (length part) 1) (char-equal #\v (char part 0))
                             (digit-char-p (char part 1)) (find #\. part)))))
    (error () nil)))

(defun check-profile (entry)
  (unless (and (consp entry) (keywordp (first entry)) (not (member (first entry) '(:environment :reset))))
    (invalid "Expected a profile name other than :environment or :reset."))
  (let* ((options (rest entry))
         (auth (getf options :auth :gateway-mtls)))
    (check-settings-keys options
                         (append '(:auth :base-url :api-version :ca-file :connect-timeout :read-timeout :ping-format)
                                 (case auth
                                   (:gateway-mtls '(:certificate-file :key-file))
                                   (:direct-jwt '(:jwt-scheme :user-name :allow-loopback-http))
                                   (:none nil)
                                   (otherwise (invalid "Invalid :auth.")))))
    (unless (profile-base-url-p (getf options :base-url)) (invalid "Invalid :base-url."))
    (unless (member (getf options :ping-format :native) *ping-formats*)
      (invalid "Invalid :ping-format."))
    (unless (typep (getf options :allow-loopback-http) 'boolean) (invalid "Invalid :allow-loopback-http."))
    (dolist (key '(:connect-timeout :read-timeout))
      (unless (typep (getf options key 1) '(real (0))) (invalid (format nil "Expected positive ~S." key))))
    (dolist (key '(:certificate-file :key-file :ca-file :user-name))
      (when (get-properties options (list key))
        (let ((value (getf options key)))
          (unless (and (stringp value) (plusp (length value))) (invalid (format nil "Invalid ~S." key))))))))

(defun parse-settings (options)
  (check-settings-keys options '(:mode :profile :profiles :output :max-bytes))
  (let* ((named (get-properties options '(:profile :profiles)))
         (settings (make-settings :mode (getf options :mode :read)
                                  :profile (getf options :profile :environment)
                                  :output (getf options :output :human-readable)
                                  :max-bytes (getf options :max-bytes 4096)
                                  :profiles (getf options :profiles '((:environment))))))
    (unless (member (settings-mode settings) '(:read :write :admin)) (invalid "Invalid :mode."))
    (unless (member (settings-output settings) '(:human-readable :raw :sexp)) (invalid "Invalid :output."))
    (check-output :human-readable (settings-max-bytes settings) t)
    (when named
      (unless (and (getf options :profile) (consp (getf options :profiles)))
        (invalid "Supply :profile and :profiles together."))
      (mapc #'check-profile (settings-profiles settings))
      (let ((names (settings-profile-names settings)))
        (unless (member (settings-profile settings) names) (invalid "No matching :profile in :profiles."))
        (unless (= (length names) (length (remove-duplicates names))) (invalid "Duplicate name in :profiles."))
        ;; Validate every connection locally, including TLS file readability.
        (dolist (name names) (profile-session settings name))))
    settings))

(defun read-settings (stream)
  ;; Read a small data grammar. Only strings and numeric tokens go through
  ;; the Lisp reader, never dispatch syntax, arbitrary symbols or packages.
  (with-standard-io-syntax
    (let ((*read-eval* nil) (whitespace '(#\Space #\Tab #\Return #\Newline #\Page)))
      (labels ((next ()
                 (loop for char = (peek-char t stream nil) while (eql char #\;)
                       do (read-line stream) finally (return char)))
               (atom-value ()
                 (let ((word (with-output-to-string (out)
                               (loop for char = (peek-char nil stream nil)
                                     while (and char (not (member char whitespace)) (not (find char "();")))
                                     do (write-char (read-char stream) out)))))
                   (cond ((string-equal word "t") t)
                         ((string-equal word "nil") nil)
                         ((and (> (length word) 1) (char= (char word 0) #\:)
                               (loop for i from 1 below (length word)
                                     always (find (char-upcase (char word i)) "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-.")))
                          (intern (string-upcase (subseq word 1)) :keyword))
                         ((and (plusp (length word)) (every (lambda (c) (find c "0123456789+-.eEdD/")) word))
                          (let ((n (read-from-string word)))
                            (unless (realp n) (invalid "Expected a number.")) n))
                         (t (invalid "Invalid Slurm settings syntax.")))))
               (value (depth)
                 (case (next)
                   (#\( (when (>= depth 3) (invalid "Unexpected list in Slurm settings."))
                        (read-char stream)
                        (prog1 (loop until (eql (next) #\)) collect (value (1+ depth)))
                          (read-char stream)))
                   (#\" (read stream))
                   (otherwise (atom-value)))))
        (prog1 (value 0) (when (next) (invalid "Expected one Slurm settings list.")))))))

(defun load-settings (pathname)
  "Read and validate all settings without networking. NIL or a missing file selects defaults."
  (handler-case
      (if pathname
          (with-open-file (stream pathname :if-does-not-exist nil :external-format :utf-8)
            (if stream (parse-settings (read-settings stream)) (make-settings)))
          (make-settings))
    (invalid-argument (condition) (error condition))
    (error () (invalid "Could not read Slurm settings."))))

(defun invoke-profile (settings profile descriptor text &key output max-bytes transport)
  "Invoke DESCRIPTOR once with JSON arguments TEXT, returning the selected output as text."
  (let* ((format (cond ((null output) (settings-output settings))
                       ((equal output "human-readable") :human-readable)
                       ((equal output "raw") :raw)
                       ((equal output "sexp") :sexp)
                       (t (invalid "Expected human-readable, raw or sexp output."))))
         (budget (or max-bytes (and (eq format :human-readable) (settings-max-bytes settings)))))
    (check-output format budget budget)
    (let* ((arguments (profile-arguments settings profile descriptor (decode-arguments descriptor text)))
           (session (profile-session settings profile :transport transport))
           (result (apply #'invoke session (operation-domain descriptor) (operation-name descriptor)
                          :output format (if budget (list* :max-bytes budget arguments) arguments))))
      (if (eq format :sexp)
          (handler-case (with-output-to-string (stream) (write-sexp result stream))
            (error () (error 'output-error :status (getf result :status) :detail "Snapshot encoding failed.")))
          result))))
