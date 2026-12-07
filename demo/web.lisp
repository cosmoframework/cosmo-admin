
(in-package :cosmo-admin-demo)

(defvar *server* nil
  "Current instance of easy-acceptor.
  Create with make-instance 'acceptor (that uses easy-routes and hunchentoot-errors).")

(defparameter *port* 4284)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Start-up functions.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defun start-app (&key (port *port*))

  ;; Connect to our DB.
  (unless mito:*connection*
    (cosmo-admin::connect :db-name "db.db" :driver :sqlite3))

  ;; Here we could fix a puri bug.
  ;; where in puri:parse-uri "/login?referer-route=/stock?q=lisp" fails,
  ;; it doesn't like the last ?. See https://gitlab.common-lisp.net/clpm/puri/-/issues/2

  (setf *server* (make-instance 'easy-routes:easy-routes-acceptor :port port))
  (hunchentoot:start *server*)

  (uiop:format! t "~&Application started on port ~a.~&" port))

(defun stop-app ()
  (hunchentoot:stop *server*))

;;;;;;;;;;;;;;;
;; Dev helpers
;;;;;;;;;;;;;;;
(defun set-devel-profile ()
  "Get the interactive debugger when an server error occurs.
  Run tests when defined."
  (log:config :debug)
  #+5am
  (setf fiveam:*run-test-when-defined* t)
  (setf hunchentoot:*catch-errors-p* nil))
