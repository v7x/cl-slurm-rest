;;;; Generated from openapi.json by cl-slurm-rest/generator.

(in-package #:cl-slurm-rest)

(define-schema v0044-account "v0.0.44_account" "v0.0.44_account"
 (:object
  (("associations" (:ref v0044-assoc-short-list)) ("coordinators" (:ref v0044-coord-list))
   ("description" (:string))
   ("flags"
    (:array
     (:string
      ("DELETED" "WithAssociations" "WithCoordinators" "NoUsersAreCoords" "UsersAreCoords"))))
   ("name" (:string)) ("organization" (:string)))
  ("description" "name" "organization")))

(define-schema v0044-account-list "v0.0.44_account_list" "v0.0.44_account_list"
 (:array (:ref v0044-account)))

(define-schema v0044-account-short "v0.0.44_account_short" "v0.0.44_account_short"
 (:object (("description" (:string)) ("organization" (:string))) nil))

(define-schema v0044-accounting "v0.0.44_accounting" "v0.0.44_accounting"
 (:object
  (("TRES" (:ref v0044-tres)) ("allocated" (:object (("seconds" (:integer))) nil))
   ("id" (:integer)) ("id_alt" (:integer)) ("start" (:integer)))
  nil))

(define-schema v0044-accounting-list "v0.0.44_accounting_list" "v0.0.44_accounting_list"
 (:array (:ref v0044-accounting)))

(define-schema v0044-accounts-add-cond "v0.0.44_accounts_add_cond" "v0.0.44_accounts_add_cond"
 (:object
  (("accounts" (:ref v0044-string-list)) ("association" (:ref v0044-assoc-rec-set))
   ("clusters" (:ref v0044-string-list)))
  ("accounts")))

(define-schema v0044-acct-gather-energy "v0.0.44_acct_gather_energy" "v0.0.44_acct_gather_energy"
 (:object
  (("average_watts" (:integer)) ("base_consumed_energy" (:integer)) ("consumed_energy" (:integer))
   ("current_watts" (:ref v0044-uint32-no-val-struct)) ("last_collected" (:integer))
   ("previous_consumed_energy" (:integer)))
  nil))

(define-schema v0044-assoc "v0.0.44_assoc" "v0.0.44_assoc"
 (:object
  (("account" (:string)) ("accounting" (:ref v0044-accounting-list)) ("cluster" (:string))
   ("comment" (:string)) ("default" (:object (("qos" (:string))) nil))
   ("flags" (:array (:string ("DELETED" "NoUpdate" "Exact" "NoUsersAreCoords" "UsersAreCoords"))))
   ("id" (:integer)) ("is_default" (:boolean)) ("lineage" (:string))
   ("max"
    (:object
     (("jobs"
       (:object
        (("accruing" (:ref v0044-uint32-no-val-struct))
         ("active" (:ref v0044-uint32-no-val-struct))
         ("per"
          (:object
           (("accruing" (:ref v0044-uint32-no-val-struct))
            ("count" (:ref v0044-uint32-no-val-struct))
            ("submitted" (:ref v0044-uint32-no-val-struct))
            ("wall_clock" (:ref v0044-uint32-no-val-struct)))
           nil))
         ("total" (:ref v0044-uint32-no-val-struct)))
        nil))
      ("per"
       (:object (("account" (:object (("wall_clock" (:ref v0044-uint32-no-val-struct))) nil)))
        nil))
      ("tres"
       (:object
        (("group"
          (:object (("active" (:ref v0044-tres-list)) ("minutes" (:ref v0044-tres-list))) nil))
         ("minutes"
          (:object
           (("per" (:object (("job" (:ref v0044-tres-list))) nil))
            ("total" (:ref v0044-tres-list)))
           nil))
         ("per" (:object (("job" (:ref v0044-tres-list)) ("node" (:ref v0044-tres-list))) nil))
         ("total" (:ref v0044-tres-list)))
        nil)))
     nil))
   ("min" (:object (("priority_threshold" (:ref v0044-uint32-no-val-struct))) nil))
   ("parent_account" (:string)) ("partition" (:string))
   ("priority" (:ref v0044-uint32-no-val-struct)) ("qos" (:ref v0044-qos-string-id-list))
   ("shares_raw" (:integer)) ("user" (:string)))
  ("user")))

(define-schema v0044-assoc-list "v0.0.44_assoc_list" "v0.0.44_assoc_list"
 (:array (:ref v0044-assoc)))

(define-schema v0044-assoc-rec-set "v0.0.44_assoc_rec_set" "v0.0.44_assoc_rec_set"
 (:object
  (("comment" (:string)) ("defaultqos" (:string)) ("fairshare" (:integer))
   ("grpjobs" (:ref v0044-uint32-no-val-struct))
   ("grpjobsaccrue" (:ref v0044-uint32-no-val-struct))
   ("grpsubmitjobs" (:ref v0044-uint32-no-val-struct)) ("grptres" (:ref v0044-tres-list))
   ("grptresmins" (:ref v0044-tres-list)) ("grptresrunmins" (:ref v0044-tres-list))
   ("grpwall" (:ref v0044-uint32-no-val-struct)) ("maxjobs" (:ref v0044-uint32-no-val-struct))
   ("maxjobsaccrue" (:ref v0044-uint32-no-val-struct))
   ("maxsubmitjobs" (:ref v0044-uint32-no-val-struct)) ("maxtresminsperjob" (:ref v0044-tres-list))
   ("maxtresperjob" (:ref v0044-tres-list)) ("maxtrespernode" (:ref v0044-tres-list))
   ("maxtresrunmins" (:ref v0044-tres-list))
   ("maxwalldurationperjob" (:ref v0044-uint32-no-val-struct))
   ("minpriothresh" (:ref v0044-uint32-no-val-struct)) ("parent" (:string))
   ("priority" (:ref v0044-uint32-no-val-struct)) ("qoslevel" (:ref v0044-qos-string-id-list)))
  nil))

(define-schema v0044-assoc-shares-obj-list "v0.0.44_assoc_shares_obj_list"
 "v0.0.44_assoc_shares_obj_list" (:array (:ref v0044-assoc-shares-obj-wrap)))

(define-schema v0044-assoc-shares-obj-wrap "v0.0.44_assoc_shares_obj_wrap"
 "v0.0.44_assoc_shares_obj_wrap"
 (:object
  (("cluster" (:string)) ("effective_usage" (:ref v0044-float64-no-val-struct))
   ("fairshare"
    (:object
     (("factor" (:ref v0044-float64-no-val-struct)) ("level" (:ref v0044-float64-no-val-struct)))
     nil))
   ("id" (:integer)) ("name" (:string)) ("parent" (:string)) ("partition" (:string))
   ("shares" (:ref v0044-uint32-no-val-struct))
   ("shares_normalized" (:ref v0044-float64-no-val-struct))
   ("tres"
    (:object
     (("group_minutes" (:ref v0044-shares-uint64-tres-list))
      ("run_seconds" (:ref v0044-shares-uint64-tres-list))
      ("usage" (:ref v0044-shares-float128-tres-list)))
     nil))
   ("type" (:array (:string ("USER" "ASSOCIATION")))) ("usage" (:integer))
   ("usage_normalized" (:ref v0044-float64-no-val-struct)))
  nil))

(define-schema v0044-assoc-short "v0.0.44_assoc_short" "v0.0.44_assoc_short"
 (:object
  (("account" (:string)) ("cluster" (:string)) ("id" (:integer)) ("partition" (:string))
   ("user" (:string)))
  ("user")))

(define-schema v0044-assoc-short-list "v0.0.44_assoc_short_list" "v0.0.44_assoc_short_list"
 (:array (:ref v0044-assoc-short)))

(define-schema v0044-bf-exit-fields "v0.0.44_bf_exit_fields" "v0.0.44_bf_exit_fields"
 (:object
  (("bf_max_job_start" (:integer)) ("bf_max_job_test" (:integer)) ("bf_max_time" (:integer))
   ("bf_node_space_size" (:integer)) ("end_job_queue" (:integer)) ("state_changed" (:integer)))
  nil))

(define-schema v0044-cluster-rec "v0.0.44_cluster_rec" "v0.0.44_cluster_rec"
 (:object
  (("associations" (:object (("root" (:ref v0044-assoc-short))) nil))
   ("controller" (:object (("host" (:string)) ("port" (:integer))) nil))
   ("flags" (:array (:string ("DELETED" "REGISTERING" "MULTIPLE_SLURMD" "FEDERATION" "EXTERNAL"))))
   ("name" (:string)) ("nodes" (:string)) ("rpc_version" (:integer)) ("select_plugin" (:string))
   ("tres" (:ref v0044-tres-list)))
  nil))

(define-schema v0044-cluster-rec-list "v0.0.44_cluster_rec_list" "v0.0.44_cluster_rec_list"
 (:array (:ref v0044-cluster-rec)))

(define-schema v0044-controller-ping "v0.0.44_controller_ping" "v0.0.44_controller_ping"
 (:object
  (("hostname" (:string)) ("latency" (:integer)) ("mode" (:string)) ("pinged" (:string))
   ("primary" (:boolean)) ("responding" (:boolean)))
  ("responding" "primary")))

(define-schema v0044-controller-ping-array "v0.0.44_controller_ping_array"
 "v0.0.44_controller_ping_array" (:array (:ref v0044-controller-ping)))

(define-schema v0044-coord "v0.0.44_coord" "v0.0.44_coord"
 (:object (("direct" (:boolean)) ("name" (:string))) ("name")))

(define-schema v0044-coord-list "v0.0.44_coord_list" "v0.0.44_coord_list"
 (:array (:ref v0044-coord)))

(define-schema v0044-cron-entry "v0.0.44_cron_entry" "v0.0.44_cron_entry"
 (:object
  (("command" (:string)) ("day_of_month" (:string)) ("day_of_week" (:string))
   ("flags"
    (:array
     (:string ("WILD_MINUTE" "WILD_HOUR" "WILD_DAY_OF_MONTH" "WILD_MONTH" "WILD_DAY_OF_WEEK"))))
   ("hour" (:string)) ("line" (:object (("end" (:integer)) ("start" (:integer))) nil))
   ("minute" (:string)) ("month" (:string)) ("specification" (:string)))
  nil))

(define-schema v0044-csv-string "v0.0.44_csv_string" "v0.0.44_csv_string" (:array (:string)))

(define-schema v0044-float64-no-val-struct "v0.0.44_float64_no_val_struct"
 "v0.0.44_float64_no_val_struct"
 (:object (("infinite" (:boolean)) ("number" (:number)) ("set" (:boolean))) nil))

(define-schema v0044-hostlist "v0.0.44_hostlist" "v0.0.44_hostlist" (:array (:string)))

(define-schema v0044-hostlist-string "v0.0.44_hostlist_string" "v0.0.44_hostlist_string"
 (:array (:string)))

(define-schema v0044-instance "v0.0.44_instance" "v0.0.44_instance"
 (:object
  (("cluster" (:string)) ("extra" (:string)) ("instance_id" (:string)) ("instance_type" (:string))
   ("node_name" (:string))
   ("time" (:object (("time_end" (:integer)) ("time_start" (:integer))) nil)))
  nil))

(define-schema v0044-instance-list "v0.0.44_instance_list" "v0.0.44_instance_list"
 (:array (:ref v0044-instance)))

(define-schema v0044-job "v0.0.44_job" "v0.0.44_job"
 (:object
  (("account" (:string)) ("allocation_nodes" (:integer))
   ("array"
    (:object
     (("job_id" (:integer))
      ("limits"
       (:object (("max" (:object (("running" (:object (("tasks" (:integer))) nil))) nil))) nil))
      ("task" (:string)) ("task_id" (:ref v0044-uint32-no-val-struct)))
     nil))
   ("association" (:ref v0044-assoc-short)) ("block" (:string)) ("cluster" (:string))
   ("comment" (:object (("administrator" (:string)) ("job" (:string)) ("system" (:string))) nil))
   ("constraints" (:string)) ("container" (:string))
   ("derived_exit_code" (:ref v0044-process-exit-code-verbose))
   ("exit_code" (:ref v0044-process-exit-code-verbose)) ("extra" (:string))
   ("failed_node" (:string))
   ("flags"
    (:array
     (:string
      ("NONE" "CLEAR_SCHEDULING" "NOT_SET" "STARTED_ON_SUBMIT" "STARTED_ON_SCHEDULE"
       "STARTED_ON_BACKFILL" "START_RECEIVED" "JOB_ALTERED"))))
   ("group" (:string))
   ("het" (:object (("job_id" (:integer)) ("job_offset" (:ref v0044-uint32-no-val-struct))) nil))
   ("hold" (:boolean)) ("job_id" (:integer)) ("kill_request_user" (:string)) ("licenses" (:string))
   ("mcs" (:object (("label" (:string))) nil)) ("name" (:string)) ("nodes" (:string))
   ("partition" (:string)) ("priority" (:ref v0044-uint32-no-val-struct)) ("qos" (:string))
   ("qosreq" (:string))
   ("required"
    (:object
     (("CPUs" (:integer)) ("memory_per_cpu" (:ref v0044-uint64-no-val-struct))
      ("memory_per_node" (:ref v0044-uint64-no-val-struct)))
     nil))
   ("reservation" (:object (("id" (:integer)) ("name" (:string)) ("requested" (:string))) nil))
   ("restart_cnt" (:integer)) ("script" (:string)) ("segment_size" (:integer))
   ("state"
    (:object
     (("current"
       (:array
        (:string
         ("PENDING" "RUNNING" "SUSPENDED" "COMPLETED" "CANCELLED" "FAILED" "TIMEOUT" "NODE_FAIL"
          "PREEMPTED" "BOOT_FAIL" "DEADLINE" "OUT_OF_MEMORY" "LAUNCH_FAILED" "REQUEUED"
          "REQUEUE_HOLD" "SPECIAL_EXIT" "RESIZING" "CONFIGURING" "COMPLETING" "STOPPED"
          "RECONFIG_FAIL" "POWER_UP_NODE" "REVOKED" "REQUEUE_FED" "RESV_DEL_HOLD" "SIGNALING"
          "STAGE_OUT" "EXPEDITING"))))
      ("reason" (:string)))
     nil))
   ("stderr" (:string)) ("stderr_expanded" (:string)) ("stdin" (:string))
   ("stdin_expanded" (:string)) ("stdout" (:string)) ("stdout_expanded" (:string))
   ("steps" (:ref v0044-step-list)) ("submit_line" (:string))
   ("time"
    (:object
     (("elapsed" (:integer)) ("eligible" (:integer)) ("end" (:integer))
      ("limit" (:ref v0044-uint32-no-val-struct)) ("planned" (:ref v0044-uint64-no-val-struct))
      ("start" (:integer)) ("submission" (:integer)) ("suspended" (:integer))
      ("system" (:object (("microseconds" (:integer)) ("seconds" (:integer))) nil))
      ("total" (:object (("microseconds" (:integer)) ("seconds" (:integer))) nil))
      ("user" (:object (("microseconds" (:integer)) ("seconds" (:integer))) nil)))
     nil))
   ("tres"
    (:object (("allocated" (:ref v0044-tres-list)) ("requested" (:ref v0044-tres-list))) nil))
   ("used_gres" (:string)) ("user" (:string)) ("wckey" (:ref v0044-wckey-tag-struct))
   ("working_directory" (:string)))
  nil))

(define-schema v0044-job-alloc-req "v0.0.44_job_alloc_req" "v0.0.44_job_alloc_req"
 (:object (("hetjob" (:ref v0044-job-desc-msg-list)) ("job" (:ref v0044-job-desc-msg))) nil))

(define-schema v0044-job-array-response-array "v0.0.44_job_array_response_array"
 "v0.0.44_job_array_response_array" (:array (:ref v0044-job-array-response-msg-entry)))

(define-schema v0044-job-array-response-msg-entry "v0.0.44_job_array_response_msg_entry"
 "v0.0.44_job_array_response_msg_entry"
 (:object
  (("error" (:string)) ("error_code" (:integer)) ("job_id" (:integer)) ("step_id" (:string))
   ("why" (:string)))
  nil))

(define-schema v0044-job-desc-msg "v0.0.44_job_desc_msg" "v0.0.44_job_desc_msg"
 (:object
  (("account" (:string)) ("account_gather_frequency" (:string)) ("admin_comment" (:string))
   ("allocation_node_list" (:string)) ("allocation_node_port" (:integer))
   ("argv" (:ref v0044-string-array)) ("array" (:string)) ("batch_features" (:string))
   ("begin_time" (:ref v0044-uint64-no-val-struct)) ("burst_buffer" (:string))
   ("cluster_constraint" (:string)) ("clusters" (:string)) ("comment" (:string))
   ("constraints" (:string)) ("container" (:string)) ("container_id" (:string))
   ("contiguous" (:boolean)) ("core_specification" (:integer)) ("cpu_binding" (:string))
   ("cpu_binding_flags"
    (:array
     (:string
      ("CPU_BIND_TO_THREADS" "CPU_BIND_TO_CORES" "CPU_BIND_TO_SOCKETS" "CPU_BIND_TO_LDOMS"
       "CPU_BIND_NONE" "CPU_BIND_RANK" "CPU_BIND_MAP" "CPU_BIND_MASK" "CPU_BIND_LDRANK"
       "CPU_BIND_LDMAP" "CPU_BIND_LDMASK" "VERBOSE" "CPU_BIND_ONE_THREAD_PER_CORE"))))
   ("cpu_frequency" (:string)) ("cpus_per_task" (:integer)) ("cpus_per_tres" (:string))
   ("crontab" (:ref v0044-cron-entry)) ("current_working_directory" (:string))
   ("deadline" (:integer)) ("delay_boot" (:integer)) ("dependency" (:string))
   ("distribution" (:string)) ("distribution_plane_size" (:ref v0044-uint16-no-val-struct))
   ("end_time" (:integer)) ("environment" (:ref v0044-string-array))
   ("excluded_nodes" (:ref v0044-csv-string)) ("extra" (:string))
   ("flags"
    (:array
     (:string
      ("KILL_INVALID_DEPENDENCY" "NO_KILL_INVALID_DEPENDENCY" "HAS_STATE_DIRECTORY"
       "TESTING_BACKFILL" "GRES_BINDING_ENFORCED" "TEST_NOW_ONLY" "SEND_JOB_ENVIRONMENT"
       "SPREAD_JOB" "PREFER_MINIMUM_NODE_COUNT" "JOB_KILL_HURRY" "SKIP_TRES_STRING_ACCOUNTING"
       "SIBLING_CLUSTER_UPDATE_ONLY" "HETEROGENEOUS_JOB" "EXACT_TASK_COUNT_REQUESTED"
       "EXACT_CPU_COUNT_REQUESTED" "TESTING_WHOLE_NODE_BACKFILL" "TOP_PRIORITY_JOB"
       "ACCRUE_COUNT_CLEARED" "GRES_BINDING_DISABLED" "JOB_WAS_RUNNING" "JOB_ACCRUE_TIME_RESET"
       "CRON_JOB" "EXACT_MEMORY_REQUESTED" "EXTERNAL_JOB" "USING_DEFAULT_ACCOUNT"
       "USING_DEFAULT_PARTITION" "USING_DEFAULT_QOS" "USING_DEFAULT_WCKEY" "DEPENDENT" "MAGNETIC"
       "PARTITION_ASSIGNED" "BACKFILL_ATTEMPTED" "SCHEDULING_ATTEMPTED" "STEPMGR_ENABLED"
       "SPREAD_SEGMENTS" "CONSOLIDATE_SEGMENTS" "EXPEDITED_REQUEUE"))))
   ("group_id" (:string)) ("hetjob_group" (:integer)) ("hold" (:boolean)) ("immediate" (:boolean))
   ("job_id" (:integer)) ("kill_on_node_fail" (:boolean))
   ("kill_warning_delay" (:ref v0044-uint16-no-val-struct))
   ("kill_warning_flags"
    (:array
     (:string
      ("BATCH_JOB" "ARRAY_TASK" "FULL_STEPS_ONLY" "FULL_JOB" "FEDERATION_REQUEUE" "HURRY"
       "OUT_OF_MEMORY" "NO_SIBLING_JOBS" "RESERVATION_JOB" "VERBOSE" "CRON_JOBS" "WARNING_SENT"))))
   ("kill_warning_signal" (:string)) ("licenses" (:string))
   ("mail_type"
    (:array
     (:string
      ("BEGIN" "END" "FAIL" "REQUEUE" "TIME=100%" "TIME=90%" "TIME=80%" "TIME=50%" "STAGE_OUT"
       "ARRAY_TASKS" "INVALID_DEPENDENCY"))))
   ("mail_user" (:string)) ("maximum_cpus" (:integer)) ("maximum_nodes" (:integer))
   ("mcs_label" (:string)) ("memory_binding" (:string))
   ("memory_binding_type"
    (:array (:string ("NONE" "RANK" "MAP" "MASK" "LOCAL" "VERBOSE" "PREFER"))))
   ("memory_per_cpu" (:ref v0044-uint64-no-val-struct))
   ("memory_per_node" (:ref v0044-uint64-no-val-struct)) ("memory_per_tres" (:string))
   ("minimum_boards_per_node" (:integer)) ("minimum_cpus" (:integer))
   ("minimum_cpus_per_node" (:integer)) ("minimum_nodes" (:integer))
   ("minimum_sockets_per_board" (:integer)) ("name" (:string)) ("network" (:string))
   ("nice" (:integer)) ("nodes" (:string)) ("ntasks_per_tres" (:integer))
   ("oom_kill_step" (:integer)) ("open_mode" (:array (:string ("APPEND" "TRUNCATE"))))
   ("overcommit" (:boolean)) ("partition" (:string)) ("power_flags" (:array nil))
   ("prefer" (:string)) ("priority" (:ref v0044-uint32-no-val-struct))
   ("profile" (:array (:string ("NOT_SET" "NONE" "ENERGY" "LUSTRE" "NETWORK" "TASK"))))
   ("qos" (:string)) ("reboot" (:boolean)) ("requeue" (:boolean))
   ("required_nodes" (:ref v0044-csv-string))
   ("required_switches" (:ref v0044-uint32-no-val-struct)) ("reservation" (:string))
   ("reserve_ports" (:integer))
   ("rlimits"
    (:object
     (("as" (:ref v0044-uint64-no-val-struct)) ("core" (:ref v0044-uint64-no-val-struct))
      ("cpu" (:ref v0044-uint64-no-val-struct)) ("data" (:ref v0044-uint64-no-val-struct))
      ("fsize" (:ref v0044-uint64-no-val-struct)) ("memlock" (:ref v0044-uint64-no-val-struct))
      ("nofile" (:ref v0044-uint64-no-val-struct)) ("nproc" (:ref v0044-uint64-no-val-struct))
      ("rss" (:ref v0044-uint64-no-val-struct)) ("stack" (:ref v0044-uint64-no-val-struct)))
     nil))
   ("script" (:string)) ("segment_size" (:ref v0044-uint16-no-val-struct))
   ("selinux_context" (:string))
   ("shared" (:array (:string ("none" "oversubscribe" "user" "mcs" "topo"))))
   ("site_factor" (:integer)) ("sockets_per_node" (:integer))
   ("spank_environment" (:ref v0044-string-array)) ("standard_error" (:string))
   ("standard_input" (:string)) ("standard_output" (:string))
   ("step_id" (:ref v0044-slurm-step-id)) ("tasks" (:integer)) ("tasks_per_board" (:integer))
   ("tasks_per_core" (:integer)) ("tasks_per_node" (:integer)) ("tasks_per_socket" (:integer))
   ("temporary_disk_per_node" (:integer)) ("thread_specification" (:integer))
   ("threads_per_core" (:integer)) ("time_limit" (:ref v0044-uint32-no-val-struct))
   ("time_minimum" (:ref v0044-uint32-no-val-struct)) ("tres_bind" (:string))
   ("tres_freq" (:string)) ("tres_per_job" (:string)) ("tres_per_node" (:string))
   ("tres_per_socket" (:string)) ("tres_per_task" (:string)) ("user_id" (:string))
   ("wait_all_nodes" (:boolean)) ("wait_for_switch" (:integer)) ("wckey" (:string))
   ("x11" (:array (:string ("FORWARD_ALL_NODES" "BATCH_NODE" "FIRST_NODE" "LAST_NODE"))))
   ("x11_magic_cookie" (:string)) ("x11_target_host" (:string)) ("x11_target_port" (:integer)))
  nil))

(define-schema v0044-job-desc-msg-list "v0.0.44_job_desc_msg_list" "v0.0.44_job_desc_msg_list"
 (:array (:ref v0044-job-desc-msg)))

(define-schema v0044-job-info "v0.0.44_job_info" "v0.0.44_job_info"
 (:object
  (("account" (:string)) ("accrue_time" (:ref v0044-uint64-no-val-struct))
   ("admin_comment" (:string)) ("allocating_node" (:string))
   ("array_job_id" (:ref v0044-uint32-no-val-struct))
   ("array_max_tasks" (:ref v0044-uint32-no-val-struct))
   ("array_task_id" (:ref v0044-uint32-no-val-struct)) ("array_task_string" (:string))
   ("association_id" (:integer)) ("batch_features" (:string)) ("batch_flag" (:boolean))
   ("batch_host" (:string)) ("billable_tres" (:ref v0044-float64-no-val-struct))
   ("burst_buffer" (:string)) ("burst_buffer_state" (:string)) ("cluster" (:string))
   ("cluster_features" (:string)) ("command" (:string)) ("comment" (:string))
   ("container" (:string)) ("container_id" (:string)) ("contiguous" (:boolean))
   ("core_spec" (:integer)) ("cores_per_socket" (:ref v0044-uint16-no-val-struct))
   ("cpu_frequency_governor" (:ref v0044-uint32-no-val-struct))
   ("cpu_frequency_maximum" (:ref v0044-uint32-no-val-struct))
   ("cpu_frequency_minimum" (:ref v0044-uint32-no-val-struct))
   ("cpus" (:ref v0044-uint32-no-val-struct)) ("cpus_per_task" (:ref v0044-uint16-no-val-struct))
   ("cpus_per_tres" (:string)) ("cron" (:string)) ("current_working_directory" (:string))
   ("deadline" (:ref v0044-uint64-no-val-struct)) ("delay_boot" (:ref v0044-uint32-no-val-struct))
   ("dependency" (:string)) ("derived_exit_code" (:ref v0044-process-exit-code-verbose))
   ("eligible_time" (:ref v0044-uint64-no-val-struct))
   ("end_time" (:ref v0044-uint64-no-val-struct)) ("excluded_nodes" (:string))
   ("exit_code" (:ref v0044-process-exit-code-verbose)) ("extra" (:string))
   ("failed_node" (:string)) ("features" (:string)) ("federation_origin" (:string))
   ("federation_siblings_active" (:string)) ("federation_siblings_viable" (:string))
   ("flags"
    (:array
     (:string
      ("KILL_INVALID_DEPENDENCY" "NO_KILL_INVALID_DEPENDENCY" "HAS_STATE_DIRECTORY"
       "TESTING_BACKFILL" "GRES_BINDING_ENFORCED" "TEST_NOW_ONLY" "SEND_JOB_ENVIRONMENT"
       "SPREAD_JOB" "PREFER_MINIMUM_NODE_COUNT" "JOB_KILL_HURRY" "SKIP_TRES_STRING_ACCOUNTING"
       "SIBLING_CLUSTER_UPDATE_ONLY" "HETEROGENEOUS_JOB" "EXACT_TASK_COUNT_REQUESTED"
       "EXACT_CPU_COUNT_REQUESTED" "TESTING_WHOLE_NODE_BACKFILL" "TOP_PRIORITY_JOB"
       "ACCRUE_COUNT_CLEARED" "GRES_BINDING_DISABLED" "JOB_WAS_RUNNING" "JOB_ACCRUE_TIME_RESET"
       "CRON_JOB" "EXACT_MEMORY_REQUESTED" "EXTERNAL_JOB" "USING_DEFAULT_ACCOUNT"
       "USING_DEFAULT_PARTITION" "USING_DEFAULT_QOS" "USING_DEFAULT_WCKEY" "DEPENDENT" "MAGNETIC"
       "PARTITION_ASSIGNED" "BACKFILL_ATTEMPTED" "SCHEDULING_ATTEMPTED" "STEPMGR_ENABLED"
       "SPREAD_SEGMENTS" "CONSOLIDATE_SEGMENTS" "EXPEDITED_REQUEUE"))))
   ("gres_detail" (:ref v0044-job-info-gres-detail)) ("group_id" (:integer))
   ("group_name" (:string)) ("het_job_id" (:ref v0044-uint32-no-val-struct))
   ("het_job_id_set" (:string)) ("het_job_offset" (:ref v0044-uint32-no-val-struct))
   ("hold" (:boolean)) ("job_id" (:integer)) ("job_resources" (:ref v0044-job-res))
   ("job_size_str" (:ref v0044-csv-string))
   ("job_state"
    (:array
     (:string
      ("PENDING" "RUNNING" "SUSPENDED" "COMPLETED" "CANCELLED" "FAILED" "TIMEOUT" "NODE_FAIL"
       "PREEMPTED" "BOOT_FAIL" "DEADLINE" "OUT_OF_MEMORY" "LAUNCH_FAILED" "REQUEUED" "REQUEUE_HOLD"
       "SPECIAL_EXIT" "RESIZING" "CONFIGURING" "COMPLETING" "STOPPED" "RECONFIG_FAIL"
       "POWER_UP_NODE" "REVOKED" "REQUEUE_FED" "RESV_DEL_HOLD" "SIGNALING" "STAGE_OUT"
       "EXPEDITING"))))
   ("last_sched_evaluation" (:ref v0044-uint64-no-val-struct)) ("licenses" (:string))
   ("licenses_allocated" (:string))
   ("mail_type"
    (:array
     (:string
      ("BEGIN" "END" "FAIL" "REQUEUE" "TIME=100%" "TIME=90%" "TIME=80%" "TIME=50%" "STAGE_OUT"
       "ARRAY_TASKS" "INVALID_DEPENDENCY"))))
   ("mail_user" (:string)) ("max_cpus" (:ref v0044-uint32-no-val-struct))
   ("max_nodes" (:ref v0044-uint32-no-val-struct)) ("maximum_switch_wait_time" (:integer))
   ("mcs_label" (:string)) ("memory_per_cpu" (:ref v0044-uint64-no-val-struct))
   ("memory_per_node" (:ref v0044-uint64-no-val-struct)) ("memory_per_tres" (:string))
   ("minimum_cpus_per_node" (:ref v0044-uint16-no-val-struct))
   ("minimum_tmp_disk_per_node" (:ref v0044-uint32-no-val-struct)) ("name" (:string))
   ("network" (:string)) ("nice" (:integer)) ("node_count" (:ref v0044-uint32-no-val-struct))
   ("nodes" (:string)) ("partition" (:string)) ("power" (:object (("flags" (:array nil))) nil))
   ("pre_sus_time" (:ref v0044-uint64-no-val-struct))
   ("preempt_time" (:ref v0044-uint64-no-val-struct))
   ("preemptable_time" (:ref v0044-uint64-no-val-struct)) ("prefer" (:string))
   ("priority" (:ref v0044-uint32-no-val-struct))
   ("priority_by_partition" (:ref v0044-priority-by-partition))
   ("profile" (:array (:string ("NOT_SET" "NONE" "ENERGY" "LUSTRE" "NETWORK" "TASK"))))
   ("qos" (:string)) ("reboot" (:boolean)) ("requeue" (:boolean)) ("required_nodes" (:string))
   ("required_switches" (:integer)) ("resize_time" (:ref v0044-uint64-no-val-struct))
   ("restart_cnt" (:integer)) ("resv_name" (:string)) ("scheduled_nodes" (:string))
   ("segment_size" (:integer)) ("selinux_context" (:string))
   ("shared" (:array (:string ("none" "oversubscribe" "user" "mcs" "topo"))))
   ("sockets_per_board" (:integer)) ("sockets_per_node" (:ref v0044-uint16-no-val-struct))
   ("standard_error" (:string)) ("standard_input" (:string)) ("standard_output" (:string))
   ("start_time" (:ref v0044-uint64-no-val-struct)) ("state_description" (:string))
   ("state_reason" (:string)) ("stderr_expanded" (:string)) ("stdin_expanded" (:string))
   ("stdout_expanded" (:string)) ("step_id" (:ref v0044-slurm-step-id)) ("submit_line" (:string))
   ("submit_time" (:ref v0044-uint64-no-val-struct))
   ("suspend_time" (:ref v0044-uint64-no-val-struct)) ("system_comment" (:string))
   ("tasks" (:ref v0044-uint32-no-val-struct))
   ("tasks_per_board" (:ref v0044-uint16-no-val-struct))
   ("tasks_per_core" (:ref v0044-uint16-no-val-struct))
   ("tasks_per_node" (:ref v0044-uint16-no-val-struct))
   ("tasks_per_socket" (:ref v0044-uint16-no-val-struct))
   ("tasks_per_tres" (:ref v0044-uint16-no-val-struct)) ("thread_spec" (:integer))
   ("threads_per_core" (:ref v0044-uint16-no-val-struct))
   ("time_limit" (:ref v0044-uint32-no-val-struct))
   ("time_minimum" (:ref v0044-uint32-no-val-struct)) ("tres_alloc_str" (:string))
   ("tres_bind" (:string)) ("tres_freq" (:string)) ("tres_per_job" (:string))
   ("tres_per_node" (:string)) ("tres_per_socket" (:string)) ("tres_per_task" (:string))
   ("tres_req_str" (:string)) ("user_id" (:integer)) ("user_name" (:string)) ("wckey" (:string)))
  nil))

(define-schema v0044-job-info-gres-detail "v0.0.44_job_info_gres_detail"
 "v0.0.44_job_info_gres_detail" (:array (:string)))

(define-schema v0044-job-info-msg "v0.0.44_job_info_msg" "v0.0.44_job_info_msg"
 (:array (:ref v0044-job-info)))

(define-schema v0044-job-list "v0.0.44_job_list" "v0.0.44_job_list" (:array (:ref v0044-job)))

(define-schema v0044-job-modify "v0.0.44_job_modify" "v0.0.44_job_modify"
 (:object
  (("comment" (:object (("administrator" (:string)) ("job" (:string)) ("system" (:string))) nil))
   ("derived_exit_code" (:ref v0044-process-exit-code-verbose)) ("extra" (:string))
   ("tres" (:object (("allocated" (:ref v0044-tres-list))) nil)) ("wckey" (:string)))
  nil))

(define-schema v0044-job-res "v0.0.44_job_res" "v0.0.44_job_res"
 (:object
  (("cpus" (:integer))
   ("nodes"
    (:object
     (("allocation" (:ref v0044-job-res-nodes)) ("count" (:integer)) ("list" (:string))
      ("select_type" (:array (:string ("AVAILABLE" "ONE_ROW" "RESERVED")))) ("whole" (:boolean)))
     nil))
   ("select_type"
    (:array
     (:string
      ("CPU" "SOCKET" "CORE" "BOARD" "MEMORY" "ONE_TASK_PER_CORE" "PACK_NODES"
       "CORE_DEFAULT_DIST_BLOCK" "LLN" "LINEAR"))))
   ("threads_per_core" (:ref v0044-uint16-no-val-struct)))
  ("select_type" "nodes/count" "nodes/select_type" "nodes/list" "cpus" "threads_per_core"
   "nodes/whole" "nodes/allocation")))

(define-schema v0044-job-res-core "v0.0.44_job_res_core" "v0.0.44_job_res_core"
 (:object
  (("index" (:integer))
   ("status" (:array (:string ("INVALID" "UNALLOCATED" "ALLOCATED" "IN_USE")))))
  ("index" "status")))

(define-schema v0044-job-res-core-array "v0.0.44_job_res_core_array" "v0.0.44_job_res_core_array"
 (:array (:ref v0044-job-res-core)))

(define-schema v0044-job-res-node "v0.0.44_job_res_node" "v0.0.44_job_res_node"
 (:object
  (("cpus" (:object (("count" (:integer)) ("used" (:integer))) nil)) ("index" (:integer))
   ("memory" (:object (("allocated" (:integer)) ("used" (:integer))) nil)) ("name" (:string))
   ("sockets" (:ref v0044-job-res-socket-array)))
  ("index" "name" "cpus/count" "cpus/used" "memory/used" "memory/allocated" "sockets")))

(define-schema v0044-job-res-nodes "v0.0.44_job_res_nodes" "Job resources for a node"
 (:array (:ref v0044-job-res-node)))

(define-schema v0044-job-res-socket "v0.0.44_job_res_socket" "v0.0.44_job_res_socket"
 (:object (("cores" (:ref v0044-job-res-core-array)) ("index" (:integer))) ("index" "cores")))

(define-schema v0044-job-res-socket-array "v0.0.44_job_res_socket_array"
 "v0.0.44_job_res_socket_array" (:array (:ref v0044-job-res-socket)))

(define-schema v0044-job-submit-req "v0.0.44_job_submit_req" "v0.0.44_job_submit_req"
 (:object
  (("job" (:ref v0044-job-desc-msg)) ("jobs" (:ref v0044-job-desc-msg-list)) ("script" (:string)))
  nil))

(define-schema v0044-kill-jobs-msg "v0.0.44_kill_jobs_msg" "v0.0.44_kill_jobs_msg"
 (:object
  (("account" (:string))
   ("flags"
    (:array
     (:string
      ("BATCH_JOB" "ARRAY_TASK" "FULL_STEPS_ONLY" "FULL_JOB" "FEDERATION_REQUEUE" "HURRY"
       "OUT_OF_MEMORY" "NO_SIBLING_JOBS" "RESERVATION_JOB" "VERBOSE" "CRON_JOBS" "WARNING_SENT"))))
   ("job_name" (:string))
   ("job_state"
    (:array
     (:string
      ("PENDING" "RUNNING" "SUSPENDED" "COMPLETED" "CANCELLED" "FAILED" "TIMEOUT" "NODE_FAIL"
       "PREEMPTED" "BOOT_FAIL" "DEADLINE" "OUT_OF_MEMORY" "LAUNCH_FAILED" "REQUEUED" "REQUEUE_HOLD"
       "SPECIAL_EXIT" "RESIZING" "CONFIGURING" "COMPLETING" "STOPPED" "RECONFIG_FAIL"
       "POWER_UP_NODE" "REVOKED" "REQUEUE_FED" "RESV_DEL_HOLD" "SIGNALING" "STAGE_OUT"
       "EXPEDITING"))))
   ("jobs" (:ref v0044-kill-jobs-msg-jobs-array)) ("nodes" (:ref v0044-hostlist-string))
   ("partition" (:string)) ("qos" (:string)) ("reservation" (:string)) ("signal" (:string))
   ("user_id" (:string)) ("user_name" (:string)) ("wckey" (:string)))
  nil))

(define-schema v0044-kill-jobs-msg-jobs-array "v0.0.44_kill_jobs_msg_jobs_array"
 "v0.0.44_kill_jobs_msg_jobs_array" (:array (:string)))

(define-schema v0044-kill-jobs-resp-job "v0.0.44_kill_jobs_resp_job" "v0.0.44_kill_jobs_resp_job"
 (:object
  (("error" (:object (("code" (:integer)) ("message" (:string)) ("string" (:string))) nil))
   ("federation" (:object (("sibling" (:string))) nil))
   ("job_id" (:ref v0044-uint32-no-val-struct)) ("step_id" (:string)))
  ("error/string" "error/code" "error/message" "step_id" "job_id" "federation/sibling")))

(define-schema v0044-kill-jobs-resp-msg "v0.0.44_kill_jobs_resp_msg"
 "List of jobs signal responses" (:array (:ref v0044-kill-jobs-resp-job)))

(define-schema v0044-license "v0.0.44_license" "v0.0.44_license"
 (:object
  (("Free" (:integer)) ("LastConsumed" (:integer)) ("LastDeficit" (:integer))
   ("LastUpdate" (:integer)) ("LicenseName" (:string)) ("Nodes" (:string)) ("Remote" (:boolean))
   ("Reserved" (:integer)) ("Total" (:integer)) ("Used" (:integer)))
  nil))

(define-schema v0044-licenses "v0.0.44_licenses" "v0.0.44_licenses" (:array (:ref v0044-license)))

(define-schema v0044-node "v0.0.44_node" "v0.0.44_node"
 (:object
  (("active_features" (:ref v0044-csv-string)) ("address" (:string)) ("alloc_cpus" (:integer))
   ("alloc_idle_cpus" (:integer)) ("alloc_memory" (:integer)) ("architecture" (:string))
   ("boards" (:integer)) ("boot_time" (:ref v0044-uint64-no-val-struct))
   ("burstbuffer_network_address" (:string)) ("cert_flags" (:array (:string ("TOKEN_SET"))))
   ("cluster_name" (:string)) ("comment" (:string)) ("cores" (:integer)) ("cpu_binding" (:integer))
   ("cpu_load" (:integer)) ("cpus" (:integer)) ("effective_cpus" (:integer))
   ("energy" (:ref v0044-acct-gather-energy)) ("external_sensors" (:object nil nil))
   ("extra" (:string)) ("features" (:ref v0044-csv-string))
   ("free_mem" (:ref v0044-uint64-no-val-struct)) ("gpu_spec" (:string)) ("gres" (:string))
   ("gres_drained" (:string)) ("gres_used" (:string)) ("hostname" (:string))
   ("instance_id" (:string)) ("instance_type" (:string))
   ("last_busy" (:ref v0044-uint64-no-val-struct)) ("mcs_label" (:string)) ("name" (:string))
   ("next_state_after_reboot"
    (:array
     (:string
      ("INVALID" "UNKNOWN" "DOWN" "IDLE" "ALLOCATED" "ERROR" "MIXED" "FUTURE" "EXTERNAL" "RESERVED"
       "UNDRAIN" "CLOUD" "RESUME" "DRAIN" "COMPLETING" "NOT_RESPONDING" "POWERED_DOWN" "FAIL"
       "POWERING_UP" "MAINTENANCE" "REBOOT_REQUESTED" "REBOOT_CANCELED" "POWERING_DOWN"
       "DYNAMIC_FUTURE" "REBOOT_ISSUED" "PLANNED" "INVALID_REG" "POWER_DOWN" "POWER_UP"
       "POWER_DRAIN" "DYNAMIC_NORM" "BLOCKED"))))
   ("operating_system" (:string)) ("owner" (:string)) ("partitions" (:ref v0044-csv-string))
   ("port" (:integer)) ("power" (:object nil nil)) ("real_memory" (:integer)) ("reason" (:string))
   ("reason_changed_at" (:ref v0044-uint64-no-val-struct)) ("reason_set_by_user" (:string))
   ("res_cores_per_gpu" (:integer)) ("reservation" (:string))
   ("resume_after" (:ref v0044-uint64-no-val-struct))
   ("slurmd_start_time" (:ref v0044-uint64-no-val-struct)) ("sockets" (:integer))
   ("specialized_cores" (:integer)) ("specialized_cpus" (:string))
   ("specialized_memory" (:integer))
   ("state"
    (:array
     (:string
      ("INVALID" "UNKNOWN" "DOWN" "IDLE" "ALLOCATED" "ERROR" "MIXED" "FUTURE" "EXTERNAL" "RESERVED"
       "UNDRAIN" "CLOUD" "RESUME" "DRAIN" "COMPLETING" "NOT_RESPONDING" "POWERED_DOWN" "FAIL"
       "POWERING_UP" "MAINTENANCE" "REBOOT_REQUESTED" "REBOOT_CANCELED" "POWERING_DOWN"
       "DYNAMIC_FUTURE" "REBOOT_ISSUED" "PLANNED" "INVALID_REG" "POWER_DOWN" "POWER_UP"
       "POWER_DRAIN" "DYNAMIC_NORM" "BLOCKED"))))
   ("temporary_disk" (:integer)) ("threads" (:integer))
   ("tls_cert_last_renewal" (:ref v0044-uint64-no-val-struct)) ("topology" (:string))
   ("tres" (:string)) ("tres_used" (:string)) ("tres_weighted" (:number)) ("version" (:string))
   ("weight" (:integer)))
  nil))

(define-schema v0044-node-gres-layout "v0.0.44_node_gres_layout" "v0.0.44_node_gres_layout"
 (:object (("count" (:integer)) ("index" (:string)) ("name" (:string)) ("type" (:string)))
  ("name")))

(define-schema v0044-node-gres-layout-list "v0.0.44_node_gres_layout_list"
 "v0.0.44_node_gres_layout_list" (:array (:ref v0044-node-gres-layout)))

(define-schema v0044-node-resource-layout "v0.0.44_node_resource_layout"
 "v0.0.44_node_resource_layout"
 (:object
  (("channel" (:ref v0044-uint32-no-val-struct)) ("core_bitmap" (:string))
   ("cores_per_socket" (:integer)) ("gres" (:ref v0044-node-gres-layout-list))
   ("mem_alloc" (:integer)) ("node" (:string)) ("sockets_per_node" (:integer)))
  ("node")))

(define-schema v0044-node-resource-layout-list "v0.0.44_node_resource_layout_list"
 "v0.0.44_node_resource_layout_list" (:array (:ref v0044-node-resource-layout)))

(define-schema v0044-nodes "v0.0.44_nodes" "v0.0.44_nodes" (:array (:ref v0044-node)))

(define-schema v0044-openapi-accounts-add-cond-resp "v0.0.44_openapi_accounts_add_cond_resp"
 "v0.0.44_openapi_accounts_add_cond_resp"
 (:object
  (("account" (:ref v0044-account-short)) ("association_condition" (:ref v0044-accounts-add-cond))
   ("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("warnings" (:ref v0044-openapi-warnings)))
  ("association_condition")))

(define-schema v0044-openapi-accounts-add-cond-resp-str
 "v0.0.44_openapi_accounts_add_cond_resp_str" "v0.0.44_openapi_accounts_add_cond_resp_str"
 (:object
  (("added_accounts" (:string)) ("errors" (:ref v0044-openapi-errors))
   ("meta" (:ref v0044-openapi-meta)) ("warnings" (:ref v0044-openapi-warnings)))
  ("added_accounts")))

(define-schema v0044-openapi-accounts-removed-resp "v0.0.44_openapi_accounts_removed_resp"
 "v0.0.44_openapi_accounts_removed_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("removed_accounts" (:ref v0044-string-list)) ("warnings" (:ref v0044-openapi-warnings)))
  ("removed_accounts")))

(define-schema v0044-openapi-accounts-resp "v0.0.44_openapi_accounts_resp"
 "v0.0.44_openapi_accounts_resp"
 (:object
  (("accounts" (:ref v0044-account-list)) ("errors" (:ref v0044-openapi-errors))
   ("meta" (:ref v0044-openapi-meta)) ("warnings" (:ref v0044-openapi-warnings)))
  ("accounts")))

(define-schema v0044-openapi-assocs-removed-resp "v0.0.44_openapi_assocs_removed_resp"
 "v0.0.44_openapi_assocs_removed_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("removed_associations" (:ref v0044-string-list)) ("warnings" (:ref v0044-openapi-warnings)))
  ("removed_associations")))

(define-schema v0044-openapi-assocs-resp "v0.0.44_openapi_assocs_resp"
 "v0.0.44_openapi_assocs_resp"
 (:object
  (("associations" (:ref v0044-assoc-list)) ("errors" (:ref v0044-openapi-errors))
   ("meta" (:ref v0044-openapi-meta)) ("warnings" (:ref v0044-openapi-warnings)))
  ("associations")))

(define-schema v0044-openapi-clusters-removed-resp "v0.0.44_openapi_clusters_removed_resp"
 "v0.0.44_openapi_clusters_removed_resp"
 (:object
  (("deleted_clusters" (:ref v0044-string-list)) ("errors" (:ref v0044-openapi-errors))
   ("meta" (:ref v0044-openapi-meta)) ("warnings" (:ref v0044-openapi-warnings)))
  ("deleted_clusters")))

(define-schema v0044-openapi-clusters-resp "v0.0.44_openapi_clusters_resp"
 "v0.0.44_openapi_clusters_resp"
 (:object
  (("clusters" (:ref v0044-cluster-rec-list)) ("errors" (:ref v0044-openapi-errors))
   ("meta" (:ref v0044-openapi-meta)) ("warnings" (:ref v0044-openapi-warnings)))
  ("clusters")))

(define-schema v0044-openapi-create-node-req "v0.0.44_openapi_create_node_req"
 "v0.0.44_openapi_create_node_req"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("node_conf" (:string)) ("warnings" (:ref v0044-openapi-warnings)))
  ("node_conf")))

