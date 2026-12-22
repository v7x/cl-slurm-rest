(defpackage #:slurm-workflows
  (:use #:cl)
  (:export #:session #:make-session #:session-client #:session-api-version #:session-auth))
(in-package #:slurm-workflows)

(defstruct (session (:constructor %make-session (client auth))
                    (:print-object print-session))
  (client nil :type slurm:client :read-only t)
  (auth nil :read-only t))

(defun print-session (session stream)
  (print-unreadable-object (session stream :type t :identity t)))

(defun session-api-version (session)
  (check-type session session)
  (copy-seq "v0.0.44"))

(defun make-session (&key base-url (api-version "v0.0.44") auth
                          (connect-timeout 10) (read-timeout 30)
                          ca-file certificate-file key-file
                          jwt token-provider (jwt-scheme :slurm) user-name
                          allow-loopback-http transport)
  "Create a session using an explicit :GATEWAY-MTLS, :DIRECT-JWT, or :NONE profile.
TOKEN-PROVIDER is a zero-argument function that returns the JWT for one request.
TRANSPORT, if supplied, replaces the default verified HTTP transport; use only
with a trusted implementation or a test fixture."
  (unless (equal api-version "v0.0.44") (error "The only available Slurm API adapter is v0.0.44."))
  (check-type auth (member :gateway-mtls :direct-jwt :none))
  (check-type jwt-scheme (member :slurm :bearer))
  (let* ((url (slurm::normalize-base-url base-url))
         (uri (quri:uri url))
         (https-p (equal "https" (quri:uri-scheme uri)))
         (client-args (list :base-url url :connect-timeout connect-timeout :read-timeout read-timeout)))
    (when (and (not (eq auth :direct-jwt))
               (or jwt token-provider user-name allow-loopback-http (eq jwt-scheme :bearer)))
      (error "JWT settings require the :DIRECT-JWT profile."))
    (when (and (not (eq auth :gateway-mtls)) (or certificate-file key-file))
      (error "Client certificates require the :GATEWAY-MTLS profile."))
    (when (and ca-file (not https-p)) (error "A CA bundle requires HTTPS."))
    (ecase auth
      (:gateway-mtls
       (unless (and https-p certificate-file key-file)
         (error "The :GATEWAY-MTLS profile requires HTTPS, CERTIFICATE-FILE and KEY-FILE.")))
      (:direct-jwt
       (unless (or https-p (and allow-loopback-http
                                (member (quri:uri-host uri) '("127.0.0.1" "[::1]") :test #'equal)))
         (error "JWT authentication requires HTTPS or explicitly permitted loopback HTTP."))
       (unless (or (and jwt (not token-provider)) (and token-provider (not jwt)))
         (error "Specify exactly one of JWT and TOKEN-PROVIDER."))
       (when (and (eq jwt-scheme :bearer) user-name)
         (error "USER-NAME is for Slurm token authentication only."))
       (setf client-args (list* :token-provider token-provider :token-scheme jwt-scheme
                                :user-name user-name (if (eq jwt-scheme :slurm) :user-token :bearer-token)
                                jwt client-args)))
      (:none nil))
    (let ((tls (when https-p
                 (slurm:make-tls-transport :ca-file ca-file :certificate-file certificate-file :key-file key-file))))
      (when (or transport tls) (setf client-args (list* :transport (or transport tls) client-args))))
    (%make-session (apply #'slurm:make-client client-args) auth)))
