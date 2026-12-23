(in-package #:slurm-wrapper)

;;; Shared node, partition and reservation snapshot helpers.

(defun inventory-literal-p (name)
  (and (stringp name) (plusp (length name))
       (not (member name '("." "..") :test #'string=))
       (every (lambda (c) (or (alphanumericp c) (find c "_.-"))) name)))

(defun inventory-name (name)
  (unless (inventory-literal-p name) (invalid "Supply explicit names, not hostlists or patterns."))
  name)

(defun inventory-literals (names)
  (mapcar #'inventory-name (selection names)))

(defun inventory-parts (text &optional (delimiter #\,))
  (when (and (stringp text) (plusp (length text)))
    (loop for start = 0 then (1+ end)
          for end = (position delimiter text :start start)
          collect (subseq text start end) while end)))

(defun inventory-tokens (value)
  (cond ((stringp value) (inventory-parts value))
        ((and (typep value 'sequence) (every #'stringp value))
         (coerce value 'list))))

(defun inventory-has (name value)
  (and (stringp name) (member name (inventory-tokens value) :test #'string=)))

(defun inventory-decimal (text)
  (when (and (stringp text) (plusp (length text))
             (every (lambda (c) (digit-char-p c 10)) text))
    (parse-integer text)))

(defun inventory-host-alternatives (text)
  ;; Match ranges against observed node names; never expand a numeric range.
  (unless (and (stringp text) (plusp (length text)) (<= (length text) 4096))
    (invalid "Expected a nonempty host expression of at most 4096 characters."))
  (let ((pos 0) (end (length text)) (alternatives nil) (parts nil))
    (labels ((invalid-host () (invalid "Invalid or unsupported Slurm host expression."))
             (numeric (part)
               (unless (plusp (length part)) (invalid-host))
               (destructuring-bind (lo &optional hi &rest extra) (inventory-parts part #\-)
                 (unless (and (null extra) (inventory-decimal lo)
                              (or (null hi) (and (inventory-decimal hi)
                                                 (<= (parse-integer lo) (parse-integer hi)))))
                   (invalid-host))
                 (if hi (list (parse-integer lo) (parse-integer hi)
                              (cond ((and (> (length lo) 1) (char= (char lo 0) #\0)) (length lo))
                                    ((and (> (length hi) 1) (char= (char hi 0) #\0)) (length hi))))
                     lo)))
             (finish ()
               (unless parts (invalid-host))
               (push (nreverse parts) alternatives)
               (setf parts nil)))
      (loop while (< pos end) for c = (char text pos) do
        (case c
          (#\[ (let ((close (position #\] text :start (1+ pos))))
                 (unless (and close (> close (1+ pos))) (invalid-host))
                 (push (mapcar #'numeric (inventory-parts (subseq text (1+ pos) close))) parts)
                 (setf pos (1+ close))))
          (#\, (finish) (incf pos))
          (otherwise
           (let* ((stop (or (position-if (lambda (x) (find x "[,")) text :start pos) end))
                  (literal (subseq text pos stop)))
             (unless (inventory-literal-p literal) (invalid-host))
             (push literal parts)
             (setf pos stop)))))
      (finish))
    (nreverse alternatives)))

(defun inventory-host-match-p (name alternatives)
  (when (inventory-literal-p name)
    (let ((length (length name)) (memo (make-hash-table :test #'equal)))
      (labels ((match-p (parts pos)
                 (let ((key (cons parts pos)))
                   (multiple-value-bind (result present) (gethash key memo)
                     (if present result (setf (gethash key memo) (match-rest-p parts pos))))))
               (match-rest-p (parts pos)
                 (cond ((null parts) (= pos length))
                       ((stringp (car parts)) (literal-p (car parts) (cdr parts) pos))
                       (t (some (lambda (option)
                                  (if (stringp option) (literal-p option (cdr parts) pos)
                                      (destructuring-bind (lo hi width) option
                                        (loop for end from (1+ pos) to length
                                              while (digit-char-p (char name (1- end)))
                                              for digits = (- end pos)
                                              when (and (if width (= digits width)
                                                            (or (= digits 1) (char/= (char name pos) #\0)))
                                                        (<= lo (parse-integer name :start pos :end end) hi)
                                                        (match-p (cdr parts) end)) return t))))
                                (car parts)))))
               (literal-p (literal rest pos)
                 (let ((end (+ pos (length literal))))
                   (and (<= end length) (string= literal name :start2 pos :end2 end)
                        (match-p rest end)))))
        (some (lambda (alternative) (match-p alternative 0)) alternatives)))))

(defun inventory-host-query (expression)
  (mapcan #'inventory-host-alternatives (selection expression)))

(defun inventory-reported-hosts (value)
  ;; Unrecognized controller notation is an unknown observation, not a match.
  (handler-case (values (mapcan #'inventory-host-alternatives (inventory-tokens
                                                               (if (stringp value) (list value) value))) t)
    (error () (values nil nil))))

(defun inventory-epoch (value)
  (cond ((and (integerp value) (not (minusp value))) value)
        ((and (member (field value :set) (list t slurm:json-true))
              (not (member (field value :infinite) (list t slurm:json-true))))
         (let ((number (field value :number)))
           (and (integerp number) (not (minusp number)) number)))))

(defun inventory-now () (- (get-universal-time) 2208988800))

(defun inventory-require (value type detail)
  (unless (typep value type) (invalid detail))
  value)
(defun inventory-time (number)
  (inventory-require number '(integer 0 *) "Expect a nonnegative Unix timestamp."))

;; Only direct reads accept incremental queries. Compositions need full snapshots.
(defun inventory-query (updated-since &optional flags)
  (when updated-since (inventory-time updated-since))
  (when (and flags (not (and (stringp flags) (plusp (length flags)))))
    (invalid "Expected query flags as a nonempty string."))
  (append (when updated-since (list :update-time updated-since)) (when flags (list :flags flags))))

(defun inventory-nodes (session &optional updated-since flags)
  (items (apply #'request session #'slurm:slurm-v0044-get-nodes (inventory-query updated-since flags)) :nodes))
(defun inventory-jobs (session) (items (request session #'slurm:slurm-v0044-get-jobs) :jobs))
(defun inventory-partitions (session &optional updated-since flags)
  (items (apply #'request session #'slurm:slurm-v0044-get-partitions (inventory-query updated-since flags)) :partitions))
(defun inventory-reservations (session &optional updated-since)
  (items (apply #'request session #'slurm:slurm-v0044-get-reservations (inventory-query updated-since)) :reservations))

(defun inventory-named-reads (session names endpoint key query)
  (batch names (lambda (name) (items (apply #'request session endpoint name query) key))))

(defun inventory-nonnegative (node key)
  (let ((n (field node key))) (and (integerp n) (not (minusp n)) n)))

(defun inventory-node-unavailable-p (node)
  (some (lambda (flag) (inventory-has flag (field node :state)))
        '("DOWN" "DRAIN" "FAIL" "ERROR" "FUTURE" "UNKNOWN" "INVALID" "INVALID_REG"
          "NOT_RESPONDING" "POWERED_DOWN" "POWERING_DOWN" "POWER_DOWN" "POWER_DRAIN"
          "POWERING_UP" "MAINTENANCE" "COMPLETING" "REBOOT_ISSUED" "REBOOT_REQUESTED"
          "BLOCKED" "EXTERNAL")))

(defun inventory-node-candidate-p (node)
  (and (not (inventory-node-unavailable-p node))
       (not (inventory-has "RESERVED" (field node :state)))
       (some (lambda (s) (inventory-has s (field node :state))) '("IDLE" "MIXED"))
       (plusp (or (inventory-nonnegative node :alloc-idle-cpus) 0))))

(defun inventory-quantities (text)
  ;; TRES values with unsupported units/notation are omitted, not read as zero.
  ;; The complete source strings are also kept in node resource results.
  (let ((result (object)))
    (dolist (entry (inventory-parts text) result)
      (let* ((sep (position #\= entry))
             (value (and sep (subseq entry (1+ sep))))
             (name (and sep (subseq entry 0 sep)))
             (count (inventory-decimal value)))
        (when (and (equal name "mem") value (> (length value) 1))
          (let ((n (inventory-decimal (subseq value 0 (1- (length value)))))
                (factor (cdr (assoc (char-upcase (char value (1- (length value))))
                                    '((#\M . 1) (#\G . 1024) (#\T . 1048576))))))
            (when (and n factor) (setf count (* n factor)))))
        (when (and count (plusp (length name))) (setf (gethash name result) count))))))

(defun inventory-node-matches-p (node state partition feature resource minimum)
  (and (or (null state) (inventory-has state (field node :state)))
       (or (null partition) (inventory-has partition (field node :partitions)))
       (or (null feature) (inventory-has feature (field node :features)))
       (or (null resource)
           (let ((n (gethash resource (inventory-quantities (field node :tres)))))
             (and n (>= n minimum))))))

(defun inventory-filter-nodes (nodes state partition feature resource minimum)
  (inventory-require minimum '(integer 1 *) "Minimum quantity must be a positive integer.")
  (filter-items nodes (lambda (node) (inventory-node-matches-p node state partition feature resource minimum))))

(defun inventory-node-resources (node)
  (object "name" (field node :name) "state" (field node :state)
          "configured_cpus" (inventory-nonnegative node :cpus)
          "allocated_cpus" (inventory-nonnegative node :alloc-cpus)
          "idle_cpus" (inventory-nonnegative node :alloc-idle-cpus)
          "configured_memory_mib" (inventory-nonnegative node :real-memory)
          "allocated_memory_mib" (inventory-nonnegative node :alloc-memory)
          "configured_tres" (inventory-quantities (field node :tres))
          "allocated_tres" (inventory-quantities (field node :tres-used))
          "tres" (field node :tres) "tres_used" (field node :tres-used)
          "gres" (field node :gres) "gres_used" (field node :gres-used)
          "gres_drained" (field node :gres-drained)))

(defun inventory-job-nodes (jobs nodes)
  (filter-items jobs
    (lambda (job)
      (let ((hostlist (inventory-reported-hosts (field job :nodes))))
        (some (lambda (node) (inventory-host-match-p (field node :name) hostlist)) nodes)))))

(defun inventory-select-nodes (nodes hostlist)
  (filter-items nodes (lambda (node) (inventory-host-match-p (field node :name) hostlist))))

(define-domain-operation "nodes" "get" :read (session names &key updated-since flags)
  "Return per-expression outcomes. Pass host ranges to the controller unchanged."
  (let ((names (selection names)))
    (mapc #'inventory-host-alternatives names)
    (inventory-named-reads session names #'slurm:slurm-v0044-get-node :nodes (inventory-query updated-since flags))))

(define-domain-operation "nodes" "list" :read
    (session &key state partition feature resource (minimum 1) updated-since flags)
  "Filter controller nodes by state, partition, feature or configured resources."
  (inventory-filter-nodes (inventory-nodes session updated-since flags) state partition feature resource minimum))

(define-domain-operation "nodes" "unavailable" :read (session &key partition)
  "Return nodes with observed offline, drain, failure, maintenance or transition flags."
  (filter-items (nodes-list session :partition partition) #'inventory-node-unavailable-p))

(define-domain-operation "nodes" "jobs" :read (session names)
  "Match reported job allocations to observed node names. Observations are not atomic."
  (let* ((sample (inventory-now)) (hostlist (inventory-host-query names))
         (nodes (inventory-select-nodes (inventory-nodes session) hostlist)))
    (object "sample_started_at" sample "nodes" nodes "jobs" (inventory-job-nodes (inventory-jobs session) nodes))))

(define-domain-operation "nodes" "resources" :read (session names)
  "Inspect reported node resource counts."
  (let ((hostlist (inventory-host-query names)))
    (map 'vector #'inventory-node-resources (inventory-select-nodes (inventory-nodes session) hostlist))))

(defun inventory-sum (nodes key &optional (predicate (constantly t)))
  (let ((sum 0) (missing 0))
    (loop for node across nodes when (funcall predicate node) do
      (let ((n (inventory-nonnegative node key))) (if n (incf sum n) (incf missing))))
    (object "observed_total" sum "missing_nodes" missing)))

(defun inventory-capacity (nodes)
  (object "node_count" (length nodes)
          "configured_cpus" (inventory-sum nodes :cpus)
          "allocated_cpus" (inventory-sum nodes :alloc-cpus)
          "idle_cpus" (inventory-sum nodes :alloc-idle-cpus)
          "unavailable_node_cpus" (inventory-sum nodes :cpus #'inventory-node-unavailable-p)
          "configured_memory_mib" (inventory-sum nodes :real-memory)
          "allocated_memory_mib" (inventory-sum nodes :alloc-memory)))

(define-domain-operation "nodes" "summary" :read (session &key partition)
  "Counts by reported state flag can overlap."
  (let ((nodes (nodes-list session :partition partition)) (states (object)))
    (loop for node across nodes do
      (dolist (state (remove-duplicates (inventory-tokens (field node :state)) :test #'string=))
        (incf (gethash state states 0))))
    (object "capacity" (inventory-capacity nodes) "state_flags" states)))

;;; Node mutations. Validate all targets and shared fields before batching.

(defun inventory-number-object (number bits)
  (inventory-require number `(unsigned-byte ,bits) (format nil "Expected an unsigned ~D-bit integer." bits))
  (object "set" t "number" number))

(defun inventory-text (text)
  (inventory-require text 'string "Expected a string."))

(defun inventory-text-vector (values)
  (let ((values (selection values)))
    (unless (every (lambda (v) (and (stringp v) (plusp (length v)))) values)
      (invalid "Expected nonempty strings."))
    (coerce values 'vector)))

(defun inventory-node-post (session names body)
  (batch (inventory-literals names)
         (lambda (name) (request session #'slurm:slurm-v0044-post-node name :body body))))

(defun inventory-node-state (session names state reason &optional resume-after)
  (let ((body (object "state" (vector state))))
    (when reason (setf (gethash "reason" body) (inventory-text reason)))
    (when resume-after (setf (gethash "resume_after" body) (inventory-number-object resume-after 32)))
    (inventory-node-post session names body)))

(define-domain-operation "nodes" "drain" :write (session names &key reason resume-after)
  "Drain explicit nodes with an optional reason and automatic resume delay in seconds."
  (inventory-node-state session names "DRAIN" reason resume-after))

(define-domain-operation "nodes" "resume" :write (session names)
  "Resume scheduling on explicit nodes."
  (inventory-node-state session names "RESUME" nil))

(define-domain-operation "nodes" "undrain" :write (session names)
  "Clear the drain flag on explicit nodes."
  (inventory-node-state session names "UNDRAIN" nil))

(define-domain-operation "nodes" "set_reason" :write (session names reason)
  "Set the reason text on explicit nodes."
  (inventory-node-post session names (object "reason" (inventory-text reason))))

(define-domain-operation "nodes" "set_weight" :write (session names weight)
  "Set a 32-bit unsigned scheduling weight on explicit nodes."
  (inventory-node-post session names (object "weight" (inventory-number-object weight 32))))

(define-domain-operation "nodes" "update" :write (session names &key reason weight comment extra)
  "Operational fields only."
  (let ((body (object)))
    (loop for value in (list reason comment extra) for key in '("reason" "comment" "extra")
          when value do (setf (gethash key body) (inventory-text value)))
    (when weight (setf (gethash "weight" body) (inventory-number-object weight 32)))
    (when (zerop (hash-table-count body)) (invalid "Specify an operational field to update."))
    (inventory-node-post session names body)))

(define-domain-operation "nodes" "down" :admin (session names &key reason resume-after)
  "Mark explicit nodes down with an optional reason and automatic resume delay in seconds."
  (inventory-node-state session names "DOWN" reason resume-after))

(define-domain-operation "nodes" "force_power_down" :admin (session names)
  "Unsupported in v0.0.44: no forced power-down state."
  (declare (ignore names))
  (unsupported "v0.0.44 node state schema has no forced power-down state; POWER_DOWN is not a substitute."))

(define-domain-operation "nodes" "configure" :admin
    (session names &key address hostname features active-features gres topology cpu-bind)
  "Configure explicit node addresses, features or topology."
  (let ((body (object)))
    (loop for value in (list address hostname features active-features)
          for key in '("address" "hostname" "features" "features_act")
          when value do (setf (gethash key body) (inventory-text-vector value)))
    (when gres (setf (gethash "gres" body) (inventory-text gres)))
    (when topology (setf (gethash "topology_str" body) (inventory-text topology)))
    (when cpu-bind
      (setf (gethash "cpu_bind" body)
            (inventory-require cpu-bind '(unsigned-byte 32) "CPU binding must be an unsigned 32-bit integer.")))
    (when (zerop (hash-table-count body)) (invalid "Specify a structural field to configure."))
    (inventory-node-post session names body)))

(defparameter *dynamic-node-states* '(:cloud :future))

(define-domain-operation "nodes" "create" :admin (session names &key (state :cloud) cpus memory-mib)
  "Create explicit dynamic node names."
  (:choices (list :state *dynamic-node-states*))
  (let ((names (inventory-literals names))
        (state (choice state *dynamic-node-states*)))
    (when cpus (inventory-require cpus '(integer 1 65535) "CPU count must be between 1 and 65535."))
    (when memory-mib (inventory-require memory-mib '(integer 1 #.(1- (expt 2 64))) "Memory must be a positive 64-bit MiB count."))
    (batch names
           (lambda (name)
             (request session #'slurm:slurm-v0044-post-new-node
                      :body (object "node_conf"
                                    (format nil "NodeName=~A State=~A~@[ CPUs=~D~]~@[ RealMemory=~D~]"
                                            name (symbol-name state) cpus memory-mib)))))))

(define-domain-operation "nodes" "delete" :admin (session names)
  "Delete explicit dynamic nodes."
  (batch (inventory-literals names)
         (lambda (name) (request session #'slurm:slurm-v0044-delete-node name))))

;;; Partitions are read-only in the pinned REST version.

(define-domain-operation "partitions" "get" :read (session names &key updated-since flags)
  "Fetch partition records by name."
  (inventory-named-reads session (inventory-literals names) #'slurm:slurm-v0044-get-partition :partitions
                         (inventory-query updated-since flags)))

(define-domain-operation "partitions" "list" :read (session &key state updated-since flags)
  "List partitions, optionally filtered by state."
  (let ((rows (inventory-partitions session updated-since flags)))
    (if state (filter-items rows (lambda (p) (inventory-has state (field (field p :partition) :state)))) rows)))

(defun inventory-partition-nodes (partition nodes)
  (let ((name (field partition :name))
        (hostlist (inventory-reported-hosts (field (field partition :nodes) :configured))))
    (filter-items nodes (lambda (node)
                          (or (inventory-has name (field node :partitions))
                              (inventory-host-match-p (field node :name) hostlist))))))

(defun inventory-partition-jobs (name jobs)
  (filter-items jobs (lambda (job) (inventory-has name (field job :partition)))))

(defun inventory-compose (session names endpoint field-key composer)
  (let ((names (inventory-literals names)))
    (batch names (lambda (name)
                   (map 'vector composer (items (request session endpoint name) field-key))))))

(define-domain-operation "partitions" "nodes" :read (session names)
  "Find member nodes of named partitions."
  (let* ((names (inventory-literals names)) (nodes (inventory-nodes session)))
    (inventory-compose session names #'slurm:slurm-v0044-get-partition :partitions
                       (lambda (p) (inventory-partition-nodes p nodes)))))

(define-domain-operation "partitions" "jobs" :read (session names)
  "Find jobs associated with named partitions."
  (let* ((names (inventory-literals names)) (jobs (inventory-jobs session)))
    (batch names (lambda (name) (inventory-partition-jobs name jobs)))))

(define-domain-operation "partitions" "capacity" :read (session names)
  "Summarize node capacity by partition."
  (let* ((names (inventory-literals names)) (nodes (inventory-nodes session)))
    (inventory-compose session names #'slurm:slurm-v0044-get-partition :partitions
                       (lambda (p) (inventory-capacity (inventory-partition-nodes p nodes))))))

(define-domain-operation "partitions" "policy" :read (session names)
  "Show scheduling policy fields for named partitions."
  (inventory-compose session names #'slurm:slurm-v0044-get-partition :partitions
                     (lambda (p)
                       (object "name" (field p :name) "defaults" (field p :defaults)
                               "accounts" (field p :accounts) "groups" (field p :groups)
                               "allowed_allocation" (field (field p :nodes) :allowed-allocation)
                               "billing_weights" (field (field p :tres) :billing-weights)
                               "task_binding" (field (field p :cpus) :task-binding)
                               "alternate" (field p :alternate) "select_type" (field p :select-type)
                               "grace_time" (field p :grace-time) "suspend_time" (field p :suspend-time)
                               "priority" (field p :priority) "qos" (field p :qos)
                               "minimums" (field p :minimums) "maximums" (field p :maximums)
                               "partition" (field p :partition) "timeouts" (field p :timeouts)))))

(define-domain-operation "partitions" "summary" :read (session names)
  "Separate non-atomic partition, node and job observations."
  (let* ((names (inventory-literals names)) (sample (inventory-now)) (nodes (inventory-nodes session))
         (jobs (inventory-jobs session)))
    (inventory-compose session names #'slurm:slurm-v0044-get-partition :partitions
                       (lambda (p)
                         (let ((members (inventory-partition-nodes p nodes)))
                           (object "sample_started_at" sample "partition" p "nodes" members
                                   "capacity" (inventory-capacity members)
                                   "job_count" (length (inventory-partition-jobs (field p :name) jobs))))))))


;;; Reservations. All timestamps are Unix seconds; observed windows are half-open.

(defun inventory-reservation-bounds (row)
  (values (inventory-epoch (field row :start-time)) (inventory-epoch (field row :end-time))))

(defun inventory-observed-overlap-p (row start end)
  (multiple-value-bind (first last) (inventory-reservation-bounds row)
    (and first last (< first last) (or (null end) (< first end)) (or (null start) (< start last)))))

(defun inventory-interval (start end)
  (inventory-time start)
  (inventory-time end)
  (unless (< start end) (invalid "The reservation end must follow its start.")))

(defun inventory-reservation-resource-p (row resource)
  (or (nth-value 1 (gethash resource (inventory-quantities (field row :tres))))
      (some (lambda (license) (and (stringp resource) (string= resource license :end2 (position #\: license))))
            (inventory-tokens (field row :licenses)))))

(define-domain-operation "reservations" "get" :read (session names &key updated-since)
  "Fetch reservation records by name."
  (inventory-named-reads session (inventory-literals names) #'slurm:slurm-v0044-get-reservation :reservations
                         (inventory-query updated-since)))

(define-domain-operation "reservations" "list" :read
    (session &key start end account user partition resource updated-since)
  "Filter reservations by time, access, partition or resource."
  (when start (inventory-time start))
  (when end (inventory-time end))
  (when (and start end) (inventory-interval start end))
  (filter-items (inventory-reservations session updated-since)
    (lambda (row)
      (and (or (and (null start) (null end)) (inventory-observed-overlap-p row start end))
           (or (null account) (inventory-has account (field row :accounts)))
           (or (null user) (inventory-has user (field row :users)))
           (or (null partition) (equal partition (field row :partition)))
           (or (null resource) (inventory-reservation-resource-p row resource))))))

(define-domain-operation "reservations" "active" :read (session &key (at (inventory-now)))
  "List reservations active at a Unix timestamp, defaulting to now."
  (inventory-time at)
  (reservations-list session :start at :end (1+ at)))

(define-domain-operation "reservations" "upcoming" :read (session &key (after (inventory-now)) before)
  "List reservations starting after a Unix timestamp, defaulting to now."
  (inventory-time after)
  (when before (inventory-interval after before))
  (filter-items (inventory-reservations session)
    (lambda (row)
      (let ((start (inventory-reservation-bounds row)))
        (and start (> start after) (or (null before) (< start before)))))))

(defun inventory-reservation-nodes (row nodes)
  (let ((hostlist (inventory-reported-hosts (field row :node-list))))
    (inventory-select-nodes nodes hostlist)))

(define-domain-operation "reservations" "conflicts" :read
    (session start end &key nodes partition resource exclude)
  "Potential overlaps in reported intervals, based on observed host, partition or resource evidence.
No recurrence expansion, scheduler validation, or guarantee that this finds every conflict."
  (inventory-interval start end)
  (unless (or nodes partition resource) (invalid "Specify nodes, a partition, or a resource to compare."))
  (let* ((sample (inventory-now))
         (expression (and nodes (inventory-host-query nodes)))
         (candidates (if expression (inventory-select-nodes (inventory-nodes session) expression) #()))
         (rows (inventory-reservations session)))
    (object "sample_started_at" sample
            "conflicts" (coerce
                         (loop for row across rows
                               when (and (not (and exclude (equal exclude (field row :name))))
                                         (inventory-observed-overlap-p row start end))
                                 append
                                 (let ((members (inventory-reservation-nodes row candidates))
                                       (same-partition (and partition (equal partition (field row :partition))))
                                       (same-resource (and resource (inventory-reservation-resource-p row resource))))
                                   (when (or (plusp (length members)) same-partition same-resource)
                                     (list (object "reservation" row "nodes" (map 'vector (lambda (n) (field n :name)) members)
                                                   "matching_partition" (and same-partition partition)
                                                   "matching_resource" (and same-resource resource))))))
                         'vector))))

(define-domain-operation "reservations" "nodes" :read (session names)
  "Find nodes belonging to named reservations."
  (let* ((names (inventory-literals names)) (nodes (inventory-nodes session)))
    (inventory-compose session names #'slurm:slurm-v0044-get-reservation :reservations
                       (lambda (row) (inventory-reservation-nodes row nodes)))))

(define-domain-operation "reservations" "jobs" :read (session names)
  "Find jobs associated with named reservations."
  (let* ((names (inventory-literals names)) (jobs (inventory-jobs session)))
    (batch names (lambda (name) (filter-items jobs (lambda (j) (equal name (field j :resv-name))))))))

(defun inventory-reservation-tres (entries)
  ;; Resource requests identify the TRES by type and optional name, not database ID.
  (unless (or (and (array-p entries) (plusp (length entries)))
              (and (consp entries) (proper-list-p entries)))
    (invalid "Specify a nonempty array of TRES requests."))
  (map 'vector
       (lambda (entry)
         (unless (and (hash-table-p entry)
                      (loop for key being the hash-keys of entry
                            always (member key '("type" "name" "count") :test #'equal)))
           (invalid "Expected a TRES request with type, count and optional name."))
         (inventory-name (field entry :type))
         (when (nth-value 1 (field entry :name)) (inventory-text (field entry :name)))
         (inventory-require (field entry :count) '(integer 1 #.(1- (expt 2 63)))
                            "TRES count must be a positive int64.")
         entry)
       entries))

(defun inventory-reservation-body (name start end users accounts groups partition nodes node-count comment
                                   duration core-count features licenses burst-buffer tres max-start-delay)
  (inventory-name name)
  (when (and end duration) (invalid "Specify either end or duration, not both."))
  (when (and users groups) (invalid "Users and groups are mutually exclusive."))
  (when (and start end) (inventory-interval start end))
  (when partition (inventory-name partition))
  (let ((body (object "name" name)))
    (when start (setf (gethash "start_time" body) (inventory-number-object start 64)))
    (when end (setf (gethash "end_time" body) (inventory-number-object end 64)))
    (loop for value in (list node-count core-count duration)
          for key in '("node_count" "core_count" "duration")
          when value do
            (inventory-require value '(integer 1 *) "Resource counts and duration must be positive.")
            (setf (gethash key body) (inventory-number-object value 32)))
    (when max-start-delay (setf (gethash "max_start_delay" body) (inventory-number-object max-start-delay 32)))
    (when tres (setf (gethash "tres" body) (inventory-reservation-tres tres)))
    (when licenses (setf (gethash "licenses" body) (inventory-text-vector licenses)))
    (when burst-buffer (setf (gethash "burst_buffer" body) (inventory-text burst-buffer)))
    (when features (setf (gethash "features" body) (inventory-text features)))
    (when nodes (setf (gethash "node_list" body) (coerce (inventory-literals nodes) 'vector)))
    (when partition (setf (gethash "partition" body) partition))
    (loop for value in (list users accounts groups) for key in '("users" "accounts" "groups")
          when value do (setf (gethash key body) (coerce (inventory-literals value) 'vector)))
    (when comment (setf (gethash "comment" body) (inventory-text comment)))
    body))

(defun inventory-post-reservation (session body)
  (request session #'slurm:slurm-v0044-post-reservation :body body))

(define-domain-operation "reservations" "create" :write
    (session name &key start end users accounts groups partition nodes node-count comment
             duration core-count features licenses burst-buffer tres max-start-delay)
  "Reserve resources from start until end or for duration (minutes); max-start-delay is in seconds."
  (:required (:start))
  (inventory-time start)
  (unless (or end duration) (invalid "Specify an end time or a duration in minutes."))
  (unless (or nodes node-count partition core-count tres licenses burst-buffer)
    (invalid "Specify nodes, a partition, or resources to reserve."))
  (inventory-post-reservation session
    (inventory-reservation-body name start end users accounts groups partition nodes node-count comment
                                duration core-count features licenses burst-buffer tres max-start-delay)))

(define-domain-operation "reservations" "update" :write
    (session name &key start end users accounts groups partition nodes node-count comment
             duration core-count features licenses burst-buffer tres max-start-delay)
  "Modify ordinary reservation fields; duration in minutes, max-start-delay in seconds."
  (let ((body (inventory-reservation-body name start end users accounts groups partition nodes node-count comment
                                          duration core-count features licenses burst-buffer tres max-start-delay)))
    (when (= 1 (hash-table-count body)) (invalid "Specify an ordinary reservation field to update."))
    (inventory-post-reservation session body)))

(define-domain-operation "reservations" "extend" :write (session name end)
  "Set a later absolute end from the observed reservation. The read and update are not atomic."
  (inventory-name name)
  (inventory-time end)
  (let* ((rows (items (request session #'slurm:slurm-v0044-get-reservation name) :reservations))
         (row (find name rows :key (lambda (r) (field r :name)) :test #'equal))
         (current (and row (inventory-epoch (field row :end-time)))))
    (unless (and current (> end current)) (invalid "Specify an end later than the observed finite reservation end."))
    (reservations-update session name :end end)))

(define-domain-operation "reservations" "delete" :write (session names)
  "Delete named reservations."
  (batch (inventory-literals names)
         (lambda (name) (request session #'slurm:slurm-v0044-delete-reservation name))))

(defparameter *reservation-flags*
  '(:maint :no-maint :ignore-jobs :no-ignore-jobs :overlap :force-start :purge-comp :no-purge-comp))

(define-domain-operation "reservations" "override" :admin
    (session name flags &key start end users accounts groups partition nodes node-count comment
             duration core-count features licenses burst-buffer tres max-start-delay purge-completed)
  "Request exceptional reservation flags; purge-completed is an idle timeout in seconds for PURGE_COMP."
  (:choices (list :flags *reservation-flags*))
  (let ((body (inventory-reservation-body name start end users accounts groups partition nodes node-count comment
                                          duration core-count features licenses burst-buffer tres max-start-delay))
        (flags (cond ((or (keywordp flags) (stringp flags)) (list flags))
                     ((or (and (consp flags) (proper-list-p flags))
                          (and (array-p flags) (plusp (length flags)))) flags)
                     (t (invalid "Specify at least one exceptional reservation flag.")))))
    (setf (gethash "flags" body)
          (map 'vector (lambda (flag)
                         (substitute #\_ #\-
                                     (symbol-name (choice flag *reservation-flags*))))
               flags))
    (when purge-completed
      (unless (find "PURGE_COMP" (gethash "flags" body) :test #'string=)
        (invalid "Purge-completed requires the PURGE_COMP flag."))
      (setf (gethash "purge_completed" body) (object "time" (inventory-number-object purge-completed 32))))
    (inventory-post-reservation session body)))


;;; Resources. Node TRES counts, accounting definitions, and license observations
;;; are separate data sources with different meanings.

(define-domain-operation "resources" "list" :read (session &key type)
  "List accounting TRES definitions, not physical inventory."
  (let ((definitions (items (request session #'slurm:slurmdb-v0044-get-tres) "TRES")))
    (if type (filter-items definitions (lambda (row) (equal type (field row :type)))) definitions)))

(define-domain-operation "resources" "get" :read (session &key id type name)
  "Select accounting TRES definitions by ID, type or name."
  (unless (or id type name) (invalid "Specify a TRES ID, type, or name."))
  (when id (inventory-require id '(integer 1 *) "TRES ID must be a positive integer."))
  (filter-items (resources-list session :type type)
    (lambda (row) (and (or (null id) (eql id (field row :id)))
                       (or (null name) (equal name (field row :name)))))))

(defun inventory-scoped-nodes (session names partition)
  (when partition (inventory-name partition))
  (let* ((hostlist (and names (inventory-host-query names)))
         (nodes (inventory-nodes session)))
    (when partition
      (let* ((rows (items (request session #'slurm:slurm-v0044-get-partition partition) :partitions))
             (row (find partition rows :key (lambda (row) (field row :name)) :test #'equal)))
        (setf nodes (if row (inventory-partition-nodes row nodes) #()))))
    (if hostlist (inventory-select-nodes nodes hostlist) nodes)))

(define-domain-operation "resources" "inventory" :read (session &key names partition)
  "Inspect configured and allocated resources on selected nodes."
  (map 'vector #'inventory-node-resources (inventory-scoped-nodes session names partition)))

(defun inventory-tres-totals (nodes source)
  (let ((totals (object)) (coverage (object)))
    (loop for node across nodes do
      (maphash (lambda (key count) (incf (gethash key totals 0) count) (incf (gethash key coverage 0)))
               (inventory-quantities (field node source))))
    (object "observed_totals" totals "nodes_reporting" coverage "node_count" (length nodes))))

(define-domain-operation "resources" "capacity" :read (session &key names partition)
  "Summarize configured resources on selected nodes."
  (let ((nodes (inventory-scoped-nodes session names partition)))
    (object "capacity" (inventory-capacity nodes) "configured_tres" (inventory-tres-totals nodes :tres))))

(define-domain-operation "resources" "allocated" :read (session &key names partition)
  "Summarize allocated resources on selected nodes."
  (let ((nodes (inventory-scoped-nodes session names partition)))
    (object "allocated_cpus" (inventory-sum nodes :alloc-cpus)
            "allocated_memory_mib" (inventory-sum nodes :alloc-memory)
            "allocated_tres" (inventory-tres-totals nodes :tres-used))))

(defun inventory-headroom (node resource)
  (cond ((equal resource "cpu") (inventory-nonnegative node :alloc-idle-cpus))
        ((equal resource "mem")
         (let ((configured (inventory-nonnegative node :real-memory))
               (allocated (inventory-nonnegative node :alloc-memory)))
           (and configured allocated (max 0 (- configured allocated)))))
        (t (let ((configured (gethash resource (inventory-quantities (field node :tres))))
                 (allocated (gethash resource (inventory-quantities (field node :tres-used)))))
             (and configured allocated (max 0 (- configured allocated)))))))

(defun inventory-partition-eligible-nodes (partitions nodes)
  (let ((names (make-hash-table :test #'equal)))
    (loop for partition across partitions
          for state = (field (field partition :partition) :state)
          when (and (inventory-has "UP" state)
                    (notany (lambda (flag) (inventory-has flag state)) '("DOWN" "DRAIN" "INACTIVE" "UNKNOWN"))) do
            (loop for node across (inventory-partition-nodes partition nodes) do
              (setf (gethash (field node :name) names) t)))
    (filter-items nodes (lambda (node) (and (field node :name) (gethash (field node :name) names))))))

(defun inventory-reservation-blocks-p (node row at)
  ;; Unresolved active scope is conservative, not silently treated as free.
  (multiple-value-bind (start end) (inventory-reservation-bounds row)
    (and (or (not (and start end (< start end))) (<= start at (1- end)))
         (let* ((partition (field row :partition))
                (memberships (inventory-tokens (field node :partitions)))
                (hostlist (inventory-reported-hosts (field row :node-list))))
           (cond (hostlist (inventory-host-match-p (field node :name) hostlist))
                 ((and (stringp partition) (plusp (length partition)) memberships)
                  (inventory-has partition memberships))
                 (t t))))))

(define-domain-operation "resources" "available" :read
    (session &key partition feature names (resource "cpu") (minimum 1))
  "Conservative snapshot estimate in nodes with observed UP partition membership.
Reports known headroom (mem in MiB), not eligibility for a particular job. No policy or recurrence simulation."
  (inventory-require minimum '(integer 1 *) "Minimum quantity must be a positive integer.")
  (inventory-text resource)
  (when partition (inventory-name partition))
  (let* ((sample (inventory-now)) (hosts (and names (inventory-host-query names)))
         (nodes (inventory-nodes session))
         (partitions (inventory-partitions session))
         (reservations (inventory-reservations session))
         (scoped (if hosts (inventory-select-nodes nodes hosts) nodes))
         (eligible (inventory-partition-eligible-nodes
                    (if partition (filter-items partitions (lambda (p) (equal partition (field p :name)))) partitions)
                    scoped)))
    (object "sample_started_at" sample "resource" resource
            "nodes" (coerce
                     (loop for node across eligible for count = (inventory-headroom node resource)
                           when (and count (>= count minimum) (inventory-node-candidate-p node)
                                     (or (null feature) (inventory-has feature (field node :features)))
                                     (not (some (lambda (row) (inventory-reservation-blocks-p node row sample)) reservations)))
                             collect (object "name" (field node :name) "headroom" count "node" node))
                     'vector))))

(define-domain-operation "nodes" "available" :read (session &key partition feature names (resource "cpu") (minimum 1))
  "Estimate nodes with sufficient observed resource headroom."
  (resources-available session :partition partition :feature feature :names names :resource resource :minimum minimum))

(define-domain-operation "resources" "layout" :read (session job-id)
  "Get the node layout for one job."
  (unless (or (typep job-id '(integer 1 *)) (inventory-literal-p job-id)) (invalid "Specify a job identifier."))
  (items (request session #'slurm:slurm-v0044-get-resources job-id) :nodes))

(define-domain-operation "resources" "licenses" :read (session &key name)
  "Return controller license records including Total, Used, Reserved and Free."
  (let ((rows (items (request session #'slurm:slurm-v0044-get-licenses) :licenses)))
    (if name (filter-items rows (lambda (row) (equal name (field row "LicenseName")))) rows)))

(defun inventory-occupancy (nodes capacity allocation)
  (let ((total 0) (used 0) (missing 0))
    (loop for node across nodes
          for c = (inventory-nonnegative node capacity) for a = (inventory-nonnegative node allocation)
          do (if (and c a) (progn (incf total c) (incf used a)) (incf missing)))
    (object "configured" total "allocated" used "missing_nodes" missing
            "fraction" (and (plusp total) (/ (float used 1d0) total)))))

(define-domain-operation "resources" "utilization" :read (session &key names partition)
  "Controller allocation occupancy, not measured CPU or memory consumption."
  (let ((nodes (inventory-scoped-nodes session names partition)))
    (object "cpu_occupancy" (inventory-occupancy nodes :cpus :alloc-cpus)
            "memory_occupancy" (inventory-occupancy nodes :real-memory :alloc-memory))))

(define-domain-operation "resources" "find_nodes" :read (session resource &key (minimum 1) partition feature)
  "Match configured TRES keys and quantities; use mem for MiB."
  (inventory-text resource)
  (inventory-filter-nodes (inventory-scoped-nodes session nil partition) nil nil feature resource minimum))

(define-domain-operation "resources" "register" :admin (session type &key name)
  "Register a single named or unnamed TRES definition, not resource counts or IDs."
  (inventory-name type)
  (let ((entry (object "type" type)))
    (when name
      (inventory-name name)
      (setf (gethash "name" entry) name))
    (request session #'slurm:slurmdb-v0044-post-tres :body (object "TRES" (vector entry)))))
