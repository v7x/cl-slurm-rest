(defpackage #:slurm-monitor/tests
  (:use #:cl)
  (:export #:run-tests))
(in-package #:slurm-monitor/tests)

(defun parse-report (text)
  (assert (<= (length (babel:string-to-octets text :encoding :utf-8)) 4096))
  (assert (not (search "private-fixture" text)))
  (let ((report (yason:parse text :json-arrays-as-vectors t)))
    (assert (= 1 (gethash "version" report)))
    (assert (equal "slurm.health" (gethash "operation" report)))
    (assert (= 4 (hash-table-count report)))
    report))

(defun check-failure (text code)
  (let ((report (parse-report text)))
    (assert (equal "failed" (gethash "status" report)))
    (assert (equal code (gethash "error" report)))))

(defun check-service (entry service expected)
  (assert (equal service (gethash "service" entry)))
  (if (keywordp expected)
      (progn
        (assert (= 3 (hash-table-count entry)))
        (assert (typep (gethash "timestamp" entry) '(integer 0 *)))
        (assert (equal (string-downcase expected) (gethash "state" entry))))
      (progn
        (assert (= 2 (hash-table-count entry)))
        (assert (equal expected (gethash "error" entry))))))

(defun reply (response)
  (etypecase response
    (string (values response 200 '(("x-test" . "private-fixture"))))
    (integer (values "private-fixture" response nil))
    (keyword (ecase response
               (:timeout (error "private-fixture: timeout"))
               (:tls (error 'slurm::curl-error :status 60))))))

(defun check-query (format controller accounting status first second)
  (let* ((calls nil)
         (session (slurm-wrapper:make-session
                   :auth :none :base-url "https://monitor.invalid"
                   :transport (lambda (method url headers body connect read mode)
                                (declare (ignore headers connect read))
                                (push (list method url body mode) calls)
                                (reply (if (search "/slurmdb/" url) accounting controller)))))
         (mode (if (eq format :native) :model :raw))
         (report (parse-report (slurm-monitor:health session :format format)))
         (services (gethash "services" report)))
    (assert (equal (reverse calls)
                   `((:get "https://monitor.invalid/slurm/v0.0.44/ping/" nil ,mode)
                     (:get "https://monitor.invalid/slurmdb/v0.0.44/ping/" nil ,mode))))
    (assert (equal status (gethash "status" report)))
    (assert (= 2 (length services)))
    (check-service (aref services 0) "controller" first)
    (check-service (aref services 1) "accounting" second)))

(defun check-offline ()
  (let* ((calls 0)
         (session (slurm-wrapper:make-session
                   :auth :none :base-url "https://monitor.invalid"
                   :transport (lambda (&rest arguments)
                                (declare (ignore arguments))
                                (incf calls)
                                (reply "{\"pings\":[{\"responding\":true}]}")))))
    (check-failure (slurm-monitor:health nil) "configuration")
    (check-failure (slurm-monitor:health session :format :unknown) "configuration")
    (assert (zerop calls))
    (let* ((snapshot (slurm-wrapper:system-health session :output :sexp))
           (text (slurm-monitor:render-health snapshot)))
      (assert (equal "ok" (gethash "status" (parse-report text))))
      (assert (equal text (slurm-monitor:render-health snapshot)))
      (setf (getf snapshot :operation) "jobs.list")
      (check-failure (slurm-monitor:render-health snapshot) "invalid-snapshot")
      (assert (= calls 2))))
  ;; Under 4096 characters but over 4096 bytes. The fallback must itself parse.
  (check-failure (slurm-monitor::bounded-json
                  (slurm:json-object "data" (make-string 2100 :initial-element #\λ)))
                 "output-too-large"))

(defun run-tests ()
  (let ((up "{\"pings\":[{\"responding\":true,\"hostname\":\"private-fixture\"}]}")
        (mixed "{\"pings\":[{\"responding\":true},{\"responding\":false}]}")
        (down "{\"responding\":false,\"meta\":{\"site\":\"private-fixture\"},\"warnings\":[\"private-fixture\"]}"))
    (check-query :native up up "ok" :up :up)
    (check-query :native mixed up "ok" :mixed :up)
    (check-query :gateway-compact down 403 "partial" :down "authorization")
    (check-query :gateway-compact 401 down "partial" "authentication" :down)
    (check-query :gateway-compact "{\"errors\":[{\"description\":\"private-fixture\"}]}" 503
                 "failed" "slurm" "http")
    (check-query :native :timeout :tls "failed" "transport" "tls")
    (check-query :native "{\"pings\":[]}" "{" "failed" "malformed-response" "malformed-response")
    (check-query :gateway-compact up "{\"responding\":1}" "failed" "malformed-response" "malformed-response"))
  (check-offline)
  t)