(define-schema v0044-openapi-diag-resp "v0.0.44_openapi_diag_resp" "v0.0.44_openapi_diag_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("statistics" (:ref v0044-stats-msg)) ("warnings" (:ref v0044-openapi-warnings)))
  ("statistics")))

(define-schema v0044-openapi-error "v0.0.44_openapi_error" "v0.0.44_openapi_error"
 (:object
  (("description" (:string)) ("error" (:string)) ("error_number" (:integer)) ("source" (:string)))
  nil))

(define-schema v0044-openapi-errors "v0.0.44_openapi_errors" "v0.0.44_openapi_errors"
 (:array (:ref v0044-openapi-error)))

(define-schema v0044-openapi-instances-resp "v0.0.44_openapi_instances_resp"
 "v0.0.44_openapi_instances_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("instances" (:ref v0044-instance-list))
   ("meta" (:ref v0044-openapi-meta)) ("warnings" (:ref v0044-openapi-warnings)))
  ("instances")))

(define-schema v0044-openapi-job-alloc-resp "v0.0.44_openapi_job_alloc_resp"
 "v0.0.44_openapi_job_alloc_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("job_id" (:integer)) ("job_submit_user_msg" (:string))
   ("meta" (:ref v0044-openapi-meta)) ("warnings" (:ref v0044-openapi-warnings)))
  nil))

