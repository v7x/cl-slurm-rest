(in-package #:slurm-lode)

(defvar *settings* nil)
(defvar *settings-file* nil)

(defun settings-pathname ()
  ;; Startup can run after init.lisp has returned but before an application
  ;; is current. In that interval use the global declaration's directory.
  (let* ((configuration (setinka:configuration-current))
         (declaration (autolith::lode-declaration-find "slurm"))
         (path (and declaration (autolith::lode-declaration-pathname declaration))))
    (merge-pathnames
     "slurm.sexp"
     (cond (configuration (setinka:config :config-root configuration))
           ((and path (eq :user (autolith::lode-declaration-registration-source declaration))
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
  "Load Slurm settings and register conversation controls."
  (declare (ignore context))
  (let ((ready nil))
    (unwind-protect
         (progn
           (setf *settings-file* (settings-pathname))
           (reload-settings)
           (install-commands)
           (setf ready t)
           #'deactivate)
      (unless ready (deactivate)))))
