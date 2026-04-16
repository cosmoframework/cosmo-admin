(uiop:define-package mito-admin-tests
    (:use :cl))

(in-package :mito-admin-tests)

#+(or)
(setf fiveam:*run-test-when-defined* t)

(defvar *server*)

(defun start-app (&key port)

  (setf *server* (make-instance 'easy-routes:easy-routes-acceptor :port port))
  (hunchentoot:start *server*)

  (uiop:format! t "~&Application started on http://localhost:~a/admin/~&" port))

(defun call-with-test-app (fn &key wait)
  (let ((port (find-port:find-port))
        (old-db-connection mito:*connection*)
        *server*)

    (format t "~&connecting to in-memory SQLite…~&")
    ;; move CONNECT in core.
    (cosmo-admin-demo::connect #p":memory:" )

    (unwind-protect
         (progn
           (start-app :port port)

           (funcall fn)

           (when wait
             (sleep most-positive-fixnum))
           )

      (format t "~&db shutdown: putting back the previous db connection~&")
      (setf mito:*connection* old-db-connection)
      (format t "~&stopping the test server~&")
      (hunchentoot:stop *server*))))

(defmacro with-test-app ((&key wait) &body body)
  `(call-with-test-app (lambda ()
                         ,@body)
                       :wait ,wait))