(define-schema v0044-openapi-job-info-resp "v0.0.44_openapi_job_info_resp"
 "v0.0.44_openapi_job_info_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("jobs" (:ref v0044-job-info-msg))
   ("last_backfill" (:ref v0044-uint64-no-val-struct))
   ("last_update" (:ref v0044-uint64-no-val-struct)) ("meta" (:ref v0044-openapi-meta))
   ("warnings" (:ref v0044-openapi-warnings)))
  ("jobs" "last_backfill" "last_update")))

(define-schema v0044-openapi-job-modify-req "v0.0.44_openapi_job_modify_req"
 "v0.0.44_openapi_job_modify_req"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("job_id_list" (:ref v0044-selected-step-list))
   ("job_rec" (:ref v0044-job-modify)) ("meta" (:ref v0044-openapi-meta))
   ("warnings" (:ref v0044-openapi-warnings)))
  nil))

(define-schema v0044-openapi-job-modify-resp "v0.0.44_openapi_job_modify_resp"
 "v0.0.44_openapi_job_modify_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("results" (:ref v0044-string-list)) ("warnings" (:ref v0044-openapi-warnings)))
  ("results")))

(define-schema v0044-openapi-job-post-response "v0.0.44_openapi_job_post_response"
 "v0.0.44_openapi_job_post_response"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("results" (:ref v0044-job-array-response-array)) ("warnings" (:ref v0044-openapi-warnings)))
  nil))

