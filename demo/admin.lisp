
(in-package :cosmo-admin-demo)

;;
;; Set up cosmo-admin, at last.
;;

;; TODO: book.shelf not showed again.

;; find 'book symbol issue…
(mito-admin::register-app :cosmo-admin-demo)
;; -> seems OK to render a record.

(defmethod mito-admin::print-record ((o book))
  (or (title o)
      ;; and… just in case.
      (princ-to-string o)))

(defmethod mito-admin::print-record ((o shelf))
  (or (name o)
      ;; and… just in case.
      (princ-to-string o)))

;;
;; How to render book fields.
;;
(defmethod mito-admin::print-slot (o (slot (eql 'shelf)))
  (when o
    (access:accesses o slot 'name)))

(defmethod mito-admin::render-slot ((obj book) (slot (eql 'title)))
  "We simply render a book title in a div."
  (format nil "<div> ~a </div>"
          (if (slot-boundp obj slot)
              (slot-value obj slot)
              "")))

(defmethod mito-admin::render-slot ((obj book) (slot (eql 'cover-url)))
  "A book cover URL must be a <a> tag with an href."
  (let ((val (or (mito-admin::slot-value? obj slot)
                 "")))
    (if (str:non-blank-string-p val)
        (format nil "<a href=\"~a\"> ~a </a>" val val)
        "")))

(defun short-timestamp (date)
  (local-time:format-timestring
     nil date :format '(:year "/" (:month 2) "/" (:day 2) " " (:hour 2) ":" (:min 2))))

(defmethod mito-admin::render-slot ((obj book) (slot (eql 'mito.dao.mixin::created-at)))
  "The created-at field will be displayed on the form YYYY/MM/DD HH:MM."
  (let ((val (or (mito-admin::slot-value? obj slot)
                 "")))
    (short-timestamp val)))

(defmethod mito-admin::render-slot ((obj book) (slot (eql 'mito.dao.mixin::updated-at)))
  (let ((val (or (mito-admin::slot-value? obj slot)
                 "")))
    (short-timestamp val)))

(defmethod mito-admin::render-slot ((obj book) (slot (eql 'shelf)))
  "Here we just represent a shelf with a string.
  It could be more complex HTML. For example the edit widget is a select.

  OBJ is a Mito record."
  (name (shelf obj))
  ;; so no need for my previous call which I debugged for so long lol:
  ;; (let ((val (or (mito-admin::slot-value? obj slot) ""))) val)
  )

#++
(render-slot p 'title)
