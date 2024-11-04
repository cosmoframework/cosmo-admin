(in-package :cosmo-starter-demo)

(defmethod print-object ((obj shelf) stream)
  (print-unreadable-object (obj stream :type t)
    (format stream "ID: ~a - ~a"
            (mito:object-id obj)
            (if (str:non-blank-string-p (name obj))
                (name obj)
                ""))))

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

;; We currently define these manually, it's in the todo list to automatize it.
(defclass book-form (mito-admin::form)
  ())
(defparameter book-form (make-instance 'book-form :model 'book))


(defclass shelf-form (mito-admin::form)
  ())
(defparameter shelf-form (make-instance 'shelf-form :model 'shelf))
;; TODO: rayon enregistré ? Mais pas bien affiché.
;; Sûrement la détection de modèle relié pétée.


(defmethod mito-admin::exclude-fields (book-form)
  "Return a list of field names (symbols) to exclude from the creation form."
  '(title-ascii
    ;; ONGOING: handle relations
    ;; we need to exclude shelf, or we'll get an error on mito:insert-dao if the field is NIL.
    ;; shelf
    shelf-id
    ))

(defmethod mito-admin::search-fields ((form book-form))
  "The fields we search on from the text search input."
  '(title))

(defmethod mito-admin::search-fields ((table (eql 'book)))
  '(title))

(defmethod mito-admin::input-fields ((form book-form))
  ;; Here we don't use another class to not bother with special :widget slots and a metaclass…
  (dict 'review (list :widget :textarea :validator #'mito-admin::validate-ok)
        'date-publication (list :widget :datetime-local)))

;; We can override an input fields for a form & field name
;; by returning HTML.
(defmethod mito-admin::field-input ((form book-form) (field (eql 'shelf)) &key record errors value)
  "We override how the book.shelf field is rendered for the form.
  We want a select."
  (declare (ignorable record errors value))
  ;; XXX: record usually is the primary object (book), here value is a shelf object.
  (let ((shelves (mito:select-dao field)))
    (log:info record value)
    (djula:render-template* mito-admin::*template-select-input* nil
                            :name field
                            :options shelves
                            :selected-option-id (or (ignore-errors
                                                     (mito:object-id value))
                                                    (ignore-errors
                                                     (mito:object-id (shelf record))))
                            :record (or record value)
                            :empty-choice t
                            :empty-choice-label "-- choose a shelf… --"
                            :label "select a shelf"
                            :select-id "shelf-select")))


(defmethod mito-admin::validators ((obj (eql 'book)))
  "To validate a book:

  - its title should not be equal to \"test\".

  Beware that we override the method MITO-ADMIN::VALIDATORS."
  (serapeum:dict 'title (clavier:~= "test"
                                    "this title is too common, please change it!")))