(define-schema v0044-openapi-job-submit-response "v0.0.44_openapi_job_submit_response"
 "v0.0.44_openapi_job_submit_response"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("job_id" (:integer)) ("job_submit_user_msg" (:string))
   ("meta" (:ref v0044-openapi-meta)) ("step_id" (:string))
   ("warnings" (:ref v0044-openapi-warnings)))
  nil))

(define-schema v0044-openapi-kill-job-resp "v0.0.44_openapi_kill_job_resp"
 "v0.0.44_openapi_kill_job_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("status" (:ref v0044-kill-jobs-resp-msg)) ("warnings" (:ref v0044-openapi-warnings)))
  ("status")))

(define-schema v0044-openapi-kill-jobs-resp "v0.0.44_openapi_kill_jobs_resp"
 "v0.0.44_openapi_kill_jobs_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("status" (:ref v0044-kill-jobs-resp-msg)) ("warnings" (:ref v0044-openapi-warnings)))
  ("status")))

(define-schema v0044-openapi-licenses-resp "v0.0.44_openapi_licenses_resp"
 "v0.0.44_openapi_licenses_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("last_update" (:ref v0044-uint64-no-val-struct))
   ("licenses" (:ref v0044-licenses)) ("meta" (:ref v0044-openapi-meta))
   ("warnings" (:ref v0044-openapi-warnings)))
  ("licenses" "last_update")))

(define-schema v0044-openapi-meta "v0.0.44_openapi_meta" "v0.0.44_openapi_meta"
 (:object
  (("client" (:object (("group" (:string)) ("source" (:string)) ("user" (:string))) nil))
   ("command" (:ref v0044-string-array))
   ("plugin"
    (:object
     (("accounting_storage" (:string)) ("data_parser" (:string)) ("name" (:string))
      ("type" (:string)))
     nil))
   ("slurm"
    (:object
     (("cluster" (:string)) ("release" (:string))
      ("version" (:object (("major" (:string)) ("micro" (:string)) ("minor" (:string))) nil)))
     nil)))
  nil))

(define-schema v0044-openapi-nodes-resp "v0.0.44_openapi_nodes_resp" "v0.0.44_openapi_nodes_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("last_update" (:ref v0044-uint64-no-val-struct))
   ("meta" (:ref v0044-openapi-meta)) ("nodes" (:ref v0044-nodes))
   ("warnings" (:ref v0044-openapi-warnings)))
  ("nodes" "last_update")))

(define-schema v0044-openapi-partition-resp "v0.0.44_openapi_partition_resp"
 "v0.0.44_openapi_partition_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("last_update" (:ref v0044-uint64-no-val-struct))
   ("meta" (:ref v0044-openapi-meta)) ("partitions" (:ref v0044-partition-info-msg))
   ("warnings" (:ref v0044-openapi-warnings)))
  ("partitions" "last_update")))

(define-schema v0044-openapi-ping-array-resp "v0.0.44_openapi_ping_array_resp"
 "v0.0.44_openapi_ping_array_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("pings" (:ref v0044-controller-ping-array)) ("warnings" (:ref v0044-openapi-warnings)))
  ("pings")))

(define-schema v0044-openapi-reservation-mod-resp "v0.0.44_openapi_reservation_mod_resp"
 "v0.0.44_openapi_reservation_mod_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("reservations" (:ref v0044-reservation-desc-msg-list))
   ("warnings" (:ref v0044-openapi-warnings)))
  ("reservations")))

(define-schema v0044-openapi-reservation-resp "v0.0.44_openapi_reservation_resp"
 "v0.0.44_openapi_reservation_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("last_update" (:ref v0044-uint64-no-val-struct))
   ("meta" (:ref v0044-openapi-meta)) ("reservations" (:ref v0044-reservation-info-msg))
   ("warnings" (:ref v0044-openapi-warnings)))
  ("reservations" "last_update")))

(define-schema v0044-openapi-resource-layout-resp "v0.0.44_openapi_resource_layout_resp"
 "v0.0.44_openapi_resource_layout_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("nodes" (:ref v0044-node-resource-layout-list)) ("warnings" (:ref v0044-openapi-warnings)))
  ("nodes")))

(define-schema v0044-openapi-resp "v0.0.44_openapi_resp" "v0.0.44_openapi_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("warnings" (:ref v0044-openapi-warnings)))
  nil))

(define-schema v0044-openapi-shares-resp "v0.0.44_openapi_shares_resp"
 "v0.0.44_openapi_shares_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("shares" (:ref v0044-shares-resp-msg)) ("warnings" (:ref v0044-openapi-warnings)))
  ("shares")))

(define-schema v0044-openapi-slurmdbd-config-resp "v0.0.44_openapi_slurmdbd_config_resp"
 "v0.0.44_openapi_slurmdbd_config_resp"
 (:object
  (("accounts" (:ref v0044-account-list)) ("associations" (:ref v0044-assoc-list))
   ("clusters" (:ref v0044-cluster-rec-list)) ("errors" (:ref v0044-openapi-errors))
   ("instances" (:ref v0044-instance-list)) ("meta" (:ref v0044-openapi-meta))
   ("qos" (:ref v0044-qos-list)) ("tres" (:ref v0044-tres-list)) ("users" (:ref v0044-user-list))
   ("warnings" (:ref v0044-openapi-warnings)) ("wckeys" (:ref v0044-wckey-list)))
  nil))

(define-schema v0044-openapi-slurmdbd-jobs-resp "v0.0.44_openapi_slurmdbd_jobs_resp"
 "v0.0.44_openapi_slurmdbd_jobs_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("jobs" (:ref v0044-job-list))
   ("meta" (:ref v0044-openapi-meta)) ("warnings" (:ref v0044-openapi-warnings)))
  ("jobs")))

(define-schema v0044-openapi-slurmdbd-ping-resp "v0.0.44_openapi_slurmdbd_ping_resp"
 "v0.0.44_openapi_slurmdbd_ping_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("pings" (:ref v0044-slurmdbd-ping-array)) ("warnings" (:ref v0044-openapi-warnings)))
  ("pings")))

(define-schema v0044-openapi-slurmdbd-qos-removed-resp "v0.0.44_openapi_slurmdbd_qos_removed_resp"
 "v0.0.44_openapi_slurmdbd_qos_removed_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("removed_qos" (:ref v0044-string-list)) ("warnings" (:ref v0044-openapi-warnings)))
  ("removed_qos")))

(define-schema v0044-openapi-slurmdbd-qos-resp "v0.0.44_openapi_slurmdbd_qos_resp"
 "v0.0.44_openapi_slurmdbd_qos_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("qos" (:ref v0044-qos-list)) ("warnings" (:ref v0044-openapi-warnings)))
  ("qos")))

(define-schema v0044-openapi-slurmdbd-stats-resp "v0.0.44_openapi_slurmdbd_stats_resp"
 "v0.0.44_openapi_slurmdbd_stats_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("statistics" (:ref v0044-stats-rec)) ("warnings" (:ref v0044-openapi-warnings)))
  ("statistics")))

(define-schema v0044-openapi-tres-resp "v0.0.44_openapi_tres_resp" "v0.0.44_openapi_tres_resp"
 (:object
  (("TRES" (:ref v0044-tres-list)) ("errors" (:ref v0044-openapi-errors))
   ("meta" (:ref v0044-openapi-meta)) ("warnings" (:ref v0044-openapi-warnings)))
  ("TRES")))

(define-schema v0044-openapi-users-add-cond-resp "v0.0.44_openapi_users_add_cond_resp"
 "v0.0.44_openapi_users_add_cond_resp"
 (:object
  (("association_condition" (:ref v0044-users-add-cond)) ("errors" (:ref v0044-openapi-errors))
   ("meta" (:ref v0044-openapi-meta)) ("user" (:ref v0044-user-short))
   ("warnings" (:ref v0044-openapi-warnings)))
  ("association_condition" "user")))

(define-schema v0044-openapi-users-add-cond-resp-str "v0.0.44_openapi_users_add_cond_resp_str"
 "v0.0.44_openapi_users_add_cond_resp_str"
 (:object
  (("added_users" (:string)) ("errors" (:ref v0044-openapi-errors))
   ("meta" (:ref v0044-openapi-meta)) ("warnings" (:ref v0044-openapi-warnings)))
  ("added_users")))

(define-schema v0044-openapi-users-resp "v0.0.44_openapi_users_resp" "v0.0.44_openapi_users_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("users" (:ref v0044-user-list)) ("warnings" (:ref v0044-openapi-warnings)))
  ("users")))

(define-schema v0044-openapi-warning "v0.0.44_openapi_warning" "v0.0.44_openapi_warning"
 (:object (("description" (:string)) ("source" (:string))) nil))

(define-schema v0044-openapi-warnings "v0.0.44_openapi_warnings" "v0.0.44_openapi_warnings"
 (:array (:ref v0044-openapi-warning)))

(define-schema v0044-openapi-wckey-removed-resp "v0.0.44_openapi_wckey_removed_resp"
 "v0.0.44_openapi_wckey_removed_resp"
 (:object
  (("deleted_wckeys" (:ref v0044-string-list)) ("errors" (:ref v0044-openapi-errors))
   ("meta" (:ref v0044-openapi-meta)) ("warnings" (:ref v0044-openapi-warnings)))
  ("deleted_wckeys")))

(define-schema v0044-openapi-wckey-resp "v0.0.44_openapi_wckey_resp" "v0.0.44_openapi_wckey_resp"
 (:object
  (("errors" (:ref v0044-openapi-errors)) ("meta" (:ref v0044-openapi-meta))
   ("warnings" (:ref v0044-openapi-warnings)) ("wckeys" (:ref v0044-wckey-list)))
  ("wckeys")))

(define-schema v0044-part-prio "v0.0.44_part_prio" "v0.0.44_part_prio"
 (:object (("partition" (:string)) ("priority" (:integer))) nil))

