(asdf:defsystem "slurm"
  :defsystem-depends-on ("autolith-asdf")
  :class autolith-asdf:system
  :version "0.1.0"
  :depends-on ((:version "autolith" "0.79.0") "setinka" "cl-slurm-rest/wrapper")
  :capabilities ("tool")
  :activate "slurm-lode:activate"
  :components ((:module "lode"
                :serial t
                :components ((:file "package") (:file "config")
                             (:file "commands") (:file "tools")))))
