(in-package #:cl-slurm-rest)

(defconstant json-true 'yason:true)
(defconstant json-false 'yason:false)
(defconstant json-null :null)

(defclass model ()
  ((schema :initarg :schema :reader model-schema)
   (fields :initarg :fields :reader model-fields))
  (:documentation "Base class for generated JSON object models."))

(defvar *schemas* (make-hash-table :test 'eq))
(defvar *wire-schemas* (make-hash-table :test 'equal))

(defun schema-symbol (schema)
  (etypecase schema
    (symbol (or (and (gethash schema *schemas*) schema)
                (error "Unknown Slurm model ~S." schema)))
    (string (or (gethash schema *wire-schemas*)
                (error "Unknown Slurm schema ~S." schema)))))

(defmacro define-schema (name wire-name documentation descriptor)
  (let ((constructor (intern (concatenate 'string "MAKE-" (symbol-name name))
                             (symbol-package name))))
    `(progn
       ,(if (eq (first descriptor) :object)
            `(defclass ,name (model) () (:documentation ,documentation))
            `(deftype ,name () ,documentation '(and vector (not string))))
       (setf (gethash ',name *schemas*) ',descriptor
             (gethash ,wire-name *wire-schemas*) ',name)
       ,@(when (eq (first descriptor) :object)
           `((defun ,constructor (&rest fields)
               ,(format nil "Construct ~A from alternating field keys and values." wire-name)
               (apply #'make-model ',name fields))))
       (export '(,name ,@(when (eq (first descriptor) :object) (list constructor)))))))

(defun json-object (&rest entries)
  "Make a JSON object from alternating string keys and values."
  (let ((object (make-hash-table :test 'equal)))
    (loop for (key value) on entries by #'cddr
          for rest on entries by #'cddr
          do (check-type key string)
             (unless (cdr rest) (error "Missing value for JSON field ~S." key))
             (setf (gethash key object) value))
    object))

(defun field-keyword-name (wire-name)
  (string-upcase (substitute #\- #\_ wire-name)))

(defun field-wire-name (object field)
  (etypecase field
    (string field)
    (keyword
     (or (find (symbol-name field) (second (gethash (model-schema object) *schemas*))
               :key (lambda (entry) (field-keyword-name (first entry))) :test #'string=)
         (error "Unknown keyword field ~S for ~S; use a string for literal JSON keys."
                field (model-schema object))))))

(defun model-field (model field)
  "Read FIELD, an exact wire-name string or a normalized keyword. Like GETHASH, returns value and presence."
  (gethash (if (stringp field) field (first (field-wire-name model field)))
           (model-fields model)))

(defun (setf model-field) (value model field)
  (setf (gethash (if (stringp field) field (first (field-wire-name model field)))
                 (model-fields model)) value))

(defun make-model (schema &rest fields)
  "Make an object model from a class symbol or wire schema name and alternating field keys and values."
  (let* ((name (schema-symbol schema))
         (descriptor (gethash name *schemas*)))
    (unless (eq :object (first descriptor))
      (error "~S is an array schema, represented by a vector." schema))
    (let ((object (make-instance name :schema name :fields (json-object))))
      (loop for (field value) on fields by #'cddr
            for rest on fields by #'cddr
            do (unless (cdr rest) (error "Missing value for model field ~S." field))
               (setf (model-field object field) value))
      object)))

(defun parse-json (text)
  (with-input-from-string (stream text)
    (let ((value (yason:parse stream :object-as :hash-table
                                    :json-arrays-as-vectors t
                                    :json-booleans-as-symbols t
                                    :json-nulls-as-keyword t)))
      (loop for char = (read-char stream nil) while char
            unless (member char '(#\Space #\Tab #\Newline #\Return))
              do (error "Unexpected data after JSON value."))
      value)))

(defun array-value-p (value)
  (and (vectorp value) (not (stringp value))))

(defun convert-value (value descriptor direction &optional class)
  "Convert named objects and arrays recursively. Validate request JSON against its schema."
  (when (member value (list nil json-null))
    (when (eq direction :decode) (return-from convert-value json-null)))
  (case (first descriptor)
    (:ref (let ((name (second descriptor)))
            (convert-value value (gethash name *schemas*) direction name)))
    (:object
     (let* ((source (if (typep value 'model) (model-fields value) value))
            (properties (second descriptor))
            (target (json-object)))
       (unless (hash-table-p source) (error "Expected a JSON object~@[ for ~S~]." class))
       (unless (eq direction :decode)
         (dolist (field (third descriptor))
           (unless (nth-value 1 (gethash field source))
             (error "Missing required JSON field ~S~@[ for ~S~]." field class))))
       (maphash (lambda (key item)
                  (check-type key string)
                  (setf (gethash key target)
                        (convert-value item (second (assoc key properties :test #'equal)) direction)))
                source)
       (if (and class (eq direction :decode))
           (make-instance class :schema class :fields target)
           target)))
    (:array
     (unless (or (array-value-p value) (and (consp value) (eq direction :encode)))
       (error "Expected a JSON array~@[ for ~S~]." class))
     (map 'vector (lambda (item) (convert-value item (second descriptor) direction)) value))
    ((:string :integer :number :boolean)
     (let ((type (first descriptor)))
       (unless (or (eq direction :decode)
                   (case type
                     (:string (stringp value))
                     (:integer (integerp value))
                     (:number (or (integerp value) (floatp value)))
                     (:boolean (member value (list t json-true json-false)))))
         (error "Expected a JSON ~A." type))
       (when (and (eq direction :encode) (second descriptor)
                  (not (member value (second descriptor) :test #'equal)))
         (error "Value is not a member of the Slurm ~A enum." type))
       value))
    (otherwise
     (cond ((typep value 'model)
            (convert-value value (gethash (model-schema value) *schemas*) direction))
           ((hash-table-p value) (convert-value value '(:object) direction))
           ((or (array-value-p value) (consp value)) (convert-value value '(:array) direction))
           (t value)))))

(defun encode-json (value &optional schema)
  (with-output-to-string (stream)
    (yason:encode (convert-value value schema :encode) stream)))

(defun model-to-json (model)
  "Encode a Slurm model or other JSON value as a string."
  (encode-json model))

(defun model-from-json (schema text)
  "Decode TEXT using a generated object or array schema."
  (convert-value (parse-json text) (list :ref (schema-symbol schema)) :decode))
