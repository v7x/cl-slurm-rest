(defpackage #:cl-slurm-rest
  (:nicknames #:slurm)
  (:use #:cl)
  (:export #:client #:make-client #:client-base-url #:make-tls-transport
           #:slurm-error #:error-operation #:transport-error #:tls-error #:error-cause
           #:credential-error #:http-error #:authentication-error #:authorization-error
           #:error-status #:error-headers #:error-body
           #:api-error #:api-errors #:api-warnings #:error-response
           #:response-error
           #:model #:model-schema #:make-model #:model-field
           #:json-object #:model-to-json #:model-from-json
           #:json-true #:json-false #:json-null))
