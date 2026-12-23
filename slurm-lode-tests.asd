;; Autolith 0.78.0 preflight requires a single system in the Lode manifest
;; and excludes :in-order-to, so run the integration suite separately.
(asdf:defsystem "slurm-lode-tests"
  :depends-on ("slurm")
  :serial t
  :components ((:file "lode/commands-tests") (:file "lode/contract-tests") (:file "lode/tests"))
  :perform (asdf:test-op (op system)
             (declare (ignore op system))
             (uiop:symbol-call :slurm-lode :run-tests)))
