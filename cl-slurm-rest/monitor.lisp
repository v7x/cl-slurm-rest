(defpackage #:slurm-monitor
  (:use #:cl)
  (:import-from #:slurm #:json-object)
  (:import-from #:slurm-wrapper #:sexp-field)
  (:export #:health #:render-health))
(in-package #:slurm-monitor)

(defun encode (object)
  (let ((*print-base* 10) (*print-radix* nil))
    (with-output-to-string (stream) (yason:encode object stream))))

(defun failure (code)
  (encode (json-object "version" 1 "operation" "slurm.health" "status" "failed" "error" code)))

(defun bounded-json (report)
  (let ((text (encode report)))
    (if (<= (length (babel:string-to-octets text :encoding :utf-8)) 4096)
        text
        (failure "output-too-large"))))

(defun failure-code (name)
  ;; The wrapper encodes API-ERROR as slurm-api. Never copy a condition report.
  (or (second (assoc name '(("credential-error" "configuration")
                            ("invalid-argument" "configuration")
                            ("unsupported-operation" "configuration")
                            ("tls-error" "tls")
                            ("transport-error" "transport")
                            ("authentication-error" "authentication")
                            ("authorization-error" "authorization")
                            ("http-error" "http")
                            ("api-error" "slurm")
                            ("slurm-api" "slurm")
                            ("response-error" "malformed-response")
                            ("invalid-data" "malformed-response"))
                     :test #'equal))
      "internal"))

(defun service-report (item service)
  (unless (equal service (sexp-field item :item))
    (error 'slurm-wrapper:invalid-data :detail "Unexpected ping service."))
  (ecase (sexp-field item :ok)
    (:false
     (let ((type (sexp-field (sexp-field item :error) :type)))
       (json-object "service" service "error" (failure-code type))))
    (:true
     (let* ((value (sexp-field item :value))
            (time (sexp-field value :timestamp))
            (state (sexp-field value :state)))
       (unless (and (typep time '(unsigned-byte 64))
                    (member state '("up" "mixed" "down") :test #'equal))
         (error 'slurm-wrapper:invalid-data :detail "Invalid ping observation."))
       (json-object "service" service "timestamp" time "state" state)))))

(defun render-health (snapshot)
  "Project a version-1 SYSTEM.HEALTH snapshot into at most 4096 UTF-8 bytes of JSON."
  (handler-case
      (let ((items (getf (slurm-wrapper:render-result snapshot :output :sexp) :result)))
        (unless (and (typep items '(vector t 2))
                     (equal "system.health" (getf snapshot :operation)))
          (return-from render-health (failure "invalid-snapshot")))
        (let* ((services (map 'vector #'service-report items #("controller" "accounting")))
               (failed (count-if (lambda (service) (gethash "error" service)) services))
               (status (aref #(:ok :partial :failed) failed)))
          (unless (eq status (getf snapshot :status))
            (return-from render-health (failure "invalid-snapshot")))
          (bounded-json (json-object "version" 1 "operation" "slurm.health"
                                     "status" (string-downcase status) "services" services))))
    ((or slurm-wrapper:wrapper-error type-error) () (failure "invalid-snapshot"))))

(defun health (session &key (format :native))
  "Read both services once using :NATIVE or :GATEWAY-COMPACT and return JSON."
  (unless (and (typep session 'slurm-wrapper:session) (member format '(:native :gateway-compact)))
    (return-from health (failure "configuration")))
  (handler-case
      (render-health (slurm-wrapper:system-health session :format format :output :sexp))
    ((or slurm:slurm-error slurm-wrapper:wrapper-error) (condition)
      (failure (failure-code (string-downcase (type-of condition)))))
    (error () (failure "internal"))))
