#!/bin/sh
# Dependencies must be available to ASDF (e.g. via Quicklisp in the SBCL init).
# Keep the checkout path and all command operands out of Lisp source strings.
case $0 in
    /*) script=$0 ;;
    *) script=./$0 ;;
esac
here=$(CDPATH='' cd -P "${script%/*}" && pwd -P) || exit 1

exec sbcl --noinform --non-interactive \
    --eval '(let ((*standard-output* *error-output*)) (require :asdf))' \
    --eval '(let ((args (uiop:command-line-arguments)))
              (handler-case
                  (let ((*standard-output* *error-output*))
                    (asdf:load-asd (pathname (first args)))
                    (asdf:load-system "cl-slurm-rest/wrapper/cli"))
                (error (c)
                  (format *error-output* "slurm: Cannot load the CLI (~A). Check the ASDF dependencies.~%" (type-of c))
                  (uiop:quit 1)))
              (uiop:quit (uiop:symbol-call :slurm-wrapper/cli :main (rest args))))' \
    "$here/cl-slurm-rest.asd" "$@"
