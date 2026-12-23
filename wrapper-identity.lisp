;;;; Accounting identities and policy, using the v0.0.44 accounting API.
(in-package #:slurm-wrapper)

(defun identity-name (value)
  ;; The accounting API interprets commas in query parameters as lists.
  (unless (and (stringp value) (plusp (length value))
               (notany (lambda (ch) (or (find ch ",/") (< (char-code ch) 33)
                                        (= (char-code ch) 127))) value)
               (not (member value '("." "..") :test #'equal)))
    (invalid "Expected a single nonempty Slurm name."))
  value)

(defun identity-id (value)
  (unless (typep value '(integer 1 2147483647))
    (invalid "Expected a positive 32-bit Slurm ID."))
  value)

(defun identity-filter (value &optional (validate #'identity-name))
  "Encode one or more identifiers for a CSV query filter, never a path or mutation."
  (when value
    (format nil "~{~a~^,~}" (mapcar validate (selection value)))))

(defun identity-choice (value choices)
  (or (and (stringp value) (find value choices :test #'string-equal))
      (and (keywordp value) (find (symbol-name value) choices :test #'string-equal))
      (invalid (format nil "Expected one of ~{~a~^, ~}." choices))))

(defun identity-one (records)
  (unless (= (length records) 1)
    (error 'invalid-data :detail "Expected exactly one matching record."))
  (aref records 0))

(defun identity-named (records name &optional (key :name))
  (filter-items records (lambda (record) (equal name (field record key)))))

(defun identity-required-change (payload)
  (when (zerop (hash-table-count payload)) (invalid "Specify at least one change."))
  payload)

(defun identity-post (session route key record)
  (request session route :body (object key (vector record))))

(defun identity-user-post (session name &rest properties)
  (identity-post session #'slurm:slurmdb-v0044-post-users "users"
                 (apply #'object "name" (identity-name name) properties)))

(define-domain-operation "users" "get" :read (session &key names with-assocs with-coords with-wckeys with-deleted)
  "Retrieve users by name."
  (:required (:names))
  (batch (mapcar #'identity-name (selection names))
         (lambda (name)
           (identity-named (items (request session #'slurm:slurmdb-v0044-get-user name
                                           :with-assocs (query-flag with-assocs)
                                           :with-coords (query-flag with-coords)
                                           :with-wckeys (query-flag with-wckeys)
                                           :with-deleted (query-flag with-deleted)) :users)
                           name))))

(define-domain-operation "users" "list" :read
    (session &key admin-level default-account default-wckey with-assocs with-coords with-wckeys
                  with-deleted without-defaults)
  "Filter users by administration level, default account or workload key."
  (items (request session #'slurm:slurmdb-v0044-get-users :admin-level admin-level
                  :default-account default-account :default-wckey default-wckey
                  :with-assocs (query-flag with-assocs)
                  :with-coords (query-flag with-coords)
                  :with-wckeys (query-flag with-wckeys)
                  :with-deleted (query-flag with-deleted)
                  :without-defaults (query-flag without-defaults)) :users))

(define-domain-operation "users" "create" :write (session &key name default-account default-wckey)
  "Register a user with optional defaults."
  (:required (:name))
  (let ((defaults (object)))
    (when default-account (setf (gethash "account" defaults) (identity-name default-account)))
    (when default-wckey (setf (gethash "wckey" defaults) (identity-name default-wckey)))
    (if (zerop (hash-table-count defaults))
        (identity-user-post session name)
        (identity-user-post session name "default" defaults))))

(define-domain-operation "users" "set-defaults" :write (session &key name default-account default-wckey)
  "Change the default account or workload key."
  (:required (:name))
  (let ((defaults (object)))
    (when default-account (setf (gethash "account" defaults) (identity-name default-account)))
    (when default-wckey (setf (gethash "wckey" defaults) (identity-name default-wckey)))
    (identity-user-post session name "default" (identity-required-change defaults))))

(defun identity-association-condition (names clusters comment)
  ;; Only descriptive metadata belongs on ordinary conditional creates.
  (let ((conditions (object "accounts" (map 'vector #'identity-name (selection names))
                            "clusters" (map 'vector #'identity-name (selection clusters)))))
    (when comment
      (unless (stringp comment) (invalid "Expected an association comment string."))
      (setf (gethash "association" conditions) (object "comment" comment)))
    conditions))

(define-domain-operation "users" "create-with-associations" :write
    (session &key names accounts clusters partitions default-account default-wckey wckeys comment)
  "Register users and associate them with accounts on selected clusters."
  (:required (:names :accounts :clusters))
  (let ((conditions (identity-association-condition accounts clusters comment))
        (user (object)))
    (setf (gethash "users" conditions) (map 'vector #'identity-name (selection names)))
    (when wckeys
      (setf (gethash "wckeys" conditions) (map 'vector #'identity-name (selection wckeys))))
    (when partitions
      (setf (gethash "partitions" conditions) (map 'vector #'identity-name (selection partitions))))
    (when default-account (setf (gethash "defaultaccount" user) (identity-name default-account)))
    (when default-wckey (setf (gethash "defaultwckey" user) (identity-name default-wckey)))
    (request session #'slurm:slurmdb-v0044-post-users-association
             :body (object "user" user "association_condition" conditions))))

(defparameter *user-levels* '(:none :operator :administrator))

(define-domain-operation "users" "set-admin-level" :admin (session &key name level)
  "Set one user's administrative level."
  (:required (:name :level) :choices (list :level *user-levels*))
  (identity-user-post session name "administrator_level"
                      (vector (identity-choice level (mapcar #'string-capitalize *user-levels*)))))

(define-domain-operation "users" "rename" :admin (session &key name new-name)
  "Rename an accounting user."
  (:required (:name :new-name))
  (identity-user-post session new-name "old_name" (identity-name name)))

(define-domain-operation "users" "delete" :admin (session &key names)
  "Delete named accounting users."
  (:required (:names))
  (batch (mapcar #'identity-name (selection names))
         (lambda (name) (request session #'slurm:slurmdb-v0044-delete-user name))))

(defun identity-account-post (session name description organization &rest properties)
  (check-type description string)
  (check-type organization string)
  (identity-post session #'slurm:slurmdb-v0044-post-accounts "accounts"
                 (apply #'object "name" (identity-name name) "description" description
                        "organization" organization properties)))

(define-domain-operation "accounts" "get" :read (session &key names with-assocs with-coords with-deleted)
  "Retrieve account records by name."
  (:required (:names))
  (batch (mapcar #'identity-name (selection names))
         (lambda (name)
           (identity-named (items (request session #'slurm:slurmdb-v0044-get-account name
                                           :with-assocs (query-flag with-assocs)
                                           :with-coords (query-flag with-coords)
                                           :with-deleted (query-flag with-deleted)) :accounts)
                           name))))

(define-domain-operation "accounts" "list" :read (session &key description with-assocs with-coords with-deleted)
  "List accounts, optionally including associations or coordinators."
  (items (request session #'slurm:slurmdb-v0044-get-accounts :description description
                  :withassociations (query-flag with-assocs)
                  :withcoordinators (query-flag with-coords)
                  :deleted (query-flag with-deleted))
         :accounts))

(define-domain-operation "accounts" "create" :write (session &key name description organization)
  "Register an account with description and organization."
  (:required (:name :description :organization))
  (identity-account-post session name description organization))

(defun identity-account (session name &key with-coords)
  (identity-one (identity-named
                 (items (request session #'slurm:slurmdb-v0044-get-account (identity-name name)
                                  :with-coords (query-flag with-coords)) :accounts) name)))

(define-domain-operation "accounts" "update" :write (session &key name description organization)
  "Update account description or organization."
  (:required (:name))
  (unless (or description organization) (error "Specify a description or organization."))
  ;; The POST schema requires both fields. Preserve the undesignated field.
  (let ((existing (unless (and description organization) (identity-account session name))))
    (identity-account-post session name (or description (field existing :description))
                           (or organization (field existing :organization)))))

(define-domain-operation "accounts" "create-with-associations" :write
    (session &key names clusters description organization comment)
  "Create accounts with associations on selected clusters."
  (:required (:names :clusters :description :organization))
  (check-type description string)
  (check-type organization string)
  (request session #'slurm:slurmdb-v0044-post-accounts-association
           :body (object "account" (object "description" description "organization" organization)
                         "association_condition" (identity-association-condition names clusters comment))))

(define-domain-operation "accounts" "set-coordinators" :admin
    (session &key name (coordinators nil coordinators-p))
  "Replace account coordinators with an explicit list of names."
  (:required (:name :coordinators))
  (unless coordinators-p (invalid "Specify the desired coordinator names explicitly."))
  (let* ((coords (map 'vector (lambda (user) (object "name" user)) (identity-name-vector coordinators)))
         (existing (identity-account session name)))
    (identity-account-post session name (field existing :description) (field existing :organization)
                           "coordinators" coords)))

(define-domain-operation "accounts" "delete" :admin (session &key names)
  "Delete named accounts."
  (:required (:names))
  (batch (mapcar #'identity-name (selection names))
         (lambda (name) (request session #'slurm:slurmdb-v0044-delete-account name))))

(defun identity-association-rows (session &key cluster account user partition qos id default-qos parent-account
                                              include-usage usage-start usage-end local-limits raw-qos
                                              with-deleted only-defaults with-subaccounts exclude-parent)
  (items (request session #'slurm:slurmdb-v0044-get-associations
                  :cluster (identity-filter cluster) :account (identity-filter account)
                  :user (identity-filter user) :partition (identity-filter partition)
                  :qos (identity-filter qos) :id (identity-filter id #'identity-id)
                  :default-qos (identity-filter default-qos) :parent-account (identity-filter parent-account)
                  :include-deleted-associations (query-flag with-deleted)
                  :filter-to-only-defaults (query-flag only-defaults)
                  :include-sub-acct-information (query-flag with-subaccounts)
                  :exclude-parent-id-name (query-flag exclude-parent)
                  :include-usage (query-flag include-usage)
                  :usage-start usage-start :usage-end usage-end
                  :exclude-limits-from-parents (query-flag local-limits)
                  :include-the-raw-qos-or-delta-qos (query-flag raw-qos))
         :associations))

(defun identity-absent-name (value)
  (unless (or (null value) (equal value "")) value))

(defun identity-exact-associations (session cluster account user partition &key id local-limits raw-qos
                                                                           include-usage usage-start usage-end)
  (identity-name cluster)
  (when (or account (null id)) (identity-name account))
  (when id (identity-id id))
  (when user (identity-name user))
  (when partition (identity-name partition))
  (filter-items (identity-association-rows session :cluster cluster :account account
                                          :user user :partition partition :id id
                                          :local-limits local-limits :raw-qos raw-qos
                                          :include-usage include-usage :usage-start usage-start
                                          :usage-end usage-end)
                (lambda (row)
                  (and (equal cluster (field row :cluster))
                       (or (null id) (eql id (field row :id)))
                       (or (null account) (equal account (field row :account)))
                       (or (and id (null user))
                           (equal user (identity-absent-name (field row :user))))
                       (or (and id (null partition))
                           (equal partition (identity-absent-name (field row :partition))))))))

(define-domain-operation "associations" "list" :read
    (session &key cluster account user partition qos id default-qos parent-account
                  include-usage usage-start usage-end local-limits raw-qos
                  with-deleted only-defaults with-subaccounts exclude-parent)
  "List associations. Name and ID filters accept a single value or a selection."
  (identity-association-rows session :cluster cluster :account account :user user :partition partition
                             :qos qos :id id :default-qos default-qos :parent-account parent-account
                             :include-usage include-usage :usage-start usage-start :usage-end usage-end
                             :local-limits local-limits :raw-qos raw-qos :with-deleted with-deleted
                             :only-defaults only-defaults :with-subaccounts with-subaccounts
                             :exclude-parent exclude-parent))

(define-domain-operation "associations" "get" :read (session &key cluster account user partition id)
  "Fetch exact associations by cluster and account or ID."
  (:required (:cluster))
  ;; Missing user/partition denotes the account-wide/unpartitioned record
  ;; for a constituent selector, not all users or partitions.
  (identity-exact-associations session cluster account user partition :id id))

(defun identity-user (session name)
  (identity-one (identity-named
                 (items (request session #'slurm:slurmdb-v0044-get-user (identity-name name)) :users)
                 name)))

(define-domain-operation "associations" "resolve" :read (session &key cluster account user partition)
  "Return exact submission association candidates, with an unpartitioned fallback."
  (:required (:cluster :user))
  (identity-name cluster)
  (identity-name user)
  (let* ((account (or account (field (field (identity-user session user) :default) :account)))
         (explicit (identity-exact-associations session cluster account user partition)))
    (if (and partition (zerop (length explicit)))
        (identity-exact-associations session cluster account user nil)
        explicit)))

(defun identity-association-key (row)
  (object "cluster" (field row :cluster) "account" (field row :account)
          "user" (field row :user) "partition" (field row :partition) "id" (field row :id)))

(defun identity-project (row &rest keys)
  ;; Preserve Slurm's set/infinite/value structures rather than collapsing them.
  (let ((out (object)) (absent (gensym)))
    (dolist (key keys out)
      (let ((value (field row key absent)))
        (unless (eq value absent)
          (setf (gethash (string-downcase (symbol-name key)) out) value))))))

(defun identity-configured-limits (row)
  (object "association" (identity-association-key row)
          "limits" (identity-project row :max :min)))

(define-domain-operation "associations" "limits" :read (session &key cluster account user partition id)
  "Show configured limits by cluster and account or ID."
  (:required (:cluster))
  (map 'vector #'identity-configured-limits
       (identity-exact-associations session cluster account user partition :id id :local-limits t)))

(define-domain-operation "associations" "effective-limits" :read (session &key cluster account user partition id)
  "Unsupported in v0.0.44: limit inheritance sources are unavailable."
  (declare (ignore cluster account user partition id))
  (unsupported "v0.0.44 does not identify the inheritance source of each effective association limit."))

(define-domain-operation "associations" "usage" :read (session &key cluster account user partition id usage-start usage-end)
  "Report usage by cluster and account or ID."
  (:required (:cluster))
  (map 'vector (lambda (row) (object "association" (identity-association-key row)
                                   "accounting" (items row :accounting)))
       (identity-exact-associations session cluster account user partition :id id
                                    :include-usage t :usage-start usage-start :usage-end usage-end)))

(defun identity-association-qos (row)
  (object "association" (identity-association-key row)
          "qos" (items row :qos) "default_qos" (field (field row :default) :qos)))

(define-domain-operation "associations" "qos" :read (session &key cluster account user partition id raw)
  "List QoS entitlements by cluster and account or ID."
  (:required (:cluster))
  (map 'vector #'identity-association-qos
       (identity-exact-associations session cluster account user partition :id id :raw-qos raw)))

(defun identity-association-post (session cluster account user partition &rest properties)
  (let ((body (apply #'object "cluster" (identity-name cluster) "account" (identity-name account)
                     "user" (if user (identity-name user) "") properties)))
    (when partition (setf (gethash "partition" body) (identity-name partition)))
    (identity-post session #'slurm:slurmdb-v0044-post-associations "associations" body)))

(define-domain-operation "associations" "create" :write (session &key cluster account user partition comment)
  "Create a cluster account or user association."
  (:required (:cluster :account))
  (apply #'identity-association-post session cluster account user partition
         (when comment (list "comment" comment))))

(define-domain-operation "associations" "set-defaults" :write (session &key cluster account user partition)
  "Set a user's default association."
  (:required (:cluster :account :user))
  ;; Changing default QoS is a policy change and belongs in SET-QOS.
  (identity-name user)
  (identity-one (identity-exact-associations session cluster account user partition))
  (identity-association-post session cluster account user partition "is_default" t))

(define-domain-operation "associations" "set-limits" :admin (session &key cluster account user partition max min)
  "Change minimum or maximum association limits."
  (:required (:cluster :account))
  (unless (or max min) (error "Specify max or min limits."))
  (apply #'identity-association-post session cluster account user partition
         (append (when max (list "max" max)) (when min (list "min" min)))))

(define-domain-operation "associations" "set-shares" :admin (session &key cluster account user partition shares)
  "Set raw fair-share weight for an association."
  (:required (:cluster :account :shares))
  (unless (typep shares '(integer 0 2147483647)) (invalid "Expected nonnegative 32-bit shares."))
  (identity-association-post session cluster account user partition "shares_raw" shares))

(defun identity-name-vector (values)
  (unless (or (null values) (proper-list-p values) (array-p values))
    (invalid "Supply an explicit list or vector of names."))
  (map 'vector #'identity-name values))

(define-domain-operation "associations" "set-qos" :admin
    (session &key cluster account user partition (qos nil qos-p) default-qos)
  "Change QoS entitlements or the default QoS."
  (:required (:cluster :account))
  (unless (or qos-p default-qos) (error "Specify QoS entitlements or a default QoS."))
  (apply #'identity-association-post session cluster account user partition
         (append (when qos-p (list "qos" (identity-name-vector qos)))
                 (when default-qos (list "default" (object "qos" (identity-name default-qos)))))))

(defun identity-set-parent (session cluster account parent)
  (identity-name parent)
  (when (equal account parent) (error "An account cannot be its own parent."))
  (identity-association-post session cluster account nil nil "parent_account" parent))

(define-domain-operation "associations" "set-parent" :admin (session &key cluster account parent)
  "Set an account's parent on one cluster."
  (:required (:cluster :account :parent))
  (identity-set-parent session cluster account parent))

(define-domain-operation "accounts" "move" :admin (session &key cluster name parent)
  "Move an account under another parent on one cluster."
  (:required (:cluster :name :parent))
  (identity-set-parent session cluster name parent))

(define-domain-operation "associations" "delete" :admin (session &key cluster id)
  "Delete one association by cluster and ID."
  (:required (:cluster :id))
  ;; Never turn omitted dimensions or an empty selection into a bulk delete.
  (identity-id id)
  (identity-name cluster)
  (identity-one (identity-exact-associations session cluster nil nil nil :id id))
  (request session #'slurm:slurmdb-v0044-delete-association :cluster cluster :id id))

(defun identity-user-associations (session name cluster)
  (when cluster (identity-name cluster))
  (let ((name (identity-name name)))
    (filter-items (identity-association-rows session :user name :cluster cluster)
                  (lambda (row) (and (equal name (field row :user))
                                     (or (null cluster) (equal cluster (field row :cluster))))))))

(defun identity-distinct-memberships (rows key)
  (let ((seen (make-hash-table :test 'equal)))
    (coerce (loop for row across rows
                  for name = (identity-absent-name (field row key))
                  for cluster = (field row :cluster)
                  for pair = (cons cluster name)
                  when (and name (not (gethash pair seen)))
                    collect (progn (setf (gethash pair seen) t)
                                   (object "cluster" cluster (string-downcase (symbol-name key)) name)))
            'vector)))

(define-domain-operation "users" "associations" :read (session &key name cluster)
  "List a user's associations."
  (:required (:name))
  (identity-user-associations session name cluster))

(define-domain-operation "users" "accounts" :read (session &key name cluster)
  "List distinct account memberships by cluster."
  (:required (:name))
  (identity-distinct-memberships (identity-user-associations session name cluster) :account))

(define-domain-operation "users" "qos" :read (session &key name cluster)
  "Show a user's QoS entitlements by association."
  (:required (:name))
  (map 'vector #'identity-association-qos (identity-user-associations session name cluster)))

(define-domain-operation "users" "details" :read (session &key name cluster)
  "Show user defaults, associations and accounts."
  (:required (:name))
  (let* ((user (identity-user session name))
         (associations (identity-user-associations session name cluster)))
    (object "user" user "defaults" (field user :default) "associations" associations
            "accounts" (identity-distinct-memberships associations :account))))

(defun identity-account-associations (session name cluster &key local-limits)
  (identity-name name)
  (when cluster (identity-name cluster))
  (filter-items (identity-association-rows session :account name :cluster cluster :local-limits local-limits)
                (lambda (row) (and (equal name (field row :account))
                                   (or (null cluster) (equal cluster (field row :cluster)))))))

(define-domain-operation "accounts" "members" :read (session &key name cluster)
  "List account members by cluster."
  (:required (:name))
  (identity-distinct-memberships (identity-account-associations session name cluster) :user))

(define-domain-operation "accounts" "coordinators" :read (session &key name)
  "List an account's coordinators."
  (:required (:name))
  (items (identity-account session name :with-coords t) :coordinators))

(define-domain-operation "accounts" "details" :read (session &key name cluster)
  "Show account associations, limits, members and coordinators."
  (:required (:name))
  (let* ((account (identity-account session name :with-coords t))
         (rows (identity-account-associations session name cluster :local-limits t)))
    (object "account" account "associations" rows
            "limits" (map 'vector #'identity-configured-limits rows)
            "members" (identity-distinct-memberships rows :user)
            "coordinators" (items account :coordinators))))

(defun identity-account-hierarchy (session cluster)
  (identity-name cluster)
  (let* ((rows (filter-items (identity-association-rows session :cluster cluster)
                             (lambda (row)
                               (and (equal cluster (field row :cluster))
                                    (null (identity-absent-name (field row :user)))
                                    (null (identity-absent-name (field row :partition)))
                                    (identity-absent-name (field row :account))))))
         (index (make-hash-table :test 'equal))
         (children (make-hash-table :test 'equal)))
    (loop for row across rows
          for name = (field row :account)
          for parent = (identity-absent-name (field row :parent_account))
          do (when (gethash name index) (error "Duplicate account association in hierarchy."))
             (setf (gethash name index) row)
             (push row (gethash parent children)))
    ;; Validate cycles even when all nodes in a cycle have no visible root.
    (let ((visited (make-hash-table :test 'equal)))
      (labels ((visit (name)
                 (case (gethash name visited)
                   (:active (error "Account hierarchy contains a cycle."))
                   (:done nil)
                   (t (setf (gethash name visited) :active)
                      (let ((parent (identity-absent-name (field (gethash name index) :parent_account))))
                        (when (gethash parent index) (visit parent)))
                      (setf (gethash name visited) :done)))))
        (maphash (lambda (name row) (declare (ignore row)) (visit name)) index)))
    (values rows index children)))

(define-domain-operation "accounts" "tree" :read (session &key cluster)
  "Return a cluster-scoped forest. Missing parents are visible in the root records."
  (:required (:cluster))
  (multiple-value-bind (rows index children) (identity-account-hierarchy session cluster)
    (labels ((subtree (row)
               (object "account" (field row :account) "association" row
                       "children" (map 'vector #'subtree
                                       (reverse (gethash (field row :account) children))))))
      (map 'vector #'subtree
           (filter-items rows (lambda (row) (not (gethash (field row :parent_account) index))))))))

(define-domain-operation "accounts" "children" :read (session &key cluster name recursive)
  "List child accounts or all descendants."
  (:required (:cluster :name))
  (identity-name name)
  (setf recursive (boolean-option recursive))
  (multiple-value-bind (rows index children) (identity-account-hierarchy session cluster)
    (declare (ignore rows index))
    (labels ((descendants (parent)
               (loop for row in (reverse (gethash parent children))
                     collect row
                     when recursive append (descendants (field row :account)))))
      (coerce (descendants name) 'vector))))

(define-domain-operation "accounts" "ancestors" :read (session &key cluster name)
  "Trace an account's parent chain."
  (:required (:cluster :name))
  (identity-name name)
  (multiple-value-bind (rows index) (identity-account-hierarchy session cluster)
    (declare (ignore rows))
    (coerce (loop for record = (gethash name index) then (gethash (field record :parent_account) index)
                  for initial = t then nil
                  while record unless initial collect record)
            'vector)))

(defparameter *identity-job-sources* '(:controller :accounting))

(defun identity-jobs (session source values historical-key controller-key &key start-time end-time)
  (let* ((source (choice source *identity-job-sources*))
         (server-filter (format nil "~{~a~^,~}" values))
         (key (if (eq source :controller) controller-key historical-key)))
    (filter-items
     (items (ecase source
              (:controller
               (when (or start-time end-time) (error "Time filters require accounting source."))
               (request session #'slurm:slurm-v0044-get-jobs))
              (:accounting
               (apply #'request session #'slurm:slurmdb-v0044-get-jobs :start-time start-time
                      :end-time end-time (list (if (eq historical-key :user) :users :qos)
                                               server-filter))))
            :jobs)
     (lambda (job) (member (field job key) values :test #'equal)))))

(define-domain-operation "users" "jobs" :read (session &key names source start-time end-time)
  "List user jobs. Time filters require accounting."
  (:required (:names :source) :choices (list :source *identity-job-sources*))
  (identity-jobs session source (mapcar #'identity-name (selection names)) :user :user_name
                 :start-time start-time :end-time end-time))

(define-domain-operation "qos" "list" :read (session &key name id description with-deleted preempt-mode)
  "List QoS policies. Name and ID filters accept a single value or a selection."
  (items (request session #'slurm:slurmdb-v0044-get-qos :description description
                  :name (identity-filter name) :id (identity-filter id #'identity-id)
                  :include-deleted-qos (query-flag with-deleted) :preempt-mode preempt-mode) :qos))

(defun identity-qos-rows (session selector with-deleted)
  (etypecase selector
    (integer
     (filter-items (items (request session #'slurm:slurmdb-v0044-get-qos
                                   :id (identity-id selector)
                                   :include-deleted-qos (query-flag with-deleted)) :qos)
                   (lambda (row) (eql selector (field row :id)))))
    (string
     (identity-named (items (request session #'slurm:slurmdb-v0044-get-single-qos
                                    (identity-name selector)
                                    :with-deleted (query-flag with-deleted)) :qos)
                     selector))))

(define-domain-operation "qos" "get" :read (session &key names ids with-deleted)
  "Get QoS records by names or IDs."
  (unless (or names ids) (error "Specify QoS names or IDs."))
  (batch (append (when names (mapcar #'identity-name (selection names)))
                 (when ids (mapcar #'identity-id (selection ids))))
         (lambda (selector) (identity-qos-rows session selector with-deleted))))

(define-domain-operation "qos" "limits" :read (session &key name id)
  "Show QoS limits by name or ID."
  (unless (or (and name (null id)) (and id (null name))) (error "Specify one QoS name or ID."))
  (map 'vector (lambda (row) (identity-project row :id :name :limits))
       (identity-qos-rows session (or name id) nil)))

(define-domain-operation "qos" "associations" :read (session &key name cluster)
  "Find associations with a named QoS."
  (:required (:name))
  (identity-name name)
  (when cluster (identity-name cluster))
  (filter-items (identity-association-rows session :cluster cluster :qos name)
                (lambda (row) (and (or (null cluster) (equal cluster (field row :cluster)))
                                   (find name (items row :qos) :test #'equal)))))

(define-domain-operation "qos" "jobs" :read (session &key names source start-time end-time)
  "List jobs for named QoS policies. Time filters require accounting."
  (:required (:names :source) :choices (list :source *identity-job-sources*))
  (identity-jobs session source (mapcar #'identity-name (selection names)) :qos :qos
                 :start-time start-time :end-time end-time))

(define-domain-operation "qos" "preemption" :read (session &key name id)
  "Inspect preemption settings by QoS name or ID."
  (unless (or (and name (null id)) (and id (null name))) (error "Specify one QoS name or ID."))
  (map 'vector (lambda (row) (identity-project row :id :name :preempt))
       (identity-qos-rows session (or name id) nil)))

(defun identity-qos-post (session name &rest properties)
  (identity-post session #'slurm:slurmdb-v0044-post-qos "qos"
                 (apply #'object "name" (identity-name name) properties)))

(defun identity-qos-properties (description flags limits preempt priority usage-factor usage-threshold)
  (append (when description (list "description" description))
          (when flags (list "flags" flags)) (when limits (list "limits" limits))
          (when preempt (list "preempt" preempt)) (when priority (list "priority" priority))
          (when usage-factor (list "usage_factor" usage-factor))
          (when usage-threshold (list "usage_threshold" usage-threshold))))

(define-domain-operation "qos" "create" :admin
    (session &key name description flags limits preempt priority usage-factor usage-threshold)
  "Create a named QoS policy."
  (:required (:name))
  (apply #'identity-qos-post session name
         (identity-qos-properties description flags limits preempt priority usage-factor usage-threshold)))

(define-domain-operation "qos" "update" :admin
    (session &key name description flags limits preempt priority usage-factor usage-threshold)
  "Update a named QoS policy."
  (:required (:name))
  (let ((properties (identity-qos-properties description flags limits preempt priority usage-factor usage-threshold)))
    (unless properties (error "Specify at least one QoS change."))
    (identity-one (identity-qos-rows session name nil))
    (apply #'identity-qos-post session name properties)))

(define-domain-operation "qos" "set-limits" :admin (session &key name limits)
  "Set limits on an existing QoS."
  (:required (:name :limits))
  (unless limits (error "Specify QoS limits."))
  (identity-one (identity-qos-rows session name nil))
  (identity-qos-post session name "limits" limits))

(defparameter *preemption-modes* '(:disabled :suspend :requeue :cancel :gang))

(define-domain-operation "qos" "set-preemption" :admin (session &key name (targets nil targets-p) mode exempt-time)
  "Change preemption targets, modes or exempt time."
  (:required (:name) :choices (list :mode *preemption-modes*))
  (let ((preempt (object)))
    (when targets-p (setf (gethash "list" preempt) (identity-name-vector targets)))
    (when mode
      (let ((modes (cond ((or (stringp mode) (keywordp mode)) (list mode))
                         ((or (proper-list-p mode) (array-p mode)) (coerce mode 'list))
                         (t (invalid "Expected a preemption mode or a list of modes.")))))
        (unless modes (invalid "Specify at least one preemption mode."))
        (setf (gethash "mode" preempt)
              (map 'vector (lambda (value)
                             (identity-choice value (mapcar #'symbol-name *preemption-modes*)))
                   modes))))
    (when exempt-time (setf (gethash "exempt_time" preempt) exempt-time))
    (identity-required-change preempt)
    (identity-one (identity-qos-rows session name nil))
    (identity-qos-post session name "preempt" preempt)))

(define-domain-operation "qos" "delete" :admin (session &key names)
  "Delete QoS policies by name."
  (:required (:names))
  (batch (mapcar #'identity-name (selection names))
         (lambda (name) (request session #'slurm:slurmdb-v0044-delete-single-qos name))))