(define-schema v0044-partition-info "v0.0.44_partition_info" "v0.0.44_partition_info"
 (:object
  (("accounts" (:object (("allowed" (:string)) ("deny" (:string))) nil)) ("alternate" (:string))
   ("cluster" (:string)) ("cpus" (:object (("task_binding" (:integer)) ("total" (:integer))) nil))
   ("defaults"
    (:object
     (("job" (:string)) ("memory_per_cpu" (:integer))
      ("partition_memory_per_cpu" (:ref v0044-uint64-no-val-struct))
      ("partition_memory_per_node" (:ref v0044-uint64-no-val-struct))
      ("time" (:ref v0044-uint32-no-val-struct)))
     nil))
   ("grace_time" (:integer)) ("groups" (:object (("allowed" (:string))) nil))
   ("maximums"
    (:object
     (("cpus_per_node" (:ref v0044-uint32-no-val-struct))
      ("cpus_per_socket" (:ref v0044-uint32-no-val-struct)) ("memory_per_cpu" (:integer))
      ("nodes" (:ref v0044-uint32-no-val-struct))
      ("over_time_limit" (:ref v0044-uint16-no-val-struct))
      ("oversubscribe" (:object (("flags" (:array (:string ("force")))) ("jobs" (:integer))) nil))
      ("partition_memory_per_cpu" (:ref v0044-uint64-no-val-struct))
      ("partition_memory_per_node" (:ref v0044-uint64-no-val-struct)) ("shares" (:integer))
      ("time" (:ref v0044-uint32-no-val-struct)))
     nil))
   ("minimums" (:object (("nodes" (:integer))) nil)) ("name" (:string)) ("node_sets" (:string))
   ("nodes"
    (:object (("allowed_allocation" (:string)) ("configured" (:string)) ("total" (:integer))) nil))
   ("partition"
    (:object (("state" (:array (:string ("INACTIVE" "UNKNOWN" "UP" "DOWN" "DRAIN"))))) nil))
   ("priority" (:object (("job_factor" (:integer)) ("tier" (:integer))) nil))
   ("qos" (:object (("allowed" (:string)) ("assigned" (:string)) ("deny" (:string))) nil))
   ("select_type"
    (:array
     (:string
      ("CPU" "SOCKET" "CORE" "BOARD" "MEMORY" "ONE_TASK_PER_CORE" "PACK_NODES"
       "CORE_DEFAULT_DIST_BLOCK" "LLN" "LINEAR"))))
   ("suspend_time" (:ref v0044-uint32-no-val-struct))
   ("timeouts"
    (:object
     (("resume" (:ref v0044-uint16-no-val-struct)) ("suspend" (:ref v0044-uint16-no-val-struct)))
     nil))
   ("topology" (:string))
   ("tres" (:object (("billing_weights" (:string)) ("configured" (:string))) nil)))
  nil))

(define-schema v0044-partition-info-msg "v0.0.44_partition_info_msg" "v0.0.44_partition_info_msg"
 (:array (:ref v0044-partition-info)))

(define-schema v0044-priority-by-partition "v0.0.44_priority_by_partition"
 "v0.0.44_priority_by_partition" (:array (:ref v0044-part-prio)))

(define-schema v0044-process-exit-code-verbose "v0.0.44_process_exit_code_verbose"
 "v0.0.44_process_exit_code_verbose"
 (:object
  (("return_code" (:ref v0044-uint32-no-val-struct))
   ("signal" (:object (("id" (:ref v0044-uint16-no-val-struct)) ("name" (:string))) nil))
   ("status" (:array (:string ("INVALID" "PENDING" "SUCCESS" "ERROR" "SIGNALED" "CORE_DUMPED")))))
  nil))

(define-schema v0044-qos "v0.0.44_qos" "v0.0.44_qos"
 (:object
  (("description" (:string))
   ("flags"
    (:array
     (:string
      ("NOT_SET" "ADD" "REMOVE" "DELETED" "PARTITION_MINIMUM_NODE" "PARTITION_MAXIMUM_NODE"
       "PARTITION_TIME_LIMIT" "ENFORCE_USAGE_THRESHOLD" "NO_RESERVE" "REQUIRED_RESERVATION"
       "DENY_LIMIT" "OVERRIDE_PARTITION_QOS" "PARTITION_QOS" "NO_DECAY" "USAGE_FACTOR_SAFE"
       "RELATIVE"))))
   ("id" (:integer))
   ("limits"
    (:object
     (("factor" (:ref v0044-float64-no-val-struct)) ("grace_time" (:integer))
      ("max"
       (:object
        (("accruing"
          (:object
           (("per"
             (:object
              (("account" (:ref v0044-uint32-no-val-struct))
               ("user" (:ref v0044-uint32-no-val-struct)))
              nil)))
           nil))
         ("active_jobs"
          (:object
           (("accruing" (:ref v0044-uint32-no-val-struct))
            ("count" (:ref v0044-uint32-no-val-struct)))
           nil))
         ("jobs"
          (:object
           (("active_jobs"
             (:object
              (("per"
                (:object
                 (("account" (:ref v0044-uint32-no-val-struct))
                  ("user" (:ref v0044-uint32-no-val-struct)))
                 nil)))
              nil))
            ("count" (:ref v0044-uint32-no-val-struct))
            ("per"
             (:object
              (("account" (:ref v0044-uint32-no-val-struct))
               ("user" (:ref v0044-uint32-no-val-struct)))
              nil)))
           nil))
         ("tres"
          (:object
           (("minutes"
             (:object
              (("per"
                (:object
                 (("account" (:ref v0044-tres-list)) ("job" (:ref v0044-tres-list))
                  ("qos" (:ref v0044-tres-list)) ("user" (:ref v0044-tres-list)))
                 nil))
               ("total" (:ref v0044-tres-list)))
              nil))
            ("per"
             (:object
              (("account" (:ref v0044-tres-list)) ("job" (:ref v0044-tres-list))
               ("node" (:ref v0044-tres-list)) ("user" (:ref v0044-tres-list)))
              nil))
            ("total" (:ref v0044-tres-list)))
           nil))
         ("wall_clock"
          (:object
           (("per"
             (:object
              (("job" (:ref v0044-uint32-no-val-struct)) ("qos" (:ref v0044-uint32-no-val-struct)))
              nil)))
           nil)))
        nil))
      ("min"
       (:object
        (("priority_threshold" (:ref v0044-uint32-no-val-struct))
         ("tres" (:object (("per" (:object (("job" (:ref v0044-tres-list))) nil))) nil)))
        nil)))
     nil))
   ("name" (:string))
   ("preempt"
    (:object
     (("exempt_time" (:ref v0044-uint32-no-val-struct)) ("list" (:ref v0044-qos-preempt-list))
      ("mode" (:array (:string ("DISABLED" "SUSPEND" "REQUEUE" "CANCEL" "GANG")))))
     nil))
   ("priority" (:ref v0044-uint32-no-val-struct))
   ("usage_factor" (:ref v0044-float64-no-val-struct))
   ("usage_threshold" (:ref v0044-float64-no-val-struct)))
  nil))

(define-schema v0044-qos-list "v0.0.44_qos_list" "v0.0.44_qos_list" (:array (:ref v0044-qos)))

(define-schema v0044-qos-preempt-list "v0.0.44_qos_preempt_list" "v0.0.44_qos_preempt_list"
 (:array (:string)))

(define-schema v0044-qos-string-id-list "v0.0.44_qos_string_id_list" "List of QOS names"
 (:array (:string)))

(define-schema v0044-reservation-core-spec "v0.0.44_reservation_core_spec"
 "v0.0.44_reservation_core_spec" (:object (("core" (:string)) ("node" (:string))) nil))

(define-schema v0044-reservation-desc-msg "v0.0.44_reservation_desc_msg"
 "v0.0.44_reservation_desc_msg"
 (:object
  (("accounts" (:ref v0044-csv-string)) ("burst_buffer" (:string)) ("comment" (:string))
   ("core_count" (:ref v0044-uint32-no-val-struct)) ("duration" (:ref v0044-uint32-no-val-struct))
   ("end_time" (:ref v0044-uint64-no-val-struct)) ("features" (:string))
   ("flags"
    (:array
     (:string
      ("MAINT" "NO_MAINT" "DAILY" "NO_DAILY" "WEEKLY" "NO_WEEKLY" "IGNORE_JOBS" "NO_IGNORE_JOBS"
       "ANY_NODES" "NO_ANY_NODES" "STATIC" "NO_STATIC" "PART_NODES" "NO_PART_NODES" "OVERLAP"
       "SPEC_NODES" "TIME_FLOAT" "REPLACE" "ALL_NODES" "PURGE_COMP" "WEEKDAY" "NO_WEEKDAY"
       "WEEKEND" "NO_WEEKEND" "FLEX" "NO_FLEX" "DURATION_PLUS" "DURATION_MINUS"
       "NO_HOLD_JOBS_AFTER_END" "REPLACE_DOWN" "NO_PURGE_COMP" "MAGNETIC" "NO_MAGNETIC" "SKIP"
       "HOURLY" "NO_HOURLY" "USER_DELETE" "FORCE_START" "NO_USER_DELETE" "REOCCURRING"
       "TRES_PER_NODE"))))
   ("groups" (:ref v0044-csv-string)) ("licenses" (:ref v0044-csv-string))
   ("max_start_delay" (:ref v0044-uint32-no-val-struct)) ("name" (:string))
   ("node_count" (:ref v0044-uint32-no-val-struct)) ("node_list" (:ref v0044-hostlist-string))
   ("partition" (:string))
   ("purge_completed" (:object (("time" (:ref v0044-uint32-no-val-struct))) nil))
   ("start_time" (:ref v0044-uint64-no-val-struct)) ("tres" (:ref v0044-tres-list))
   ("users" (:ref v0044-csv-string)))
  nil))

(define-schema v0044-reservation-desc-msg-list "v0.0.44_reservation_desc_msg_list"
 "v0.0.44_reservation_desc_msg_list" (:array (:ref v0044-reservation-desc-msg)))

(define-schema v0044-reservation-info "v0.0.44_reservation_info" "v0.0.44_reservation_info"
 (:object
  (("accounts" (:string)) ("burst_buffer" (:string)) ("core_count" (:integer))
   ("core_specializations" (:ref v0044-reservation-info-core-spec))
   ("end_time" (:ref v0044-uint64-no-val-struct)) ("features" (:string))
   ("flags"
    (:array
     (:string
      ("MAINT" "NO_MAINT" "DAILY" "NO_DAILY" "WEEKLY" "NO_WEEKLY" "IGNORE_JOBS" "NO_IGNORE_JOBS"
       "ANY_NODES" "NO_ANY_NODES" "STATIC" "NO_STATIC" "PART_NODES" "NO_PART_NODES" "OVERLAP"
       "SPEC_NODES" "TIME_FLOAT" "REPLACE" "ALL_NODES" "PURGE_COMP" "WEEKDAY" "NO_WEEKDAY"
       "WEEKEND" "NO_WEEKEND" "FLEX" "NO_FLEX" "DURATION_PLUS" "DURATION_MINUS"
       "NO_HOLD_JOBS_AFTER_END" "REPLACE_DOWN" "NO_PURGE_COMP" "MAGNETIC" "NO_MAGNETIC" "SKIP"
       "HOURLY" "NO_HOURLY" "USER_DELETE" "FORCE_START" "NO_USER_DELETE" "REOCCURRING"
       "TRES_PER_NODE"))))
   ("groups" (:string)) ("licenses" (:string)) ("max_start_delay" (:integer)) ("name" (:string))
   ("node_count" (:integer)) ("node_list" (:string)) ("partition" (:string))
   ("purge_completed" (:object (("time" (:ref v0044-uint32-no-val-struct))) nil))
   ("start_time" (:ref v0044-uint64-no-val-struct)) ("tres" (:string)) ("users" (:string))
   ("watts" (:ref v0044-uint32-no-val-struct)))
  nil))

(define-schema v0044-reservation-info-core-spec "v0.0.44_reservation_info_core_spec"
 "v0.0.44_reservation_info_core_spec" (:array (:ref v0044-reservation-core-spec)))

(define-schema v0044-reservation-info-msg "v0.0.44_reservation_info_msg"
 "v0.0.44_reservation_info_msg" (:array (:ref v0044-reservation-info)))

(define-schema v0044-reservation-mod-req "v0.0.44_reservation_mod_req"
 "v0.0.44_reservation_mod_req"
 (:object (("reservations" (:ref v0044-reservation-desc-msg-list))) nil))

(define-schema v0044-rollup-stats "v0.0.44_rollup_stats" "v0.0.44_rollup_stats"
 (:object
  (("daily"
    (:object
     (("count" (:integer))
      ("duration" (:object (("last" (:integer)) ("max" (:integer)) ("time" (:integer))) nil))
      ("last_run" (:integer)))
     nil))
   ("hourly"
    (:object
     (("count" (:integer))
      ("duration" (:object (("last" (:integer)) ("max" (:integer)) ("time" (:integer))) nil))
      ("last_run" (:integer)))
     nil))
   ("monthly"
    (:object
     (("count" (:integer))
      ("duration" (:object (("last" (:integer)) ("max" (:integer)) ("time" (:integer))) nil))
      ("last_run" (:integer)))
     nil)))
  ("hourly/count" "daily/count" "monthly/count" "hourly/last_run" "daily/last_run"
   "monthly/last_run" "hourly/duration/last" "daily/duration/last" "monthly/duration/last"
   "hourly/duration/max" "daily/duration/max" "monthly/duration/max" "hourly/duration/time"
   "daily/duration/time" "monthly/duration/time")))

(define-schema v0044-schedule-exit-fields "v0.0.44_schedule_exit_fields"
 "v0.0.44_schedule_exit_fields"
 (:object
  (("default_queue_depth" (:integer)) ("end_job_queue" (:integer)) ("licenses" (:integer))
   ("max_job_start" (:integer)) ("max_rpc_cnt" (:integer)) ("max_sched_time" (:integer)))
  nil))

(define-schema v0044-selected-step-list "v0.0.44_selected_step_list" "v0.0.44_selected_step_list"
 (:array (:string)))

(define-schema v0044-shares-float128-tres "v0.0.44_shares_float128_tres"
 "v0.0.44_shares_float128_tres" (:object (("name" (:string)) ("value" (:number))) nil))

(define-schema v0044-shares-float128-tres-list "v0.0.44_shares_float128_tres_list"
 "v0.0.44_shares_float128_tres_list" (:array (:ref v0044-shares-float128-tres)))

(define-schema v0044-shares-resp-msg "v0.0.44_shares_resp_msg" "v0.0.44_shares_resp_msg"
 (:object (("shares" (:ref v0044-assoc-shares-obj-list)) ("total_shares" (:integer))) nil))

(define-schema v0044-shares-uint64-tres "v0.0.44_shares_uint64_tres" "v0.0.44_shares_uint64_tres"
 (:object (("name" (:string)) ("value" (:ref v0044-uint64-no-val-struct))) nil))

(define-schema v0044-shares-uint64-tres-list "v0.0.44_shares_uint64_tres_list"
 "v0.0.44_shares_uint64_tres_list" (:array (:ref v0044-shares-uint64-tres)))

(define-schema v0044-slurm-step-id "v0.0.44_slurm_step_id" "v0.0.44_slurm_step_id"
 (:object
  (("job_id" (:ref v0044-uint32-no-val-struct)) ("sluid" (:string))
   ("step_het_component" (:ref v0044-uint32-no-val-struct)) ("step_id" (:string)))
  nil))

(define-schema v0044-slurmdbd-ping "v0.0.44_slurmdbd_ping" "v0.0.44_slurmdbd_ping"
 (:object
  (("hostname" (:string)) ("latency" (:integer)) ("primary" (:boolean)) ("responding" (:boolean)))
  ("hostname" "responding" "latency" "primary")))

