(defpackage #:slurm-wrapper/cli
  (:use #:cl)
  (:export #:main))
(in-package #:slurm-wrapper/cli)

(defconstant +success+ 0)
(defconstant +failure+ 1)
(defconstant +usage-error+ 2)
(defconstant +partial-failure+ 3)

(define-condition cli-usage-error (error)
  ((message :initarg :message :reader usage-message)))

(defun usage-error (control &rest args)
  (error 'cli-usage-error :message (apply #'format nil control args)))

(defun print-help ()
  (write-line "Usage: slurm [OUTPUT] [--allow-admin] DOMAIN OPERATION [--args JSON-OBJECT]
       slurm [OUTPUT] operations list [--class read|write|admin]
       slurm --help

List operations for their accepted argument keys. Put operation arguments in
one JSON object; use the listed keys and JSON values (including nested objects).

Session environment:
  SLURM_BASE_URL     REST base URL, without the Slurm API route or version
  SLURM_AUTH         gateway-mtls (default), direct-jwt, or none
  SLURM_CA_FILE      optional CA bundle path for HTTPS
  SLURM_CERT_FILE    gateway client certificate path
  SLURM_KEY_FILE     gateway client key path
  SLURM_JWT          token for direct-jwt
  SLURM_JWT_SCHEME   slurm (default) or bearer, for direct-jwt
  SLURM_USER         optional Slurm JWT user name (not for bearer)

OUTPUT (before the command, in any order with --allow-admin):
  default                       one complete S-expression
  --raw                         complete wrapper JSON, including observations if any
  --human-readable              compact Markdown (4096 UTF-8 bytes by default)
  --max-bytes N                 human-readable only, minimum 512
Results go to stdout and diagnostics to stderr.
Exit: 0 success, 1 failure, 2 usage/configuration error, 3 partial failure."))

(defvar *getenv* #'uiop:getenv)
(defvar *make-session* #'slurm-workflows:make-session)

(defun global-options (args)
  (let (allow-admin output max-bytes)
    (loop for flag = (first args) while (and flag (uiop:string-prefix-p "-" flag)) do
      (pop args)
      (cond ((string= flag "--allow-admin")
             (when allow-admin (usage-error "Duplicate --allow-admin."))
             (setf allow-admin t))
            ((member flag '("--raw" "--human-readable") :test #'string=)
             (when output (usage-error "Specify only one output option."))
             (setf output (if (string= flag "--raw") :raw :human-readable)))
            ((string= flag "--max-bytes")
             (when max-bytes (usage-error "Duplicate --max-bytes."))
             (let ((text (pop args)))
               (unless (and (plusp (length text)) (every (lambda (c) (char<= #\0 c #\9)) text))
                 (usage-error "Expected --max-bytes N (decimal integer)."))
               (setf max-bytes (parse-integer text :radix 10))))
            (t (usage-error "Unknown option. See slurm --help."))))
    (when (and max-bytes (or (not (eq output :human-readable)) (< max-bytes 512)))
      (usage-error "--max-bytes requires --human-readable and at least 512 bytes."))
    (values args allow-admin (or output :sexp) max-bytes)))

(defun parse-options (tokens option)
  ;; Each command accepts at most one occurrence of its sole value option.
  (cond ((null tokens) nil)
        ((and (string= (first tokens) option) (cdr tokens) (null (cddr tokens))) (second tokens))
        (t (usage-error "Expected only ~A VALUE after the command." option))))

(defun diagnostic (message &rest args)
  (format *error-output* "slurm: ~?~%" message args))

(defun emit-result (operation result observations output max-bytes)
  ;; Determine execution status before conversion. Even an output stream failure
  ;; after a mutation must be distinguishable from failure to execute it.
  (let ((code (cond ((slurm-wrapper:partial-result-p result) +partial-failure+)
                    ((slurm-wrapper:failed-result-p result) +failure+)
                    (t +success+))))
    (handler-case
        (let ((document (slurm-wrapper::present-result operation result observations output max-bytes)))
          (ecase output
            (:sexp (slurm-wrapper:write-sexp document *standard-output*))
            (:raw (write-line document))
            (:human-readable (write-string document)))
          (finish-output))
      (error ()
        (diagnostic "Output failed. Execution status: ~A. Do not retry mutations automatically."
                    (cond ((= code +success+) "success")
                          ((= code +partial-failure+) "partial failure")
                          (t "failure")))
        (return-from emit-result code)))
    (cond ((= code +partial-failure+) (diagnostic "Some requests failed. See the result."))
          ((= code +failure+) (diagnostic "Operation failed. See the result.")))
    code))

(defun list-operations (tokens output max-bytes)
  (let* ((class-name (parse-options tokens "--class"))
         (class (and class-name
                     (or (cdr (assoc class-name '(("read" . :read) ("write" . :write) ("admin" . :admin))
                                     :test #'string=))
                         (usage-error "--class must be read, write, or admin.")))))
    (emit-result "operations.list"
                 (map 'vector #'slurm-wrapper:operation-json
                      (if class (slurm-wrapper:operations :class class) (slurm-wrapper:operations)))
                 nil output max-bytes)))

(defun execute-command (args)
  (when (equal args '("--help"))
    (print-help)
    (return-from execute-command +success+))
  (multiple-value-bind (args allow-admin output max-bytes) (global-options args)
    (destructuring-bind (&optional domain name &rest tokens) args
      (unless (and domain name (plusp (length domain)) (plusp (length name))
                   (not (char= (char domain 0) #\-)) (not (char= (char name 0) #\-)))
        (usage-error "Expected a domain and an operation. See slurm --help."))
      (when (and (string= domain "operations") (string= name "list"))
        (when allow-admin (usage-error "--allow-admin applies only to operation invocation."))
        (return-from execute-command (list-operations tokens output max-bytes)))
      (let* ((descriptor (or (slurm-wrapper:find-operation domain name)
                             (usage-error "Unknown operation. See slurm operations list.")))
             (class (slurm-wrapper:operation-class descriptor)))
        (case class
          ((:read :write) nil)
          (:admin (unless allow-admin (usage-error "Administrative operations require --allow-admin.")))
          (otherwise (error "Unknown operation class.")))
        (let ((arguments (slurm-wrapper:decode-arguments descriptor (parse-options tokens "--args"))))
          (multiple-value-bind (result observations)
              (let ((session (slurm-wrapper:environment-session :getenv *getenv* :make-session *make-session*)))
                (handler-case (apply #'slurm-wrapper:invoke session domain name :output :native arguments)
                  (type-error () (usage-error "Invalid operation argument type. See slurm operations list."))))
            (emit-result (format nil "~A.~A" (slurm-wrapper:operation-domain descriptor)
                                 (slurm-wrapper:operation-name descriptor))
                         result observations output max-bytes)))))))

(defun main (&optional (args (uiop:command-line-arguments)))
  "Run the CLI with ARGS and return a process status. Does not exit Lisp."
  ;; Do not print arbitrary condition reports: they may contain input values,
  ;; credentials, request URLs or response bodies.
  (handler-case (execute-command args)
    (cli-usage-error (condition) (diagnostic "~A" (usage-message condition)) +usage-error+)
    (slurm:http-error (condition) (diagnostic "Server returned HTTP ~D." (slurm:error-status condition)) +failure+)
    (slurm:credential-error () (diagnostic "Could not obtain credentials.") +failure+)
    (slurm:tls-error () (diagnostic "TLS verification or setup failed.") +failure+)
    (slurm:transport-error () (diagnostic "Transport failed.") +failure+)
    (slurm:api-error (condition)
      (write-line (slurm:model-to-json (slurm-wrapper:json-value condition)) *error-output*)
      +failure+)
    (slurm-wrapper:interface-error (condition) (diagnostic "~A" condition) +usage-error+)
    (slurm-wrapper:invalid-argument ()
      (diagnostic "Invalid operation arguments. See slurm operations list.") +usage-error+)
    (slurm-wrapper:unsupported-operation ()
      (diagnostic "This operation is unsupported by the Slurm API adapter.") +failure+)
    (slurm:response-error () (diagnostic "Invalid Slurm response.") +failure+)
    (error (condition) (diagnostic "Operation failed (~A)." (type-of condition)) +failure+)))
