(in-package #:slurm-lode)

(defvar *transport* nil "Dynamically bind in offline integration tests.")

(defun domain-description (domain)
  (let ((operations (loop for op in (slurm-wrapper:operations)
                          when (string= domain (slurm-wrapper:operation-domain op)) collect op)))
    (with-output-to-string (out)
      (format out "Slurm ~A." domain)
      (dolist (class '(:read :write :admin))
        (let ((names (loop for op in operations
                           when (eq class (slurm-wrapper:operation-class op))
                             collect (slurm-wrapper:operation-name op))))
          (when names (format out " ~:(~A~): ~{~A~^, ~}." class names)))))))

(defun resolve-profile (settings name)
  ;; A Lode handler receives arguments, not the caller's conversation. Never
  ;; guess a target from the last conversation to change its preferences.
  (or (and (stringp name)
           (find name (slurm-wrapper:settings-profile-names settings) :test #'string-equal))
      (error 'slurm-wrapper:invalid-argument :detail "Supply a configured Slurm profile name.")))

(defun dispatch (domain arguments)
  (let* ((name (gethash "operation" arguments))
         (descriptor (or (and (stringp name) (slurm-wrapper:find-operation domain name))
                         (error 'slurm-wrapper:unsupported-operation
                                :detail "Unknown operation for this domain."))))
    (when (eq t (gethash "help" arguments))
      (return-from dispatch (slurm-wrapper:operation-help descriptor)))
    (let* ((settings (settings))
           (profile (resolve-profile settings (gethash "profile" arguments))))
      (handler-case
          (slurm-wrapper:invoke-profile settings profile descriptor (gethash "args" arguments)
                                        :output (gethash "output" arguments)
                                        :max-bytes (gethash "max-bytes" arguments)
                                        :transport *transport*)
        ;; The host displays condition reports. A type error can print its datum.
        (type-error () (error 'slurm-wrapper:invalid-argument
                              :detail "Invalid Slurm data type. Check the operation signature."))))))

(defmacro define-domain-tools ()
  "Generate a fixed-domain command per registry group, with one shared handler."
  `(progn
     ,@(loop for domain in (remove-duplicates
                            (mapcar #'slurm-wrapper:operation-domain (slurm-wrapper:operations))
                            :test #'string=)
             collect
             `(autolith-asdf:defcommand ,(intern (string-upcase domain) :slurm-lode)
                (domain-description ,domain)
                ,(format nil "slurm.~A operation=<name> help=true" domain)
                :parameters ((operation :string "Operation in this domain." :required t)
                             (help :boolean "Show arguments without executing.")
                             (profile :string "Required for execution. Use the profile in Slurm context.")
                             (args :string "Arguments as a JSON object string. Default: {}.")
                             (output :string "human-readable, raw (JSON) or sexp (snapshot).")
                             (max-bytes :integer "Markdown budget in UTF-8 bytes, minimum 512."))
                (arguments)
                (dispatch ,domain arguments)))))

(define-domain-tools)
