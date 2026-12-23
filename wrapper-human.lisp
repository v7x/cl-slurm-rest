(in-package #:slurm-wrapper)

;;; Read the same view from native data or a saved S-expression. Never collect
;;; more data while formatting it, even if a service or field is missing.
(defun report-record-p (x)
  (or (hash-table-p x) (typep x 'slurm:model) (sexp-object-p x)))

(defun report-field (record key &optional default)
  (cond ((sexp-object-p record) (sexp-field record key default))
        ((report-record-p record) (field record key default))
        (t (values default nil))))

(defun report-keys (record)
  (typecase record
    (slurm:model (report-keys (slurm::model-fields record)))
    (hash-table (sort (loop for k being the hash-keys of record collect k) #'string<))
    (cons (mapcar #'car (cdr record)))))

(defun report-id (text)
  "Quote an entire identifier as a single code span, including literal controls."
  (with-output-to-string (out)
    (write-char #\` out)
    (when (zerop (length text)) (write-string "\"\"" out))
    (loop for c across text for n = (char-code c) do
      (if (or (< n 32) (<= 127 n 159) (<= #x2028 n #x202e) (<= #x2066 n #x2069)
              (find c "`|\\"))
          (format out "\\u~4,'0X" n)
          (write-char c out)))
    (write-char #\` out)))

(defun report-cell (value)
  (cond ((stringp value)
         (if (> (length value) 96)
             (concatenate 'string (report-id (subseq value 0 96)) "… [clipped]")
             (report-id value)))
        ((member value '(nil :null)) "unknown")
        ((member value (list t :true slurm:json-true)) "true")
        ((member value (list :false slurm:json-false)) "false")
        ((symbolp value) (report-cell (string-downcase (symbol-name value))))
        ((numberp value) (princ-to-string value))
        ((array-p value)
         (format nil "~{~A~^, ~}~@[ (+~D omitted)~]"
                 (loop for i below (min 6 (length value)) collect (report-cell (aref value i)))
                 (when (> (length value) 6) (- (length value) 6))))
        ((report-record-p value)
         (cond ((member (report-field value :infinite) (list t :true slurm:json-true)) "unlimited")
               ((member (report-field value :set) (list :false slurm:json-false)) "unset")
               ((report-field value :number) (report-cell (report-field value :number)))
               (t (format nil "~D fields" (length (report-keys value))))))
        (t "unknown")))

(defun report-time (observations)
  (flet ((utc (timestamp)
           (multiple-value-bind (s m h day month year)
               (decode-universal-time (+ timestamp 2208988800) 0)
             (format nil "~4,'0D-~2,'0D-~2,'0D ~2,'0D:~2,'0D:~2,'0D" year month day h m s))))
    (let ((times (loop for obs across observations for ts = (report-field obs :timestamp)
                       when (typep ts '(integer 0 253402300799)) collect ts)))
      (when times
        (let ((first (reduce #'min times)) (last (reduce #'max times)))
          (format nil "~A~@[ to ~A~] UTC~:[~; · non-atomic~]" (utc first)
                  (unless (= first last) (utc last)) (> (length observations) 1)))))))

(defun report-fields (record keys)
  (format nil "~{~A~^ · ~}"
          (loop for key in keys
                when (nth-value 1 (report-field record key))
                  collect (format nil "~A: ~A" (wire-name key) (report-cell (report-field record key))))))

(defun report-error-text (failure)
  (let* ((err (if (typep failure 'condition) (error-fields failure) failure))
         (status (report-field err :status)) (kind (report-field err :type))
         (errors (report-field err :errors))
         (first (when (and (array-p errors) (plusp (length errors))) (aref errors 0))))
    (cond ((integerp status) (format nil "HTTP ~D" status))
          (first (format nil "Slurm: ~A~@[ (+~D errors)~]"
                         (report-fields first '(:error-number :error :description))
                         (when (> (length errors) 1) (1- (length errors)))))
          ((equal kind "transport-error") "transport error, completion uncertain")
          (t (report-cell kind)))))

(defun report-outcome-p (record)
  (or (outcome-p record)
      (and (sexp-object-p record) (member (report-field record :ok) '(:true :false))
           (nth-value 1 (report-field record :item)))))

(defun report-outcome-parts (record)
  (if (outcome-p record)
      (values (outcome-item record) (outcome-value record) (outcome-error record))
      (values (report-field record :item) (report-field record :value) (report-field record :error))))

(defun report-leaves (result)
  "Flatten only the outcomes, retaining the path to a failed component."
  (let ((rows nil))
    (labels ((walk (item path)
               (cond ((report-outcome-p item)
                      (multiple-value-bind (key value failure) (report-outcome-parts item)
                        (let ((before rows) (scope (cons key path)))
                          (unless failure (walk value scope))
                          (when (eq before rows)
                            (push (list (reverse scope) value failure) rows)))))
                     ((array-p item) (map nil (lambda (x) (walk x path)) item))
                     ((hash-table-p item)
                      (dolist (key (report-keys item)) (walk (gethash key item) path)))
                     ((sexp-object-p item)
                      (loop for (nil value) in (cdr item) do (walk value path))))))
      (walk result nil))
    (nreverse rows)))

(defun report-scope (path)
  (format nil "~{~A~^ / ~}"
          (loop for x in path collect (if (stringp x) (report-id x) (report-cell x)))))

(defun outcome-rows (leaves)
  (let ((failed nil) (unavailable nil) (success nil))
    (loop for (path value error) in leaves for scope = (report-scope path) do
      (cond (error (push (list 1 (format nil "~A: unknown (~A)" scope (report-error-text error)) :failure)
                         failed))
            (t (let* ((state (report-field value :state))
                      (info (report-fields value '(:state :source :cluster :job-id :name)))
                      (records (if (array-p value) value (report-field value :records)))
                      (line (format nil "~A: ~A~@[ · ~D records~]" scope
                                    (if (plusp (length info)) info "ok")
                                    (when (array-p records) (length records)))))
                 (if (member state '(:mixed :down "mixed" "down") :test #'equal)
                     (push (list 1 line) unavailable)
                     (push (list 1 line) success))))))
    (nconc (nreverse failed) (nreverse unavailable) (nreverse success))))

(defun warning-rows (observations leaves)
  (let ((counts (make-hash-table :test 'equal)) (order nil) (total 0))
    (labels ((record (scope warnings)
               (when (array-p warnings)
                 (loop for warning across warnings
                       for key = (list scope (report-field warning :source)
                                       (report-field warning :warning-number)
                                       (if (stringp warning) warning (report-field warning :description))) do
                         (incf total)
                         (unless (gethash key counts) (push key order))
                         (incf (gethash key counts 0))))))
      (loop for observation across observations do (record nil (report-field observation :warnings)))
      (loop for (path nil failure) in leaves when failure do
        (record (report-scope path) (if (typep failure 'slurm:api-error) (slurm:api-warnings failure)
                                       (report-field failure :warnings)))))
    (values (loop for key in (nreverse order) for n = (gethash key counts)
                  collect (destructuring-bind (scope source code message) key
                            (list 0 (format nil "Warning ×~D~@[ · ~A~]~@[ · ~A~]~@[ · ~A~]: ~A" n scope
                                            (when source (report-cell source)) (when code (report-cell code))
                                            (report-cell message)) :warning)))
            total)))

(defun brief-record (record)
  ;; Only display named, safe properties. Unknown values can include scripts,
  ;; environments and other data which do not belong in a model's context.
  (unless (report-record-p record) (return-from brief-record (report-cell record)))
  (let* ((allowed '(:cluster :account :user :name :id :job-id :state :job-state :reason
                    :source :service :api-version :class :domain :partition :qos :atomic
                    :measurement :aggregation :job-count :sample-count :missing-samples
                    :value :total :node-count :registered-count :start :end :timestamp
                    :interval-start :interval-end :bucket-start :configured-cpus :allocated-cpus
                    :configured-memory-mib :allocated-memory-mib :idle-cpus :cpu-hours
                    :max-jobs :time-limit :priority :shares :flags
                    :node :mem-alloc :cores-per-socket :sockets-per-node
                    :instance-id :instance-type :node-name :type :count
                    "LicenseName" "Total" "Used" "Reserved" "Free" "Remote"))
         (keys (report-keys record))
         (fields (report-fields record allowed))
         (arrays (loop for key in '("jobs" "records" "partitions" "nodes" "groups" "accounts"
                                     "associations" "users" "clusters" "reservations" "arguments"
                                     "instances" "wckeys" "TRES" "tres" "licenses" "pings" "results"
                                     "removed_accounts" "removed_associations" "deleted_clusters"
                                     "removed_qos" "removed_users" "deleted_wckeys")
                       for v = (report-field record key)
                       when (array-p v) collect (format nil "~A: ~D" key (length v))))
         (omitted (- (length keys) (length arrays)
                     (count-if (lambda (k) (member (wire-name k) keys :test #'equal)) allowed))))
    (format nil "~{~A~^ · ~}"
            (append (when (plusp (length fields)) (list fields)) arrays
                    (when (plusp omitted) (list (format nil "~D fields omitted" omitted)))
                    (unless keys '("empty object"))))))

(defun report-view (operation result leaves)
  (cond
    (leaves (let ((failed (count-if #'third leaves)))
              (values (format nil "~D of ~D outcomes failed" failed (length leaves))
                      (outcome-rows leaves))))
    ((and (array-p result) (zerop (length result))) (values "0 records" nil))
    ((or (and (array-p result) (member operation '("nodes.list" "jobs.list" "partitions.list") :test #'equal))
         (equal operation "jobs.summary"))
     (grouped-report operation result))
    ((equal operation "operations.list")
     (values (format nil "~D operations" (length result))
             (loop for x across result collect
               (list 1 (format nil "~A.~A (~A)" (report-cell (report-field x :domain))
                               (report-cell (report-field x :name)) (report-cell (report-field x :class)))))))
    ((array-p (report-field result :groups))
     (values (brief-record result)
             (loop for group across (report-field result :groups)
                   for dimensions = (report-field group :dimensions)
                   collect (list 1 (format nil "~@[~A · ~]~A"
                                           (when (report-keys dimensions) (brief-record dimensions))
                                           (brief-record group))))))
    ((array-p result)
     (values (format nil "~D records" (length result))
             (loop for x across result collect (list 1 (brief-record x)))))
    (t (values nil (list (list 1 (brief-record result)))))))

(defun utf8-size (text)
  (babel:string-size-in-octets text :encoding :utf-8))

(defun fit-report (header summary rows budget unit)
  "Keep whole rows. Count dropped groups and records separately from warnings."
  (let* ((prefix (if summary (format nil "~A~A~%" header summary) header))
         (groups (count-if-not (lambda (r) (eq :warning (third r))) rows))
         (records (reduce #'+ rows :key #'first :initial-value 0))
         (missing groups) (hidden records) (failures (count :failure rows :key #'third))
         (exceptions (count :exception rows :key #'third))
         (warnings (count :warning rows :key #'third)))
    (flet ((notice ()
             (format nil "Omitted ~D/~D groups (~D/~D ~A)~@[ · ~D failed~]~@[ · ~D exceptional~]~@[ · ~D warning groups~].~%"
                     missing groups hidden records unit (when (plusp failures) failures)
                     (when (plusp exceptions) exceptions) (when (plusp warnings) warnings))))
      (let ((reserve (utf8-size (notice))))
        (when (> (+ reserve (utf8-size prefix)) (floor (* 3 budget) 4))
          (setf prefix (format nil "~ASummary omitted (~D ~A).~%" header records unit)))
        (let ((remaining (- budget (utf8-size prefix))))
          (with-output-to-string (out)
            (write-string prefix out)
            (loop for (count text kind sample) in rows
                  for available = (- remaining (if (> (+ missing warnings) 1) reserve 0))
                  for line = (cond ((<= (+ 3 (utf8-size text)) available) text)
                                   ((and sample (<= (+ 3 (utf8-size sample)) available)) sample))
                  when line do
                    (format out "- ~A~%" line)
                    (decf remaining (+ 3 (utf8-size line)))
                    (if (eq kind :warning) (decf warnings) (decf missing))
                    (when (eq kind :failure) (decf failures))
                    (when (eq kind :exception) (decf exceptions))
                    (decf hidden count))
            (when (plusp (+ missing warnings)) (write-string (notice) out))))))))

(defun human-report (operation status result observations budget)
  (with-standard-io-syntax
    (let* ((*print-readably* nil) (*print-pretty* nil)
           (observations (or observations #()))
           (leaves (unless (member operation '("nodes.list" "partitions.list" "jobs.summary" "operations.list")
                                   :test #'equal)
                     (report-leaves result))))
      (multiple-value-bind (summary rows) (report-view operation result leaves)
        (multiple-value-bind (warnings n) (warning-rows observations leaves)
          (let* ((title (if (and (< (length operation) 80)
                                 (every (lambda (c) (find c "abcdefghijklmnopqrstuvwxyz0123456789.-_")) operation))
                            operation "result"))
                 (header (format nil "### ~A · ~A~@[ · ~A~]~@[ · ~D warning~:P~]~%"
                                 title (symbol-name status) (report-time observations) (when (plusp n) n)))
                 (split (position-if-not (lambda (row) (member (third row) '(:failure :exception))) rows)))
            (fit-report header summary (append (subseq rows 0 split) warnings (when split (nthcdr split rows)))
                        budget (cond ((equal operation "jobs.summary") "categories")
                                     ((equal operation "nodes.list") "nodes")
                                     (t "records")))))))))
