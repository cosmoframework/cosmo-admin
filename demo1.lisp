
(ql:quickload "cosmo-pagination")
(ql:quickload "mito-admin")
(ql:quickload "cosmo-admin-demo")

(handler-bind ((error (lambda (c)
                        (print c)
                        (print-backtrace)
                        (uiop:quit))))
  (ql:quickload "cosmo-admin-demo"))

(ql:quickload "find-port")

(cosmo-admin-demo::start-app :port (find-port:find-port :min 4284))
