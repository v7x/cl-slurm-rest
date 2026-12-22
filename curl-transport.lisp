(in-package #:cl-slurm-rest)

(define-condition curl-error (error)
  ((status :initarg :status :reader curl-error-status))
  (:report (lambda (c s)
             (let ((status (curl-error-status c)))
               (if status (format s "curl failed (exit ~D)." status)
                   (write-string "Could not run the gateway curl transport." s))))))

(defun curl-tls-error-p (condition)
  (and (typep condition 'curl-error)
       (member (curl-error-status condition) '(35 51 53 54 58 59 60 66 77 82 83 90 91))))

(defun curl-http-line (input)
  (with-output-to-string (line)
    (loop for byte = (read-byte input) until (= byte 10)
          unless (= byte 13) do (write-char (code-char byte) line))))

(defun read-curl-response (input)
  (loop for status-line = (curl-http-line input)
        for separator = (position #\Space status-line)
        for status = (and separator (eql 0 (search "HTTP/" status-line))
                          (parse-integer status-line :start (1+ separator) :junk-allowed t))
        for headers = (make-hash-table :test #'equal)
        do (unless (and status (<= 100 status 599)) (error "Invalid curl response status line."))
           (loop for line = (curl-http-line input) until (zerop (length line))
                 for colon = (position #\: line)
                 do (unless colon (error "Invalid curl response header."))
                    (let* ((name (string-downcase (subseq line 0 colon)))
                           (value (string-trim '(#\Space #\Tab) (subseq line (1+ colon))))
                           (previous (gethash name headers)))
                      (setf (gethash name headers)
                            (if previous (concatenate 'string previous ", " value) value))))
        unless (and (<= 100 status 199) (/= status 101))
          return (values (alexandria:read-stream-content-into-byte-vector input) status headers)))

(defun curl-timeout (seconds)
  ;; Round up to the millisecond, including very small positive timeouts.
  (multiple-value-bind (whole fraction) (floor (ceiling (* seconds 1000)) 1000)
    (format nil "~D.~3,'0D" whole fraction)))

(defun curl-config-option (stream name value)
  (format stream "~A = \"" name)
  (loop for ch across value do
    (case ch
      ((#\" #\\) (write-char #\\ stream) (write-char ch stream))
      (#\Tab (write-string "\\t" stream))
      ((#\Return #\Newline #\Null) (error "Invalid curl option value."))
      (otherwise (write-char ch stream))))
  (write-line "\"" stream))

(defun curl-certificate-option (file)
  ;; curl interprets an unescaped colon as a password delimiter.
  (with-output-to-string (out)
    (loop for ch across file do
      (when (find ch '(#\: #\" #\\)) (write-char #\\ out))
      (write-char ch out))))

(defun curl-config (url headers ca certificate key)
  (with-output-to-string (config)
    (curl-config-option config "url" url)
    (curl-config-option config "cert" (curl-certificate-option certificate))
    (curl-config-option config "key" key)
    (when ca (curl-config-option config "cacert" ca))
    (dolist (header headers)
      (curl-config-option config "header"
                          (if (zerop (length (cdr header)))
                              (concatenate 'string (car header) ";")
                              (format nil "~A: ~A" (car header) (cdr header)))))))

(defun run-gateway-curl (config connect-timeout read-timeout)
  ;; Feed URL, headers, and credential paths over a pipe, not argv or a temporary file.
  #-sbcl
  (when (uiop:getenv "SSLKEYLOGFILE") (error 'curl-error :status nil))
  (let* ((command (list "curl" "-q" "--silent" "-i" "--globoff" "--path-as-is"
                        "--http1.1" "--proto" "=https" "--noproxy" "*"
                        "--disallow-username-in-url" "--tlsv1.2"
                        "--cert-type" "PEM" "--key-type" "PEM"
                        "--connect-timeout" (curl-timeout connect-timeout)
                        "--max-time" (curl-timeout (+ connect-timeout read-timeout))
                        "--config" "-"))
         (process (handler-case
                      (uiop:launch-program command :input :stream :output :stream
                                          :error-output nil :element-type '(unsigned-byte 8)
                                          #+sbcl :environment
                                          #+sbcl (remove-if (lambda (entry) (eql 0 (search "SSLKEYLOGFILE=" entry)))
                                                            (sb-ext:posix-environ)))
                    (error () (error 'curl-error :status nil))))
         (waited nil))
    (unwind-protect
         (let ((input (uiop:process-info-input process)))
           ;; If curl exits early, keep its exit code rather than the pipe error.
           (let ((sent (handler-case
                           (progn (write-sequence (babel:string-to-octets config :encoding :utf-8) input)
                                  (close input) t)
                         (stream-error () (ignore-errors (close input :abort t)) nil))))
             (let* ((response (alexandria:read-stream-content-into-byte-vector (uiop:process-info-output process)))
                    (exit (uiop:wait-process process)))
               (setf waited t)
               (unless (eql exit 0) (error 'curl-error :status exit))
               (unless sent (error 'curl-error :status nil))
               response)))
      (unless waited
        (ignore-errors (uiop:terminate-process process :urgent t))
        (ignore-errors (uiop:wait-process process)))
      (uiop:close-streams process))))

(defun curl-bodyless-get (url headers connect-timeout read-timeout mode ca certificate key)
  "Use bodyless HTTPS GET framing for gateways that reject Content-Length: 0."
  (let ((response (run-gateway-curl (curl-config url headers ca certificate key) connect-timeout read-timeout)))
    (with-open-stream (input (flexi-streams:make-in-memory-input-stream response))
      (multiple-value-bind (body status response-headers) (read-curl-response input)
        (values (if (and (eq mode :stream) (<= 200 status 299))
                    (flexi-streams:make-in-memory-input-stream body)
                    (babel:octets-to-string body :encoding :utf-8 :errorp nil))
                status response-headers)))))
