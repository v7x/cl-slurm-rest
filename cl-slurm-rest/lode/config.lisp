(in-package #:slurm-lode)

(defvar *settings* nil)
(defvar *settings-file* nil)

;; The verification worker loads the Lode without the application package.
(defun host (name &rest arguments)
  (apply #'uiop:symbol-call :autolith name arguments))

(defun settings-pathname ()
  ;; Startup can run after init.lisp has returned but before an application
  ;; is current. In that interval use the global declaration's directory.
  (let* ((configuration (uiop:symbol-call :setinka :configuration-current))
         (declaration (host :lode-declaration-find "slurm"))
         (path (and declaration (host :lode-declaration-pathname declaration))))
    (merge-pathnames
     "slurm.sexp"
     (cond (configuration (uiop:symbol-call :setinka :config :config-root configuration))
           ((and path (eq :user (host :lode-declaration-registration-source declaration))
                 (not (equal ".autolith" (car (last (pathname-directory path))))))
            (uiop:pathname-directory-pathname path))
           (t (error 'slurm-wrapper:invalid-argument
                     :detail "Declare Slurm in the global Autolith init.lisp."))))))

(defun settings ()
  "Return one immutable configuration snapshot for the duration of a call."
  (or *settings*
      (error 'slurm-wrapper:invalid-argument :detail "Slurm Lode is inactive.")))

(defun reload-settings ()
  ;; Publish only after the complete replacement has passed validation.
  (setf *settings* (slurm-wrapper:load-settings *settings-file*)))

(declaim (ftype function install-commands uninstall-commands))

(defun deactivate ()
  (unwind-protect (uninstall-commands)
    (setf *settings* nil *settings-file* nil)))

(defun activate (context)
  "Install conversation controls only in the host, never in its verification worker."
  (when (getf (autolith-manager:context-data context) :lode-verification)
    (return-from activate (constantly nil)))
  (let ((ready nil))
    (unwind-protect
         (progn
           (setf *settings-file* (settings-pathname))
           (reload-settings)
           (install-commands)
           (setf ready t)
           #'deactivate)
      (unless ready (deactivate)))))
