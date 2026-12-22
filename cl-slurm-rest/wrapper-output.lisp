(in-package #:slurm-wrapper)

(define-condition output-error (wrapper-error)
  ((status :initarg :status :reader execution-status))
  (:report (lambda (c s)
             (format s "Rendering failed after execution (status ~A)." (execution-status c)))))

(defun sexp-object-p (x)
  (and (consp x) (eq :object (car x))))

(defun sexp-field (record key &optional default)
  "Read an exact string key or a keyword such as :JOB-ID. Return value and presence."
  (unless (sexp-object-p record) (invalid "Expected an :OBJECT record."))
  (let ((entry (assoc (wire-name key) (cdr record) :test #'string=)))
    (if entry (values (second entry) t) (values default nil))))

(defun write-sexp (value &optional (stream *standard-output*))
  "Write one complete form and a newline, independently of REPL printer settings."
  (with-standard-io-syntax
    ;; Escape strings, but avoid implementation-specific specialized array syntax.
    (let ((*print-readably* nil) (*print-case* :downcase))
      (write value :stream stream)
      (terpri stream))))

(defun outcome-fields (outcome)
  (if (outcome-error outcome)
      (object "item" (outcome-item outcome) "ok" slurm:json-false "error" (outcome-error outcome))
      (object "item" (outcome-item outcome) "ok" slurm:json-true "value" (outcome-value outcome))))

(defun error-fields (condition)
  ;; Never traverse arbitrary conditions, request arguments or HTTP bodies.
  (let ((name (string-downcase (symbol-name (type-of condition))))
        (message (princ-to-string condition)))
    (typecase condition
      (slurm:api-error (object "type" "slurm-api" "message" message
                               "errors" (slurm:api-errors condition)
                               "warnings" (slurm:api-warnings condition)))
      (slurm:http-error (object "type" name "status" (slurm:error-status condition) "message" message))
      (t (object "type" name "message" message)))))

(defun output-value (value mode)
  "Traverse native results directly into either JSON values or plain Lisp data."
  (let ((sexp (eq mode :sexp)))
    (labels ((convert (x)
               (typecase x
                 (outcome (convert (outcome-fields x)))
                 ((or slurm:slurm-error wrapper-error) (convert (error-fields x)))
                 (slurm:model (convert (slurm::model-fields x)))
                 (hash-table
                  (if sexp
                      (cons :object (sort (loop for k being the hash-keys of x using (hash-value v)
                                               collect (list k (convert v))) #'string< :key #'car))
                      (let ((copy (object)))
                        (maphash (lambda (k v) (setf (gethash k copy) (convert v))) x)
                        copy)))
                 ((or string integer float) x)
                 (ratio (if sexp x (coerce x 'double-float)))
                 (vector (map 'vector #'convert x))
                 (cons (if (sexp-object-p x)
                           (let ((copy (object)))
                             (loop for (k v) in (cdr x) do (setf (gethash k copy) (convert v)))
                             copy)
                           (map 'vector #'convert x)))
                 (symbol (cond ((member x '(nil :null)) :null)
                               ((member x (list t :true slurm:json-true)) (if sexp :true slurm:json-true))
                               ((member x (list :false slurm:json-false)) (if sexp :false slurm:json-false))
                               (t (string-downcase (symbol-name x)))))
                 (t (error 'invalid-data :detail "Cannot encode wrapper result.")))))
      (convert value))))

(defun json-value (value)
  "Convert structured wrapper data to JSON values, with redacted error reports."
  (output-value value :raw))

(defun raw-document (result observations)
  (slurm:model-to-json
   (json-value (if (plusp (length observations))
                   (object "result" result "observations" observations)
                   result))))

(defun result-status (result)
  (multiple-value-bind (ok failed) (result-counts result)
    (cond ((zerop failed) :ok) ((zerop ok) :failed) (t :partial))))

(defun present-result (operation result observations output max-bytes)
  (when (eq output :native) (return-from present-result (values result observations)))
  (let ((status (result-status result)))
    (handler-case
        (ecase output
          (:sexp (list :version 1 :operation operation :status status
                       :result (output-value result :sexp)
                       :observations (output-value (or observations #()) :sexp)))
          (:raw (raw-document result observations))
          (:human-readable (human-report operation status result observations (or max-bytes 4096))))
      (error () (error 'output-error :status status :detail "Output conversion failed.")))))

(defun render-result (snapshot &rest options &key (output :sexp) (max-bytes nil budget-p))
  "Render a saved version-1 result without a session, transport or re-execution."
  (check-call-keys options nil)
  (check-output output max-bytes budget-p)
  (unless (and (proper-list-p snapshot) (evenp (length snapshot))
               (eql (getf snapshot :version) 1) (stringp (getf snapshot :operation))
               (member (getf snapshot :status) '(:ok :failed :partial))
               (getf snapshot :result) (array-p (getf snapshot :observations)))
    (invalid "Expected a version-1 wrapper snapshot."))
  (let ((result (getf snapshot :result)) (observations (getf snapshot :observations)))
    (ecase output
      (:native (invalid "A saved snapshot cannot restore native conditions and models."))
      (:sexp snapshot)
      (:raw (raw-document result observations))
      (:human-readable (human-report (getf snapshot :operation) (getf snapshot :status)
                                     result observations (or max-bytes 4096))))))
