(uiop:define-package cosmo-admin-tests
    (:use :cl))

(in-package :cosmo-admin-tests)

#+(or)
(setf fiveam:*run-test-when-defined* t)

(defvar *server*)

(defun start-app (&key port)

  (setf *server* (make-instance 'easy-routes:easy-routes-acceptor :port port))
  (hunchentoot:start *server*)

  (uiop:format! t "~&Application started on http://localhost:~a/admin/~&" port))

(defun call-with-test-app (fn &key wait port)
  (let ((port (or port (find-port:find-port)))
        (old-db-connection mito:*connection*)
        *server*)

    (format t "~&connecting to in-memory SQLite…~&")
    ;; move CONNECT in core.
    (cosmo-admin::connect :db-name #p":memory:" :driver :sqlite3)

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

(defmacro with-test-app ((&key wait (port (find-port:find-port))) &body body)
  `(call-with-test-app (lambda ()
                         ,@body)
                       :wait ,wait
                       :port ,port))

;;;
;;; Basic tests.
;;;

(fiveam:def-suite test-app)

(fiveam:in-suite test-app)

(fiveam:def-test test-basics ()
  (let* ((port (find-port:find-port))
         (url (format nil "http://localhost:~a/admin" port)))
    (with-test-app (:port port)
      (multiple-value-bind (body status response-headers)
          (dex:get url)
        (fiveam:is (equal 200 status)))
      )

    ;; testing our test: outside of the macro, our server is correctly stopped ;)
    (fiveam:signals usocket:timeout-error
      (multiple-value-bind (body status)
          (dex:get url :connect-timeout 0.01)
        (values)))
    ))


(fiveam:def-test test-validation ()
  "Test the validation of the demo's book.title model."
  ;; We need the Clavier library from > 2026-04.
  ;;
  ;; forbidden string: fail.
  (fiveam:is-false
   (cosmo-admin::validate-collect-slot-inputs (make-instance 'cosmo-admin-demo::book-form) '((cosmo-admin-demo::title . "test"))))

  ;; Empty string: fail.
  (fiveam:is-false
   (cosmo-admin::validate-collect-slot-inputs (make-instance 'cosmo-admin-demo::book-form) '((cosmo-admin-demo::title . ""))))

  ;; Blank string: fail.
  (fiveam:is-false
   (cosmo-admin::validate-collect-slot-inputs (make-instance 'cosmo-admin-demo::book-form) '((cosmo-admin-demo::title . "   "))))

  ;; OK normal case
  (fiveam:is-true
   (cosmo-admin::validate-collect-slot-inputs (make-instance 'cosmo-admin-demo::book-form) '((cosmo-admin-demo::title . "a correct title"))))
  )


(defun main ()
  (let ((res (fiveam:run! 'test-app)))
    (termp:quit (if res 0 1))))
