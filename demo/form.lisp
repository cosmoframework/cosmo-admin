
(in-package :cosmo-admin-demo)

;; The models are listed on the sidebar and we can view the list of records.
;; But in order to click on a record and view or edit its fields,
;; we need to define a form.

;; We can define forms manually.
;; (we can override default slots, but we can also override them by redefining the accessor methods)

(defclass book-form (mito-admin::form)
  ()
  (:default-initargs
   :model 'book))

;; and we can use the DEFINE-FORMS macro:
(mito-admin:define-forms '(shelf tag))
;; This creates a SHELF-FORM and a TAG-FORM class, with their :model slot set to SHELF or TAG.

;; Later on, create an instance of the form:
;; (make-instance 'book-form)
;; (make-instance 'shelf-form)

;; We can exclude fields at the form definition or later on, with this generic function.

(defmethod mito-admin::exclude-fields (book-form)
  "Return a list of field names (symbols) to exclude from the creation form."
  '(title-ascii
    shelf-id
    tags-id
    ))

;; We can define what fields to search on when the user filters records with the searc input.

(defmethod mito-admin::search-fields ((form book-form))
  "The fields we search on from the text search input."
  '(title))

(defmethod mito-admin::search-fields ((table (eql 'book)))
  '(title))

(defmethod mito-admin::input-fields ((form book-form))
  ;; Here we don't use another class to not bother with special :widget slots and a metaclass…
  (dict 'review (list :widget :textarea :validator #'mito-admin::validate-ok)
        ;; TODO: that's the goal: have a short way to define the widget, guess everything properly without writing the render-form-field method.
        ;; We want to choose a book shelf with a simple HTML select
        'shelf (list :widget :select)
        ;; 'tags (list :widget :select2)
        ;; 'date-publication (list :widget :datetime-local)  ;; xxx: more input fields.
        ;; and same with a many-to-many.
  ))

;; We could override an input fields for a form & field name by returning custom HTML.
;; This is an example on how we can do.
;; (here we simply render a select, just like the one line of config above in input-fields)

#++
(defmethod mito-admin::render-form-field ((form book-form) (field (eql 'shelf)) &key record errors value)
  "We override how the book.shelf field is rendered for the form.
  We want a select."
  (declare (ignorable record errors value))
  ;; NB: record usually is the primary object (book), here value is a shelf object.
  (let ((shelves (mito:select-dao field)))
    (log:info "we are rendering a custom form field for " record value)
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

;; We want to use a select2 widget to render the many tags a book can have.
;; Our BOOK class defines the slot TAGS: that's what we specialize the method on.
;;
;; Il faut aussi bien recharger avec F5.

(defmethod mito-admin::render-form-field ((form book-form) (field (eql 'tags)) &key record errors value)
  "We override how the book.tags field is rendered for the form.
  We want a select2: multiple tags are rendered inline, we have a nice autocomplete. select2 has many more features."
  (declare (ignorable errors value))
  (let* ((all-options (mito:select-dao 'tag))
         ;; XXX: if we wanted to infer the required call to the TAGS function,
         ;; whose information we don't have with Mito,
         ;; we can check if TAGS is a bound function (like we do in SLOT-VALUE?).

         ;; <2025-06-04> I experienced an issue where (tags record) was returning NIL…
         ;; check the book-tags fields how book-id (db field) and book (not a db field)
         ;; are represented.
         ;; In my case book was a string, from print-object… wrong. :identity t didn't help.
         (record-options (tags record))
         (remaining-options (set-difference all-options record-options :key #'mito:object-id)))
    (log:info all-options record-options remaining-options)
    (djula:render-template* mito-admin::*template-select2-input* nil
                            :name field
                            :record-options record-options
                            :remaining-options remaining-options
                            :record (or record value)
                            :empty-choice t
                            :empty-choice-label "-- choose tags… --"
                            :label "select tags"
                            :select-id "tags-select")))

#++
(let ((record (mito:find-dao 'book))
      (form (make-instance 'book-form :model)))
  (mito-admin::render-form-field 'tags :record record))

;; output is: HTML with select options.

#+test-cosmo-admin-demo
(fiveam:def-test field-input-tag-select2 ()
    (let ((record (mito:find-dao 'book))
          (form (make-instance 'book-form)))
      (let ((html (mito-admin::render-form-field form 'tags :record record)))
        (fiveam:is (str:containsp "tag1" html)))))

#++
(setf fiveam:*run-test-when-defined* t)

;;;
;;; many-to-many relations.
;;;
(register-m2m :model 'cosmo-admin-demo::book :has-many 'cosmo-admin-demo::tag :through 'cosmo-admin-demo::book-tags
              :constructor #'get-or-create-book-tag
              ;; for the select2 widget
              :table-name "BOOK" :slot-name "TAGS"
              :updator #'update-book-tags)
