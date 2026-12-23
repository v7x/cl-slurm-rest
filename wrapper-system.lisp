(in-package #:slurm-wrapper)

(defparameter *services* '(:controller :accounting :both))
(defparameter *ping-formats* '(:native :gateway-compact))

(defun system-services (service)
  (ecase (choice service *services*)
    (:controller '(:controller)) (:accounting '(:accounting)) (:both '(:controller :accounting))))

(defun system-ping-route (service)
  (ecase service (:controller 'slurm:slurm-v0044-get-ping) (:accounting 'slurm:slurmdb-v0044-get-ping)))

(defun system-ping-one (session service format)
  (let* ((route (system-ping-route service))
         (envelope (ecase format
                     (:native (request session route))
                     (:gateway-compact
                      (slurm::decode-response (request session route :response-mode :raw) nil route))))
         (entries (ecase format (:native (items envelope :pings)) (:gateway-compact (vector envelope))))
         (up 0) (down 0))
    (loop for entry across entries for value = (field entry :responding) do
      (cond ((eq value slurm:json-true) (incf up))
            ((eq value slurm:json-false) (incf down))
            (t (error 'invalid-data :detail "Expected a boolean responding field in ping reply."))))
    (when (zerop (length entries)) (error 'invalid-data :detail "Ping reply contains no observations."))
    (object "service" service "timestamp" (unix-now) "pings" entries
            "state" (cond ((zerop down) :up) ((zerop up) :down) (t :mixed))
            "meta" (field envelope :meta) "warnings" (field envelope :warnings))))

(define-domain-operation "system" "ping" :read (session &key (service :both) (format :native))
  "Return independently timestamped outcomes for the selected services."
  (:choices (list :service *services* :format *ping-formats*))
  (let ((format (choice format *ping-formats*)))
    (batch (system-services service) (lambda (service) (system-ping-one session service format)))))

(define-domain-operation "system" "health" :read (session &key (format :native))
  "Report the controller and accounting pings independently; a failed observation is not a down ping."
  (:choices (list :format *ping-formats*))
  (system-ping session :format format))

(defun system-diagnostics-one (session service)
  (request session (ecase service
                     (:controller 'slurm:slurm-v0044-get-diag)
                     (:accounting 'slurm:slurmdb-v0044-get-diag))))

(define-domain-operation "system" "diagnostics" :read (session &key (service :both))
  "Retrieve diagnostic counters from each selected service."
  (:choices (list :service *services*))
  (batch (system-services service) (lambda (service) (system-diagnostics-one session service))))

(defun system-statistics (session predicate)
  (let ((stats (field (system-diagnostics-one session :controller) :statistics))
        (result (object)))
    (unless (hash-table-p (json-value stats))
      (error 'invalid-data :detail "Diagnostics reply has no statistics object."))
    (maphash (lambda (key value) (when (funcall predicate key) (setf (gethash key result) value)))
             (json-value stats))
    result))

(define-domain-operation "system" "scheduler-stats" :read (session)
  "Report scheduling cycle statistics."
  (system-statistics session (lambda (key) (eql 0 (search "schedule_" key)))))

(define-domain-operation "system" "backfill-stats" :read (session)
  "Report backfill scheduling statistics."
  (system-statistics session (lambda (key) (eql 0 (search "bf_" key)))))

(define-domain-operation "system" "rpc-stats" :read (session)
  "Report RPC counts by message and user, including pending requests."
  (system-statistics session (lambda (key) (member key '("rpcs_by_message_type" "rpcs_by_user"
                                                        "pending_rpcs" "pending_rpcs_by_hostlist")
                                                 :test #'string=))))

(define-domain-operation "system" "version" :read (session &key (service :controller) (format :native))
  "Read plugin and server versions from ping responses."
  (:choices (list :service *services* :format *ping-formats*))
  (let ((format (choice format *ping-formats*)))
    (object "api_version" (session-api-version session)
            "servers" (batch (system-services service)
                             (lambda (service)
                               (let* ((ping (system-ping-one session service format))
                                      (meta (field ping :meta)))
                                 (object "slurm" (field meta :slurm) "plugins" (field meta :plugin))))))))

(defun system-get-openapi (client)
  ;; Some gateways only publish /openapi.json. Try the older discovery
  ;; path only for a missing document, never for an authorization failure.
  (flet ((fetch (path)
           (slurm::perform-operation client 'system-get-openapi :get path nil nil
                                     nil nil nil nil nil nil :model)))
    (handler-case (fetch "/openapi.json")
      (slurm:http-error (e)
        (if (= 404 (slurm:error-status e)) (fetch "/openapi/v3") (error e))))))

(defun system-remote-routes (session)
  (let* ((document (request session #'system-get-openapi))
         (paths (field document "paths"))
         (routes nil))
    (unless (and (hash-table-p paths) (stringp (field document "openapi")))
      (error 'invalid-data :detail "Discovery reply is not an OpenAPI document."))
    (maphash (lambda (path methods)
               (unless (hash-table-p methods)
                 (error 'invalid-data :detail "Expected an OpenAPI path item."))
               (dolist (method '("get" "put" "post" "delete" "options" "head" "patch" "trace"))
                 (when (hash-table-p (gethash method methods))
                   (push (object "path" path "method" (string-upcase method)) routes))))
             paths)
    (coerce (sort routes #'string< :key (lambda (route)
                                        (concatenate 'string (field route "path") " " (field route "method"))))
            'vector)))
(define-domain-operation "system" "capabilities" :read (session &key (service :controller) (format :native))
  "Report discovered REST routes and observed plugin metadata, without inferring authorization."
  (:choices (list :service *services* :format *ping-formats*))
  (object "version" (system-version session :service service :format format)
          "wrapper_operations" (map 'vector (lambda (descriptor)
                                             (object "domain" (operation-domain descriptor)
                                                     "name" (operation-name descriptor)
                                                     "class" (operation-class descriptor)))
                                    (operations))
          "remote_routes" (aref (batch '("openapi")
                                       (lambda (item)
                                         (declare (ignore item))
                                         (system-remote-routes session)))
                                0)))

(define-domain-operation "system" "snapshot" :read (session)
  "Sample nodes, partitions, jobs, reservations and diagnostics separately."
  (let ((sources (list (cons "nodes" 'slurm:slurm-v0044-get-nodes)
                       (cons "partitions" 'slurm:slurm-v0044-get-partitions)
                       (cons "jobs" 'slurm:slurm-v0044-get-jobs)
                       (cons "reservations" 'slurm:slurm-v0044-get-reservations)
                       (cons "diagnostics" 'slurm:slurm-v0044-get-diag))))
    (object "atomic" slurm:json-false
            "observations" (batch (mapcar #'car sources)
                                  (lambda (name)
                                    (let ((value (request session (cdr (assoc name sources :test #'equal)))))
                                  (object "timestamp" (unix-now) "response" value)))))))

(define-domain-operation "system" "reconfigure" :admin (session)
  "Ask the controller to reread its configuration. This changes state despite the route using GET."
  (request session 'slurm:slurm-v0044-get-reconfigure))
