(defpackage cosmo-starter-demo
  (:use :cl))

(in-package :cosmo-starter-demo)

(ql:quickload "mito")
(setf mito:*auto-migration-mode* T)
(mito:connect-toplevel :sqlite3
                       :database-name #P"./examples/starter/starter.db")

(ql:quickload "cosmo-pagination")
(ql:quickload "mito-admin")
(ql:quickload "find-port")

;;; models

(defclass shelf ()
  ((name
    :initarg :shelf
    :accessor name
    :initform ""
    :col-type (or :null (:varchar 128))))
  (:metaclass mito:dao-table-class)
  (:documentation "Shelf: where is the book located.")
  (:unique-keys name))

(defclass book ()
  ((title
    :accessor title
    :initarg :title
    :initform nil
    :type string
    :col-type (:varchar 128))

   (shelf
    :accessor shelf
    :initform nil
    :col-type (or :null shelf) ;; shelf must be defined before (?).
    :documentation "A card has only one shelf.")

   (cover-url
    :accessor cover-url
    :initarg :cover-url
    :initform nil
    :type (or string null)
    :col-type (or (:varchar 1024) :null))

   (review
    :accessor review
    :initarg :review
    :initform nil
    :type (or string null)
    :col-type (or :text :null)
    :documentation "Let's write reviews about our favourite books."))

  (:metaclass mito:dao-table-class)
  (:documentation   "Book class, simplified.

  The shelf refers to another table.

  After modification of the DB schema, run (migrate-all)."))

(load #"./examples/starter/starter.lisp")

(mapcar #'mito:ensure-table-exists (mito-admin::tables))
;; (mapcar #'mito:migrate-table (mito-admin::tables))

;; (mito-admin-auth/v1::ensure-users-and-roles)
;; (mito-admin-auth/v1::migrate-users-and-roles)
;; (mito-admin-auth/v1::bootstrap-base-roles)
;; (mito-admin::register-app :cosmo-admin-demo)

(defparameter *server*)
(defparameter *port*)

;; (cosmo-admin-demo::start-app :port (find-port:find-port :min 4284))

(setf *server* (make-instance 'easy-routes:easy-routes-acceptor
                              :port (find-port:find-port :min 4284)))
(hunchentoot:start *server*)

(log:config :debug)
(setf hunchentoot:*catch-errors-p* nil)
