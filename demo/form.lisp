
(in-package :cosmo-admin-demo)

;; The models are listed on the sidebar and we can view the list of records.
;; But in order to click on a record and view or edit its fields,
;; we need to define a form.

;; We can define forms manually.
;; (we can override default slots, but we can also override them by redefining the accessor methods)

(defclass book-form (cosmo-admin::form)
  ()
  (:default-initargs
   ;; Important: our model.
   :model 'book

   ;; We can exclude fields from all the book forms (creation, presentation).
   ;; This by default will exclude internal DB fields such as shelf-id.
   :exclude-fields '(title-ascii)

   ;; We can define what fields to search on when the user filters records with the search input.
   ;; The default is to use the fields TITLE and NAME if they exist.
   ;; So we don't need to specify it here.
   ;; :search-fields '(title)
   ))

;; and we can use the DEFINE-FORMS macro:
(cosmo-admin:define-forms '(shelf tag))
;; This creates a SHELF-FORM and a TAG-FORM class, with their :model slot set to SHELF or TAG.

;; Later on, create an instance of the form:
;; (make-instance 'book-form)
;; (make-instance 'shelf-form)


;; To exclude fields, we can also specialize the method cosmo-admin:exclude-fields, but
;; it's best to use the slot :exclude-fields in the class definition,
;; because the method will exclude other fields ending in -ID by default.
;; Otherwise, we have to list these shelf-id and tags-id too.
#++
(defmethod  cosmo-admin:exclude-fields (book-form)
  "Field names (symbols) to exclude from the creation form.
  List all of them, including the intermediate table fields like shelf-id and tags-id."
  '(title-ascii
    shelf-id
    tags-id
    ))

;;;
;;; many-to-many relations.
;;;
(register-m2m :model 'cosmo-admin-demo::book
              :has-many 'cosmo-admin-demo::tag
              :through 'cosmo-admin-demo::book-tags
              :constructor #'get-or-create-book-tag
              ;; for the select2 widget
              :table-name "BOOK"
              ;; Again: we write "TAGS" because we have defined a function
              ;; that fetches tags for a book.
              :slot-name "TAGS"
              ;; For the select2 search options by API, we need its table.
              :slot-table 'cosmo-admin-demo::tag
              :slot-table-name "TAG"
              :updator #'update-book-tags)


;;; The WIDGETS method allows to choose what input widget (text input, HTML select, select2…)
;;; we want for our form's input fields.
;;; But some widgets are inferred by default:
;;; - if we registered a many-to-many relation, we use a :select2 widget.
;;;   (we could add options to it here)
;;; - if the field is a one-to-one related column, use an HTML select.
;;; - otherwise, simply use a text input.

;; Here, we only use this method to use a :textarea widget for the 'review field.
(defmethod cosmo-admin:widgets ((form book-form))
  ;; Here we don't use another class to not bother with special :widget slots and a metaclass…
  (dict
       ;; A :text column is rendered with a :textarea widget.
       ;; 'review (list :widget :textarea :validator #'cosmo-admin::validate-ok)

        ;; TODO: that's the goal: have a short way to define the widget, guess everything properly without writing the render-form-field method.

        ;; We want to choose a book shelf with a simple HTML select.
        ;; "shelf" is a related column, so a :select is the default. No need to specify it here.
        ;; 'shelf (list :widget :select)

        'shelf (list :widget :select2
                     ;; :multiple nil  ;; a select2 is multiple by default when registering a m2m relation.
                    ;; Some widget options.
                    ;; By default, we use the many-to-many relations defined with register-m2m
                    ;; and their keys :table-name and :slot-name
                    ;; to automatically infer how to get all options (here: all tags),

                     ;; We want to avoid select-dao for a large table so,
                     ;; as of now <2026-12-07>,
                     ;; the select2 widget searches for select options async with our API.
                     ;; These two fields are not needed anymore.
                    :all-options-function (lambda () (mito:select-dao 'shelf))

                    ;; and how to get a record's current options (here: a book's tags).
                    ;; So, these two parameters are optional.

                     :record-options-function (lambda (record)
                                                (list (shelf record)))

        )

        ;; We want to use a select2 widget to render the many tags a book can have.
        ;; Our BOOK class defines the slot TAGS (that's the field name the methods specialize on)
        ;; and we defined a TAGS function, to get a record's current tags.
        ;;
        ;; 'tags (list :widget :select2

                    ;; Some widget options.
                    ;; :multiple t  ;; it is inferred when registering the m2m relation.

                    ;;
                    ;; By default, we use the many-to-many relations defined with register-m2m
                    ;; and their keys :table-name and :slot-name
                    ;; to automatically infer how to get all options (here: all tags),

                    ;; :all-options-function (lambda () (mito:select-dao 'tag))

                    ;; and how to get a record's current options (here: a book's tags).
                    ;; So, these two parameters are optional.

                    ;; :record-options-function #'tags

        ;; )

        ;; If we really wanted to render things differently, again,
        ;; we could subclass the render-form-field method (where the field equals 'tags),
        ;; and we could use the template for the select2 widget (cosmo-admin::*template-select2-input*).

        ;; 'date-publication (list :widget :datetime-local)  ;; xxx: more input fields.
        ;; and same with a many-to-many.
  ))

;; Example: render custom HTML for a form and a given field.
;; We subclass the method cosmo-admin::render-form-field
;; and return an HTML string.
;; (here we simply render a select by using a built-in template,
;; this is equivalent to the line of config above.)
#++
(defmethod cosmo-admin::render-form-field ((form book-form) (field (eql 'shelf)) &key record errors value)
  "We override how the book.shelf field is rendered for the form."
  (declare (ignorable record errors value))
  ;; NB: record usually is the primary object (book), here value is a shelf object.
  (let ((shelves (mito:select-dao field)))
    (djula:render-template* cosmo-admin::*template-select-input* nil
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
