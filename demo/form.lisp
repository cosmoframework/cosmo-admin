
(in-package :cosmo-admin-demo)


;; We can define the forms manually,
;; we use the macro DEFINE-FORMS for automation below.
(defclass book-form (mito-admin::form)
  ())

(defparameter book-form (make-instance 'book-form :model 'book))

(defclass shelf-form (mito-admin::form)
  ())

(defparameter shelf-form (make-instance 'shelf-form :model 'shelf))
;; TODO: rayon enregistré ? Mais pas bien affiché.
;; Sûrement la détection de modèle relié pétée.

;; Let's define more required form classes on the fly:
(mito-admin::define-forms '(tag))

;; Now we can click on the tag records in the admin.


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
