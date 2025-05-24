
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

;; IGNORE for now: future good CRUD helper… or not.
(defmacro define-crud-dao (table)
  `(defun ,(alexandria:symbolicate "SAVE-" table) (name)
     (mito:save-dao (make-instance ',table :name ,'name)))

  `(defun ,(alexandria:symbolicate "SELECT-" table) (&rest query)
    (mito:select-dao ',table ,'query))

  `(defun ,(alexandria:symbolicate "ALL-" table "S")  ()
     (mito:select-dao ',table))
  )

;; To define many-to-many relationships,
;; see also https://github.com/fukamachi/mito/discussions/161

(defclass tag ()
  ((name
    :initarg :name
    :accessor name
    :initform nil
    :col-type (or :null (:varchar 128))))
  (:metaclass mito:dao-table-class)
  (:documentation "A book can have many tags (categories).")
  (:unique-keys name))

(defmethod print-object ((obj tag) stream)
  (print-unreadable-object (obj stream :type t)
    (with-slots (name) obj
      (format stream "~a" name))))

(defclass book-tags ()
  ((book :references book)
   (tag :col-type tag
        :accessor tag))
  (:metaclass mito:dao-table-class))

;; #+nil
;; (mito:select-dao 'BOOK-TAGS (sxql:where (:= :book-id 27)))

;; (defmethod print-object ((obj book-tags) stream)
;;   (print-unreadable-object (obj stream :type t)
;;     (format stream "BOOK ~a TAG ~a"
;;             (slot-value obj 'book-id)
;;             ;; book and tag accessors are not defined, so unbound.
;;             (slot-value obj 'tag-id))))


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

   (tags
    ;; This column is even optional, we could do everything with the intermediate table
    ;; and a method that collects the tag for a book.
    ;; In fact, this slot won't be populated by Mito, we'll see "slot unbound".
    :accessor tags
    :initform nil
    :col-type (or :null book-tags)
    :documentation "A book can have many tags, aka categories.")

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


#+not-necessary
(defun find-book-with-tags (&rest query)
  (let ((book (apply #'mito:find-dao (cons 'book query))))
    (when book
      ;; It isn't really necessary to setf the tags on the book.
      ;; We can use a method.
      (setf (tags book)
            (mito:select-dao 'book-tags
              (sxql:where (:= :book-id
                              (mito:object-id book)))))
      book)))

(defmethod tags (obj)
  ;; null case
  nil)

(defmethod tags ((obj book))
  "Return a list of tags (TAG objects) of this book."
  ;; Get BOOK-TAGS intermediate table.
  (let ((book-tags
          (or
            (mito:select-dao 'book-tags
                (sxql:where (:= :book-id
                                (mito:object-id obj))))
            ;; one day the above with book-id works, one day :book works… <2025-05-19>
            (mito:select-dao 'book-tags
              (sxql:where (:= :book obj))))
            ))
    ;; Return TAG objects.
    (when book-tags
      ;; #'tag is or isn't created from the mito class definition… use the accessor, right?
     (mapcar #'tag book-tags))))

(defun get-or-create-book-tag (book tag)
  (let ((res (mito:find-dao 'book-tags :book book :tag tag)))
    (if res
        res
        (mito:create-dao 'book-tags :book book :tag tag))))