(define-schema v0044-slurmdbd-ping-array "v0.0.44_slurmdbd_ping_array"
 "v0.0.44_slurmdbd_ping_array" (:array (:ref v0044-slurmdbd-ping)))

(define-schema v0044-stats-msg "v0.0.44_stats_msg" "v0.0.44_stats_msg"
 (:object
  (("agent_count" (:integer)) ("agent_queue_size" (:integer)) ("agent_thread_count" (:integer))
   ("bf_active" (:boolean)) ("bf_backfilled_het_jobs" (:integer)) ("bf_backfilled_jobs" (:integer))
   ("bf_cycle_counter" (:integer)) ("bf_cycle_last" (:integer)) ("bf_cycle_max" (:integer))
   ("bf_cycle_mean" (:integer)) ("bf_cycle_sum" (:integer)) ("bf_depth_mean" (:integer))
   ("bf_depth_mean_try" (:integer)) ("bf_depth_sum" (:integer)) ("bf_depth_try_sum" (:integer))
   ("bf_exit" (:ref v0044-bf-exit-fields)) ("bf_last_backfilled_jobs" (:integer))
   ("bf_last_depth" (:integer)) ("bf_last_depth_try" (:integer)) ("bf_queue_len" (:integer))
   ("bf_queue_len_mean" (:integer)) ("bf_queue_len_sum" (:integer)) ("bf_table_size" (:integer))
   ("bf_table_size_mean" (:integer)) ("bf_table_size_sum" (:integer))
   ("bf_when_last_cycle" (:ref v0044-uint64-no-val-struct)) ("dbd_agent_queue_size" (:integer))
   ("gettimeofday_latency" (:integer)) ("job_states_ts" (:ref v0044-uint64-no-val-struct))
   ("jobs_canceled" (:integer)) ("jobs_completed" (:integer)) ("jobs_failed" (:integer))
   ("jobs_pending" (:integer)) ("jobs_running" (:integer)) ("jobs_started" (:integer))
   ("jobs_submitted" (:integer)) ("parts_packed" (:integer))
   ("pending_rpcs" (:ref v0044-stats-msg-rpcs-queue))
   ("pending_rpcs_by_hostlist" (:ref v0044-stats-msg-rpcs-dump))
   ("req_time" (:ref v0044-uint64-no-val-struct))
   ("req_time_start" (:ref v0044-uint64-no-val-struct))
   ("rpcs_by_message_type" (:ref v0044-stats-msg-rpcs-by-type))
   ("rpcs_by_user" (:ref v0044-stats-msg-rpcs-by-user)) ("schedule_cycle_depth" (:integer))
   ("schedule_cycle_last" (:integer)) ("schedule_cycle_max" (:integer))
   ("schedule_cycle_mean" (:integer)) ("schedule_cycle_mean_depth" (:integer))
   ("schedule_cycle_per_minute" (:integer)) ("schedule_cycle_sum" (:integer))
   ("schedule_cycle_total" (:integer)) ("schedule_exit" (:ref v0044-schedule-exit-fields))
   ("schedule_queue_length" (:integer)) ("server_thread_count" (:integer)))
  nil))

(define-schema v0044-stats-msg-rpc-dump "v0.0.44_stats_msg_rpc_dump" "v0.0.44_stats_msg_rpc_dump"
 (:object
  (("count" (:ref v0044-hostlist-string)) ("message_type" (:string)) ("type_id" (:integer)))
  ("type_id" "message_type" "count")))

(define-schema v0044-stats-msg-rpc-queue "v0.0.44_stats_msg_rpc_queue"
 "v0.0.44_stats_msg_rpc_queue"
 (:object (("count" (:integer)) ("message_type" (:string)) ("type_id" (:integer)))
  ("type_id" "message_type" "count")))

(define-schema v0044-stats-msg-rpc-type "v0.0.44_stats_msg_rpc_type" "v0.0.44_stats_msg_rpc_type"
 (:object
  (("average_time" (:ref v0044-uint64-no-val-struct)) ("count" (:integer))
   ("cycle_last" (:integer)) ("cycle_max" (:integer)) ("dropped" (:integer))
   ("message_type" (:string)) ("queued" (:integer)) ("total_time" (:integer))
   ("type_id" (:integer)))
  ("type_id" "message_type" "count" "queued" "dropped" "cycle_last" "cycle_max" "total_time"
   "average_time")))

(define-schema v0044-stats-msg-rpc-user "v0.0.44_stats_msg_rpc_user" "v0.0.44_stats_msg_rpc_user"
 (:object
  (("average_time" (:ref v0044-uint64-no-val-struct)) ("count" (:integer))
   ("total_time" (:integer)) ("user" (:string)) ("user_id" (:integer)))
  ("user_id" "user" "count" "total_time" "average_time")))

(define-schema v0044-stats-msg-rpcs-by-type "v0.0.44_stats_msg_rpcs_by_type" "RPCs by type"
 (:array (:ref v0044-stats-msg-rpc-type)))

(define-schema v0044-stats-msg-rpcs-by-user "v0.0.44_stats_msg_rpcs_by_user" "RPCs by user"
 (:array (:ref v0044-stats-msg-rpc-user)))

(define-schema v0044-stats-msg-rpcs-dump "v0.0.44_stats_msg_rpcs_dump" "Pending RPCs by hostlist"
 (:array (:ref v0044-stats-msg-rpc-dump)))

(define-schema v0044-stats-msg-rpcs-queue "v0.0.44_stats_msg_rpcs_queue" "Pending RPCs"
 (:array (:ref v0044-stats-msg-rpc-queue)))

(define-schema v0044-stats-rec "v0.0.44_stats_rec" "v0.0.44_stats_rec"
 (:object
  (("RPCs" (:ref v0044-stats-rpc-list)) ("rollups" (:ref v0044-rollup-stats))
   ("time_start" (:integer)) ("users" (:ref v0044-stats-user-list)))
  nil))

(define-schema v0044-stats-rpc "v0.0.44_stats_rpc" "v0.0.44_stats_rpc"
 (:object
  (("count" (:integer)) ("rpc" (:string))
   ("time" (:object (("average" (:integer)) ("total" (:integer))) nil)))
  nil))

(define-schema v0044-stats-rpc-list "v0.0.44_stats_rpc_list" "v0.0.44_stats_rpc_list"
 (:array (:ref v0044-stats-rpc)))

(define-schema v0044-stats-user "v0.0.44_stats_user" "v0.0.44_stats_user"
 (:object
  (("count" (:integer)) ("time" (:object (("average" (:integer)) ("total" (:integer))) nil))
   ("user" (:string)))
  nil))

(define-schema v0044-stats-user-list "v0.0.44_stats_user_list" "v0.0.44_stats_user_list"
 (:array (:ref v0044-stats-user)))

(define-schema v0044-step "v0.0.44_step" "v0.0.44_step"
 (:object
  (("CPU"
    (:object
     (("governor" (:string))
      ("requested_frequency"
       (:object
        (("max" (:ref v0044-uint32-no-val-struct)) ("min" (:ref v0044-uint32-no-val-struct)))
        nil)))
     nil))
   ("exit_code" (:ref v0044-process-exit-code-verbose)) ("kill_request_user" (:string))
   ("nodes"
    (:object (("count" (:integer)) ("list" (:ref v0044-hostlist)) ("range" (:string))) nil))
   ("pid" (:string))
   ("state"
    (:array
     (:string
      ("PENDING" "RUNNING" "SUSPENDED" "COMPLETED" "CANCELLED" "FAILED" "TIMEOUT" "NODE_FAIL"
       "PREEMPTED" "BOOT_FAIL" "DEADLINE" "OUT_OF_MEMORY" "LAUNCH_FAILED" "REQUEUED" "REQUEUE_HOLD"
       "SPECIAL_EXIT" "RESIZING" "CONFIGURING" "COMPLETING" "STOPPED" "RECONFIG_FAIL"
       "POWER_UP_NODE" "REVOKED" "REQUEUE_FED" "RESV_DEL_HOLD" "SIGNALING" "STAGE_OUT"
       "EXPEDITING"))))
   ("statistics"
    (:object
     (("CPU" (:object (("actual_frequency" (:integer))) nil))
      ("energy" (:object (("consumed" (:ref v0044-uint64-no-val-struct))) nil)))
     nil))
   ("step"
    (:object
     (("id" (:string)) ("name" (:string)) ("stderr" (:string)) ("stderr_expanded" (:string))
      ("stdin" (:string)) ("stdin_expanded" (:string)) ("stdout" (:string))
      ("stdout_expanded" (:string)))
     nil))
   ("task" (:object (("distribution" (:string))) nil))
   ("tasks" (:object (("count" (:integer))) nil))
   ("time"
    (:object
     (("elapsed" (:integer)) ("end" (:ref v0044-uint64-no-val-struct))
      ("limit" (:ref v0044-uint32-no-val-struct)) ("start" (:ref v0044-uint64-no-val-struct))
      ("suspended" (:integer))
      ("system" (:object (("microseconds" (:integer)) ("seconds" (:integer))) nil))
      ("total" (:object (("microseconds" (:integer)) ("seconds" (:integer))) nil))
      ("user" (:object (("microseconds" (:integer)) ("seconds" (:integer))) nil)))
     nil))
   ("tres"
    (:object
     (("allocated" (:ref v0044-tres-list))
      ("consumed"
       (:object
        (("average" (:ref v0044-tres-list)) ("max" (:ref v0044-step-tres-usage-max))
         ("min" (:ref v0044-step-tres-usage-min)) ("total" (:ref v0044-tres-list)))
        nil))
      ("requested"
       (:object
        (("average" (:ref v0044-tres-list)) ("max" (:ref v0044-step-tres-req-max))
         ("min" (:ref v0044-step-tres-req-min)) ("total" (:ref v0044-tres-list)))
        nil)))
     nil)))
  nil))

(define-schema v0044-step-list "v0.0.44_step_list" "v0.0.44_step_list" (:array (:ref v0044-step)))

(define-schema v0044-step-tres-req-max "v0.0.44_step_tres_req_max" "v0.0.44_step_tres_req_max"
 (:array (:ref v0044-tres)))

(define-schema v0044-step-tres-req-min "v0.0.44_step_tres_req_min" "v0.0.44_step_tres_req_min"
 (:array (:ref v0044-tres)))

(define-schema v0044-step-tres-usage-max "v0.0.44_step_tres_usage_max"
 "v0.0.44_step_tres_usage_max" (:array (:ref v0044-tres)))

(define-schema v0044-step-tres-usage-min "v0.0.44_step_tres_usage_min"
 "v0.0.44_step_tres_usage_min" (:array (:ref v0044-tres)))

(define-schema v0044-string-array "v0.0.44_string_array" "v0.0.44_string_array" (:array (:string)))

(define-schema v0044-string-list "v0.0.44_string_list" "v0.0.44_string_list" (:array (:string)))

(define-schema v0044-tres "v0.0.44_tres" "v0.0.44_tres"
 (:object (("count" (:integer)) ("id" (:integer)) ("name" (:string)) ("type" (:string))) ("type")))

(define-schema v0044-tres-list "v0.0.44_tres_list" "v0.0.44_tres_list" (:array (:ref v0044-tres)))

(define-schema v0044-uint16-no-val-struct "v0.0.44_uint16_no_val_struct"
 "v0.0.44_uint16_no_val_struct"
 (:object (("infinite" (:boolean)) ("number" (:integer)) ("set" (:boolean))) nil))

(define-schema v0044-uint32-no-val-struct "v0.0.44_uint32_no_val_struct"
 "v0.0.44_uint32_no_val_struct"
 (:object (("infinite" (:boolean)) ("number" (:integer)) ("set" (:boolean))) nil))

(define-schema v0044-uint64-no-val-struct "v0.0.44_uint64_no_val_struct"
 "v0.0.44_uint64_no_val_struct"
 (:object (("infinite" (:boolean)) ("number" (:integer)) ("set" (:boolean))) nil))

(define-schema v0044-update-node-msg "v0.0.44_update_node_msg" "v0.0.44_update_node_msg"
 (:object
  (("address" (:ref v0044-hostlist-string)) ("comment" (:string)) ("cpu_bind" (:integer))
   ("extra" (:string)) ("features" (:ref v0044-csv-string))
   ("features_act" (:ref v0044-csv-string)) ("gres" (:string))
   ("hostname" (:ref v0044-hostlist-string)) ("name" (:ref v0044-hostlist-string))
   ("reason" (:string)) ("reason_uid" (:string)) ("resume_after" (:ref v0044-uint32-no-val-struct))
   ("state"
    (:array
     (:string
      ("INVALID" "UNKNOWN" "DOWN" "IDLE" "ALLOCATED" "ERROR" "MIXED" "FUTURE" "EXTERNAL" "RESERVED"
       "UNDRAIN" "CLOUD" "RESUME" "DRAIN" "COMPLETING" "NOT_RESPONDING" "POWERED_DOWN" "FAIL"
       "POWERING_UP" "MAINTENANCE" "REBOOT_REQUESTED" "REBOOT_CANCELED" "POWERING_DOWN"
       "DYNAMIC_FUTURE" "REBOOT_ISSUED" "PLANNED" "INVALID_REG" "POWER_DOWN" "POWER_UP"
       "POWER_DRAIN" "DYNAMIC_NORM" "BLOCKED"))))
   ("topology_str" (:string)) ("weight" (:ref v0044-uint32-no-val-struct)))
  nil))

(define-schema v0044-user "v0.0.44_user" "v0.0.44_user"
 (:object
  (("administrator_level" (:array (:string ("Not Set" "None" "Operator" "Administrator"))))
   ("associations" (:ref v0044-assoc-short-list)) ("coordinators" (:ref v0044-coord-list))
   ("default" (:object (("account" (:string)) ("qos" (:integer)) ("wckey" (:string))) nil))
   ("flags" (:array (:string ("NONE" "DELETED")))) ("name" (:string)) ("old_name" (:string))
   ("wckeys" (:ref v0044-wckey-list)))
  ("name")))

(define-schema v0044-user-list "v0.0.44_user_list" "v0.0.44_user_list" (:array (:ref v0044-user)))

(define-schema v0044-user-short "v0.0.44_user_short" "v0.0.44_user_short"
 (:object
  (("adminlevel" (:array (:string ("Not Set" "None" "Operator" "Administrator"))))
   ("defaultaccount" (:string)) ("defaultqos" (:integer)) ("defaultwckey" (:string)))
  nil))

(define-schema v0044-users-add-cond "v0.0.44_users_add_cond" "v0.0.44_users_add_cond"
 (:object
  (("accounts" (:ref v0044-string-list)) ("association" (:ref v0044-assoc-rec-set))
   ("clusters" (:ref v0044-string-list)) ("partitions" (:ref v0044-string-list))
   ("users" (:ref v0044-string-list)) ("wckeys" (:ref v0044-string-list)))
  ("users")))

(define-schema v0044-wckey "v0.0.44_wckey" "v0.0.44_wckey"
 (:object
  (("accounting" (:ref v0044-accounting-list)) ("cluster" (:string))
   ("flags" (:array (:string ("DELETED")))) ("id" (:integer)) ("name" (:string))
   ("user" (:string)))
  ("cluster" "name" "user")))

(define-schema v0044-wckey-list "v0.0.44_wckey_list" "v0.0.44_wckey_list"
 (:array (:ref v0044-wckey)))

