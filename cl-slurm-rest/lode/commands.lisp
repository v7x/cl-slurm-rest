(in-package #:slurm-lode)

(defvar *overrides* (make-hash-table :test #'equal))
(defvar *overrides-lock* (sb-thread:make-mutex :name "Slurm conversations"))

(defun conversation-key (id)
  (check-type id (and string (not (string 0))))
  ;; Accept the display form of a channel ID as well as the stored one.
  (if (and (= 8 (length id)) (char= #\- (char id 1)))
      (host :conversation-identifier-normalize id)
      id))

(defun effective-settings (overrides config)
  (list :mode (or (getf overrides :mode) (slurm-wrapper:settings-mode config))
        :profile (or (getf overrides :profile) (slurm-wrapper:settings-profile config))))

(defun forget-removed-children ()
  ;; Autolith 0.78 has no child-removal callback. Reap deleted channels when
  ;; admitting a new child, rather than scanning storage on every model call.
  (maphash (lambda (id entry)
             (let ((path (getf entry :path)))
               (when (and path (not (host :conversation-storage-occupied-p path)))
                 (remhash id *overrides*))))
           *overrides*))

(defun conversation-settings (conversation-id &key parent-id pathname)
  "Return a detached (:MODE ... :PROFILE ...) pair. With PARENT-ID take a
one-time snapshot of the parent's intent, respecting prior child overrides."
  (let ((id (conversation-key conversation-id)) (config (settings)))
    (sb-thread:with-mutex (*overrides-lock*)
      (let ((entry (gethash id *overrides*)))
        (when (and parent-id (not (getf entry :inherited)))
          (forget-removed-children)
          (let* ((parent (gethash (conversation-key parent-id) *overrides*))
                 (base (effective-settings parent config)))
            (setf entry (list :mode (or (getf entry :mode) (getf base :mode))
                              :profile (or (getf entry :profile) (getf base :profile))
                              :inherited t :path pathname)
                  (gethash id *overrides*) entry)))
        ;; Delegation code can take the snapshot before the first host request.
        (when (and pathname (getf entry :inherited))
          (setf (getf entry :path) pathname))
        (effective-settings entry config)))))

(defun set-conversation-settings (conversation-id &key (mode nil mode-p) (profile nil profile-p))
  "Set either or both overrides atomically. Use :RESET to follow configured defaults."
  (let ((id (conversation-key conversation-id)) (config (settings)))
    (when (and mode-p (not (member mode '(:read :write :admin :reset))))
      (error 'slurm-wrapper:invalid-argument :detail "Expected :read, :write, :admin or :reset."))
    (when (and profile-p (not (eq profile :reset))
               (not (member profile (slurm-wrapper:settings-profile-names config))))
      (error 'slurm-wrapper:invalid-argument :detail "Unknown Slurm profile."))
    (sb-thread:with-mutex (*overrides-lock*)
      (let ((entry (gethash id *overrides*)))
        (when mode-p (setf (getf entry :mode) (unless (eq mode :reset) mode)))
        (when profile-p (setf (getf entry :profile) (unless (eq profile :reset) profile)))
        (setf (gethash id *overrides*) entry)
        (effective-settings entry config)))))

(defun intent-line (intent config)
  (destructuring-bind (&key mode profile) intent
    (format nil "Slurm: profile=~(~A~)~:[ (unavailable, reselect)~;~] mode=~(~A~) (~A)"
            profile (member profile (slurm-wrapper:settings-profile-names config)) mode
            (ecase mode (:read "inspection") (:write "routine changes") (:admin "administration")))))

(defun slurm-context (request)
  (let* ((conversation (host :request-context-conversation request))
         (intent (conversation-settings (host :conversation-identifier conversation)
                                        :parent-id (host :conversation-parent-identifier conversation)
                                        :pathname (host :conversation-pathname conversation))))
    (when (find "slurm" (host :request-context-tool-namespaces request)
                :test #'equal :key (lambda (ns) (host :json-get ns "name")))
      (host :make-context-contribution :identifier "slurm" :lifetime :next-request
            :instruction (intent-line intent (settings))))))

(defun command-handler (key application &optional (value nil supplied-p))
  (when (eq key :reload) (reload-settings))
  (let* ((id (host :conversation-identifier (host :application-conversation application)))
         (config (settings))
         (intent (if supplied-p (set-conversation-settings id key value) (conversation-settings id)))
         (line (intent-line intent config)))
    (when (member key '(:status :reload))
      (setf line (format nil "~A. Defaults: profile=~(~A~) mode=~(~A~) output=~(~A~), Markdown budget=~D bytes. Profiles: ~(~{~A~^, ~}~)."
                         line (slurm-wrapper:settings-profile config) (slurm-wrapper:settings-mode config)
                         (slurm-wrapper:settings-output config) (slurm-wrapper:settings-max-bytes config)
                         (slurm-wrapper:settings-profile-names config))))
    (host :application-present-document application (host :document-line line))
    (values :continue (if (member key '(:mode :profile)) (getf intent key) intent))))

(defparameter *commands*
  '((slurm-mode :mode "Show or set intended work (:read, :write, :admin, :reset)" "[MODE]")
    (slurm-profile :profile "Show or select a configured profile, or :reset" "[PROFILE]")
    (slurm-status :status "Show Slurm intent and configured defaults")
    (slurm-reload :reload "Reload slurm.sexp and show Slurm status")))

(defun install-commands ()
  (let ((source (host :lode-registration-source "slurm")))
    (loop for (symbol key description hint) in *commands* do
      (let ((action key))
        (host :register-application-command
              (host :application-command-create
                    :definition-name symbol :name (string-downcase symbol)
                    :argument hint :description description :tip description
                    :busy-behavior :execute :terminal-behavior :shared
                    :lambda-list (when hint '(&optional value))
                    :handler (lambda (app &rest args) (apply #'command-handler action app args)))
              :source source)))
    (host :register-context-contributor "slurm" 'slurm-context :source source)))

(defun uninstall-commands ()
  (let ((source (host :lode-registration-source "slurm")))
    (host :context--remove-registration-source source)
    (host :application-command--remove-registration-source source))
  (sb-thread:with-mutex (*overrides-lock*) (clrhash *overrides*)))
