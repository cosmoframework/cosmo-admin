
(in-package :cosmo-admin-demo)

;;
;; Set up cosmo-admin, at last.
;;

;; This is needed to solve the issue of finding a 'book symbol across packages:
(mito-admin:register-app :cosmo-admin-demo)

;;; How should we print those BOOK and SHELF objects to the user?
;;; Typically, those appear as the title of a view page,
;;; and in the list of records / search results.
;;; Instead of seing the default #<OBJECT name>, we want to print the object's name,
;;; the book title etc.
;;; We don't want to rely on PRINT-OBJECT because its output is for a developer
;;; and it shows more stuff than needed.
;;;
;;; So, we use the PRINT-RECORD method.
;;; It first tries to call a TITLE method on the object,
;;; then a NAME method,
;;; and finally, as a fallback, in uses PRINT-OBJECT and removes the noise.

;; So, for our application that does have the TITLE accessor for books
;; and NAME for tags, we don't have to specialize any print-record.

#+(or)
(defmethod mito-admin::print-record ((o book))
  (or (title o)
      ;; and… just in case, print-object as it is,
      ;; (but remove the #< > of the lisp notation)
      (clean-print-object (princ-to-string o))))

#+(or)
(defmethod mito-admin::print-record ((o shelf))
  (or (name o)
      (clean-print-object (princ-to-string o))))

#+(or)
(defmethod mito-admin::print-record ((o tag))
  (or (name o)
      (clean-print-object (princ-to-string o))))

;;
;; How to render book fields on a record's view page.
;;

;; There is one field we'd like to show differently:
;; the cover URL should be rendered as a URL.
;; For this, we can specialize the RENDER-SLOT method.

(defmethod mito-admin::render-slot ((obj book) (slot (eql 'cover-url)))
  "A book cover URL must be a <a> tag with an href."
  (let ((val (or (mito-admin::slot-value? obj slot)
                 "")))
    (if (str:non-blank-string-p val)
        (format nil "<a href=\"~a\"> ~a </a>" val val)
        "")))

;; The other simple fields like read-date or review are automatic,
;; the related columns like shelf and tags (a many-to-many relationship) are also
;; correctly printed,
;; because SHELF and TAGS have a NAME slot, which is used for the presentation.


#+(or)
(defmethod mito-admin::print-slot (o (slot (eql 'shelf)))
  ;; <2026-04-11> just call print-record on the shelf ?!
  (when o
    (access:accesses o slot 'name)))

#+(or)
(defmethod mito-admin::print-slot (o (slot (eql 'tags)))
  "User-friendly view of comma-separated tags when viewing a book record."
  (when o
    (str:join ", " (mapcar #'name (tags o)))))

#+(or)
(defmethod mito-admin::render-slot ((obj book) (slot (eql 'title)))
  "We simply render a book title in a div."
  (format nil "<div> ~a </div>"
          (if (slot-boundp obj slot)
              (slot-value obj slot)
              "")))

#+(or)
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

#+(or)
(defmethod mito-admin::render-slot ((obj book) (slot (eql 'tags)))
  ;; this is also inferred in collect-fields-values by slot-value?
  ;; Could this be inferred in base render-slot too?

  ;; no more need of this:
  ;; (str:join ", " (mapcar #'name (funcall slot obj)))

  ;; this should be inferred in the base render-slot :)
  (mito-admin::field-value-to-string
             (slot-value? obj slot))
  )

;;;
;;; Optional: show other columns in the search results.
;;;
(defmethod mito-admin:additional-search-columns ((table (eql 'book)))
  '(shelf mito.dao.mixin::created-at read-date))