(define-schema v0044-wckey-tag-struct "v0.0.44_wckey_tag_struct" "v0.0.44_wckey_tag_struct"
 (:object (("flags" (:array (:string ("ASSIGNED_DEFAULT")))) ("wckey" (:string)))
  ("wckey" "flags")))

(define-operation slurm-v0044-get-diag :get "/slurm/v0.0.44/diag/"
 "get diagnostics (GET /slurm/v0.0.44/diag/)
Returns data, HTTP status and response headers."
 nil nil nil (:ref v0044-openapi-diag-resp))

(define-operation slurm-v0044-post-job-allocate :post "/slurm/v0.0.44/job/allocate"
 "submit new job allocation without any steps that must be signaled to stop (POST /slurm/v0.0.44/job/allocate)
Returns data, HTTP status and response headers."
 nil (:ref v0044-job-alloc-req) nil (:ref v0044-openapi-job-alloc-resp))

(define-operation slurm-v0044-post-job-submit :post "/slurm/v0.0.44/job/submit"
 "submit new job (POST /slurm/v0.0.44/job/submit)
Returns data, HTTP status and response headers."
 nil (:ref v0044-job-submit-req) nil (:ref v0044-openapi-job-submit-response))

(define-operation slurm-v0044-delete-job :delete "/slurm/v0.0.44/job/{job_id}"
 "cancel or signal job (DELETE /slurm/v0.0.44/job/{job_id})
Returns data, HTTP status and response headers."
 ((job-id "job_id" :path t nil) (signal "signal" :query nil nil) (flags "flags" :query nil nil))
 nil nil (:ref v0044-openapi-kill-job-resp))

(define-operation slurm-v0044-get-job :get "/slurm/v0.0.44/job/{job_id}"
 "get job info (GET /slurm/v0.0.44/job/{job_id})
Returns data, HTTP status and response headers."
 ((job-id "job_id" :path t nil) (update-time "update_time" :query nil nil)
  (flags "flags" :query nil nil))
 nil nil (:ref v0044-openapi-job-info-resp))

(define-operation slurm-v0044-post-job :post "/slurm/v0.0.44/job/{job_id}"
 "update job (POST /slurm/v0.0.44/job/{job_id})
Returns data, HTTP status and response headers."
 ((job-id "job_id" :path t nil)) (:ref v0044-job-desc-msg) nil
 (:ref v0044-openapi-job-post-response))

(define-operation slurm-v0044-delete-jobs :delete "/slurm/v0.0.44/jobs/"
 "send signal to list of jobs (DELETE /slurm/v0.0.44/jobs/)
Returns data, HTTP status and response headers."
 nil (:ref v0044-kill-jobs-msg) nil (:ref v0044-openapi-kill-jobs-resp))

(define-operation slurm-v0044-get-jobs :get "/slurm/v0.0.44/jobs/"
 "get list of jobs (GET /slurm/v0.0.44/jobs/)
Returns data, HTTP status and response headers."
 ((update-time "update_time" :query nil nil) (flags "flags" :query nil nil)) nil nil
 (:ref v0044-openapi-job-info-resp))

(define-operation slurm-v0044-get-jobs-state :get "/slurm/v0.0.44/jobs/state/"
 "get list of job states (GET /slurm/v0.0.44/jobs/state/)
Returns data, HTTP status and response headers."
 ((job-id "job_id" :query nil nil)) nil nil (:ref v0044-openapi-job-info-resp))

(define-operation slurm-v0044-get-licenses :get "/slurm/v0.0.44/licenses/"
 "get all Slurm tracked license info (GET /slurm/v0.0.44/licenses/)
Returns data, HTTP status and response headers."
 nil nil nil (:ref v0044-openapi-licenses-resp))

(define-operation slurm-v0044-post-new-node :post "/slurm/v0.0.44/new/node/"
 "create node (POST /slurm/v0.0.44/new/node/)
Returns data, HTTP status and response headers."
 nil (:ref v0044-openapi-create-node-req) nil (:ref v0044-openapi-resp))

(define-operation slurm-v0044-delete-node :delete "/slurm/v0.0.44/node/{node_name}"
 "delete node (DELETE /slurm/v0.0.44/node/{node_name})
Returns data, HTTP status and response headers."
 ((node-name "node_name" :path t nil)) nil nil (:ref v0044-openapi-resp))

(define-operation slurm-v0044-get-node :get "/slurm/v0.0.44/node/{node_name}"
 "get node info (GET /slurm/v0.0.44/node/{node_name})
Returns data, HTTP status and response headers."
 ((node-name "node_name" :path t nil) (update-time "update_time" :query nil nil)
  (flags "flags" :query nil nil))
 nil nil (:ref v0044-openapi-nodes-resp))

(define-operation slurm-v0044-post-node :post "/slurm/v0.0.44/node/{node_name}"
 "update node properties (POST /slurm/v0.0.44/node/{node_name})
Returns data, HTTP status and response headers."
 ((node-name "node_name" :path t nil)) (:ref v0044-update-node-msg) nil (:ref v0044-openapi-resp))

(define-operation slurm-v0044-get-nodes :get "/slurm/v0.0.44/nodes/"
 "get node(s) info (GET /slurm/v0.0.44/nodes/)
Returns data, HTTP status and response headers."
 ((update-time "update_time" :query nil nil) (flags "flags" :query nil nil)) nil nil
 (:ref v0044-openapi-nodes-resp))

(define-operation slurm-v0044-post-nodes :post "/slurm/v0.0.44/nodes/"
 "batch update node(s) (POST /slurm/v0.0.44/nodes/)
Returns data, HTTP status and response headers."
 nil (:ref v0044-update-node-msg) nil (:ref v0044-openapi-resp))

(define-operation slurm-v0044-get-partition :get "/slurm/v0.0.44/partition/{partition_name}"
 "get partition info (GET /slurm/v0.0.44/partition/{partition_name})
Returns data, HTTP status and response headers."
 ((partition-name "partition_name" :path t nil) (update-time "update_time" :query nil nil)
  (flags "flags" :query nil nil))
 nil nil (:ref v0044-openapi-partition-resp))

(define-operation slurm-v0044-get-partitions :get "/slurm/v0.0.44/partitions/"
 "get all partition info (GET /slurm/v0.0.44/partitions/)
Returns data, HTTP status and response headers."
 ((update-time "update_time" :query nil nil) (flags "flags" :query nil nil)) nil nil
 (:ref v0044-openapi-partition-resp))

(define-operation slurm-v0044-get-ping :get "/slurm/v0.0.44/ping/"
 "ping test (GET /slurm/v0.0.44/ping/)
Returns data, HTTP status and response headers."
 nil nil nil (:ref v0044-openapi-ping-array-resp))

(define-operation slurm-v0044-get-reconfigure :get "/slurm/v0.0.44/reconfigure/"
 "request slurmctld reconfigure (GET /slurm/v0.0.44/reconfigure/)
Returns data, HTTP status and response headers."
 nil nil nil (:ref v0044-openapi-resp))

(define-operation slurm-v0044-post-reservation :post "/slurm/v0.0.44/reservation"
 "create or update a reservation (POST /slurm/v0.0.44/reservation)
Returns data, HTTP status and response headers."
 nil (:ref v0044-reservation-desc-msg) nil (:ref v0044-openapi-reservation-mod-resp))

(define-operation slurm-v0044-delete-reservation :delete
 "/slurm/v0.0.44/reservation/{reservation_name}"
 "delete a reservation (DELETE /slurm/v0.0.44/reservation/{reservation_name})
Returns data, HTTP status and response headers."
 ((reservation-name "reservation_name" :path t nil)) nil nil (:ref v0044-openapi-resp))

(define-operation slurm-v0044-get-reservation :get "/slurm/v0.0.44/reservation/{reservation_name}"
 "get reservation info (GET /slurm/v0.0.44/reservation/{reservation_name})
Returns data, HTTP status and response headers."
 ((reservation-name "reservation_name" :path t nil) (update-time "update_time" :query nil nil)) nil
 nil (:ref v0044-openapi-reservation-resp))

(define-operation slurm-v0044-get-reservations :get "/slurm/v0.0.44/reservations/"
 "get all reservation info (GET /slurm/v0.0.44/reservations/)
Returns data, HTTP status and response headers."
 ((update-time "update_time" :query nil nil)) nil nil (:ref v0044-openapi-reservation-resp))

(define-operation slurm-v0044-post-reservations :post "/slurm/v0.0.44/reservations/"
 "create or update reservations (POST /slurm/v0.0.44/reservations/)
Returns data, HTTP status and response headers."
 nil (:ref v0044-reservation-mod-req) nil (:ref v0044-openapi-reservation-mod-resp))

(define-operation slurm-v0044-get-resources :get "/slurm/v0.0.44/resources/{job_id}"
 "get resource layout info (GET /slurm/v0.0.44/resources/{job_id})
Returns data, HTTP status and response headers."
 ((job-id "job_id" :path t nil)) nil nil (:ref v0044-openapi-resource-layout-resp))

(define-operation slurm-v0044-get-shares :get "/slurm/v0.0.44/shares"
 "get fairshare info (GET /slurm/v0.0.44/shares)
Returns data, HTTP status and response headers."
 ((accounts "accounts" :query nil nil) (users "users" :query nil nil)) nil nil
 (:ref v0044-openapi-shares-resp))

(define-operation slurmdb-v0044-delete-account :delete "/slurmdb/v0.0.44/account/{account_name}"
 "Delete account (DELETE /slurmdb/v0.0.44/account/{account_name})
Returns data, HTTP status and response headers."
 ((account-name "account_name" :path t nil)) nil nil (:ref v0044-openapi-accounts-removed-resp))

(define-operation slurmdb-v0044-get-account :get "/slurmdb/v0.0.44/account/{account_name}"
 "Get account info (GET /slurmdb/v0.0.44/account/{account_name})
Returns data, HTTP status and response headers."
 ((account-name "account_name" :path t nil) (with-assocs "with_assocs" :query nil t)
  (with-coords "with_coords" :query nil t) (with-deleted "with_deleted" :query nil t))
 nil nil (:ref v0044-openapi-accounts-resp))

(define-operation slurmdb-v0044-get-accounts :get "/slurmdb/v0.0.44/accounts/"
 "Get account list (GET /slurmdb/v0.0.44/accounts/)
Returns data, HTTP status and response headers."
 ((description "description" :query nil nil) (deleted "DELETED" :query nil t)
  (withassociations "WithAssociations" :query nil t)
  (withcoordinators "WithCoordinators" :query nil t)
  (nousersarecoords "NoUsersAreCoords" :query nil t)
  (usersarecoords "UsersAreCoords" :query nil t))
 nil nil (:ref v0044-openapi-accounts-resp))

(define-operation slurmdb-v0044-post-accounts :post "/slurmdb/v0.0.44/accounts/"
 "Add/update list of accounts (POST /slurmdb/v0.0.44/accounts/)
Returns data, HTTP status and response headers."
 nil (:ref v0044-openapi-accounts-resp) nil (:ref v0044-openapi-resp))

(define-operation slurmdb-v0044-post-accounts-association :post
 "/slurmdb/v0.0.44/accounts_association/"
 "Add accounts with conditional association (POST /slurmdb/v0.0.44/accounts_association/)
Returns data, HTTP status and response headers."
 nil (:ref v0044-openapi-accounts-add-cond-resp) nil
 (:ref v0044-openapi-accounts-add-cond-resp-str))

(define-operation slurmdb-v0044-delete-association :delete "/slurmdb/v0.0.44/association/"
 "Delete association (DELETE /slurmdb/v0.0.44/association/)
Returns data, HTTP status and response headers."
 ((account "account" :query nil nil) (cluster "cluster" :query nil nil)
  (default-qos "default_qos" :query nil nil)
  (include-deleted-associations "Include deleted associations" :query nil t)
  (include-usage "Include usage" :query nil t)
  (filter-to-only-defaults "Filter to only defaults" :query nil t)
  (include-the-raw-qos-or-delta-qos "Include the raw QOS or delta_qos" :query nil t)
  (include-sub-acct-information "Include sub acct information" :query nil t)
  (exclude-parent-id-name "Exclude parent id/name" :query nil t)
  (exclude-limits-from-parents "Exclude limits from parents" :query nil t)
  (format "format" :query nil nil) (id "id" :query nil nil)
  (parent-account "parent_account" :query nil nil) (partition "partition" :query nil nil)
  (qos "qos" :query nil nil) (usage-end "usage_end" :query nil nil)
  (usage-start "usage_start" :query nil nil) (user "user" :query nil nil))
 nil nil (:ref v0044-openapi-assocs-removed-resp))

(define-operation slurmdb-v0044-get-association :get "/slurmdb/v0.0.44/association/"
 "Get association info (GET /slurmdb/v0.0.44/association/)
Returns data, HTTP status and response headers."
 ((account "account" :query nil nil) (cluster "cluster" :query nil nil)
  (default-qos "default_qos" :query nil nil)
  (include-deleted-associations "Include deleted associations" :query nil t)
  (include-usage "Include usage" :query nil t)
  (filter-to-only-defaults "Filter to only defaults" :query nil t)
  (include-the-raw-qos-or-delta-qos "Include the raw QOS or delta_qos" :query nil t)
  (include-sub-acct-information "Include sub acct information" :query nil t)
  (exclude-parent-id-name "Exclude parent id/name" :query nil t)
  (exclude-limits-from-parents "Exclude limits from parents" :query nil t)
  (format "format" :query nil nil) (id "id" :query nil nil)
  (parent-account "parent_account" :query nil nil) (partition "partition" :query nil nil)
  (qos "qos" :query nil nil) (usage-end "usage_end" :query nil nil)
  (usage-start "usage_start" :query nil nil) (user "user" :query nil nil))
 nil nil (:ref v0044-openapi-assocs-resp))

(define-operation slurmdb-v0044-delete-associations :delete "/slurmdb/v0.0.44/associations/"
 "Delete associations (DELETE /slurmdb/v0.0.44/associations/)
Returns data, HTTP status and response headers."
 ((account "account" :query nil nil) (cluster "cluster" :query nil nil)
  (default-qos "default_qos" :query nil nil)
  (include-deleted-associations "Include deleted associations" :query nil t)
  (include-usage "Include usage" :query nil t)
  (filter-to-only-defaults "Filter to only defaults" :query nil t)
  (include-the-raw-qos-or-delta-qos "Include the raw QOS or delta_qos" :query nil t)
  (include-sub-acct-information "Include sub acct information" :query nil t)
  (exclude-parent-id-name "Exclude parent id/name" :query nil t)
  (exclude-limits-from-parents "Exclude limits from parents" :query nil t)
  (format "format" :query nil nil) (id "id" :query nil nil)
  (parent-account "parent_account" :query nil nil) (partition "partition" :query nil nil)
  (qos "qos" :query nil nil) (usage-end "usage_end" :query nil nil)
  (usage-start "usage_start" :query nil nil) (user "user" :query nil nil))
 nil nil (:ref v0044-openapi-assocs-removed-resp))

