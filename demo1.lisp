
;; Run with:
;;
;; sbcl --load demo1.lisp
;;
(load "mito-admin.asd")
(load "demo/cosmo-admin-demo.asd")

(ql:quickload "cosmo-pagination")
(ql:quickload "mito-admin")
(ql:quickload "cosmo-admin-demo")

(handler-bind ((error (lambda (c)
                        (print c)
                        (print-backtrace)
                        (uiop:quit))))
  (ql:quickload "cosmo-admin-demo"))

(ql:quickload "find-port")


(handler-bind ((error (lambda (c)
                        (format *error-output* "~&Something happened. Quitting.~&")
                        (print c)
                        (print-backtrace)
                        (uiop:quit 1))))

  (mito-admin::connect :db-name "db.db" :driver :sqlite3)

  (mito-admin-auth/v1::create-superuser "demo" "demo@demo.com" "demo")
  (uiop:format! t "A demo user was created: demo / demo~&")

  (cosmo-admin-demo::start-app :port (find-port:find-port :min 4284)))
