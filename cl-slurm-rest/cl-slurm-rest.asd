(asdf:defsystem "cl-slurm-rest"
  :description "Common Lisp client for the Slurm v0.0.44 REST API"
  :version "0.1.0"
  :depends-on ("dexador" "cl+ssl" "quri" "yason" "alexandria" "babel" "flexi-streams")
  :serial t
  :components ((:file "package") (:file "models") (:file "curl-transport") (:file "client") (:file "api"))
  :in-order-to ((asdf:test-op (asdf:test-op "cl-slurm-rest/tests"))))

(asdf:defsystem "cl-slurm-rest/generator"
  :description "Regenerate the Lisp client API from openapi.json"
  :depends-on ("yason")
  :components ((:file "generate")))

(asdf:defsystem "cl-slurm-rest/tests"
  :depends-on ("cl-slurm-rest" "cl-slurm-rest/generator" "usocket")
  :components ((:file "tests"))
  :perform (asdf:test-op (op system)
             (declare (ignore op system))
             (uiop:symbol-call :cl-slurm-rest/tests :run-tests)))

(asdf:defsystem "cl-slurm-rest/workflows"
  :description "Authenticated Slurm REST sessions"
  :depends-on ("cl-slurm-rest" "quri")
  :components ((:file "workflows"))
  :in-order-to ((asdf:test-op (asdf:test-op "cl-slurm-rest/workflows/tests"))))

(asdf:defsystem "cl-slurm-rest/workflows/tests"
  :depends-on ("cl-slurm-rest/workflows" "usocket" "cl+ssl")
  :serial t
  :components ((:file "workflows-tests") (:file "tls-tests"))
  :perform (asdf:test-op (op system)
             (declare (ignore op system))
             (uiop:symbol-call :cl-slurm-rest/workflows/tests :run-tests)))

(asdf:defsystem "cl-slurm-rest/wrapper"
  :description "Slurm domain operations for Common Lisp"
  :depends-on ("cl-slurm-rest/workflows" "babel")
  :serial t
  :components ((:file "wrapper") (:file "wrapper-output")
               (:file "wrapper-jobs") (:file "wrapper-inventory")
               (:file "wrapper-identity") (:file "wrapper-accounting") (:file "wrapper-system")
               (:file "wrapper-hostlist") (:file "wrapper-human") (:file "wrapper-groups"))
  :in-order-to ((asdf:test-op (asdf:test-op "cl-slurm-rest/wrapper/tests"))))

(asdf:defsystem "cl-slurm-rest/wrapper/cli"
  :description "Command-line interface for the Slurm wrapper"
  :depends-on ("cl-slurm-rest/wrapper" "yason")
  :components ((:file "wrapper-cli"))
  :in-order-to ((asdf:test-op (asdf:test-op "cl-slurm-rest/wrapper/cli/tests"))))

(asdf:defsystem "cl-slurm-rest/wrapper/tests"
  :depends-on ("cl-slurm-rest/wrapper")
  :components ((:file "wrapper-tests") (:file "wrapper-jobs-tests")
               (:file "wrapper-inventory-tests") (:file "wrapper-identity-tests")
               (:file "wrapper-accounting-tests") (:file "wrapper-hostlist-tests")
               (:file "wrapper-groups-tests") (:file "wrapper-output-tests"))
  :perform (asdf:test-op (op system)
             (declare (ignore op system))
             (uiop:symbol-call :slurm-wrapper :run-wrapper-tests)))

(asdf:defsystem "cl-slurm-rest/wrapper/cli/tests"
  :depends-on ("cl-slurm-rest/wrapper/cli")
  :components ((:file "wrapper-cli-tests"))
  :perform (asdf:test-op (op system)
             (declare (ignore op system))
             (uiop:symbol-call :slurm-wrapper/cli/tests :run-tests)))

(asdf:defsystem "cl-slurm-rest/monitor"
  :description "Bounded JSON health reports for Slurm monitoring"
  :depends-on ("cl-slurm-rest/wrapper" "yason" "babel")
  :components ((:file "monitor"))
  :in-order-to ((asdf:test-op (asdf:test-op "cl-slurm-rest/monitor/tests"))))

(asdf:defsystem "cl-slurm-rest/monitor/tests"
  :depends-on ("cl-slurm-rest/monitor")
  :components ((:file "monitor-tests"))
  :perform (asdf:test-op (op system)
             (declare (ignore op system))
             (uiop:symbol-call :slurm-monitor/tests :run-tests)))