(define-operation slurmdb-v0044-get-associations :get "/slurmdb/v0.0.44/associations/"
 "Get association list (GET /slurmdb/v0.0.44/associations/)
Returns data, HTTP status and response headers."
 ((account "account" :query nil nil) (cluster "cluster" :query nil nil)
  (default-qos "default_qos" :query nil nil)
  (include-deleted-associations "Include deleted associations" :query nil t)
  (include-usage "Include usage" :query nil t)
  (filter-to-only-defaults "Filter to only defaults" :query nil t)
  (include-the-raw-qos-or-delta-qos "Include the raw QOS or delta_qos" :query nil t)
  (include-sub-acct-information "Include sub acct information" :query nil t)
  (exclude-parent-id-name "Exclude parent id/name" :query nil t)
  (exclude-limits-from-parents "Exclude limits from parents" :query nil t)
  (format "format" :query nil nil) (id "id" :query nil nil)
  (parent-account "parent_account" :query nil nil) (partition "partition" :query nil nil)
  (qos "qos" :query nil nil) (usage-end "usage_end" :query nil nil)
  (usage-start "usage_start" :query nil nil) (user "user" :query nil nil))
 nil nil (:ref v0044-openapi-assocs-resp))

(define-operation slurmdb-v0044-post-associations :post "/slurmdb/v0.0.44/associations/"
 "Set associations info (POST /slurmdb/v0.0.44/associations/)
Returns data, HTTP status and response headers."
 nil (:ref v0044-openapi-assocs-resp) nil (:ref v0044-openapi-resp))

(define-operation slurmdb-v0044-delete-cluster :delete "/slurmdb/v0.0.44/cluster/{cluster_name}"
 "Delete cluster (DELETE /slurmdb/v0.0.44/cluster/{cluster_name})
Returns data, HTTP status and response headers."
 ((cluster-name "cluster_name" :path t nil) (classification "classification" :query nil nil)
  (cluster "cluster" :query nil nil) (federation "federation" :query nil nil)
  (flags "flags" :query nil nil) (format "format" :query nil nil)
  (rpc-version "rpc_version" :query nil nil) (usage-end "usage_end" :query nil nil)
  (usage-start "usage_start" :query nil nil) (with-deleted "with_deleted" :query nil t)
  (with-usage "with_usage" :query nil t))
 nil nil (:ref v0044-openapi-clusters-removed-resp))

(define-operation slurmdb-v0044-get-cluster :get "/slurmdb/v0.0.44/cluster/{cluster_name}"
 "Get cluster info (GET /slurmdb/v0.0.44/cluster/{cluster_name})
Returns data, HTTP status and response headers."
 ((cluster-name "cluster_name" :path t nil) (classification "classification" :query nil nil)
  (cluster "cluster" :query nil nil) (federation "federation" :query nil nil)
  (flags "flags" :query nil nil) (format "format" :query nil nil)
  (rpc-version "rpc_version" :query nil nil) (usage-end "usage_end" :query nil nil)
  (usage-start "usage_start" :query nil nil) (with-deleted "with_deleted" :query nil t)
  (with-usage "with_usage" :query nil t))
 nil nil (:ref v0044-openapi-clusters-resp))

(define-operation slurmdb-v0044-get-clusters :get "/slurmdb/v0.0.44/clusters/"
 "Get cluster list (GET /slurmdb/v0.0.44/clusters/)
Returns data, HTTP status and response headers."
 ((update-time "update_time" :query nil nil)) nil nil (:ref v0044-openapi-clusters-resp))

(define-operation slurmdb-v0044-post-clusters :post "/slurmdb/v0.0.44/clusters/"
 "Get cluster list (POST /slurmdb/v0.0.44/clusters/)
Returns data, HTTP status and response headers."
 ((update-time "update_time" :query nil nil)) (:ref v0044-openapi-clusters-resp) nil
 (:ref v0044-openapi-resp))

(define-operation slurmdb-v0044-get-config :get "/slurmdb/v0.0.44/config"
 "Dump all configuration information (GET /slurmdb/v0.0.44/config)
Returns data, HTTP status and response headers."
 nil nil nil (:ref v0044-openapi-slurmdbd-config-resp))

(define-operation slurmdb-v0044-post-config :post "/slurmdb/v0.0.44/config"
 "Load all configuration information (POST /slurmdb/v0.0.44/config)
Returns data, HTTP status and response headers."
 nil (:ref v0044-openapi-slurmdbd-config-resp) nil (:ref v0044-openapi-resp))

(define-operation slurmdb-v0044-get-diag :get "/slurmdb/v0.0.44/diag/"
 "Get slurmdb diagnostics (GET /slurmdb/v0.0.44/diag/)
Returns data, HTTP status and response headers."
 nil nil nil (:ref v0044-openapi-slurmdbd-stats-resp))

(define-operation slurmdb-v0044-get-instance :get "/slurmdb/v0.0.44/instance/"
 "Get instance info (GET /slurmdb/v0.0.44/instance/)
Returns data, HTTP status and response headers."
 ((cluster "cluster" :query nil nil) (extra "extra" :query nil nil)
  (format "format" :query nil nil) (instance-id "instance_id" :query nil nil)
  (instance-type "instance_type" :query nil nil) (node-list "node_list" :query nil nil)
  (time-end "time_end" :query nil nil) (time-start "time_start" :query nil nil))
 nil nil (:ref v0044-openapi-instances-resp))

(define-operation slurmdb-v0044-get-instances :get "/slurmdb/v0.0.44/instances/"
 "Get instance list (GET /slurmdb/v0.0.44/instances/)
Returns data, HTTP status and response headers."
 ((cluster "cluster" :query nil nil) (extra "extra" :query nil nil)
  (format "format" :query nil nil) (instance-id "instance_id" :query nil nil)
  (instance-type "instance_type" :query nil nil) (node-list "node_list" :query nil nil)
  (time-end "time_end" :query nil nil) (time-start "time_start" :query nil nil))
 nil nil (:ref v0044-openapi-instances-resp))

(define-operation slurmdb-v0044-get-job :get "/slurmdb/v0.0.44/job/{job_id}"
 "Get job info (GET /slurmdb/v0.0.44/job/{job_id})
Returns data, HTTP status and response headers."
 ((job-id "job_id" :path t nil)) nil nil (:ref v0044-openapi-slurmdbd-jobs-resp))

(define-operation slurmdb-v0044-post-job :post "/slurmdb/v0.0.44/job/{job_id}"
 "Update job (POST /slurmdb/v0.0.44/job/{job_id})
Returns data, HTTP status and response headers."
 ((job-id "job_id" :path t nil)) (:ref v0044-job-modify) nil (:ref v0044-openapi-job-modify-resp))

(define-operation slurmdb-v0044-get-jobs :get "/slurmdb/v0.0.44/jobs/"
 "Get job list (GET /slurmdb/v0.0.44/jobs/)
Returns data, HTTP status and response headers."
 ((account "account" :query nil nil) (association "association" :query nil nil)
  (cluster "cluster" :query nil nil) (constraints "constraints" :query nil nil)
  (scheduler-unset "scheduler_unset" :query nil t)
  (scheduled-on-submit "scheduled_on_submit" :query nil t)
  (scheduled-by-main "scheduled_by_main" :query nil t)
  (scheduled-by-backfill "scheduled_by_backfill" :query nil t)
  (job-started "job_started" :query nil t) (job-altered "job_altered" :query nil t)
  (exit-code "exit_code" :query nil nil) (show-duplicates "show_duplicates" :query nil t)
  (skip-steps "skip_steps" :query nil t)
  (disable-truncate-usage-time "disable_truncate_usage_time" :query nil t)
  (whole-hetjob "whole_hetjob" :query nil t)
  (disable-whole-hetjob "disable_whole_hetjob" :query nil t)
  (disable-wait-for-result "disable_wait_for_result" :query nil t)
  (usage-time-as-submit-time "usage_time_as_submit_time" :query nil t)
  (show-batch-script "show_batch_script" :query nil t)
  (show-job-environment "show_job_environment" :query nil t) (format "format" :query nil nil)
  (groups "groups" :query nil nil) (job-name "job_name" :query nil nil)
  (partition "partition" :query nil nil) (qos "qos" :query nil nil)
  (reason "reason" :query nil nil) (reservation "reservation" :query nil nil)
  (reservation-id "reservation_id" :query nil nil) (state "state" :query nil nil)
  (step "step" :query nil nil) (end-time "end_time" :query nil nil)
  (start-time "start_time" :query nil nil) (node "node" :query nil nil)
  (users "users" :query nil nil) (wckey "wckey" :query nil nil))
 nil nil (:ref v0044-openapi-slurmdbd-jobs-resp))

(define-operation slurmdb-v0044-post-jobs :post "/slurmdb/v0.0.44/jobs/"
 "Update jobs (POST /slurmdb/v0.0.44/jobs/)
Returns data, HTTP status and response headers."
 nil (:ref v0044-openapi-job-modify-req) nil (:ref v0044-openapi-job-modify-resp))

(define-operation slurmdb-v0044-get-ping :get "/slurmdb/v0.0.44/ping/"
 "ping test (GET /slurmdb/v0.0.44/ping/)
Returns data, HTTP status and response headers."
 nil nil nil (:ref v0044-openapi-slurmdbd-ping-resp))

(define-operation slurmdb-v0044-get-qos :get "/slurmdb/v0.0.44/qos/"
 "Get QOS list (GET /slurmdb/v0.0.44/qos/)
Returns data, HTTP status and response headers."
 ((description "description" :query nil nil)
  (include-deleted-qos "Include deleted QOS" :query nil t) (id "id" :query nil nil)
  (format "format" :query nil nil) (name "name" :query nil nil)
  (preempt-mode "preempt_mode" :query nil nil))
 nil nil (:ref v0044-openapi-slurmdbd-qos-resp))

(define-operation slurmdb-v0044-post-qos :post "/slurmdb/v0.0.44/qos/"
 "Add or update QOSs (POST /slurmdb/v0.0.44/qos/)
Returns data, HTTP status and response headers."
 ((description "description" :query nil nil)
  (include-deleted-qos "Include deleted QOS" :query nil t) (id "id" :query nil nil)
  (format "format" :query nil nil) (name "name" :query nil nil)
  (preempt-mode "preempt_mode" :query nil nil))
 (:ref v0044-openapi-slurmdbd-qos-resp) nil (:ref v0044-openapi-resp))

(define-operation slurmdb-v0044-delete-single-qos :delete "/slurmdb/v0.0.44/qos/{qos}"
 "Delete QOS (DELETE /slurmdb/v0.0.44/qos/{qos})
Returns data, HTTP status and response headers."
 ((qos "qos" :path t nil)) nil nil (:ref v0044-openapi-slurmdbd-qos-removed-resp))

(define-operation slurmdb-v0044-get-single-qos :get "/slurmdb/v0.0.44/qos/{qos}"
 "Get QOS info (GET /slurmdb/v0.0.44/qos/{qos})
Returns data, HTTP status and response headers."
 ((qos "qos" :path t nil) (with-deleted "with_deleted" :query nil t)) nil nil
 (:ref v0044-openapi-slurmdbd-qos-resp))

(define-operation slurmdb-v0044-get-tres :get "/slurmdb/v0.0.44/tres/"
 "Get TRES info (GET /slurmdb/v0.0.44/tres/)
Returns data, HTTP status and response headers."
 nil nil nil (:ref v0044-openapi-tres-resp))

(define-operation slurmdb-v0044-post-tres :post "/slurmdb/v0.0.44/tres/"
 "Add TRES (POST /slurmdb/v0.0.44/tres/)
Returns data, HTTP status and response headers."
 nil (:ref v0044-openapi-tres-resp) nil (:ref v0044-openapi-resp))

(define-operation slurmdb-v0044-delete-user :delete "/slurmdb/v0.0.44/user/{name}"
 "Delete user (DELETE /slurmdb/v0.0.44/user/{name})
Returns data, HTTP status and response headers."
 ((name "name" :path t nil)) nil nil (:ref v0044-openapi-resp))

(define-operation slurmdb-v0044-get-user :get "/slurmdb/v0.0.44/user/{name}"
 "Get user info (GET /slurmdb/v0.0.44/user/{name})
Returns data, HTTP status and response headers."
 ((name "name" :path t nil) (with-deleted "with_deleted" :query nil t)
  (with-assocs "with_assocs" :query nil t) (with-coords "with_coords" :query nil t)
  (with-wckeys "with_wckeys" :query nil t))
 nil nil (:ref v0044-openapi-users-resp))

(define-operation slurmdb-v0044-get-users :get "/slurmdb/v0.0.44/users/"
 "Get user list (GET /slurmdb/v0.0.44/users/)
Returns data, HTTP status and response headers."
 ((admin-level "admin_level" :query nil nil) (default-account "default_account" :query nil nil)
  (default-wckey "default_wckey" :query nil nil) (with-assocs "with_assocs" :query nil t)
  (with-coords "with_coords" :query nil t) (with-deleted "with_deleted" :query nil t)
  (with-wckeys "with_wckeys" :query nil t) (without-defaults "without_defaults" :query nil t))
 nil nil (:ref v0044-openapi-users-resp))

(define-operation slurmdb-v0044-post-users :post "/slurmdb/v0.0.44/users/"
 "Update users (POST /slurmdb/v0.0.44/users/)
Returns data, HTTP status and response headers."
 nil (:ref v0044-openapi-users-resp) nil (:ref v0044-openapi-resp))

(define-operation slurmdb-v0044-post-users-association :post "/slurmdb/v0.0.44/users_association/"
 "Add users with conditional association (POST /slurmdb/v0.0.44/users_association/)
Returns data, HTTP status and response headers."
 ((update-time "update_time" :query nil nil) (flags "flags" :query nil nil))
 (:ref v0044-openapi-users-add-cond-resp) nil (:ref v0044-openapi-users-add-cond-resp-str))

(define-operation slurmdb-v0044-delete-wckey :delete "/slurmdb/v0.0.44/wckey/{id}"
 "Delete wckey (DELETE /slurmdb/v0.0.44/wckey/{id})
Returns data, HTTP status and response headers."
 ((id "id" :path t nil)) nil nil (:ref v0044-openapi-wckey-removed-resp))

(define-operation slurmdb-v0044-get-wckey :get "/slurmdb/v0.0.44/wckey/{id}"
 "Get wckey info (GET /slurmdb/v0.0.44/wckey/{id})
Returns data, HTTP status and response headers."
 ((id "id" :path t nil)) nil nil (:ref v0044-openapi-wckey-resp))

(define-operation slurmdb-v0044-get-wckeys :get "/slurmdb/v0.0.44/wckeys/"
 "Get wckey list (GET /slurmdb/v0.0.44/wckeys/)
Returns data, HTTP status and response headers."
 ((cluster "cluster" :query nil nil) (format "format" :query nil nil) (id "id" :query nil nil)
  (name "name" :query nil nil) (only-defaults "only_defaults" :query nil t)
  (usage-end "usage_end" :query nil nil) (usage-start "usage_start" :query nil nil)
  (user "user" :query nil nil) (with-usage "with_usage" :query nil t)
  (with-deleted "with_deleted" :query nil t))
 nil nil (:ref v0044-openapi-wckey-resp))

(define-operation slurmdb-v0044-post-wckeys :post "/slurmdb/v0.0.44/wckeys/"
 "Add or update wckeys (POST /slurmdb/v0.0.44/wckeys/)
Returns data, HTTP status and response headers."
 ((cluster "cluster" :query nil nil) (format "format" :query nil nil) (id "id" :query nil nil)
  (name "name" :query nil nil) (only-defaults "only_defaults" :query nil t)
  (usage-end "usage_end" :query nil nil) (usage-start "usage_start" :query nil nil)
  (user "user" :query nil nil) (with-usage "with_usage" :query nil t)
  (with-deleted "with_deleted" :query nil t))
 (:ref v0044-openapi-wckey-resp) nil (:ref v0044-openapi-resp))
