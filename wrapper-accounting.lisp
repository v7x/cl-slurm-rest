(in-package #:slurm-wrapper)

(defun acct-name (value)
  (unless (and (stringp value) (plusp (length value))
               (every (lambda (c) (< 32 (char-code c) 127)) value)
               (not (member value '("." "..") :test #'equal))
               (notany (lambda (c) (find c ",*?[]")) value))
    (invalid "Expected one explicit name, not a pattern or list."))
  value)

(defun acct-names (value)
  (when value (format nil "~{~a~^,~}" (mapcar #'acct-name (selection value)))))

(defun acct-window (start end)
  (unless (and (integerp start) (integerp end) (< 0 start end))
    (invalid "Expected positive UNIX timestamps with START strictly before END.")))

(defun acct-positive-id (value)
  (unless (and (integerp value) (plusp value)) (invalid "Expected a positive numeric ID."))
  value)

(defun acct-positive-ids (values)
  (when values
    (format nil "~{~D~^,~}" (mapcar #'acct-positive-id (selection values)))))

(defun share-records (session accounts users)
  (items (field (request session #'slurm:slurm-v0044-get-shares
                         :accounts (acct-names accounts) :users (acct-names users))
                "shares")
         :shares))

(define-domain-operation "fairshare" "list" :read (session &key accounts users)
  "List controller fair-share records, optionally filtered by account or user."
  (request session #'slurm:slurm-v0044-get-shares
           :accounts (acct-names accounts) :users (acct-names users)))

(define-domain-operation "fairshare" "get" :read (session &key accounts users)
  "Get fair-share records for explicit accounts or users."
  (unless (or accounts users) (invalid "Select accounts or users explicitly."))
  (fairshare-list session :accounts accounts :users users))

(defun share-account-p (record)
  (find "ASSOCIATION" (field record "type") :test #'equal))

(defun share-tree (records)
  ;; The wire parent is a name, not an association ID. Resolve only unique
  ;; account names in the same cluster and partition (or the unpartitioned scope).
  (flet ((partition (record) (or (field record "partition") "")))
    (map 'vector
         (lambda (record)
           (let* ((name (field record "parent"))
                  (cluster (field record "cluster"))
                  (candidates
                    (when (and (stringp name) (plusp (length name)))
                      (remove-if-not (lambda (other)
                                       (and (not (eq record other)) (share-account-p other)
                                            (equal cluster (field other "cluster"))
                                            (equal name (field other "name"))))
                                     records)))
                  (same (remove-if-not (lambda (other) (equal (partition record) (partition other)))
                                       candidates))
                  (parents (if (plusp (length same)) same
                               (remove-if-not (lambda (other) (equal "" (partition other))) candidates)))
                  (parent-id (and cluster (= 1 (length parents)) (field (elt parents 0) "id"))))
             (object "record" record "parent_id" parent-id
                     "parent_status" (cond (parent-id "resolved")
                                           ((or (null name) (equal name "")) "not_reported")
                                           ((> (length parents) 1) "ambiguous")
                                           (t "unresolved")))))
         records)))

(define-domain-operation "fairshare" "tree" :read (session &key accounts users)
  "Build an association tree from reported fair-share records."
  (object "associations" (share-tree (share-records session accounts users))))

(defun share-measurements (record)
  (object "id" (field record "id") "cluster" (field record "cluster")
          "partition" (field record "partition") "name" (field record "name")
          "type" (field record "type") "shares" (field record "shares")
          "shares_normalized" (field record "shares_normalized")
          "usage_normalized" (field record "usage_normalized")
          "factor" (field (field record "fairshare") "factor")))

(define-domain-operation "fairshare" "compare" :read (session &key accounts users)
  "Compare normalized usage, shares and factors for accounts or users."
  (unless (or accounts users) (invalid "Select accounts or users to compare."))
  (map 'vector #'share-measurements (share-records session accounts users)))

(define-domain-operation "fairshare" "summary" :read (session &key accounts users)
  "Summarize reported shares and association counts."
  (let* ((reply (fairshare-list session :accounts accounts :users users))
         (shares (field reply "shares"))
         (records (items shares :shares)))
    ;; Parent usage already includes descendants. Do not sum it across the tree.
    (object "reported_total_shares" (field shares "total_shares")
            "association_count" (length records)
            "associations" (share-tree records))))

(define-domain-operation "wckeys" "get" :read (session &key ids)
  "Fetch workload characterization keys by numeric ID."
  (:required (:ids))
  (batch (mapcar #'acct-positive-id (selection ids))
         (lambda (id) (request session #'slurm:slurmdb-v0044-get-wckey id))))

(defun query-wckeys (session cluster user name ids only-defaults with-deleted &optional start end)
  (request session #'slurm:slurmdb-v0044-get-wckeys
           :cluster (acct-names cluster) :user (acct-names user) :name (acct-names name)
           :id (acct-positive-ids ids) :only-defaults (query-flag only-defaults)
           :with-deleted (query-flag with-deleted)
           :with-usage (when start "") :usage-start start :usage-end end))

(define-domain-operation "wckeys" "list" :read
    (session &key cluster user name ids only-defaults with-deleted)
  "List workload characterization keys by cluster, user, name or numeric ID."
  (query-wckeys session cluster user name ids only-defaults with-deleted))

(define-domain-operation "wckeys" "usage" :read
    (session &key start end cluster user name ids only-defaults with-deleted)
  "Query recorded usage by cluster, user, key name or ID for a Unix time window."
  (:required (:start :end))
  (acct-window start end)
  (unless (or cluster user name ids) (invalid "Select a cluster, user, or WCKey."))
  (query-wckeys session cluster user name ids only-defaults with-deleted start end))

(define-domain-operation "wckeys" "create" :write (session &key name cluster user)
  "Register a workload key for one user on one cluster."
  (:required (:name :cluster :user))
  ;; POST is add-or-update on the server. Send only the explicit identity,
  ;; never IDs, usage, flags, defaults or a caller-supplied request object.
  (request session #'slurm:slurmdb-v0044-post-wckeys
           :body (object "wckeys" (vector (object "name" (acct-name name)
                                                  "cluster" (acct-name cluster)
                                                  "user" (acct-name user))))))

(define-domain-operation "wckeys" "update" :write (session &key id)
  "Unsupported in v0.0.44: no mutable workload key properties."
  (:required (:id))
  (acct-positive-id id)
  (unsupported "v0.0.44 does not document mutable WCKey properties separate from identity, deletion and accounting usage."))

(define-domain-operation "wckeys" "delete" :admin (session &key ids)
  "Delete workload keys by numeric ID."
  (:required (:ids))
  (batch (mapcar #'acct-positive-id (selection ids))
         (lambda (id) (request session #'slurm:slurmdb-v0044-delete-wckey id))))

;; CAPAPACITY is the spelling in v0.0.44's classification enum.
(defparameter *cluster-query-choices*
  '(:classification (:unclassified :capability :capacity :capapacity)
    :flags (:deleted :registering :multiple-slurmd :federation :external)))

(defun query-clusters (session names classification federation flags rpc-version with-deleted
                       &optional start end)
  ;; Use only the path name to select a cluster, never a competing cluster CSV.
  (flet ((enum (key value)
           (when value
             (substitute #\_ #\- (symbol-name (choice value (getf *cluster-query-choices* key)))))))
    (let ((classification (enum :classification classification))
          (flags (enum :flags flags)) (federation (acct-names federation))
          (versions (acct-positive-ids rpc-version)) (deleted (query-flag with-deleted)))
      (batch (mapcar #'acct-name (selection names))
             (lambda (name)
               (request session #'slurm:slurmdb-v0044-get-cluster name
                        :classification classification :flags flags :federation federation
                        :rpc-version versions :with-deleted deleted
                        :with-usage (when start "") :usage-start start :usage-end end))))))

(define-domain-operation "clusters" "get" :read
    (session &key names classification federation flags rpc-version with-deleted)
  "Get cluster registrations by name, optionally restricted by registration properties."
  (:required (:names) :choices *cluster-query-choices*)
  (query-clusters session names classification federation flags rpc-version with-deleted))

(define-domain-operation "clusters" "list" :read (session &key update-time)
  "List cluster registrations, optionally since a timestamp."
  (request session #'slurm:slurmdb-v0044-get-clusters :update-time update-time))

(define-domain-operation "clusters" "federations" :read (session)
  "List registrations flagged for federation membership."
  ;; The flag does not disclose the federation name or peer membership.
  (object "source" "accounting_registration"
          "federation_names" nil
          "flagged_clusters"
          (filter-items (items (clusters-list session) :clusters)
                        (lambda (record) (find "FEDERATION" (field record "flags") :test #'equal)))))

(define-domain-operation "clusters" "usage" :read
    (session &key names start end classification federation flags rpc-version with-deleted)
  "Request recorded usage; v0.0.44 does not define a portable rollup field in the reply."
  (:required (:names :start :end) :choices *cluster-query-choices*)
  (acct-window start end)
  (query-clusters session names classification federation flags rpc-version with-deleted start end))

(define-domain-operation "clusters" "summary" :read (session &key controller-sessions)
  "Summarize database registrations.
Optionally ping an explicit hash of registered names to controller sessions.
The mapping is the caller's assertion. A ping does not authenticate the accounting name."
  (:lisp-only (:controller-sessions))
  (let ((names nil) (sessions (make-hash-table :test #'equal)))
    (when controller-sessions
      (unless (hash-table-p controller-sessions)
        (invalid "Expected a hash of registered cluster names to Lisp session objects."))
      (maphash (lambda (name controller)
                 (acct-name name)
                 (unless (typep controller 'session)
                   (invalid "Each controller requires an explicit Lisp session object."))
                 (when (nth-value 1 (gethash name sessions))
                   (invalid "Duplicate controller cluster name."))
                 (setf (gethash name sessions) controller)
                 (push name names))
               controller-sessions))
    (let ((records (items (clusters-list session) :clusters)))
      (dolist (name names)
        (unless (find name records :key (lambda (record) (field record "name")) :test #'equal)
          (invalid "A supplied controller name has no visible accounting registration.")))
      (object "source" "accounting_registration" "registered_count" (length records)
              "registrations" records "live_capacity" nil "workload" nil
              "controller_health"
              (when names
                (object "source" "caller_supplied_controller_sessions"
                        "pings" (batch (sort names #'string<)
                                       (lambda (name)
                                         (request (gethash name sessions) #'slurm:slurm-v0044-get-ping)))))))))

(defun post-cluster-registration (session name host port nodes)
  ;; Leave status flags, plugin/RPC metadata, root association and TRES to Slurm.
  (when (and port (not (typep port '(integer 1 65535)))) (invalid "Invalid controller port."))
  (when (and nodes (not (and (stringp nodes) (plusp (length nodes)))))
    (invalid "Expected a nonempty recorded node list."))
  (let ((record (object "name" (acct-name name))))
    (when (or host port)
      (let ((controller (object)))
        (when host (setf (gethash "host" controller) (acct-name host)))
        (when port (setf (gethash "port" controller) port))
        (setf (gethash "controller" record) controller)))
    (when nodes (setf (gethash "nodes" record) nodes))
    (request session #'slurm:slurmdb-v0044-post-clusters
             :body (object "clusters" (vector record)))))

(define-domain-operation "clusters" "register" :admin (session &key name host port nodes)
  "Register a cluster by name, optionally including controller and node information."
  (:required (:name))
  (post-cluster-registration session name host port nodes))

(define-domain-operation "clusters" "update" :admin (session &key name host port nodes)
  "Update controller or node information in a cluster registration."
  (:required (:name))
  (unless (or host port nodes) (invalid "Select a registration property to update."))
  (post-cluster-registration session name host port nodes))

(define-domain-operation "clusters" "delete" :admin (session &key names)
  "Delete cluster registrations by name."
  (:required (:names))
  (batch (mapcar #'acct-name (selection names))
         (lambda (name) (request session #'slurm:slurmdb-v0044-delete-cluster name))))

(defun instance-extra-csv (extra)
  ;; Extra values can contain spaces and punctuation, unlike identifiers.
  (when extra
    (let ((values (cond ((stringp extra) (list extra))
                        ((array-p extra) (coerce extra 'list))
                        ((proper-list-p extra) extra))))
      (unless (and values (every (lambda (value)
                                   (and (stringp value) (plusp (length value))
                                        (not (find #\, value)))) values))
        (invalid "Expected one or more nonempty instance extras without commas."))
      (format nil "~{~A~^,~}" values))))

(defun instance-filters (cluster extra node-list instance-type start end)
  (when (or start end) (acct-window start end))
  (when (and node-list (not (and (stringp node-list) (plusp (length node-list)))))
    (invalid "Expected a nonempty ranged node list."))
  (list :cluster (acct-names cluster) :extra (instance-extra-csv extra) :node-list node-list
        :instance-type (acct-names instance-type) :time-start start :time-end end))

(define-domain-operation "instances" "get" :read
    (session &key ids cluster extra node-list instance-type start end)
  "Fetch accounting records by instance ID."
  (:required (:ids))
  (let ((filters (instance-filters cluster extra node-list instance-type start end)))
    (batch (mapcar #'acct-name (selection ids))
           (lambda (id)
             (apply #'request session #'slurm:slurmdb-v0044-get-instance :instance-id id filters)))))

(define-domain-operation "instances" "list" :read
    (session &key cluster extra node-list instance-type instance-id start end)
  "List instance records, optionally within a Unix time window."
  (apply #'request session #'slurm:slurmdb-v0044-get-instances :instance-id (acct-names instance-id)
         (instance-filters cluster extra node-list instance-type start end)))

(define-domain-operation "instances" "history" :read
    (session &key cluster extra node-list instance-type instance-id start end)
  "Query instance records within a Unix time window."
  (:required (:start :end))
  (acct-window start end)
  (instances-list session :cluster cluster :extra extra :node-list node-list :instance-type instance-type
                  :instance-id instance-id :start start :end end))

(defun instance-duration (record)
  (let* ((time (field record "time")) (start (field time "time_start"))
         (end (field time "time_end")))
    (and (integerp start) (integerp end) (< 0 start) (<= start end) (- end start))))

(define-domain-operation "instances" "summary" :read
    (session &key cluster extra node-list instance-type instance-id start end)
  "Count instance records and sum known lifetimes in seconds."
  (:required (:start :end))
  (let* ((records (items (instances-history session :cluster cluster :extra extra :node-list node-list
                                           :instance-type instance-type :instance-id instance-id
                                           :start start :end end) :instances))
         (durations (remove nil (map 'list #'instance-duration records))))
    (object "source" "accounting_instance_records" "record_count" (length records)
            "complete_lifetimes" (length durations)
            "missing_lifetimes" (- (length records) (length durations))
            "recorded_lifetime_seconds" (when durations (reduce #'+ durations)))))


(define-domain-operation "accounting" "export" :read (session)
  "Export accounting configuration collections."
  (request session #'slurm:slurmdb-v0044-get-config))

(define-domain-operation "accounting" "import" :admin (session &key config)
  "Load explicitly selected accounting configuration collections."
  (:required (:config))
  (unless (and (hash-table-p config) (plusp (hash-table-count config)))
    (invalid "Select nonempty configuration collections to import."))
  (maphash (lambda (key value)
             (unless (and (member key '("accounts" "associations" "clusters" "qos" "tres"
                                         "users" "wckeys") :test #'equal)
                          (array-p value) (plusp (length value)) (every #'hash-table-p value))
               (invalid "Expected nonempty configuration collections without envelope or instance data.")))
           config)
  (request session #'slurm:slurmdb-v0044-post-config :body config))

(defun acct-job-id (id)
  ;; The path parameter is a string. Accept a positive base ID and optionally
  ;; a single array task or heterogeneous component (including offset zero).
  (if (integerp id) (acct-positive-id id)
      (let ((separator (position-if (lambda (c) (find c "_+")) id)))
        (unless (and (job-decimal-p id 0 (or separator (length id)))
                     (find-if-not (lambda (c) (char= c #\0)) id :end separator)
                     (or (null separator) (job-decimal-p id (1+ separator))))
          (invalid "Expected a positive job ID, optionally with _task or +component."))
        id)))

(define-domain-operation "accounting" "job_usage" :read (session &key ids)
  "Retrieve accounting job envelopes, including any reported steps and CPU time."
  (:required (:ids))
  (batch (mapcar #'acct-job-id (selection ids))
         (lambda (id) (request session #'slurm:slurmdb-v0044-get-job id))))

(defun acct-job-time (record key) (field (field record "time") key))

(defun acct-no-val (value)
  (when (and (member (field value "set") (list t slurm:json-true))
             (not (member (field value "infinite") (list t slurm:json-true))))
    (let ((number (field value "number")))
      (and (typep number '(integer 0)) number))))

(defun acct-job-identity (job)
  (let ((cluster (field job "cluster")) (id (field job "job_id")))
    (unless (and (stringp cluster) (plusp (length cluster)) (integerp id) (plusp id))
      (error 'invalid-data :detail "Accounting job lacks a recorded cluster or job ID."))
    (list cluster id (acct-no-val (field (field job "array") "task_id"))
          (acct-no-val (field (field job "het") "job_offset")))))

(defun acct-job-newer-p (candidate prior)
  (loop for key in '("submission" "start" "end")
        for a = (or (acct-job-time candidate key) 0) for b = (or (acct-job-time prior key) 0)
        unless (= a b) return (> a b)))

(defun acct-array-placeholder-p (job)
  (let* ((array (field job "array")) (task (field array "task")))
    (and (stringp task) (plusp (length task)) (not (acct-no-val (field array "task_id"))))))

(defun acct-job-cohort (session start end user account partition qos cluster wckey)
  (acct-window start end)
  (let* ((reply (request session #'slurm:slurmdb-v0044-get-jobs
                         :start-time start :end-time end :skip-steps ""
                         :disable-truncate-usage-time "" :users (acct-names user)
                         :account (acct-names account) :partition (acct-names partition)
                         :qos (acct-names qos) :cluster (acct-names cluster) :wckey (acct-names wckey)))
         (seen (make-hash-table :test #'equal)) (order nil) (duplicates 0) (excluded 0))
    (loop for job across (items reply :jobs)
          for began = (acct-job-time job "start") do
      (cond ((or (not (and (integerp began) (<= start began) (< began end)))
                 (acct-array-placeholder-p job)) (incf excluded))
            (t (let* ((key (acct-job-identity job)) (prior (gethash key seen)))
                 (if prior
                     (progn (incf duplicates)
                            (when (acct-job-newer-p job prior) (setf (gethash key seen) job)))
                     (setf (gethash key seen) job order (cons key order)))))))
    (values (mapcar (lambda (key) (gethash key seen)) (nreverse order)) duplicates excluded)))

(defun acct-cpu-seconds (job)
  (let* ((total (acct-job-time job "total")) (seconds (field total "seconds"))
         (micros (field total "microseconds")))
    (when (and (typep seconds '(integer 0)) (typep micros '(integer 0 999999)))
      (+ seconds (/ micros 1000000)))))

(defun acct-allocated-cpus (job)
  (let* ((resources (items (field job "tres") :allocated))
         (cpus (filter-items resources (lambda (r) (equal "cpu" (field r "type"))))))
    (when (= 1 (length cpus))
      (let ((count (field (aref cpus 0) "count")))
        (and (typep count '(integer 1)) count)))))

(defun acct-job-measurement (job metric end)
  (let* ((start (acct-job-time job "start")) (finish (acct-job-time job "end"))
         (elapsed (acct-job-time job "elapsed"))
         (complete (and (integerp finish) (<= start finish end))))
    (ecase metric
      (:job-count 1)
      (:wait-seconds (let ((eligible (acct-job-time job "eligible")))
                       (and (integerp eligible) (< 0 eligible) (<= eligible start) (- start eligible))))
      (:run-seconds (and complete (typep elapsed '(integer 0)) elapsed))
      (:cpu-hours (let ((cpu (and complete (acct-cpu-seconds job)))) (when cpu (/ cpu 3600))))
      (:cpu-efficiency
       (let ((cpu (and complete (acct-cpu-seconds job))) (count (acct-allocated-cpus job)))
         (when (and cpu (typep elapsed '(integer 1)) count) (/ cpu (* count elapsed))))))))

(defparameter *acct-metrics* '(:job-count :cpu-hours :wait-seconds :run-seconds :cpu-efficiency))
(defparameter *acct-dimensions* '(:user :account :partition :qos :cluster :wckey))
(defparameter *acct-aggregations* '(:sum :mean :min :max :count :percentile))
(defparameter *acct-time-choices*
  (list :group-by *acct-dimensions* :aggregation *acct-aggregations*))
(defparameter *acct-query-choices*
  (list* :measurement *acct-metrics* *acct-time-choices*))

(defun acct-key-string (keyword) (string-downcase (symbol-name keyword)))

(defun acct-metric (measurement)
  (or (and (or (stringp measurement) (keywordp measurement))
           (find (substitute #\- #\_ (string measurement)) *acct-metrics*
                 :test #'string-equal :key #'symbol-name))
      (unsupported "v0.0.44 has no reliable job-record measurement of this kind. Supported: job-count, cpu-hours, wait-seconds, run-seconds, cpu-efficiency.")))

(defun acct-stat (numbers aggregation percentile)
  (if (eq aggregation :count) (length numbers)
      (when numbers
        (let ((result
                (ecase aggregation
                  (:sum (reduce #'+ numbers)) (:mean (/ (reduce #'+ numbers) (length numbers)))
                  (:min (reduce #'min numbers)) (:max (reduce #'max numbers))
                  (:percentile
                   (nth (max 0 (1- (ceiling (* percentile (length numbers)) 100)))
                        (sort (copy-list numbers) #'<))))))
          (if (integerp result) result (float result 1d0))))))

(defun acct-group-dimensions (group-by)
  (let* ((args (cond ((null group-by) nil) ((array-p group-by) (coerce group-by 'list))
                     ((proper-list-p group-by) group-by) (t (list group-by))))
         (keys (mapcar (lambda (x) (choice x *acct-dimensions*)) args)))
    (unless (= (length keys) (length (remove-duplicates keys)))
      (invalid "Grouping dimensions must be unique."))
    keys))

(defun acct-group-field (job dim)
  (if (eq dim :wckey) (field (field job "wckey") "wckey") (field job dim)))

(defun acct-quantify (session start end user account partition qos cluster wckey
                      measurement group-by aggregation percentile &optional bucket-seconds)
  (let ((metric (acct-metric measurement)) (dimensions (acct-group-dimensions group-by))
        (aggregation (choice aggregation *acct-aggregations*)))
    (when (and (eq aggregation :percentile) (not (typep percentile '(integer 0 100))))
      (invalid "Percentile aggregation requires an integer percentile from 0 to 100."))
    (multiple-value-bind (jobs duplicates excluded)
        (acct-job-cohort session start end user account partition qos cluster wckey)
      (let ((groups (make-hash-table :test #'equal)) (order nil))
        (unless (or dimensions bucket-seconds)
          (setf (gethash '(nil) groups) (cons 0 nil) order (list '(nil))))
        (dolist (job jobs)
          (let* ((bucket (when bucket-seconds
                           (+ start (* bucket-seconds (floor (- (acct-job-time job "start") start)
                                                            bucket-seconds)))))
                 (key (cons bucket (mapcar (lambda (dim) (acct-group-field job dim)) dimensions)))
                 (group (or (gethash key groups)
                            (progn (push key order) (setf (gethash key groups) (cons 0 nil)))))
                 (value (acct-job-measurement job metric end)))
            (incf (car group))
            (when value (push value (cdr group)))))
        (setf order (nreverse order))
        (when bucket-seconds (setf order (stable-sort order #'< :key #'car)))
        (object "source" "job_records" "cohort" "jobs_started_in_window"
                "interval_start" start "interval_end" end "time_bucket_basis" (when bucket-seconds "job_start")
                "measurement" (acct-key-string metric) "aggregation" (acct-key-string aggregation)
                "duplicate_records_ignored" duplicates "records_outside_cohort" excluded
                "groups"
                (map 'vector
                     (lambda (key)
                       (destructuring-bind (count &rest numbers) (gethash key groups)
                         (object "bucket_start" (car key)
                                 "dimensions" (apply #'object
                                                     (loop for dim in dimensions for value in (cdr key)
                                                           append (list (acct-key-string dim) value)))
                                 "job_count" count "sample_count" (length numbers)
                                 "missing_samples" (- count (length numbers))
                                 "value" (acct-stat numbers aggregation percentile))))
                     order))))))

(define-domain-operation "accounting" "usage" :read
    (session &key start end user account partition qos cluster wckey
                  (measurement :cpu-hours) group-by (aggregation :sum) percentile)
  "Measure jobs starting in [START, END).
CPU hours use full recorded CPU time only for jobs ending by END."
  (:required (:start :end) :choices *acct-query-choices*)
  (acct-quantify session start end user account partition qos cluster wckey
                 measurement group-by aggregation percentile))

(define-domain-operation "accounting" "aggregate" :read
    (session &key start end user account partition qos cluster wckey
                  (measurement :job-count) group-by (aggregation :sum) percentile)
  "Aggregate a job measurement by selected dimensions."
  (:required (:start :end) :choices *acct-query-choices*)
  (acct-quantify session start end user account partition qos cluster wckey
                 measurement group-by aggregation percentile))

(define-domain-operation "accounting" "efficiency" :read
    (session &key start end user account partition qos cluster wckey group-by)
  "Mean of per-job CPU-time / (allocated CPUs * elapsed seconds), as a fraction."
  (:required (:start :end) :choices (list :group-by *acct-dimensions*))
  (acct-quantify session start end user account partition qos cluster wckey
                 :cpu-efficiency group-by :mean nil))

(define-domain-operation "accounting" "wait_times" :read
    (session &key start end user account partition qos cluster wckey group-by (aggregation :mean) percentile)
  "Measure seconds from recorded eligibility to start."
  (:required (:start :end) :choices *acct-time-choices*)
  (acct-quantify session start end user account partition qos cluster wckey
                 :wait-seconds group-by aggregation percentile))

(define-domain-operation "accounting" "run_times" :read
    (session &key start end user account partition qos cluster wckey group-by (aggregation :mean) percentile)
  "Summarize recorded job run times in seconds."
  (:required (:start :end) :choices *acct-time-choices*)
  (acct-quantify session start end user account partition qos cluster wckey
                 :run-seconds group-by aggregation percentile))

(define-domain-operation "accounting" "timeseries" :read
    (session &key start end user account partition qos cluster wckey bucket-seconds
                  (measurement :job-count) group-by (aggregation :sum) percentile)
  "Group observed samples by job start, not interval consumption. Empty buckets are omitted."
  (:required (:start :end :bucket-seconds) :choices *acct-query-choices*)
  (unless (typep bucket-seconds '(integer 1)) (invalid "BUCKET-SECONDS must be a positive integer."))
  (acct-quantify session start end user account partition qos cluster wckey
                 measurement group-by aggregation percentile bucket-seconds))

(define-domain-operation "accounting" "outcomes" :read
    (session &key start end user account partition qos cluster wckey)
  "Count recorded state vectors and exit statuses for the job-start cohort."
  (:required (:start :end))
  (multiple-value-bind (jobs duplicates excluded)
      (acct-job-cohort session start end user account partition qos cluster wckey)
    (let ((counts (make-hash-table :test #'equal)) (keys nil))
      (dolist (job jobs)
        (let* ((exit (field job "exit_code"))
               (key (list (coerce (items (field job "state") :current) 'list)
                          (coerce (items exit :status) 'list)
                          (acct-no-val (field exit "return_code"))
                          (acct-no-val (field (field exit "signal") "id")))))
          (unless (gethash key counts) (push key keys))
          (incf (gethash key counts 0))))
      (object "source" "job_records" "cohort" "jobs_started_in_window" "job_count" (length jobs)
              "duplicate_records_ignored" duplicates "records_outside_cohort" excluded
              "outcomes"
              (map 'vector (lambda (key)
                             (destructuring-bind (state status code signal) key
                               (object "states" (coerce state 'vector) "exit_status" (coerce status 'vector)
                                       "return_code" code "signal_id" signal "count" (gethash key counts))))
                   (nreverse keys))))))