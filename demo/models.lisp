
(in-package :cosmo-admin-demo)

(defparameter *db-name* "db.db"
  "SQLite DB name.")

(defvar *db* nil
  "DB connection object.")

(defclass shelf ()
  ((name
    :initarg :shelf
    :accessor name
    :initform ""
    :col-type (or :null (:varchar 128))))
  (:metaclass mito:dao-table-class)
  (:documentation "Shelf: where is the book located.")
  (:unique-keys name))

(defmethod print-object ((obj shelf) stream)
  (print-unreadable-object (obj stream :type t)
    (format stream "ID: ~a - ~a"
            (mito:object-id obj)
            (if (str:non-blank-string-p (name obj))
                (name obj)
                ""))))

;; (order matters: define shelf before book)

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

(defgeneric name (obj)
  (:documentation "Calling the NAME accessor on a null object or a blank string would fail, since the method is expecting either a book or a shelf object. We define a default implementation that returns NIL instead of erroring out.

  Specially useful for print-object of a book that has no shelf.
  Or… just have a check in print-object before calling the NAME method.")
  (:method (obj)
    nil))

(defmethod print-object ((book book) stream)
  (print-unreadable-object (book stream :type t)
    (with-accessors ((id mito:object-id) (title title) (shelf shelf)) book
      (format stream "id ~a - ~a SHELF: ~a" id title (if shelf (name shelf) "")))))
