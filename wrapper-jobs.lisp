(in-package #:slurm-wrapper)

(defun job-id-text (id)
  (etypecase id (string id) (integer (format nil "~D" id))))

(defun job-csv (values)
  (format nil "~{~A~^,~}" values))

(defun job-state-list (record)
  (or (field record :job-state)
      (let ((state (field record :state)))
        (if (hash-table-p state) (field state :current) state))))

(defun job-token (value)
  (etypecase value (string value) (symbol (symbol-name value))))

(defun job-state-matches-p (record states)
  (let ((actual (job-state-list record)))
    (cond ((stringp actual) (member actual states :test #'string-equal))
          ((typep actual 'sequence)
           (some (lambda (state) (member state states :test #'string-equal)) actual)))))

(defun job-query-states (state)
  (when state
    (let ((states (cond ((or (keywordp state) (stringp state)) (list state))
                        ((array-p state) (coerce state 'list))
                        ((proper-list-p state) state))))
      (unless (and states (every (lambda (item)
                                   (and (or (stringp item) (keywordp item))
                                        (plusp (length (job-token item)))
                                        (every (lambda (c) (or (alpha-char-p c) (find c "_-")))
                                               (job-token item)))) states))
        (invalid "Expected one or more individual job state names."))
      (mapcar (lambda (item) (string-upcase (substitute #\_ #\- (job-token item)))) states))))

(defun job-retrieved-at ()
  ;; A Unix timestamp, like the generated controller/accounting timestamps.
  (- (get-universal-time) 2208988800))

(defun job-snapshot (source model key &optional (records (items model key)))
  (object "source" (string-downcase source) "retrieved_at" (job-retrieved-at)
          "last_update" (field model :last-update) "last_backfill" (field model :last-backfill)
          "records" records "warnings" (field model :warnings)))

(defun job-observations (names function)
  ;; Catch failures per observation, rather than silently substituting one
  ;; information source for another. Individual conditions remain inspectable.
  (let ((result (object)))
    (map nil (lambda (part) (setf (gethash (outcome-item part) result) part))
         (batch names function))
    result))

(defparameter *job-query-flags* '(:all :detail :mixed :local :sibling :federation :future))

(defun job-live-flags (source updated-since flags)
  (when (and (eq source :accounting) (or updated-since flags))
    (unsupported "UPDATED-SINCE and FLAGS apply only to controller queries."))
  (when (and updated-since (not (typep updated-since '(integer 0))))
    (invalid "UPDATED-SINCE must be a nonnegative Unix timestamp."))
  (when flags (symbol-name (choice flags *job-query-flags*))))

(defun job-get-model (session id source &optional updated-since flags)
  (ecase source
    (:live (request session #'slurm:slurm-v0044-get-job id :update-time updated-since :flags flags))
    (:accounting (request session #'slurm:slurmdb-v0044-get-job id))))

(defparameter *job-sources* '(:live :accounting :combined))

(define-domain-operation "jobs" "get" :read (session &key ids (source :live) updated-since flags)
  "Get per-ID snapshots. UPDATED-SINCE and FLAGS apply to live records only."
  (:required (:ids) :choices (list :source *job-sources* :flags *job-query-flags*))
  (let* ((source (choice source *job-sources*))
         (flags (job-live-flags source updated-since flags)))
    (batch (selection ids)
           (lambda (id)
             (flet ((read-one (kind)
                      (job-snapshot kind (job-get-model session id kind updated-since flags) :jobs)))
               (if (eq source :combined)
                   (job-observations '("live" "accounting")
                                     (lambda (kind) (read-one (choice kind '(:live :accounting)))))
                   (read-one source)))))))

(defun job-decimal-p (text &optional (start 0) (end (length text)))
  (and (< start end)
       (loop for i from start below end always (find (char text i) "0123456789"))))

(defun job-hostlist-parts (text)
  ;; Split the allocated hostlist without expanding ranges.
  (loop with in-brackets = nil with start = 0
        for c across text for i from 0
        when (char= c #\[) do (setf in-brackets t)
        when (char= c #\]) do (setf in-brackets nil)
        when (and (char= c #\,) (not in-brackets))
          collect (subseq text start i) into parts and do (setf start (1+ i))
        finally (return (nconc parts (list (subseq text start))))))

(defun job-host-pattern-matches-p (pattern host)
  (labels ((walk (i j)
             (cond
               ((= i (length pattern)) (= j (length host)))
               ((char= (char pattern i) #\[)
                (let ((close (position #\] pattern :start (1+ i))))
                  (and close
                       (some (lambda (entry)
                               (let ((dash (position #\- entry)))
                                 (if dash
                                     (and (job-decimal-p entry 0 dash)
                                          (job-decimal-p entry (1+ dash))
                                          (let* ((start (subseq entry 0 dash))
                                                 (end (subseq entry (1+ dash)))
                                                 (min (parse-integer start))
                                                 (max (parse-integer end))
                                                 (padding (if (char= #\0 (char start 0)) dash 1)))
                                            (loop for k from (+ j padding)
                                                    to (min (length host) (+ j (length end)))
                                                  thereis (and (job-decimal-p host j k)
                                                               (or (= (- k j) padding)
                                                                   (char/= #\0 (char host j)))
                                                               (<= min (parse-integer host :start j :end k) max)
                                                               (walk (1+ close) k)))))
                                     (and (job-decimal-p entry) (<= (+ j (length entry)) (length host))
                                          (string= entry host :start2 j :end2 (+ j (length entry)))
                                          (walk (1+ close) (+ j (length entry)))))))
                             (job-hostlist-parts (subseq pattern (1+ i) close))))))
               (t (and (< j (length host)) (char= (char pattern i) (char host j))
                       (walk (1+ i) (1+ j)))))))
    (walk 0 0)))

(defun job-matches-node-p (record node)
  (let ((nodes (field record :nodes)))
    (and (stringp nodes)
         (some (lambda (pattern) (job-host-pattern-matches-p pattern node))
               (job-hostlist-parts nodes)))))

(defun job-query-text (value)
  (when (and value (not (and (stringp value) (find-if-not (lambda (c) (<= (char-code c) 32)) value))))
    (invalid "Expected nonblank job query text."))
  value)

;; Additional SlurmDB selectors. Omit the ignored FORMAT and the sensitive
;; SHOW_BATCH_SCRIPT and SHOW_JOB_ENVIRONMENT options.
(defparameter *job-accounting-filters*
  '(:association :constraints :exit-code :groups :reason :reservation :reservation-id :step :wckey))

(defparameter *job-accounting-flags*
  '(:scheduler-unset :scheduled-on-submit :scheduled-by-main :scheduled-by-backfill
    :job-started :job-altered :show-duplicates :skip-steps :disable-truncate-usage-time
    :whole-hetjob :disable-whole-hetjob :disable-wait-for-result :usage-time-as-submit-time))

(defun job-accounting-arguments (options)
  (when options
    (unless (hash-table-p options) (invalid "ACCOUNTING-OPTIONS must be an object."))
    (loop for key being the hash-keys of options using (hash-value value)
          for flag = (find key *job-accounting-flags* :key #'wire-name :test #'equal)
          for filter = (find key *job-accounting-filters* :key #'wire-name :test #'equal)
          append (cond (flag (list flag (query-flag value)))
                       (filter
                        (unless value (invalid "Missing accounting filter value."))
                        (list filter (if (typep value '(integer 0)) value (job-query-text value))))
                       (t (invalid (format nil "Unsupported accounting option ~S." key)))))))

(defun job-list-model (session kind user account partition state qos node name cluster
                       updated-since start-time end-time flags accounting-arguments)
  (let ((states (job-query-states state)))
    (mapc #'job-query-text (list user account partition qos node name cluster))
    (ecase kind
      (:live
       (let ((model (request session #'slurm:slurm-v0044-get-jobs :update-time updated-since :flags flags)))
         (values model
                 (filter-items
                  (items model :jobs)
                  (lambda (record)
                    (and (or (not user) (equal user (field record :user-name)))
                         (or (not account) (equal account (field record :account)))
                         (or (not partition) (equal partition (field record :partition)))
                         (or (not states) (job-state-matches-p record states))
                         (or (not qos) (equal qos (field record :qos)))
                         (or (not node) (job-matches-node-p record node))
                         (or (not name) (equal name (field record :name)))
                         (or (not cluster) (equal cluster (field record :cluster)))))))))
      (:accounting
       (let ((model (apply #'request session #'slurm:slurmdb-v0044-get-jobs
                           :users user :account account :partition partition
                           :state (and states (job-csv states)) :qos qos :node node
                           :job-name name :cluster cluster :start-time start-time :end-time end-time
                           accounting-arguments)))
         (values model (items model :jobs)))))))

(defun job-check-interval (start end &optional required)
  (when (or required start end)
    (unless (and (typep start '(integer 0)) (typep end '(integer 0)) (< start end))
      (invalid "Provide a job interval with increasing Unix start and end timestamps."))))

(define-domain-operation "jobs" "list" :read
    (session &key (source :live) user account partition state qos node name cluster updated-since
              start-time end-time flags accounting-options)
  "List records by source. Use FLAGS for live queries and ACCOUNTING-OPTIONS for extra SlurmDB filters.
Live criteria are exact local filters, except for UPDATED-SINCE and FLAGS; NODE is a single hostname for live queries.
ACCOUNTING-OPTIONS accepts native filter names and boolean switches. Combined queries return separate outcomes."
  (:choices (list :source *job-sources* :flags *job-query-flags*))
  (let* ((kind (choice source *job-sources*))
         (flags (job-live-flags kind updated-since flags))
         (arguments (job-accounting-arguments accounting-options)))
    (job-check-interval start-time end-time)
    (when (and (eq kind :live) (or start-time accounting-options))
      (unsupported "Historical intervals and ACCOUNTING-OPTIONS apply only to accounting queries."))
    (flet ((query (kind)
             (job-list-model session kind user account partition state qos node name cluster
                            updated-since start-time end-time flags arguments)))
      (if (eq kind :combined)
          (job-observations '("live" "accounting")
                            (lambda (source)
                              (let ((kind (choice source '(:live :accounting))))
                                (multiple-value-bind (model records) (query kind)
                                  (job-snapshot kind model :jobs records)))))
          (nth-value 1 (query kind))))))

(defun job-states-model (session ids &optional timeout)
  (request session #'slurm:slurm-v0044-get-jobs-state
           :job-id (and ids (job-csv (mapcar #'job-id-text ids))) :request-timeout timeout))

(defun job-state-ids (ids)
  (let ((selection (selection ids)))
    (dolist (id selection)
      (when (find #\, (job-id-text id)) (invalid "Use separate IDs, not a CSV selector.")))
    selection))

(define-domain-operation "jobs" "states" :read (session &key ids)
  "Query the controller's state-only endpoint, optionally with explicit IDs."
  (items (job-states-model session (and ids (job-state-ids ids))) :jobs))

(define-domain-operation "jobs" "history" :read
    (session &key start-time end-time user account partition state qos node name cluster accounting-options)
  "Query accounting with a required increasing interval in Unix seconds."
  (:required (:start-time :end-time))
  (job-check-interval start-time end-time t)
  (jobs-list session :source :accounting :start-time start-time :end-time end-time
             :user user :account account :partition partition :state state :qos qos
             :node node :name name :cluster cluster :accounting-options accounting-options))

(defun job-steps-records (records)
  ;; Preserve the parent record's identity when one ID matches multiple records.
  (map 'vector (lambda (record)
                 (object "job_id" (field record :job-id) "cluster" (field record :cluster)
                         "array" (field record :array) "het" (field record :het)
                         "steps" (items record :steps))) records))

(define-domain-operation "jobs" "steps" :read (session &key ids)
  "Extract steps from accounting responses, grouped by their parent records."
  (:required (:ids))
  (batch (selection ids)
         (lambda (id)
           (let ((model (job-get-model session id :accounting)))
             (job-snapshot :accounting model :jobs (job-steps-records (items model :jobs)))))))

(defun job-layout (session id)
  (job-snapshot :live (request session #'slurm:slurm-v0044-get-resources id) :nodes))

(define-domain-operation "jobs" "allocation" :read (session &key ids)
  "Return per-ID snapshots of controller resource layouts."
  (:required (:ids))
  (batch (selection ids) (lambda (id) (job-layout session id))))

(define-domain-operation "jobs" "details" :read (session &key ids)
  "Return independent live, accounting and allocation outcomes.
Accounting steps use the same historical observation."
  (:required (:ids))
  (batch (selection ids)
         (lambda (id)
           (job-observations
            '("live" "accounting" "allocation")
            (lambda (part)
              (ecase (choice part '(:live :accounting :allocation))
                (:live (job-snapshot :live (job-get-model session id :live) :jobs))
                (:allocation (job-layout session id))
                (:accounting
                 (let ((snapshot (job-snapshot :accounting (job-get-model session id :accounting) :jobs)))
                   (setf (gethash "steps" snapshot) (job-steps-records (gethash "records" snapshot)))
                   snapshot))))))))

(defun job-dependency-ids (expression)
  ;; Preserve the expression verbatim. Extract only simple, controller-local
  ;; job IDs from recognized Slurm dependency clauses; do not guess an ID
  ;; for singleton, foreign clusters, wildcards, or status annotations.
  (remove-duplicates
   (loop with end = (length expression)
         for from = 0 then (1+ next)
         for next = (position-if (lambda (c) (find c ",?")) expression :start from)
         for limit = (or next end)
         for colon = (position #\: expression :start from :end limit)
         when (and colon
                   (member (subseq expression from colon)
                           '("after" "afterany" "afterburstbuffer" "aftercorr" "afternotok" "afterok" "expand")
                           :test #'string-equal))
           append (loop for item = (1+ colon) then (1+ stop)
                        for stop = (position #\: expression :start item :end limit)
                        for last = (or stop limit)
                        for delay = (and (string-equal "after" expression :start2 from :end2 colon)
                                         (position #\+ expression :start item :end last))
                        for id = (subseq expression item (or delay last))
                        when (and (job-explicit-id-p id nil)
                                  (or (not delay) (job-decimal-p expression (1+ delay) last)))
                          collect id
                        while stop)
         while next)
   :test #'equal :from-end t))

(define-domain-operation "jobs" "dependencies" :read (session &key ids resolve)
  "Inspect controller dependency expressions and optionally query their direct local job references.
Resolution is bounded to 100 unique references per record."
  (:required (:ids))
  (unless (member resolve (list nil t slurm:json-true slurm:json-false))
    (invalid "RESOLVE must be a boolean."))
  (batch (selection ids)
         (lambda (id)
           (let* ((snapshot (job-snapshot :live (job-get-model session id :live) :jobs))
                  (dependencies
                    (map 'vector (lambda (record)
                                   (let* ((expression (field record :dependency))
                                          (refs (and (stringp expression) (job-dependency-ids expression)))
                                          (result (object "job_id" (field record :job-id)
                                                          "expression" expression
                                                          "references" (coerce refs 'vector))))
                                     (when (and (member resolve (list t slurm:json-true)) refs)
                                       (when (> (length refs) 100)
                                         (unsupported "Dependency resolution exceeds 100 references."))
                                       (setf (gethash "resolved" result) (jobs-get session :ids refs)))
                                     result))
                         (gethash "records" snapshot))))
             (setf (gethash "dependencies" snapshot) dependencies)
             snapshot))))

(defun job-pending-category (reason)
  (cond ((not (stringp reason)) "unknown")
        ((member reason '("Dependency" "DependencyNeverSatisfied") :test #'string-equal) "dependency")
        ((member reason '("JobHeldUser" "JobHeldAdmin" "JobHeld") :test #'string-equal) "hold")
        ((member reason '("Resources" "ReqNodeNotAvail" "BadConstraints" "Licenses") :test #'string-equal)
         "resources")
        ((member reason '("Priority" "BeginTime" "Reservation") :test #'string-equal) "scheduling")
        ((or (eql 0 (search "Assoc" reason :test #'char-equal))
             (eql 0 (search "QOS" reason :test #'char-equal))) "policy")
        (t "other")))

(define-domain-operation "jobs" "pending_reasons" :read (session &key user account partition qos)
  "List pending records with the original controller reason and a coarse category."
  (map 'vector (lambda (record)
                 (let ((reason (field record :state-reason)))
                   (object "job" record "reason" reason "category" (job-pending-category reason))))
       (jobs-list session :user user :account account :partition partition :state "PENDING" :qos qos)))

(define-domain-operation "jobs" "wait" :read (session &key ids state (timeout 60) (poll-interval 2))
  "Poll the native state endpoint until every explicit ID matches or the timeout expires.
A missing record is not a terminal state."
  (:required (:ids :state))
  (unless (and (realp timeout) (<= 0 timeout 86400) (realp poll-interval) (<= 1/100 poll-interval 86400))
    (invalid "Wait timeout must be 0 to 86400 seconds; poll interval must be 0.01 to 86400 seconds."))
  (let* ((ids (job-state-ids ids))
         (states (or (job-query-states state) (invalid "A target state is required.")))
         (deadline (+ (get-internal-real-time) (* timeout internal-time-units-per-second)))
         (records #()))
    (loop for remaining = (/ (- deadline (get-internal-real-time)) internal-time-units-per-second)
          when (<= remaining 0)
            return (object "status" "timeout" "records" records)
          do (setf records (items (job-states-model session ids (coerce remaining 'double-float)) :jobs))
             (when (every (lambda (id)
                            (some (lambda (record)
                                     (and (or (equal (job-id-text id) (job-record-id record))
                                              (let ((raw (field record :job-id)))
                                                (and (typep raw '(or string integer))
                                                     (equal (job-id-text id) (job-id-text raw)))))
                                          (job-state-matches-p record states))) records)) ids)
               (return (object "status" "matched" "records" records)))
             (let ((delay (min poll-interval (/ (- deadline (get-internal-real-time))
                                               internal-time-units-per-second))))
               (when (> delay 0) (sleep delay))))))

(defparameter *job-summary-sources* '(:live :accounting))
(defparameter *job-summary-fields* '(:state :account :partition :user :qos :cluster))

(define-domain-operation "jobs" "summary" :read
    (session &key (source :live) (by :state) user account partition state qos node name cluster
              start-time end-time updated-since flags accounting-options)
  "Count records by dimension; multi-flag job states contribute to each reported state."
  (:choices (list :source *job-summary-sources* :by *job-summary-fields* :flags *job-query-flags*))
  (let* ((source (choice source *job-summary-sources*))
         (by (choice by *job-summary-fields*))
         (records (jobs-list session :source source :user user :account account :partition partition
                             :state state :qos qos :node node :name name :cluster cluster
                             :start-time start-time :end-time end-time :updated-since updated-since
                             :flags flags :accounting-options accounting-options))
         (counts (object)))
    (loop for record across records
          for key = (if (and (eq by :user) (eq source :live)) :user-name by)
          for values = (if (eq by :state) (job-state-list record) (field record key))
          do (dolist (value (cond ((stringp values) (list values))
                                 ((and (array-p values) (plusp (length values))) (coerce values 'list))
                                 (t '(nil))))
               (incf (gethash (if (and (stringp value) (plusp (length value))) value "unknown") counts 0))))
    (object "source" (string-downcase source) "by" (string-downcase by)
            "total" (length records) "counts" counts)))

(defun job-explicit-id-p (text &optional steps)
  ;; One controller selector, never a CSV, array range, or wildcard.
  (let* ((end (length text))
         (base (or (position-if-not (lambda (c) (find c "0123456789")) text) end))
         (dot (position #\. text :start base))
         (job-end (or dot end)))
    (flet ((uint32-component-p (start stop minimum)
             (and (<= 1 (- stop start) 10)
                  (or (= (- stop start) 1) (char/= #\0 (char text start)))
                  (job-decimal-p text start stop)
                  (<= minimum (parse-integer text :start start :end stop) 4294967293))))
      (and (uint32-component-p 0 base 1)
           (or (= base job-end)
               (and (find (char text base) "_+") (uint32-component-p (1+ base) job-end 0)))
           (or (not dot)
               (and steps
                    (or (uint32-component-p (1+ dot) end 0)
                        (member (subseq text (1+ dot)) '("batch" "extern" "interactive") :test #'equal))))))))

(defun job-number (record key)
  (let ((number (field record key)))
    (if (typep number '(or hash-table slurm:model))
        (and (member (field number :set) (list t slurm:json-true)) (field number :number))
        number)))

(defun job-record-id (record)
  (let ((id (field record :job-id))
        (array (job-number record :array-job-id))
        (task (job-number record :array-task-id))
        (het (job-number record :het-job-id))
        (offset (job-number record :het-job-offset)))
    (cond ((and (integerp array) (plusp array) (typep task '(integer 0))) (format nil "~D_~D" array task))
          ((and (integerp het) (plusp het) (typep offset '(integer 0))) (format nil "~D+~D" het offset))
          ((typep id '(or string integer)) (job-id-text id)))))

(defconstant +ordinary-job-limit+ 20)

(defun job-write-ids (ids &optional allow-step-p)
  (let ((selected (mapcar #'job-id-text (selection ids))))
    (unless (and (<= (length selected) +ordinary-job-limit+)
                 (every (lambda (id) (job-explicit-id-p id allow-step-p)) selected)
                 (= (length selected) (length (remove-duplicates selected :test #'equal))))
      (invalid (format nil "Select at most ~D distinct explicit controller job IDs without ranges or wildcards."
                       +ordinary-job-limit+)))
    selected))

(defun job-mutation-result (model key operation)
  (let ((errors
          (loop for item across (items model key)
                for detail = (field item :error)
                for number = (or (and (typep detail '(or hash-table slurm:model))
                                      (or (field detail :code) (field detail :error-number)))
                                 (field item :error-code))
                when (and (integerp number) (not (zerop number))) collect item)))
    (when errors
      (error 'slurm:api-error :operation operation :errors (coerce errors 'vector)
                             :warnings (field model :warnings) :response model)))
  model)

(define-domain-operation "jobs" "cancel" :write
    (session &key ids user account partition qos state name (max-matches +ordinary-job-limit+))
  "Cancel by explicit IDs or exact live criteria anchored by USER, ACCOUNT, or NAME.
Resolve to a capped set before sending any mutation."
  (unless (typep max-matches '(integer 1 20)) (invalid "MAX-MATCHES must be between 1 and 20."))
  (when (and ids (or user account partition qos state name))
    (invalid "Use explicit job IDs or cancellation criteria, not both."))
  (let ((selected
          (if ids
              (job-write-ids ids)
              (progn
                (unless (or user account name)
                  (invalid "Cancellation criteria require an exact user, account, or job name."))
                (let ((records (jobs-list session :user user :account account :partition partition
                                          :qos qos :state state :name name)))
                  (when (> (length records) max-matches)
                    (invalid "Cancellation matches more than MAX-MATCHES; no mutation was attempted."))
                  (when (some (lambda (record)
                                (let ((tasks (field record :array-task-string)))
                                  (and (stringp tasks) (plusp (length tasks))))) records)
                    (invalid "Cancellation criteria matched an array placeholder; supply explicit IDs."))
                  (and (plusp (length records)) (job-write-ids (map 'vector #'job-record-id records))))))))
    (when (> (length selected) max-matches)
      (invalid "Cancellation selects more than MAX-MATCHES; no mutation was attempted."))
    (if selected
        (batch selected (lambda (id)
                          (job-mutation-result (request session #'slurm:slurm-v0044-delete-job id)
                                               :status 'slurm:slurm-v0044-delete-job)))
        #())))

(define-domain-operation "jobs" "signal" :write (session &key ids signal)
  "Send a signal to explicit jobs or steps without selector flags."
  (:required (:ids :signal))
  (unless (typep signal '(or string (integer 1 64)))
    (invalid "Supply a signal number (1 to 64) or name."))
  (let ((signal (job-id-text signal)))
    (unless (and (<= 1 (length signal) 32) (alphanumericp (char signal 0))
                 (every (lambda (c) (find c "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+-")) signal))
      (invalid "Supply a signal number or name."))
    (batch (job-write-ids ids t)
           (lambda (id)
             (job-mutation-result (request session #'slurm:slurm-v0044-delete-job id :signal signal)
                                  :status 'slurm:slurm-v0044-delete-job)))))

(defun job-patch (session ids body)
  (batch (job-write-ids ids)
         (lambda (id)
           (job-mutation-result (request session #'slurm:slurm-v0044-post-job id :body body)
                                :results 'slurm:slurm-v0044-post-job))))

(define-domain-operation "jobs" "hold" :write (session &key ids)
  "Set the hold field on explicit jobs."
  (:required (:ids))
  (job-patch session ids (object "hold" slurm:json-true)))

(define-domain-operation "jobs" "release" :write (session &key ids)
  "Clear the hold field on explicit jobs."
  (:required (:ids))
  (job-patch session ids (object "hold" slurm:json-false)))

(defun job-checked-body (value &optional whitelist)
  (unless (and (hash-table-p value) (plusp (hash-table-count value)))
    (invalid "Expected a nonempty job specification object."))
  (maphash (lambda (key val)
             (declare (ignore val))
             (unless (and (stringp key) (or (null whitelist) (member key whitelist :test #'equal)))
               (invalid (format nil "Invalid or disallowed job property ~S." key)))) value)
  value)

(define-domain-operation "jobs" "update" :write (session &key ids changes)
  "Change explicitly whitelisted ordinary attributes. Times use Slurm's native units."
  (:required (:ids :changes))
  (job-patch session ids
             (job-checked-body changes '("name" "comment" "dependency" "begin_time" "time_limit" "mail_type" "mail_user"))))

;; Submit and allocate share the descriptor with privileged controller updates.
;; Admit ordinary job options explicitly. Review additions in CHECK-SUBMISSION-FIELDS.
(defparameter *job-submit-fields*
  '("account" "account_gather_frequency" "argv" "array" "batch_features" "begin_time"
    "comment" "constraints" "container" "container_id" "contiguous" "core_specification"
    "cpu_binding" "cpu_binding_flags" "cpu_frequency" "cpus_per_task" "cpus_per_tres"
    "current_working_directory" "deadline" "dependency" "distribution" "distribution_plane_size"
    "environment" "excluded_nodes" "extra" "hold" "immediate" "kill_on_node_fail"
    "kill_warning_delay" "kill_warning_signal" "licenses" "mail_type" "mail_user"
    "maximum_cpus" "maximum_nodes" "memory_binding" "memory_binding_type" "memory_per_cpu"
    "memory_per_node" "memory_per_tres" "minimum_boards_per_node" "minimum_cpus"
    "minimum_cpus_per_node" "minimum_nodes" "minimum_sockets_per_board" "name" "nodes"
    "ntasks_per_tres" "oom_kill_step" "open_mode" "overcommit" "partition" "prefer" "profile"
    "qos" "requeue" "required_nodes" "required_switches" "reservation" "segment_size" "shared"
    "sockets_per_node" "standard_error" "standard_input" "standard_output" "tasks"
    "tasks_per_board" "tasks_per_core" "tasks_per_node" "tasks_per_socket" "temporary_disk_per_node"
    "thread_specification" "threads_per_core" "time_limit" "time_minimum" "tres_bind" "tres_freq"
    "tres_per_job" "tres_per_node" "tres_per_socket" "tres_per_task" "wait_all_nodes"
    "wait_for_switch" "wckey"))

(defun job-submission-body (job components components-key &key script allow-script-p)
  (unless (if job (not components) components)
    (invalid "Supply exactly one JOB or COMPONENTS."))
  (let* ((fields (if allow-script-p (cons "script" *job-submit-fields*) *job-submit-fields*))
         (body (if job
                   (object "job" (job-checked-body job fields))
                   (progn
                      (unless (and (or (array-p components) (proper-list-p components))
                                   (<= 1 (length components) 20))
                        (invalid "Provide 1 to 20 heterogeneous job components."))
                     (object components-key
                             (map 'vector (lambda (part) (job-checked-body part fields)) components))))))
    (when script
      (unless (stringp script) (invalid "SCRIPT must be a string."))
      (setf (gethash "script" body) script))
    body))

(define-domain-operation "jobs" "submit" :write (session &key job components script)
  "Submit one job or 1 to 20 components. Use nodes for a count/range string and required_nodes for a host array. SCRIPT is passed as data."
  (request session #'slurm:slurm-v0044-post-job-submit
           :body (job-submission-body job components "jobs" :script script :allow-script-p t)))

(define-domain-operation "jobs" "allocate" :write (session &key job components)
  "Allocate resources for one job or 1 to 20 components. Use nodes for a count/range string and required_nodes for a host array."
  (request session #'slurm:slurm-v0044-post-job-allocate
           :body (job-submission-body job components "hetjob")))

(define-domain-operation "jobs" "set_priority" :admin (session &key ids priority)
  "Set an explicit scheduler priority. Use JOBS-HOLD to request zero (held)."
  (:required (:ids :priority))
  (unless (typep priority '(integer 1 4294967293)) (invalid "Expected a positive Slurm priority."))
  (job-patch session ids (object "priority" (object "set" slurm:json-true "number" priority))))

(define-domain-operation "jobs" "override" :admin (session &key ids changes)
  "Request a privileged controller update using the native description object."
  (:required (:ids :changes))
  (job-patch session ids (job-checked-body changes)))

(defun job-bulk-token-p (value)
  (and (stringp value) (identifier-p value) (some #'alphanumericp value)
       (not (find-if (lambda (c) (find c "*?")) value))
       (not (member value '("all" "any" "none" "(null)") :test #'string-equal))))

(defun job-bulk-scope-p (key value)
  (flet ((elements-p (predicate)
           (and (or (array-p value) (proper-list-p value)) (plusp (length value))
                (every predicate value))))
    (cond ((equal key "jobs") (elements-p (lambda (id) (and (stringp id) (job-explicit-id-p id t)))))
          ((equal key "job_state") (elements-p #'job-bulk-token-p))
          ((equal key "nodes")
           (elements-p (lambda (range)
                         (and (stringp range) (every #'job-bulk-token-p (job-hostlist-parts range))))))
          (t (and (job-bulk-token-p value) (not (find-if (lambda (c) (find c ",[]")) value)))))))

(define-domain-operation "jobs" "cancel_bulk" :admin (session &key criteria)
  "Use native bulk cancellation with explicit, non-wildcard selectors."
  (:required (:criteria))
  (let* ((scope '("account" "job_name" "job_state" "jobs" "nodes" "partition" "qos" "reservation"
                  "user_id" "user_name" "wckey"))
         (criteria (job-checked-body criteria (list* "flags" "signal" scope)))
         (scoped nil))
    (dolist (key scope)
      (multiple-value-bind (value present) (gethash key criteria)
        (when present
          (unless (job-bulk-scope-p key value)
            (invalid (format nil "Invalid or overly broad bulk cancellation selector ~A." key)))
          (setf scoped t))))
    (unless scoped (invalid "Bulk cancellation requires at least one explicit selector."))
    (job-mutation-result (request session #'slurm:slurm-v0044-delete-jobs :body criteria)
                         :status 'slurm:slurm-v0044-delete-jobs)))

(define-domain-operation "jobs" "correct_record" :admin (session &key ids changes)
  "Amend the selected accounting records with the native correction object."
  (:required (:ids :changes))
  (let ((changes (job-checked-body changes '("comment" "derived_exit_code" "extra" "tres" "wckey"))))
    (batch (selection ids)
           (lambda (id) (request session #'slurm:slurmdb-v0044-post-job id :body changes)))))
