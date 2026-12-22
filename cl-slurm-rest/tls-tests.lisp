(in-package #:cl-slurm-rest/workflows/tests)

#+sb-thread
(progn
  (defun tls-pki-file (directory name)
    (namestring (merge-pathnames name directory)))

  (defun tls-openssl (&rest arguments)
    (uiop:run-program (cons "openssl" arguments) :output :string :error-output :output))

  (defun tls-write-lines (file lines)
    (with-open-file (stream file :direction :output :if-exists :error)
      (dolist (line lines)
        (write-line line stream))))

  (defun tls-generate-pki (directory)
    (flet ((file (name) (tls-pki-file directory name)))
      (dolist (authority '("ca" "foreign-ca"))
        (tls-openssl "req" "-new" "-x509" "-newkey" "rsa:2048" "-nodes" "-days" "2"
                     "-subj" (concatenate 'string "/CN=Slurm TLS fixture " authority)
                     "-addext" "basicConstraints=critical,CA:TRUE"
                     "-addext" "keyUsage=critical,keyCertSign,cRLSign"
                     "-keyout" (file (concatenate 'string authority ".key"))
                     "-out" (file (concatenate 'string authority ".pem"))))
      (loop for (name authority purpose san) in
              '(("server" "ca" "serverAuth" "IP:127.0.0.1,DNS:localhost")
                ("wrong-host" "ca" "serverAuth" "IP:127.0.0.2,DNS:wrong-host.invalid")
                 ("client" "ca" "clientAuth" nil)
                 ("foreign-client" "foreign-ca" "clientAuth" nil)
                 ("expired-client" "ca" "clientAuth" nil))
            for serial from 1
            for key = (file (concatenate 'string name ".key"))
            for cert = (file (concatenate 'string name (if (string= purpose "clientAuth") ".crt" ".pem")))
            for csr = (file (concatenate 'string name ".csr"))
            for extensions = (file (concatenate 'string name ".ext"))
            do (tls-write-lines extensions
                                (append (list "basicConstraints=critical,CA:FALSE"
                                              "keyUsage=critical,digitalSignature"
                                              (concatenate 'string "extendedKeyUsage=" purpose))
                                        (when san
                                          (list (concatenate 'string "subjectAltName=" san)))))
               (tls-openssl "req" "-new" "-newkey" "rsa:2048" "-nodes"
                            "-subj" (concatenate 'string "/CN=" name)
                            "-keyout" key "-out" csr)
                 (apply #'tls-openssl "x509" "-req" "-in" csr
                        "-CA" (file (concatenate 'string authority ".pem"))
                        "-CAkey" (file (concatenate 'string authority ".key"))
                        "-set_serial" (princ-to-string serial) "-extfile" extensions "-out" cert
                        (if (string= name "expired-client")
                            '("-not_before" "20000101000000Z" "-not_after" "20000102000000Z")
                            '("-days" "2"))))))

  (defun tls-read-http-line (stream)
    (with-output-to-string (line)
      (loop for byte = (read-byte stream)
            until (= byte 10)
            unless (= byte 13) do (write-char (code-char byte) line))))

  (defun tls-http-reply (stream status)
    (let* ((request-line
             (handler-case (tls-read-http-line stream)
               ;; Some clients validate the hostname after SSL_connect, then
               ;; close before sending any HTTP bytes when the name mismatches.
               ((or cl+ssl::ssl-error end-of-file) (condition)
                 (return-from tls-http-reply (list :tls-rejected condition)))))
           (headers (loop for line = (tls-read-http-line stream)
                          until (zerop (length line)) collect line))
           (crlf (coerce '(#\Return #\Newline) 'string))
           (body "{\"pings\":[{\"hostname\":\"tls-fixture\",\"pinged\":\"UP\"}]}")
           (reply (format nil "HTTP/1.1 ~D Fixture~AContent-Type: application/json~AContent-Length: ~D~AConnection: close~A~A~A"
                          status crlf crlf (length body) crlf crlf crlf body)))
      (loop for char across reply do (write-byte (char-code char) stream))
      (finish-output stream)
      (list request-line headers)))

  (defun tls-serve-once (listener context server-cert server-key status)
    (sb-ext:with-timeout 6
      (unless (usocket:wait-for-input listener :timeout 5 :ready-only t)
        (error "TLS fixture did not receive a connection."))
      (let ((socket (usocket:socket-accept listener :element-type '(unsigned-byte 8))))
        (unwind-protect
             (cl+ssl:with-global-context (context)
               (let ((stream
                       (handler-case
                           (cl+ssl:make-ssl-server-stream (usocket:socket-stream socket)
                                                          :unwrap-stream-p nil
                                                          :certificate server-cert :key server-key)
                         (cl+ssl::ssl-error (condition)
                           (return-from tls-serve-once (list :tls-rejected condition))))))
                 (unwind-protect (tls-http-reply stream status)
                   ;; The client can close its socket before our close-notify.
                   (handler-case (close stream)
                     (cl+ssl::ssl-error () nil)))))
          (usocket:socket-close socket)))))

  (defun tls-with-fixture (directory server-name operation &key (status 200))
    (let* ((server-cert (tls-pki-file directory (concatenate 'string server-name ".pem")))
           (server-key (tls-pki-file directory (concatenate 'string server-name ".key")))
           (context (cl+ssl:make-context
                     ;; TLS 1.3 wire version; there is no newer supported protocol.
                     :min-proto-version #x0304
                     :verify-location (tls-pki-file directory "ca.pem")
                     :verify-mode (logior cl+ssl:+ssl-verify-peer+
                                          cl+ssl:+ssl-verify-fail-if-no-peer-cert+))))
      (unwind-protect
           (let ((listener (usocket:socket-listen "127.0.0.1" 0 :element-type '(unsigned-byte 8)))
                 (worker nil)
                 (timed-out (gensym "TLS-FIXTURE-TIMEOUT")))
             (unwind-protect
                  (let* ((port (usocket:get-local-port listener))
                         (url (format nil "https://127.0.0.1:~D" port)))
                    (setf worker (sb-thread:make-thread
                                  (lambda ()
                                    (handler-case (tls-serve-once listener context server-cert server-key status)
                                      (error (condition) condition)))
                                  :name "Slurm mTLS loopback fixture"))
                    (let* ((result (funcall operation url))
                           (exchange (sb-thread:join-thread worker :timeout 7 :default timed-out)))
                      (cond ((eq exchange timed-out) (error "TLS fixture did not finish."))
                            ((typep exchange 'error) (error exchange))
                            (t (values result exchange)))))
               (when (and worker (sb-thread:thread-alive-p worker))
                 (sb-thread:terminate-thread worker)
                 (sb-thread:join-thread worker :default nil))
               (usocket:socket-close listener)))
        (cl+ssl:ssl-ctx-free context))))

  (defun tls-session (directory url &key (auth :gateway-mtls) (ca "ca.pem")
                                          (cert "client.crt") (key "client.key"))
    (slurm-workflows:make-session :base-url url :auth auth
                                 :ca-file (tls-pki-file directory ca)
                                 :certificate-file (and cert (tls-pki-file directory cert))
                                 :key-file (and key (tls-pki-file directory key))
                                 :connect-timeout 2 :read-timeout 2))

  (defun tls-ping (session)
    (slurm:slurm-v0044-get-ping (slurm-workflows:session-client session)))

  (defun tls-expect-failure (directory label &key (server "server") (auth :gateway-mtls)
                                                   (ca "ca.pem") (cert "client.crt") (key "client.key")
                                                   (expected 'slurm:tls-error))
    (multiple-value-bind (result exchange)
        (tls-with-fixture directory server
          (lambda (url)
            (handler-case (tls-ping (tls-session directory url :auth auth :ca ca :cert cert :key key))
              (slurm:transport-error (condition) condition))))
      (assert (typep result expected) () "~A should signal ~S." label expected)
      (assert (eq (first exchange) :tls-rejected) () "~A reached the HTTP fixture." label)))

  (defun tls-check-missing-certificate (directory)
    (assert (handler-case
                (progn (tls-session directory "https://127.0.0.1" :cert nil :key nil) nil)
              (error () t))
            () "Gateway mTLS configuration accepted missing credentials.")
    ;; The wrapper refuses missing mTLS credentials before connecting. Using
    ;; :NONE with the same trust anchor tests the server's wire-level rejection.
    (tls-expect-failure directory "Missing client certificate" :auth :none :cert nil :key nil))

  (defun tls-check-cases (directory)
    (multiple-value-bind (result exchange)
        (tls-with-fixture directory "server"
          (lambda (url)
            (tls-ping (tls-session directory url))))
      (assert (string= "tls-fixture"
                       (slurm:model-field (elt (slurm:model-field result :pings) 0) :hostname)))
      (destructuring-bind (request headers) exchange
        (assert (string= request "GET /slurm/v0.0.44/ping/ HTTP/1.1"))
        (dolist (line headers)
          (let ((name (subseq line 0 (position #\: line))))
            (assert (not (member name '("X-SLURM-USER-NAME" "X-SLURM-USER-TOKEN" "Authorization"
                                         "Content-Length" "Transfer-Encoding")
                                 :test #'string-equal))
                    () "Gateway mTLS ping sent an unexpected ~A header." name)))))
    (tls-expect-failure directory "Wrong server CA" :ca "foreign-ca.pem")
    (tls-expect-failure directory "Wrong server hostname" :server "wrong-host")
    ;; A TLS 1.3 alert rejecting the client cert can arrive during the read.
    ;; curl may report a generic receive error rather than a TLS-specific code.
    (tls-expect-failure directory "Untrusted client CA" :cert "foreign-client.crt" :key "foreign-client.key"
                        :expected 'slurm:transport-error)
    (tls-expect-failure directory "Expired client certificate" :cert "expired-client.crt" :key "expired-client.key"
                        :expected 'slurm:transport-error)
    (tls-check-missing-certificate directory)
    ;; Backends can report key mismatch as a generic setup error (e.g. curl 43).
    (tls-expect-failure directory "Mismatched client certificate/key" :key "foreign-client.key"
                        :expected 'slurm:transport-error))

  (defun tls-check-http-status (directory status expected)
    (let ((condition
            (tls-with-fixture directory "server"
              (lambda (url)
                (handler-case (tls-ping (tls-session directory url))
                  (slurm:http-error (c) c)))
              :status status)))
      (assert (typep condition expected))
      (assert (= (slurm:error-status condition) status))
      (assert (string= "application/json" (gethash "content-type" (slurm:error-headers condition))))))

  (defun check-tls ()
    (unless (ignore-errors (tls-openssl "version"))
      (format t "Skipping loopback mTLS tests: openssl CLI unavailable.~%")
      (return-from check-tls :skipped))
    (let ((directory (uiop:ensure-directory-pathname
                      (string-right-trim '(#\Newline #\Return)
                                         (uiop:run-program '("mktemp" "-d" "-t" "cl-slurm-tls.XXXXXXXX")
                                                           :output :string)))))
      (unwind-protect
           (progn (tls-generate-pki directory)
                  (tls-check-cases directory)
                  (format t "Checked TLS 1.3 gateway mTLS on loopback.~%")
                  t)
                   (tls-check-http-status directory 401 'slurm:authentication-error)
                   (tls-check-http-status directory 403 'slurm:authorization-error)
        (uiop:delete-directory-tree directory :validate t :if-does-not-exist :ignore)))))

#-sb-thread
(defun check-tls ()
  (format t "Skipping loopback mTLS tests: SBCL threads unavailable.~%")
  :skipped)
