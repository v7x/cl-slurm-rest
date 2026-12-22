(asdf:defsystem "slurm"
  :defsystem-depends-on ("autolith-asdf")
  :class autolith-asdf:system
  :version "0.1.0"
  :depends-on ("cl-slurm-rest/monitor")
  :capabilities ("tool")
  :components ((:file "lode")))
