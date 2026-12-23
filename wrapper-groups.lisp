(in-package #:slurm-wrapper)

;;; A group describes equality in a specific view, not equality of whole
;;; records. Paths below cover both controller and accounting v0.0.44 shapes.
(defun group-columns (kind)
  (ecase kind
    (:nodes '(:cluster-name :partitions :reason :features :active-features
              :gres :gres-used :gres-drained :cpus :effective-cpus :alloc-cpus
              ("memory MB" :real-memory) ("allocated MB" :alloc-memory)
              :tres :tres-used :reservation))
    (:partitions '(("nodes" :nodes :total) ("CPUs" :cpus :total)
                   ("configured" :nodes :configured)
                   ("tres" :tres :configured) ("billing weights" :tres :billing-weights)
                   ("qos" :qos :assigned) ("allowed qos" :qos :allowed) ("deny qos" :qos :deny)
                   :alternate))
    (:jobs '(:state-reason :state-description ("reason" :state :reason)
             :user-name :user :user-id :account :partition :qos :name
             :array-job-id :array-task-id :array-task-string :het-job-id :het-job-offset
             ("array" :array :job-id) ("task" :array :task-id) ("tasks" :array :task)
             ("het" :het :job-id) ("component" :het :job-offset)
             :step-id :exit-code :derived-exit-code :failed-node))))

