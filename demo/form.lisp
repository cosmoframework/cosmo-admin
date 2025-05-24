
(in-package :cosmo-admin-demo)

;; The models are listed on the sidebar and we can view the list of records.
;; But in order to click on a record and view or edit its fields,
;; we need to define a form.

;; We can define forms manually.
;; (we can override default slots, but we can also override them by redefining the accessor methods)
(defclass book-form (mito-admin::form)
  ((model :initform 'book)))

;; and we can use the DEFINE-FORMS macro:
(mito-admin:define-forms '(shelf tag))


(defmethod mito-admin::exclude-fields (book-form)
  "Return a list of field names (symbols) to exclude from the creation form."
  '(title-ascii
    ;; TODO: handle relations
    ;; we need to exclude shelf, or we'll get an error on mito:insert-dao if the field is NIL.
    ;; shelf
    shelf-id
    ;; tags
    tags-id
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
