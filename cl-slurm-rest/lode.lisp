(defpackage #:slurm-lode
  (:use #:cl))
(in-package #:slurm-lode)

(defun fixture-health ()
  ;; Fixed version-1 wrapper snapshot: compact controller ping and accounting 403.
  (slurm-monitor:render-health
   '(:version 1 :operation "system.health" :status :partial
     :result #((:object ("item" "controller") ("ok" :true)
                ("value" (:object ("state" "down") ("timestamp" 1700000000))))
               (:object ("item" "accounting") ("ok" :false)
                ("error" (:object ("type" "authorization-error") ("status" 403)))))
     :observations #())))

(autolith-asdf:defcommand health
  "Return an offline Slurm health fixture, not live cluster status. Takes no arguments."
  "(slurm.health)"
  :related ()
  :parameters ()
  (arguments)
  (if (zerop (hash-table-count arguments))
      (fixture-health)
      "{\"version\":1,\"operation\":\"slurm.health\",\"status\":\"failed\",\"error\":\"invalid-arguments\"}"))
