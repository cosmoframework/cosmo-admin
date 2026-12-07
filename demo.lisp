
(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; (asdf:load-asd "/home/vince/bacasable/lisp-projects/djula/djula.asd")
  ;; (asdf:load-asd "/home/vince/bacasable/lisp-projects/djula/djula-gettext.asd")
  (asdf:load-asd "~/projets/cosmoframework/src/pagination/cosmo-pagination.asd")
  )

(load "cosmo-admin.asd")
(load "demo/cosmo-admin-demo.asd")

(handler-bind ((error (lambda (c)
                        (print c)
                        (print-backtrace)
                        (uiop:quit))))
  (ql:quickload "cosmo-admin-demo"))

(ql:quickload "find-port")

(cosmo-admin-demo::start-app :port (find-port:find-port :min 4284))