(defun group-projection (kind row)
  (loop for spec in (append '(:source :cluster :timestamp) (group-columns kind))
        for label = (if (consp spec) (car spec) (wire-name spec))
        for value = (if (consp spec)
                        (reduce (lambda (x key) (report-field x key :missing))
                                (cdr spec) :initial-value row)
                        (report-field row spec :missing))
        unless (eq value :missing)
          collect (list label (if (sexp-object-p value) value (output-value value :sexp)))))

(defun group-states (row)
  (let ((state (or (report-field row :job-state)
                   (report-field (report-field row :partition) :state)
                   (report-field row :state))))
    (when (report-record-p state) (setf state (report-field state :current)))
    (flet ((flag (s) (if (and (stringp s) (plusp (length s))) s "unknown")))
      (if (and (vectorp state) (not (stringp state)) (plusp (length state)))
          (sort (remove-duplicates (map 'list #'flag state) :test #'string=) #'string<)
          (list (flag state))))))

(defun group-priority (state)
  (cond ((member state '("UNKNOWN" "DOWN" "DRAIN" "DRAINED" "FAIL" "FAILED"
                         "NOT_RESPONDING" "NO_RESPOND" "INACTIVE" "ERROR" "NODE_FAIL"
                         "TIMEOUT" "OUT_OF_MEMORY" "BOOT_FAIL" "LAUNCH_FAILED"
                         "DEADLINE" "RECONFIG_FAIL") :test #'string-equal) 0)
        ((member state '("IDLE" "UP" "RUNNING" "COMPLETED" "ALLOCATED" "MIXED"
                         "COMPLETING" "CONFIGURING") :test #'string-equal) 2)
        (t 1)))

(defun group-state< (a b)
  (let ((x (group-priority a)) (y (group-priority b)))
    (if (= x y) (string< a b) (< x y))))

(defun group-state-summary (total counts)
  (let* ((states (sort (report-keys counts) #'group-state<))
         (shown (loop for s in states repeat 4
                      collect (format nil "~D ~A" (gethash s counts) (report-cell s)))))
    (format nil "~D observed~@[ · flags: ~{~A~^, ~}~]~@[ (+~D flags)~]"
            total shown (when (> (length states) 4) (- (length states) 4)))))

(defun job-count-report (result)
  ;; One row per category, not per job: state counts may overlap.
  (let* ((by (report-field result :by)) (counts (report-field result :counts))
         (keys (report-keys counts)) (states (equal by "state")))
    (values (format nil "~A · ~A observed · by ~A~:[~; (flags may overlap)~]"
                    (report-cell (report-field result :source))
                    (report-cell (report-field result :total)) (report-cell by) states)
            (loop for key in (if states (sort keys #'group-state<) keys)
                  collect (list 1 (format nil "~A: ~A" (report-id key)
                                          (report-cell (report-field counts key))))))))

(defun group-column-text (label value)
  (cond ((and (report-record-p value) (member label '("exit_code" "derived_exit_code") :test #'equal))
         (let ((signal (report-field value :signal)))
           (format nil "~A~@[ · signal: ~A~]" (report-fields value '(:status :return-code))
                   (when signal (report-fields signal '(:id :name))))))
        ((and (report-record-p value) (equal label "step_id"))
         (report-fields value '(:job-id :step-id :step-het-component :sluid)))
        ((and (vectorp value) (not (stringp value)) (zerop (length value))) "[]")
        (t (report-cell value))))

(defstruct report-group states columns ids rank key)

(defun report-group< (a b)
  (let ((x (report-group-rank a)) (y (report-group-rank b))
        (i (car (report-group-ids a))) (j (car (report-group-ids b))))
    (cond ((/= x y) (< x y))
          ((equal i j) (string< (report-group-key a) (report-group-key b)))
          ((null i) t)
          ((null j) nil)
          (t (hostlist-row< (hostlist-row i) (hostlist-row j))))))

(defun group-line (kind group)
  (let* ((ids (report-group-ids group)) (n (length ids))
         (names (cond ((null (first ids)) "unknown ID")
                      ((eq kind :nodes) (report-id (collect-hostlist ids)))
                      (t (format nil "~{~A~^, ~}" (mapcar #'report-id ids)))))
         (states (format nil "~{~A~^+~}" (mapcar #'report-cell (report-group-states group))))
         (columns (loop for (label value) in (report-group-columns group)
                        unless (and (equal label "reason") (equal value ""))
                          collect (list label (group-column-text label value))))
         (full (format nil "~A (~D): ~A~{~{ · ~A: ~A~}~}" states n names columns))
         (exception (zerop (report-group-rank group))))
    ;; Keep the ID and reason even for a single record with many large fields.
    (list n full (when exception :exception)
          (when (and (first ids) (or (> n 1) (and columns (> (length full) 80))))
            (let* ((reason (find-if (lambda (label) (member label '("reason" "state_reason") :test #'equal))
                                    columns :key #'first))
                   (extra (- (length columns) (if reason 1 0))))
              (format nil "~A (~D): ~:[~;sample ~]~A~@[ · ~{~A: ~A~}~]~@[ (+~D IDs omitted)~]~@[ (+~D fields omitted)~]"
                      states n (> n 1) (report-id (first ids)) reason
                      (when (> n 1) (1- n)) (when (plusp extra) extra)))))))

(defun grouped-report (operation result)
  "Return a summary and ordered rows: count, Markdown, optional kind and sample."
  (when (equal operation "jobs.summary") (return-from grouped-report (job-count-report result)))
  (let* ((kind (cond ((equal operation "jobs.list") :jobs)
                     ((equal operation "nodes.list") :nodes)
                     ((equal operation "partitions.list") :partitions)
                     (t (return-from grouped-report (values nil nil)))))
         (id-key (if (eq kind :jobs) :job-id :name))
         (counts (object)) (groups (make-hash-table :test 'equal)))
    (loop for row across result
          for raw = (report-field row id-key)
          for id = (typecase raw (string (when (plusp (length raw)) raw))
                                 (integer (format nil "~D" raw)))
          for states = (group-states row)
          for columns = (group-projection kind row)
          ;; EQUAL does not descend into vectors; encode the exact selected
          ;; values, never the clipped, escaped or rounded display cells.
          for key = (with-output-to-string (s) (write-sexp (list states columns (null id)) s))
          for group = (or (gethash key groups)
                          (setf (gethash key groups)
                                (make-report-group :states states :columns columns :key key
                                                   :rank (if id (reduce #'min states :key #'group-priority) 0))))
          do (dolist (flag states) (incf (gethash flag counts 0)))
             (push id (report-group-ids group)))
    (let ((ordered (loop for group being the hash-values of groups
                         when (first (report-group-ids group))
                           do (setf (report-group-ids group)
                                    (sort (report-group-ids group) #'hostlist-row< :key #'hostlist-row))
                         collect group)))
      (values (group-state-summary (length result) counts)
              (loop for group in (sort ordered #'report-group<) collect (group-line kind group))))))
