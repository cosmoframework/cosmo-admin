
(in-package :cosmo-admin-demo)

;;
;; Set up cosmo-admin, at last.
;;

;; This is needed to solve the issue of finding a 'book symbol across packages:
(mito-admin:register-app :cosmo-admin-demo)

;;; How should we print those objects to the user?
;;; Typically, those appear as the title of a view page.
;;; Instead of seing the default #<OBJECT name>, we want to print the object's name,
;;; the book title etc.
;;; We don't want to rely on PRINT-OBJECT because its output is for a developer
;;; and it shows more stuff than needed.
;;; So, we use the PRINT-RECORD method.
(defmethod mito-admin::print-record ((o book))
  (or (title o)
      ;; and… just in case, print-object as it is,
      ;; (but remove the #< > of the lisp notation)
      (clean-print-object (princ-to-string o))))

(defmethod mito-admin::print-record ((o shelf))
  (or (name o)
      (clean-print-object (princ-to-string o))))

(defmethod mito-admin::print-record ((o tag))
  (or (name o)
      (clean-print-object (princ-to-string o))))

;;
;; How to render book fields.
;;
(defmethod mito-admin::print-slot (o (slot (eql 'shelf)))
  (when o
    (access:accesses o slot 'name)))

(defmethod mito-admin::print-slot (o (slot (eql 'tags)))
  "User-friendly view of comma-separated tags when viewing a book record."
  (when o
    (str:join ", " (mapcar #'name (tags o)))))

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

(defmethod mito-admin::render-slot ((obj book) (slot (eql 'tags)))
  ;; this is also inferred in collect-fields-values by slot-value?
  ;; Could this be inferred in base render-slot too?

  ;; no more need of this:
  ;; (str:join ", " (mapcar #'name (funcall slot obj)))

  ;; this should be inferred in the base render-slot :)
  (mito-admin::field-value-to-string
             (slot-value? obj slot))
  )
