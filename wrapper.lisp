(defpackage #:slurm-wrapper
  (:use #:cl)
  (:import-from #:slurm-workflows #:make-session #:session #:session-client
                #:session-auth #:session-api-version)
  (:export #:make-session #:session #:session-client #:session-auth #:session-api-version
           #:find-operation #:operations #:invoke #:operation-domain #:operation-name
           #:operation-class #:operation-arguments
           #:operation-summary #:operation-required #:operation-defaults
           #:operation-choices #:operation-external-arguments
           #:decode-arguments #:environment-session #:operation-json #:operation-help #:interface-error
           #:settings #:load-settings #:settings-mode #:settings-profile #:settings-output
           #:settings-max-bytes #:settings-profile-names #:profile-session #:profile-arguments
           #:invoke-profile
           #:outcome #:outcome-item #:outcome-value #:outcome-error
           #:json-value #:partial-result-p #:failed-result-p
           #:render-result #:sexp-field #:write-sexp #:output-error #:execution-status
           #:wrapper-error #:invalid-argument #:unsupported-operation #:invalid-data))
(in-package #:slurm-wrapper)

(define-condition wrapper-error (error)
  ((detail :initarg :detail :reader wrapper-error-detail))
  (:report (lambda (condition stream)
             (write-string (wrapper-error-detail condition) stream))))
(define-condition invalid-argument (wrapper-error) ())
(define-condition unsupported-operation (wrapper-error) ())
(define-condition invalid-data (wrapper-error) ())

(defun invalid (message)
  (error 'invalid-argument :detail message))

(defun unsupported (message)
  (error 'unsupported-operation :detail message))

(defstruct (operation (:constructor %make-operation))
  (domain "" :read-only t)
  (name "" :read-only t)
  (class :read :read-only t)
  (arguments nil :read-only t)
  (summary "" :read-only t)
  (required nil :read-only t)
  (defaults nil :read-only t)
  (choices nil :read-only t)
  (external-arguments nil :read-only t)
  (positionals nil :read-only t)
  (function nil :read-only t))

(defvar *operations* (make-hash-table :test #'equal))

(defun operation-key (domain name)
  (labels ((component (value)
             (unless (or (stringp value) (keywordp value))
               (invalid "Expected an operation or domain name."))
             (string-downcase (substitute #\- #\_ (string value)))))
    (cons (component domain) (component name))))

(defun find-operation (domain name)
  "Return the descriptor for DOMAIN and NAME, or NIL."
  (gethash (operation-key domain name) *operations*))

(defun operations (&key class)
  "List operation descriptors, optionally selecting one consequence class."
  (when class (setf class (choice class '(:read :write :admin))))
  (sort (loop for descriptor being the hash-values of *operations*
              when (or (null class) (eq class (operation-class descriptor)))
                collect descriptor)
        #'string< :key (lambda (descriptor)
                         (concatenate 'string (operation-domain descriptor) "." (operation-name descriptor)))))

(defun invoke (session domain name &rest arguments)
  "Invoke a registered operation with its documented keyword arguments."
  (let ((descriptor (or (find-operation domain name) (unsupported "Unknown wrapper operation.")))
        (seen nil))
    (loop for tail on arguments by #'cddr
          for key = (car tail) do
             (unless (and (cdr tail) (or (member key '(:output :max-bytes))
                                        (member key (operation-arguments descriptor))))
              (invalid "Unknown operation argument or missing value."))
            (when (member key seen) (invalid "Duplicate operation argument."))
            (push key seen))
    (let* ((positionals (operation-positionals descriptor))
           (positional-values
             (mapcar (lambda (key)
                       (unless (member key seen) (invalid (format nil "Missing argument ~A." key)))
                       (getf arguments key))
                     positionals))
           (keywords (loop for (key value) on arguments by #'cddr
                           unless (member key positionals) append (list key value))))
      (apply (operation-function descriptor) session (append positional-values keywords)))))

(defvar *observations* nil)
(defvar *collect-observations-p* nil)

(defvar *default-output* :sexp)

(defun check-output (output budget budget-p)
  (unless (member output '(:sexp :raw :native :human-readable))
    (invalid "Expected :sexp, :raw, :native or :human-readable."))
  (when (and budget-p (not (and (eq output :human-readable) (typep budget '(integer 512 *)))))
    (invalid "MAX-BYTES requires human-readable output and at least 512 bytes.")))

(defun check-call-keys (options accepted)
  ;; Named CL functions otherwise accept duplicate keys and :allow-other-keys.
  (loop with seen = nil for (key) on options by #'cddr do
          (unless (or (member key '(:output :max-bytes)) (member key accepted))
            (invalid "Unknown operation keyword."))
          (when (member key seen) (invalid "Duplicate operation keyword."))
          (push key seen)))

(defmacro define-domain-operation (domain name class lambda-list &body body)
  "The first docstring line is the external summary. An optional metadata plist
following it describes required keywords, Lisp-only keys and a choices plist form.
Only constant non-NIL defaults are published, never evaluated session defaults."
  (let* ((key (string-upcase (concatenate 'string domain "-" (substitute #\- #\_ name))))
         (function (intern key '#:slurm-wrapper))
         (positionals (loop for var in (rest lambda-list) until (eq var '&key)
                            collect (intern (symbol-name var) :keyword)))
         (keys (cdr (member '&key lambda-list)))
         (keywords (loop for argument in keys
                         for var = (if (consp argument) (first argument) argument)
                         collect (if (consp var) (first var) (intern (symbol-name var) :keyword))))
         (arguments (append positionals keywords))
         (defaults (loop for key in keywords for spec in keys
                         for value = (and (consp spec) (second spec))
                         when (and value (constantp value)) append (list key value)))
         (doc (when (stringp (first body)) (pop body)))
         (summary (when doc (subseq doc 0 (position #\Newline doc))))
         (metadata (when (and (consp (first body)) (keywordp (caar body))) (pop body)))
         (required (append positionals (getf metadata :required)))
         (external (remove-if (lambda (key) (member key (getf metadata :lisp-only))) arguments))
         (declarations (loop while (and (consp (first body)) (eq (caar body) 'declare))
                             collect (pop body)))
         (options (gensym "OPTIONS")) (output (gensym "OUTPUT"))
         (budget (gensym "BUDGET")) (budget-p (gensym "BUDGET-P"))
         (operation (concatenate 'string domain "." (substitute #\- #\_ name)))
         (run (gensym "RUN"))
         (session (first lambda-list)))
    `(progn
       (defun ,function (,@(ldiff lambda-list (member '&key lambda-list))
                         &rest ,options &key ,@keys
                         ((:output ,output) *default-output*) ((:max-bytes ,budget) nil ,budget-p))
         ,@(when doc (list doc))
         ,@declarations
         (check-type ,session session)
         (check-call-keys ,options ',keywords)
         (check-output ,output ,budget ,budget-p)
         (flet ((,run () ,@body))
           (if *collect-observations-p*
               (,run)
               (let ((*observations* nil) (*collect-observations-p* t))
                 (let ((value (,run)))
                   (present-result ,operation value (coerce (nreverse *observations*) 'vector)
                                   ,output ,budget))))))
       (setf (gethash (operation-key ,domain ,name) *operations*)
             (%make-operation :domain ,domain :name ,name :class ,class
                              :summary ,summary :required ',required :external-arguments ',external
                              :defaults (list ,@defaults) :choices ,(getf metadata :choices)
                              :arguments ',arguments :positionals ',positionals :function ',function))
       (export ',function '#:slurm-wrapper))))

(defun object (&rest entries)
  (apply #'slurm:json-object entries))

(defun array-p (value)
  (and (vectorp value) (not (stringp value))))

(defun wire-name (key)
  (etypecase key
    (string key)
    (keyword (string-downcase (substitute #\_ #\- (symbol-name key))))))

(defun field (object key &optional default)
  "Read a wire field. The second value distinguishes an absent field from a null."
  (multiple-value-bind (value present)
      (typecase object
        (slurm:model (slurm:model-field object (wire-name key)))
        (hash-table (gethash (wire-name key) object))
        ((member nil :null) (values nil nil))
        (t (error 'invalid-data :detail "Expected a Slurm object.")))
    (if present (values value t) (values default nil))))

(defun items (object key)
  (multiple-value-bind (value present) (field object key)
    (cond ((not present) #())
          ((array-p value) value)
          (t (error 'invalid-data :detail "Expected a Slurm array field.")))))

(defun filter-items (items predicate)
  (remove-if-not predicate items))

(defun choice (value choices)
  (or (and (or (keywordp value) (stringp value))
           (find (substitute #\- #\_ (string value)) choices :test #'string-equal :key #'symbol-name))
      (invalid (format nil "Expected one of ~{~(~A~)~^, ~}." choices))))

(defun boolean-option (value)
  "Normalize a Lisp or JSON boolean before branching on a wrapper option."
  (cond ((or (eq value t) (eq value slurm:json-true)) t)
        ((or (null value) (eq value slurm:json-false)) nil)
        (t (invalid "Expected a boolean option."))))

(defun query-flag (value)
  "Encode a presence-only Slurm query flag. Omit false rather than sending a value."
  (when (or (equal value "") (boolean-option value)) ""))

(defun identifier-p (value)
  (or (and (integerp value) (<= 0 value))
      (and (stringp value) (plusp (length value))
           (every (lambda (ch) (and (> (char-code ch) 32) (/= (char-code ch) 127))) value)
           (not (member value '("." "..") :test #'equal)))))

(defun proper-list-p (value)
  (and (listp value) (ignore-errors (list-length value))))

(defun selection (value)
  "Normalize an explicit nonempty identifier selection to a list."
  (let ((items (cond ((and (consp value) (proper-list-p value)) value)
                     ((array-p value) (coerce value 'list))
                     ((identifier-p value) (list value)))))
    (unless (and items (every #'identifier-p items))
      (invalid "Expected a nonempty selection of explicit identifiers."))
    (remove-duplicates items :test #'equal :from-end t)))

(defun unix-now ()
  (- (get-universal-time) 2208988800))
(defun request (session operation &rest arguments)
  (unless (equal (session-api-version session) "v0.0.44")
    (unsupported "No wrapper adapter for this session version."))
  (multiple-value-bind (result status headers)
      (apply operation (session-client session) arguments)
    (when *collect-observations-p*
      (push (object "timestamp" (unix-now) "status" status
                    "warnings" (json-value (when (typep result '(or slurm:model hash-table))
                                             (field result :warnings))))
            *observations*))
    (values result status headers)))

(defstruct outcome item value error)

(defun batch (items function)
  "Attempt each selected item once. Preserve Slurm conditions on failed items."
  (map 'vector (lambda (item)
                 (handler-case (make-outcome :item item :value (funcall function item))
                   (slurm:slurm-error (condition) (make-outcome :item item :error condition))
                   (invalid-data (condition) (make-outcome :item item :error condition))))
       items))

(defun result-counts (value)
  (let ((succeeded 0) (failed 0))
    (labels ((visit (item)
               (typecase item
                 (outcome
                  (if (outcome-error item)
                      (incf failed)
                      (let ((before (+ succeeded failed)))
                        (visit (outcome-value item))
                        (when (= before (+ succeeded failed))
                          (incf succeeded)))))
                 (hash-table (maphash (lambda (key v) (declare (ignore key)) (visit v)) item))
                 (string nil)
                 (vector (map nil #'visit item))
                 (cons (mapc #'visit item)))))
      (visit value))
    (values succeeded failed)))

(defun failed-result-p (value)
  (if (and (consp value) (eq (car value) :version))
      (not (eq :ok (getf value :status)))
      (plusp (nth-value 1 (result-counts value)))))

(defun partial-result-p (value)
  (if (and (consp value) (eq (car value) :version))
      (eq :partial (getf value :status))
      (multiple-value-bind (succeeded failed) (result-counts value)
        (and (plusp succeeded) (plusp failed)))))
