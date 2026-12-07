
(in-package :cosmo-admin)


#|
Practicing Mito introspection…

Find a Mito slot

(mito.class:find-slot-by-name 'cosmo-admin-demo::book 'cosmo-admin-demo::shelf)
#<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS::SHELF>

(inspect *)

The object is a STANDARD-OBJECT of type MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS.
0. SOURCE: #S(SB-C:DEFINITION-SOURCE-LOCATION
              :NAMESTRING "/home/vince/projets/openbookstore/openbookstore/src/models/models.lisp"
              :INDICES 262185)
1. NAME: SHELF
2. INITFORM: NIL
3. INITFUNCTION: #<FUNCTION (LAMBDA (&REST REST)
                              :IN
                              "SYS:SRC;CODE;FUNUTILS.LISP") {5374305B}>
4. INITARGS: (:SHELF)
5. %TYPE: T
6. %DOCUMENTATION: "Shelf"
7. %CLASS: #<MITO.DAO.TABLE:DAO-TABLE-CLASS OPENBOOKSTORE.MODELS:BOOK>
8. READERS: …
9. WRITERS: …
10. ALLOCATION: :INSTANCE
11. ALLOCATION-CLASS: NIL
12. COL-TYPE: (OR :NULL SHELF)
13. REFERENCES: NIL
14. PRIMARY-KEY: NIL
15. GHOST: T
16. INFLATE: "unbound"
17. DEFLATE: "unbound"


List of slot names with normal MOP:
(using the slots variable from cosmo-admin.lisp)

(mapcar #'mopp:slot-definition-name slots)
(COSMO-ADMIN-DEMO::TITLE COSMO-ADMIN-DEMO::SHELF COSMO-ADMIN-DEMO::SHELF-ID
COSMO-ADMIN-DEMO:TAGS COSMO-ADMIN-DEMO::TAGS-ID
COSMO-ADMIN-DEMO::COVER-URL COSMO-ADMIN-DEMO::REVIEW
COSMO-ADMIN-DEMO::READ-DATE)

there are more inherited slots:

(MITO.DAO.MIXIN::CREATED-AT MITO.DAO.MIXIN::UPDATED-AT MITO.DAO.MIXIN::SYNCED
MITO.DAO.MIXIN::ID )

List of Mito slots from those names:

(mapcar (lambda (name) (mito.class:find-slot-by-name 'cosmo-admin-demo::book name))
        '(MITO.DAO.MIXIN::ID cosmo-admin-demo::title cosmo-admin-demo::shelf))
(#<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS MITO.DAO.MIXIN::ID>
 #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS:TITLE>
 #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS::SHELF>)

Mito column types:

(mapcar #'mito.class:table-column-type *)
;; (:BIGSERIAL (:VARCHAR 128) COSMO-ADMIN-DEMO::SHELF)

but not (or null shelf) like with COL-TYPE.

|#

(defparameter *csrf-protection* t
  "If non true, disable the CSRF checks.")

(defparameter *catch-errors* nil
  "Set to T to not have the debugger on an error. We could use hunchentoot's *catch-errors*.")

(defclass form ()
  ((model
    :initarg :model
    :initform nil
    :accessor form-model
    :documentation "Class table symbol. Eg: 'book")
   (fields
    :initarg :fields
    :initform nil
    :accessor fields
    :documentation "List of field names to render in the form.")
   (widgets
    :initform nil
    :documentation "Hash-table that defines the widget to use for each form field. See the `widgets' method.")
   (exclude-fields
    :initarg :exclude-fields
    :initform nil
    :documentation "List of field names to exclude. Better use the `exclude-fields' method.")
   (search-fields
    :initarg :search-fields
    :initform '(title name)
    :accessor search-fields
    :documentation "List of fields to query when searching for records. Defaults to 'title and 'name, two often used field names. Overwrite them with the `search-fields' method.")
   (target
    :initarg :target
    :initform "/admin/:table/create"
    :documentation "The form URL POST target when creating a record.
      Allows a :table placeholder to be replaced by the model name. Use with `form-target'.")
   (view-record-target
    :initarg :view-target
    :initform "/admin/:table/:id"
    :documentation "The form URL POST target to view a record.
      Allows a :table and a :id placeholder. Use with `view-record-target'.")
   (edit-target
    :initarg :edit-target
    :initform "/admin/:table/:id/edit"
    :documentation "The form URL POST target when updating a record.
      Allows a :table and a :id placeholder. Use with `edit-form-target'.")

   (validators
    :initarg :validators
    :accessor validators
    :documentation "Hash-table: key (field symbol) to a validator function."))

  (:documentation "Each table (model) that is to be shown in the dashboard needs to have an associated form.

    Create forms with a regular defclass,
    or with DEFINE-FORM,
    and with DEFINE-FORMS.

   Ex:

     (define-forms '(book shelf tag))

   which expands to

     (defclass book-form (form)
        ())

   etc"))

#+(or)
(defclass book-form (form)
  ())

#+(or)
(defparameter book-form (make-instance 'book-form :model 'book))

;; We add a couple macros to automatically create a <table>-form class for tables.
(defmacro define-form (table)
  `(defclass ,(alexandria:symbolicate table "-FORM") (cosmo-admin::form)
     ()
     (:default-initargs
      :model ',table)))

(defmacro define-forms (tables)
  ;; Create classes with function calls?
  `(progn
     ,@(loop :for table in (eval tables)  ; eval a list given as argument.
             :collect `(define-form ,table))))
;; generates:
;; (progn
;;   (define-form table1)
;;   (define-form table2))


(defparameter *template-select-input* (djula:compile-template* "includes/select.html"))
(defparameter *template-select2-input* (djula:compile-template* "includes/select2.html"))

(defparameter *template-admin-create-record* (djula:compile-template* "create_or_edit.html"))

(defmethod initialize-instance :after ((obj form) &key)
  "Populate fields from the class name."
  (when (slot-boundp obj 'model)
    (with-slots (fields model) obj
      (setf fields
            ;; Use direct slots.
            ;; If we asked all slot names, we'd get MITO.DAO.MIXIN::SYNCED and the like.
            ;; Also, later on in FORM-FIELDS, we exclude some fields (the ones in -ID etc).
            (cosmo-admin::class-direct-slot-names model)))))

(defun exclude-fields-from-list (fields)
  "Exclude a field whose name ends in -ID if and only if its base name is a field
  present in the form.

  Example: in '(SHELF SHELF-ID COMPANY-ID) only SHELF-ID is discarded."
  (loop for field in fields
        for field-name = (symbol-name field)
        for names = (mapcar #'symbol-name fields)
        if (and (str:ends-with-p "-ID" field-name)
                (let ((base-name (subseq field-name 0 (- (length field-name)
                                                         (length "-ID")))))
                  (find base-name names :test #'equalp)))
          collect field))

(defgeneric exclude-fields (form)
  (:documentation "Return a list of fields (symbols) to exclude from the record creation form.

  This method combines the fields given on the :exclude-fields slot of a class form,
  and in addition,
  it excludes fields whose name ends in -ID if and only if their base name is a field
  present in the form.

  Example: in '(SHELF SHELF-ID COMPANY-ID) only SHELF-ID is to be excluded.

  This method can be overriden,
  but in that case, you must list all fields, including the intermediate
  table fields like shelf-id and tags-id.

  So it's best to use the slot :exclude-fields in the class definition.
  ")
  (:method (form)
    (append (slot-value form 'exclude-fields)
            (exclude-fields-from-list (fields form)))))

#+test-openbookstore
(fiveam:def-test exclude-fields-with-id-suffix ()
  ;; A list of symbols with fully-qualified names:
  ;; (this creates an un-needed symbol)
  (let ((fields '(cosmo-admin::form cosmo-admin::form-id)))
    (fiveam:is (= 1
                  (length
                   (exclude-fields-from-list fields))))))

;; Do we want to get the search fields from a table name or a form class?
(defmethod search-fields (table)
  '(title name))


(defgeneric dao-fields (form)
  (:documentation "Mito automatically adds the created-at and updated-at date fields.
  We want to see them when we render a record.

  These don't appear in a creation form.")
  (:method (form)
    (list 'mito.dao.mixin::created-at
          'mito.dao.mixin::updated-at)))

(defgeneric form-fields (form)
  (:documentation "Return a list of this form's fields, excluding the fields given in the constructor and in the `exclude-fields' method.")
  (:method (form)
    (with-slots (fields exclude-fields) form
      ;; set operations (set-difference) don't respect order.
      (loop for field in fields
            with exclude-list-1 = exclude-fields
            with exclude-list-2 = (exclude-fields form)
            unless (or (find field exclude-list-1)
                       (find field exclude-list-2))
              collect field))))

#+(or)
(assert (equal 0 (mismatch
                  (form-fields (make-instance 'cosmo-admin-demo::book-form :model 'cosmo-admin-demo::book))
                  '(COVER-URL SHELF-ID SHELF AUTHORS PUBLISHER DATE-PUBLICATION PRICE ISBN TITLE DETAILS-URL))))



;;;
;;; How to best define the input types/widgets ?
;;;

(defgeneric widgets (form)
  (:documentation "Define the fields' widgets. Return: a hash-table with key (field symbol name) and property list with keys: :widget, :validator…

  Widgets are: :textarea, :datetime-local, :select… see the docstring of RENDER-WIDGET.

  Shall we infer the widgets more thoroughly?")
  (:method (form)
    (dict)))

(defun validate-ok (&optional it)
  (declare (ignorable it))
  (print "ok!"))

;; so, an "accessor":
(defun input-field-widget (form field)
  ;; We used the access library:
  ;; (access:accesses (widgets form) field :widget))
  ;; buuuuut it fails on us with the 'tags key,
  ;; because it has call-if-applicable
  ;; "See if there is a method named fn specialized on o"
  ;; and we do have the TAGS function now for many to manys relations.
  ;;
  ;; access:access has the :skip-call? parameter to set to T,
  ;; but access:accesses does not,
  ;; and what a trap anyways :(
  ;; https://github.com/AccelerationNet/access/issues/24
  (getf (gethash field (widgets form))
        :widget))

(defun widget (form field)
  "Return the widget (keyword) configured for this form's field,
  according a widget was configured with WIDGETS (optional).

  If no custom widget was set, return NIL. Then, the caller will use a default.

  Example:

    :select2, :datetime-local, etc

  alias for input-field-widget lol let's see"
  (input-field-widget form field))

#+(or)
(input-field-widget (make-form 'book) 'review)
;; :TEXTAREA

(defgeneric print-widgets (form)
  (:documentation "For each field, print the HTML input widget we'll use.

A developer utility.

Example:

  (cosmo-admin::print-widgets 'book-form)

Widgets used for a #<BOOK-FORM {120643B5E3}> :
TITLE                -> :TEXT
SHELF                -> :SELECT
TAGS                 -> :SELECT2
COVER-URL            -> :TEXT
REVIEW               -> :TEXTAREA
READ-DATE            -> :DATE
")
  (:method (form)
    (print-widgets (make-instance form))))

(defmethod print-widgets ((form form))
  (loop :initially (format t "~&Widgets used for a ~a :~&" form)
        for field in (form-fields form)
        ;; for a better ascii table: cl-ansi-term.
        do
           (multiple-value-bind (widget source)
               (find-widget form field)
             (format t "~& ~20a =~(~15a~) -> ~s" field source widget))))


;; Define forms.
;;
;; That's a second way to define form fields' input.
;; The developer would choose a widget type for each form field
;; (with widgets) and let render-widget do its job without noticing.
;; The method render-form-field first can also be subclassed to render custom HTML.
(defgeneric render-widget (form field widget &key name record errors value)
  (:documentation "Return HTML to render a widget given a form, a field name (symbol), a widget type (keyword).

  The user simply chooses the widget type with WIDGETS
  and shouldn't need to subclass this RENDER-WIDGET method,
  nor to write custom HTML (possible with RENDER-FORM-FIELD).

  NAME: the column type field (symbol). If \"shelf2\" refers to the \"shelf\" table, FIELD is \"shelf2\" and NAME must be \"shelf\".

  Available, default widgets:

  :select
  a HTML select.
  All records are selected and showed in the select. DEVEL: This probably should be configurable.

  :textarea
  a HTML textarea.

  :datetime-local
  HTML

  :select2
  using select2.js: allows for multiple selection, ajax search, dynamic option creation…

  Example configuration with WIDGETS:

  (defmethod cosmo-admin::widgets ((form book-form))
    (dict 'tags (list :widget :select2
                      ;; widget options:
                      ;; :multiple t  ;; is inferred
                      :all-options-function (lambda () (mito:select-dao 'tag))
                      :record-options-function #'tags)))

  t
  return an error

  See also `render-form-field'.")
  (:method (form field widget &key name record errors value)
    (declare (ignorable form field name record errors value))
    (error "the form widget ~a is not implemented. You can specialize RENDER-WIDGET and also RENDER-FORM-FIELD." widget)))

;; TODO: for all render-widget methods, use errors and value.

(defmethod render-widget (form field (widget (eql :text)) &key name record errors value)
  (declare (ignorable name))
  (format nil "<div class=\"field\">
         <label class=\"label\"> ~a </label>
         <div class=\"control\">
           <input name=\"~a\" class=\"input\" type=\"text\" ~a> </input>
         </div>
          ~a
        </div>"
          field
          field
          (cond
            (record
             (format nil "value=\"~a\"" (slot-value? record field)))
            (value
             (format nil "value=\"~a\"" value))
            (t
             ""))
          ;; XXX: use templates to render those fields. It gets messy with errors.
          (if errors
              (with-output-to-string (s)
                (loop for error in errors
                      do (format s "<p class=\"help is-danger\"> ~a </p>" error)))
              "")
          ))

(defmethod render-widget (form field (widget (eql :date)) &key name record errors value)
  (declare (ignorable name))
  (let ((val (if record (slot-value? record field) value)))
    (format nil "<div class=\"field\">
    <label class=\"label\"> ~a </label>
     <div class=\"control\">
      <input type=\"date\" name=\"~a\" class=\"input\" ~a> </input>
    </div>
    </div>"
            field
            field
            (if val
                (format nil "value=\"~a\""
                        (if (stringp val)
                            val
                            (short-date-yyyy-mm-dd val)))
                ""))))


(defmethod render-widget (form field (widget (eql :datetime-local)) &key name record errors value)
  ;; similar as :date.
  (declare (ignorable name))
  (error "Using a :datetime-local widget is currently not possible because of local-time:parse-timestring not parsing the format returned by a browser. We have a pending pull request.")
  #++
  (let ((val (if record (slot-value? record field) value)))
    (log:info "--------------> :datetime-local " val)
    (format nil "<div class=\"field\">
    <label class=\"label\"> ~a </label>
     <div class=\"control\">
      <input type=\"datetime-local\" name=\"~a\" class=\"input\" ~a> </input>
    </div>
    </div>" field field (if val
                            (format nil "value=\"~a\"" (short-date-yyyy-mm-dd val))
                            ""))))

(defmethod render-widget (form field (widget (eql :textarea)) &key name record errors value)
  (declare (ignorable name record))
  (format nil "<div class=\"field\">
<label class=\"label\"> ~a </label>
 <div class=\"control\">
  <textarea name=\"~a\" class=\"input\" rows=\"5\">
    ~a
  </textarea>
</div>
</div>" field field (if record (slot-value record field) "")))


(defmethod render-widget (form field (widget (eql :select)) &key name record errors value)
  (when (and record
             (not (slot-boundp record field)))
    ;; Not bound, so slot-value will error out.
    ;; This is normal after calling mito:find-dao, Mito avoids N+1 requests.
    ;; TODO: We should get the slot readers and call them. Or else with Mito?
    ;; see
    ;; (mito.class:find-slot-by-name 'book 'shelf)
    ;; (closer-mop:slot-definition-readers *)
    ;; or
    ;; expect field to be also the name of its accessor (as we do).
    (log:warn " ****** slot ~a is not bound in this record. Let's print the record and hope you call the field's accessor in your print-object method. We're working on it." field)
    (log:info record))

  (let* ((objects (mito:select-dao field))
         (record-field (when record
                         (slot-value record field)))
         (id (when record-field
               (handler-case (mito:object-id record-field)
                 (error (c)
                   (if *catch-errors*
                       (error c)
                       (log:error "error getting the object id in record ~s for field ~s: ~s" record field c)))))))
    (log:info "caution: we expect ~a objects to have an ID and a NAME field" field)
    (render-app-template *template-select-input* nil
                         :name (or name field)
                         :options objects
                         :record record
                         :selected-option-id id
                         :empty-choice t
                         :empty-choice-label (format nil "-- choose a ~a… --"
                                                     (str:downcase field))
                         :label field
                         :select-id (format nil "~a-select" (str:downcase field)))))



;;;
;;; :select2 widget
;;;

(defgeneric all-options-function (form field)
  (:documentation "Return a lambda function that encapsulates mito:select-dao and, when called,
  returns all records for this many-to-manys relation.

  This is used in the RENDER-WIDGET method for the :select2,
  if the user didn't specify another :all-options-function lambda function
  in the :select2 widget options.

  FORM and FIELD: string or symbol.

  Example:

    (funcall (all-options-function \"book\" \"tags\"))
  => list of tags

  where 'book is our model, referenced in the m2m plist in :table-name,
  and 'tags is in :slot-name:

  (cosmo-admin::find-m2m-by-model-and-slot-name 'cosmo-admin-demo::book 'cosmo-admin-demo::tags)

  =>  (:MODEL COSMO-ADMIN-DEMO:BOOK :HAS-MANY COSMO-ADMIN-DEMO::TAG :THROUGH
 COSMO-ADMIN-DEMO::BOOK-TAGS :CONSTRUCTOR
 #<FUNCTION COSMO-ADMIN-DEMO::GET-OR-CREATE-BOOK-TAG> :TABLE-NAME \"BOOK\"
 :SLOT-NAME \"TAGS\" :UPDATOR
 #<STANDARD-GENERIC-FUNCTION COSMO-ADMIN-DEMO::UPDATE-BOOK-TAGS (4)>)

  ")
  (:method (form field)
    (let* ((m2m (find-m2m-by-model-and-slot-name form field))
           (has-many (getf m2m :has-many)))
      (when has-many
        (lambda ()
          (mito:select-dao has-many))))))

(defgeneric record-options-function (form field)
  (:documentation "If this field (symbol) is bound as a function in the the current package,
  return its function object, ready to be funcall-ed.

  You may use (without (*app-package*) …) around this.")
  (:method (form field)
    (declare (ignore form))
    (fboundp (find-symbol (string field)))))

#++
(with-app (*app-package*)
  (record-options-function nil 'tags))


(defmethod render-widget (form field (widget (eql :select2)) &key name record errors value)
  "Render a select2 widget.

  It can be an interactive select of one or multiple option(s)."
  (declare (ignorable name value errors))
  ;; See the demo for an example and more comments.
  ;;
  ;; We need widget parameters here:
  ;; - how to get all options: use :all-options-function
  ;; - how to get the record's options: use :record-options-function
  ;; There are no more widget options.
  (let* (;; Get all the select2 input options:
         ;; example: (mito:select-dao 'cosmo-admin-demo::tag))
         (widget-options (gethash field (cosmo-admin:widgets form)))
         ;; the plist contains more default options (is it a multiple select2?)
         (m2m-plist (find-m2m-by-model-and-slot-name form field))

         ;; Get the current record options.
         ;; We could check if FIELD (aka TAGS) is a bound function (like we do in SLOT-VALUE?).
         ;; So far, let's be explicit.
         (record-options
           (when record
             (funcall
              (or
               (getf widget-options :record-options-function)
               (record-options-function form field)
               (error "We could not find how to get the record options. Please set the :record-options-function function in the widget options."))
              record)))

         ;; example: (cosmo-admin-demo::tags record)
         ;; with our TAGS function (not generic but guessable).
         ;;

         ;; <2026-12-07> We search options async by API, so only the record options is needed.
         ;; (all-options (funcall (or (getf widget-options :all-options-function)
                                   ;; (all-options-function form field)
                                   ;; (error "We could not find how to get all record options. Please set the :all-options-function function in the widget options. Or just don't use this and let the select2 widget search options with ajax."))))

         ;; Now we can defer the remaining options to present to the form user.

         ;; We search options async by API.
         ;; (remaining-options (set-difference all-options record-options :key #'mito:object-id))
         )

    (djula:render-template* cosmo-admin::*template-select2-input* nil
                            :name field
                            ;; The model isn't the field:
                            ;; for a book, TAGS is the relation slot field, TAG is its model.
                            ;; This can be abstracted away in the model definition.
                            ;; For now, we need the widget parameter.
                            :table (getf m2m-plist :slot-table)
                            :id (symbol-name (gensym "SELECT2-"))
                            :multiple (or
                                       (getf widget-options :multiple)
                                       (getf m2m-plist :multiple))
                            :record-options record-options
                            ;; :remaining-options remaining-options
                            :record record
                            :empty-choice t
                            :empty-choice-label (format nil "-- choose ~a… --"
                                                        (str:downcase field))
                            :label (format nil "select ~a" (str:downcase field))
                            :select-id "tags-select" ; is this hardcoded on the front?
                            )))

#+(or)
(with-app (*app-package*)
  (cosmo-admin::render-widget (make-instance 'cosmo-admin-demo::book-form) 'tags :select2))


#+(or)
(with-app (:cosmo-admin-demo)
  (let ((record (mito:find-dao 'cosmo-admin-demo::book))
        (form (make-form "book")))
    (cosmo-admin::render-form-field form 'tags :record record)))

;; output is: HTML with select options.

#+test-cosmo-admin-demo
(fiveam:def-test field-input-tag-select2 ()
  (with-app (:cosmo-admin-demo)
    (let ((record (mito:find-dao 'cosmo-admin-demo::book))
          (form (make-form "book")))
      (let ((html (cosmo-admin::render-form-field form 'tags :record record)))
        (fiveam:is (str:containsp "<option value=" html))))))


;;;
;;; Rendering a form.
;;;

(defun find-widget (form field)
  "Return a symbol representing the HTML input widget we are going to use for this field.

  If the field is found in the user configuration WIDGETS, return it.
  Otherwise:
    - for many-to-many fields, use a :select2
    - for a simple related column, use a :select
    - then, use the better of a :textarea, a :date…
    - the fallback is a text field.

  Get a summary of what we'll use for this form's fields with PRINT-WIDGETS."
  ;; devel: mmh if we override render-form-field, we won't see it here.
  (cond

    ;; We find a widget configured for this input field:
    ;; call RENDER-WIDGET.
    ((not (null (input-field-widget form field)))
     (values
      (input-field-widget form field)
      :computed))

    ;; OK, so now the developer didn't choose a widget for this form field:
    ;; we'll have to guess.
    ;; And so:
    ;; - for a many-to-many column that we declared manually with REGISTER-M2M,
    ;;   use a :select2.
    ((find-m2m-by-model-and-slot-name (form-model form) field)
     (values
      :select2
      :many-to-many))

    ;; - for a one-to-one related column, use a SELECT.
    ((field-is-related-column (form-model form) field)
     (values
      :select
      :one-to-many))

    ;; column type :text -> use a :textarea.
    ((equal :text (field-type (form-model form) field))
     (values
      :textarea
      :text))

    ;; :timestamp -> :date widget
    ;; To have a :datetime, we should set its widget.
    ((equal :timestamp (field-type (form-model form) field))
     (values
      :date
      :timestamp))

    ;;
    ;; We didn't guess much :p For later.
    ;;

    ;; Otherwise we simply use a text input.
    (t
     (values
      :text
      :default)
     )))

(defgeneric render-form-field (form field &key record errors value)
  (:documentation "Return HTML for this form field's input. By default, it is a text input.

  When we find a widget specified for a field, we call RENDER-WIDGET.

  You can register widgets with WIDGETS.

  If the field is a many-to-many relation, use a :select2 widget.

  You can register many-to-manys with REGISTER-M2M.

  If the field is a one-to-one related column, we render it with an HTML select.

  Otherwise, we render the field as a text input.

  DEVEL: guess the best input type better?

  When a record is given, pre-fill the form inputs with the record's data.

  When an errors list is given, show them under the form's inputs.

  This is the low-level method called by the form creation and edition.

  A user can subclass this method and return custom HTML.
  In that case, beware that it's important that each input has a name=\"FIELD\" attribute, so that they appear in POST parameters.

  Or just set the widget type in WIDGETS and let the default rendering.
")
  (:method (form field &key record errors value)
    (declare (ignorable form))
    (let ((widget (find-widget form field)))
      (render-widget form field widget
                     :name field
                     :record record
                     :value value
                     :errors errors))))

#++
(render-form-field (make-instance 'cosmo-admin-demo::book-form) 'cosmo-admin-demo::review)


(defun collect-slot-inputs (form fields &key record values)
  "Return an alist of field names and their values.

  Called from create-record, save-record, edit-record.

  Example: ((:name :TITLE :html <html>) (:name :SHELF :html <html>))

  - RECORD: an existing object in database (Mito record).
  - VALUES: an alist containing the current form value for those fields. Useful to re-create the HTML inputs with the value the user entered, to not loose them. Those values can be gathered with `params-symbols-alist'."
  (loop for field in fields
        collect (list :name field
                      :html (render-form-field form field
                                              :record record
                                              :value (access values field)))))

(defun make-form (table)
  "From this table name (string), return a new form.

  The table string comes from a POST parameter or an URL parameter.

  Example:

    (make-form \"book\")

  which will be turned to

    (make-instance 'book-form)

  when testing manually, ensure you are in the app package, use WITH-APP."
  ;; Normally, getting here all the form classes were already created,
  ;; either with a defclass subclassing cosmo-admin::form,
  ;; either with DEFINE-FORM and DEFINE-FORMS.
  ;;
  ;; To check if a class exists, once again, beware of the current package.
  (let ((class-name (alexandria:symbolicate (str:upcase table) "-" 'form)))
    (handler-case
        (make-instance class-name
                       :model (alexandria:symbolicate (str:upcase table)))
      #+sbcl
      (sb-pcl:class-not-found-error ()
        (error "We couldn't find a form ~s for the table ~s~&~
           in package ~a for app ~s.~&~
           ~%~
           Please create it with (define-forms '(~a))~&~
           ~%~
           Also ensure you are running your routes in the right app with (WITH-APP (*app-package*) …)."
               class-name table
               *package* *app-package*
               table)))))

(defmethod form-target ((obj form))
  "Format the POST action URL.

  Example: /admin/book/create

  Replace the :table placeholder by the model name."
  (cond
    ((slot-boundp obj 'model)
     (with-slots (target model) obj
       (if (str:containsp ":table" target)
           (str:replace-all ":table" (str:downcase model) target)
           target)))
    (t
     "")))

(defmethod edit-form-target ((obj form) id)
  "Return the POST URL for the edit form \"action\" parameter.

  Replace the :table placeholder by the model name and the :id placeholder."
  (cond
    ((slot-boundp obj 'model)
     (with-slots (edit-target model) obj
       (cond
         ((str:containsp ":table" edit-target)
          (str:replace-using (list ":table" (str:downcase model)
                                   ":id" (if (stringp id)
                                             id
                                             (princ-to-string id)))
                             edit-target))
         (t
          edit-target))))
    (t
     "")))

(defgeneric table-target (form)
  (:documentation "/admin/:table/ URL to view a list of records of this table. ")
  (:method (form)
    (str:concat "/admin/" (str:downcase (slot-value? form 'model)) "/")))

(defgeneric view-record-target (form id)
  (:documentation "/admin/:table/:id URL to view a record. ")
  (:method ((obj form) id)
    (cond
      ((slot-boundp obj 'model)
       (with-slots (view-record-target model) obj
         (cond
           ((str:containsp ":table" view-record-target)
            (str:replace-using (list ":table" (str:downcase model)
                                     ":id" (princ-to-string id))
                               view-record-target))
           (t
            view-record-target))))
      (t
       ""))))

;; Serve the form.
(defgeneric create-record (table)
  (:method (table)
    (let* ((form (make-form table))
           (fields (form-fields form))
           (inputs (collect-slot-inputs form fields)))
      (render-app-template *template-admin-create-record* nil
                              :csrf-token (hunchentools:session-csrf-token)
                              :form form
                              :target (form-target form)
                              :cancel-url (table-target form)
                              :fields fields
                              :inputs inputs
                              :table table
                              ;; global display
                              :tables (ui-tables))
      )))


;;;
;;; Save objects.
;;;

(defun params-symbols-alist (params)
  "Transform this alist where keys are STRINGS to an alist where keys are SYMBOLS."
  (loop for (field . val) in params
       ;; XXX: this conses. Shall not be used in a public inteface…
        collect (cons (alexandria:symbolicate (str:upcase field)) val)))

#+(or)
(params-symbols-alist '(("NAME" . "test")))
;; ((NAME . "test"))

(defun params-keywords-alist (params)
  "Transform this alist where keys are SYMBOLS to have keys as KEYWORDS."
 (loop for (field . val) in params
       ;; XXX: this conses. Shall not be used in a public inteface…
       collect (cons (alexandria:make-keyword field) val)))

(defun params-keywords (params)
  "Return the same alist of form parameters, but turn the key as a keyword, not a string."
  (params-keywords-alist (params-symbols-alist params)))

#+(or)
(params-keywords '(("TITLE" . "test")))
;; ((:TITLE . "test"))

(defun cleanup-params-keywords (params-keywords)
  "Remove null values."
  (loop for (field . val) in params-keywords
        if (and (not (null val))
                (not (equal :CSRF-TOKEN field)))
          collect (cons field val)))
#+(or)
(cleanup-params-keywords '((TEST . :yes) (FOO . NIL)))
;;((TEST . :YES))

(defun find-symbol-by-name (symbol list)
  "Call CL:FIND to search for SYMBOL is this LIST of symbols.

  But symbols have a name and a package prefix, search by name.

  Return: a (fully qualified) symbol."
  (when (symbolp symbol)
    ;; avoid (:varchar 128) and the like.
    (find (symbol-name symbol) list :test #'equal :key #'symbol-name)))

#++
(find-symbol-by-name '(:varchar 128) '(book shelf))
;; NIL (aka no error)

(defun field-type (model field)
  "Return Mito's column type for this field, such as:

     (:VARCHAR 1024)
     :TEXT
     etc

   note that it could return a symbol:

      BOOK-TAGS

   this shows it's a relationship, but see FIELD-IS-RELATED-COLUMN to check that."
  (let* ((slot (mito.class:find-slot-by-name model field))
         (column-type (and slot (mito.class:table-column-type slot))))
    column-type))

#++
(cosmo-admin::field-type 'cosmo-admin-demo::book 'cosmo-admin-demo::review)
;; :TEXT


(defun field-is-related-column (model field)
  "Check if this field (symbol) is a related DB column of our model, and not a simple field.

  NOTE: the check is not totally automatic yet because we rely on *tables*. It looks like we could though.

  The Mito table-column-type of this field (symbol) is a DB table that is listed in our *tables*.

  Return: the related field symbol or nil.

  Example:

    The BOOK class/table defines a TAGS slot/column that refers to BOOK-TAGS.
    If BOOK-TAGS is in the (DB-TABLES) list, this function returns t.
"
  ;; mito.class:find-slot-by-name or again mito.class:table-column-type work on fully-qualified symbols.
  ;; Don't use str:upcase and alexandria:symbolicate to manipulate symbols like I did before.
  (let* ((slot (mito.class:find-slot-by-name model field))
         (column-type (and slot (mito.class:table-column-type slot))))
    (log:debug "looking for slot " slot " as a column-type " column-type " in DB tables " (db-tables))
    ;; Here we check that this symbol is a known table symbol.
    ;; We could surely: exclude column types that are not symbols (:text etc),
    ;; and have a better guess:
    ;; everytime we get a symbol and not a keyword, it's a related column?
    (find-symbol-by-name column-type (db-tables))))

;; Possible column types:
;; :BIGSERIAL                <-- keyword
;; (:VARCHAR 128)            <-- a cons cell with a keyword
;; COSMO-ADMIN-DEMO::SHELF   <-- match! It's a symbol.
;; COSMO-ADMIN-DEMO::SHELF   <--  (yes, duplicate)
;; (:VARCHAR 1024)
;; :TEXT :TIMESTAMPTZ :TIMESTAMPTZ <- other keywords for built-in col types.
;;
;; (mito.class:table-column-slots (find-class 'COSMO-ADMIN-DEMO::book ))
;; (mapcar #'mito.class:table-column-type *)

#+(or)
(cosmo-admin::field-is-related-column 'cosmo-admin-demo::book 'cosmo-admin-demo::shelf)
;; => COSMO-ADMIN-DEMO::SHELF

;; same as:
#+(or)
(let ((*package* (find-package 'cosmo-admin-demo)))
  (cosmo-admin::field-is-related-column 'cosmo-admin-demo::book 'cosmo-admin-demo::shelf))
;; => COSMO-ADMIN-DEMO::SHELF

#+test-cosmo-admin-demo
(assert
 (equal
  (field-is-related-column 'cosmo-admin-demo::book 'cosmo-admin-demo::shelf)
  'COSMO-ADMIN-DEMO::SHELF))

#+test-cosmo-admin-demo
(assert
 (equal
  'COSMO-ADMIN-DEMO::BOOK-TAGS
  (cosmo-admin::field-is-related-column 'cosmo-admin-demo::book 'cosmo-admin-demo::tags)))


;;;
;;; Define many-to-many relations.
;;;
;;; one :model (db model) :has-many (db model) :through (intermediate table, db model)
;;;

(defvar *m2m-relations* (list)
  "A list of plists to define the many-to-many relationships in the app. ")

(defun register-m2m (&key model has-many through constructor
                       ;; for the select2 widget and the API
                       table-name slot-name updator
                       ;; The field is TAGS but we need the model, TAG, for the select2 search.
                       slot-table slot-table-name)
  "Register a many-to-many relation.

  One :model (db model, fully-qualified symbol)
  :has-many (db model, fully-qualified symbol)
  :through (intermediate table, db model, fully-qualified symbol)

  We'll save the records by calling :constructor, a function that accepts 2 arguments: the model object and a many-to-many object.
   This function is saved as many times as needed for each related object.

  Example function:

 (defun get-or-create-book-tag (book tag)
  (let ((res (mito:find-dao 'book-tags :book book :tag tag)))
    (if res
        res
        (mito:create-dao 'book-tags :book book :tag tag))))
  "
  (when (some #'null (list model has-many through constructor))
    (error "Please define all key arguments for the m2m relation."))
  (when (some #'null (list table-name slot-name updator))
    (warn "We register the many-to-many relation, but since :table-name, :slot-name or :updator are not given the select2 widget won't be able to update the model's relations."))
  (push (list :model model
              :has-many has-many
              :through through
              :constructor constructor
              :table-name table-name
              :updator updator

              :slot-name slot-name
              :slot-table slot-table
              :slot-table-name slot-table-name

              ;; default options:
              :multiple t  ;; this is a select2 with multiple choices.
              )
         *m2m-relations*))


(defun m2m-intermediary-table-p (table)
  "Is this table the intermediary table of a many-to-many relation?

  TABLE: fully-qualified symbol of a column name, referring to the intermediate table.
    It is the :col-type in our Mito model definition.

  Return: the many-to-many plist containing the keys :model :has-many and :through.

  Example: book-tags in

   ;; models.lisp
   (tags
     :col-type (or :null book-tags)

   ;; now:
   (m2m-intermediary-table-p 'cosmo-admin-demo::book-tags)
   => a plist
  "
  (unless *m2m-relations*
    (error "No many-to-many relatioship was defined in *m2m-relations*. Please use the function REGISTER-M2M to do so."))
  (find table *m2m-relations*
        :key (lambda (plist)
               (getf plist :through))))

(defun m2m-has-many (plist)
  "Simple wrapper to get the :has-many symbol from the plist."
  (getf plist :has-many))

(defun get-m2m-constructor (col)
  "col: symbol. Find the m2m definition and return the :constructor function."
  (let ((plist (m2m-intermediary-table-p col)))
    (when plist
      (getf plist :constructor))))

(defun get-m2m-target-by-val (col val &key (key :id))
  "Query the DB to get the m2m value.

  From COL that refers to the BOOK-TAGS table (from the model definition), return a TAG object.

  col: fully-qualified symbol of a column name, referring to the intermediate table.
     Ex: a book tag column refers to the book-tags table.
  val: value from the web form
  key (default: :id): the key by which use mito:find-dao col val :id val)

  Example:
    (get-m2m-target-by-val 'cosmo-admin-demo::book-tags 3)
  "
  (let ((intermediate-table (m2m-intermediary-table-p col)))
    (when intermediate-table
      (let ((target-col (m2m-has-many intermediate-table)))
        (when target-col
          (let ((res (mito:find-dao target-col key val)))
            (unless res
              (log:debug "getting the m2m value: find-dao ~s ~s ~s found no record" target-col key val))
            res))))))

(defgeneric find-m2m-by-model-and-slot-name (model slot)
  (:documentation  "Find the many-to-many plist that exists between this model and this field/slot.

  model-name and slot-name: strings or symbols.

  Return: a plist, with all its keys:
   :table-name (string) :slot-name (string) :model (symbol) :has-many (symbol) :through (symbol)
   :constructor (function) :updator (function).

  The plist should have the :updator function.

  Used For the calls to the select2 API."))

(defmethod find-m2m-by-model-and-slot-name ((form form) slot)
  (find-m2m-by-model-and-slot-name (form-model form) slot))

(defmethod find-m2m-by-model-and-slot-name ((form form) (slot symbol))
  ;; unused now?
  (find-m2m-by-model-and-slot-name (form-model form) slot))

(defmethod find-m2m-by-model-and-slot-name ((model-name symbol) (slot-name symbol))
  (find-m2m-by-model-and-slot-name (symbol-name model-name) (symbol-name slot-name)))

(defmethod find-m2m-by-model-and-slot-name ((model-name string) (slot-name string))
  (loop for m2m in *m2m-relations*
        when (and (equalp model-name (getf m2m :table-name))
                  (equalp slot-name (getf m2m :slot-name)))
          return m2m))

#+(or)
(cosmo-admin::find-m2m-by-model-and-slot-name 'cosmo-admin-demo::book 'cosmo-admin-demo::tags)


(defun replace-related-objects (table params)
  "If a parameter is a related column, find the object by its ID
  and return a new list of params where the old value is replaced by this object.

  If it is a related column but the given value is NIL, discard this field.

  This is done before the form validation.

  PARAMS: alist of keywords (string) and values, for example:

      '((\"TITLE\" . \"test\") (\"TAGS\" . \"1\"))

  In this example we return '((TITLE . test) (TAGS . #<TAG awesome-tag>))

  Return: a new alist of params."
  (loop for (field . val) in params
        with results
        ;; for slot = (mito.class:find-slot-by-name 'book (alexandria:symbolicate (str:upcase field)))
        for slot = (mito.class:find-slot-by-name table (alexandria:symbolicate (str:upcase field)))
        for col = (and slot (mito.class:table-column-type slot))
        for col-obj = nil
        if (find col (db-tables))  ;; <2026-04-22> restrict to ui-tables?
          do (if val
                 (progn
                   (setf col-obj (mito:find-dao col :id val))

                   ;; This won't find many-to-many columns such as book-tags,
                   ;; we handle them in a second step, see find-m2m-fields.

                   (log:debug "~s is a simple related column (no m2m check here) with raw val ~a and db value: ~s" field val col-obj)
                   (if col-obj
                     (push (cons field col-obj) results)
                     ;; we need the NIL to delete an existing relation,
                     ;; for example when choosing the blank option of a SELECT field.
                     (push (cons field nil) results))
                   )
                 ;; The shelf value from the form can be NIL and not "" (blank string)
                 ;; (use cleanup-params-keywords to avoid).
                 (progn
                   ;; (log:info "~a is NOT a related column: ~s" field col-obj)
                   ;; (log:info "ignoring and also deleting field with no value: " field)
                   ))
        else
          do
             ;; collect normal, simple fields.
             (push (cons field val) results)
        finally
           (return results))
  )

(defun find-m2m-fields (table params)
  "For each param that is a many-to-many relationship of this table,
  return: a list of lists of 3 elements: the final model name (string), the related m2m record, the constructor function.

  table: fully-qualified model symbol
  params: alist of field (string) and value (string)

  Example:

  (with-app (:cosmo-admin-demo)
    (find-m2m-fields 'cosmo-admin-demo::book
                                '((\"TITLE\" . \"test\")
                                  (\"TAGS\" . \"3\"))))

   =>

  ((\"TAGS\" . #<COSMO-ADMIN-DEMO::TAG awesome {1205824533}> #<FUNCTION COSMO-ADMIN-DEMO::GET-OR-CREATE-BOOK-TAG>))

  "
  ;; NB: when trying out on the REPL, don't forget (with-app (:cosmo-admin-demo) …)
  ;; or the right in-package ;)
  (loop for (field . val) in params
        for slot = (mito.class:find-slot-by-name table (alexandria:symbolicate (str:upcase field)))
        for col = (and slot (mito.class:table-column-type slot))
        for col-obj = (get-m2m-target-by-val col val :key :id)
        for constructor = (get-m2m-constructor col)
        if (and (find col (db-tables))
                col-obj)
          collect (list field col-obj constructor)))


#++
(push 'test-openbookstore *features*)

#+test-openbookstore
(fiveam:def-suite test-forms
  :description "Test forms creation and validation.")

#+test-openbookstore
(fiveam:in-suite test-forms)

#+test-openbookstore
(setf fiveam:*run-test-when-defined* t)


#+test-openbookstore
(fiveam:test replace-related-objects
    (with-app (:cosmo-admin-demo)
      (let ((params (replace-related-objects 'cosmo-admin-demo::book
                                             '(("TITLE" . "test") ("SHELF" . "1")))))
        ;; Replace "1" by a shelf object:
        ;; => (("TITLE" . "test") ("SHELF" . #<SHELF 1 - Histoire>))
        (fiveam:is-true (not (equal (cdr (assoc "SHELF" params :test #'equal))
                                    "1"))))
      )
  )

;; Related field with NIL: delete the key from the parameters list.
;; We also can (and should) cleanup the form input with cleanup-params-keywords.

#+test-openbookstore
(fiveam:test replace-related-objects/NIL
  (with-app (:cosmo-admin-demo)
    (let ((params (replace-related-objects 'cosmo-admin-demo::book '(("TITLE" . "test") ("SHELF" . NIL)))))
      (fiveam:is-true (print params))
      (fiveam:is-false (assoc "SHELF" params :test #'equal))
      )
    )
  )

;; Related field with no value (blank string): delete the key from the parameters list.
#+test-openbookstore
(fiveam:test replace-related-objects/blank
  (with-app (:cosmo-admin-demo)
    (let ((params (replace-related-objects 'cosmo-admin-demo::book '(("TITLE" . "test")
                                                                     ("SHELF" . "")))))
      (fiveam:is-true (not (access (print params) "SHELF"))))
    )
  )

;; Get the value of a many-to-many. Yes or no?
#+test-openbookstore
(fiveam:test replace-related-objects/m2m
  (with-app (:cosmo-admin-demo)
    (let ((params (replace-related-objects 'cosmo-admin-demo::book
                                           '(("TITLE" . "test")
                                             ("TAGS" . "1")))))
      ;; => (("TITLE" . "test") ("TAGS" . #<COSMO-ADMIN-DEMO::TAG awesome>))
      (fiveam:is-true (print params) "replace a many-to-many ID by the object"))
    )
  )

#+test-openbookstore
(fiveam:test replace-related-objects/m2m-many-params
  (with-app (:cosmo-admin-demo)
    (let ((params (replace-related-objects 'cosmo-admin-demo::book
                                           '(("TITLE" . "test")
                                             ("TAGS" . "1")
                                             ("TAGS" . "2")
                                             ))))
      (print params) ;; mmh this is not printed when running the test witf fiveam:run! ?!
      ;; collect normal fields.
      (fiveam:is-true (find "TITLE" params :test #'equal :key #'car))
      ;; replace related fields with their related object.
      (fiveam:is-false (equal (cdr (find "TAGS" params :test #'equal :key #'car))
                              "1"))
      (fiveam:is-false (equal (cdr (find "TAGS" params :test #'equal :key #'car :from-end t))
                              "2"))
      ))
  )

#+test-openbookstore
(fiveam:test find-m2m-params
  (with-app (:cosmo-admin-demo)
    (let ((m2ms (find-m2m-fields 'cosmo-admin-demo::book
                                   '(("TITLE" . "test")
                                     ("TAGS" . "1")
                                     ("TAGS" . "3")
                                     ))))
      (print m2ms) ;;
      ;; collect only m2m fields.
      (fiveam:is-false (find "TITLE" m2ms :test #'equal :key #'car))
      ;; watch out, the test doesn't run in a test DB,
      ;; so depending on the TAG indexes… this might not find a tag of ID 1 or 3.
      (fiveam:is-true (find "TAGS" m2ms :test #'equal :key #'car))
      (fiveam:is (equal 3
                        (length (first m2ms)))
                 "The m2m list should contain 3 arguments, with a constructor function.")
      )))


;; Run all fiveam tests.
#+test-openbookstore
(fiveam:run! 'test-forms)

(defun tests-forms ()
  #-5am
  (print "plz load fiveam.")
  #+5am
  (fiveam:run! 'test-forms))

(defun merge-fields-and-params (fields params-alist)
  (loop for field in fields
        for field/value = (assoc field params-alist)
        if field/value
          collect field/value
        else
          ;; NB: a CONS ending with NIL doesn't print like (FOO . NIL) but as a list (FOO)
          collect `(,field . nil)))


;;;
;;; Save the form.
;;;

;; ???: we dispatch on table (symbol), but we use a form object,
;; and we always create a new form object. Are the two useful?
(defgeneric save-record (table &key params record &allow-other-keys)
  (:documentation "Process POST paramaters, create or edit a new record or return a form with errors.

    Return a hash-table to tell the route what to do: render a template or redirect.

    note: this route doesn't remove relations of a many-to-many. This is currently done on-the-fly when editing a record, with the select2 widget, that calls its API route for the update of the relations.")
  (:method (table &key params record csrf-token &allow-other-keys)

    ;; We always add the hidden csrf-token input field in the create/edit forms.
    (setf csrf-token (access params "csrf-token"))
    ;; Remove our token from the parameters, so they contain only object fields.
    (setf params (remove "csrf-token" params :key #'car :test #'equalp))

    ;; Find parameters that refer to a related column (like shelf for a book),
    ;; and replace the value by the real object.
    ;; Must happen before trying to update a record, to not set a related column to
    ;; bad values such as "".

    (let* ((form (make-form table))
           (fields (form-fields form))
           (direct-params (replace-related-objects table params))
           (keywords (params-keywords direct-params))
           (params-symbols-alist (params-symbols-alist direct-params))
           (inputs (collect-slot-inputs form fields :record record :values params-symbols-alist))
           ;; help preserve order? nope.
           (fields/values (merge-fields-and-params fields params-symbols-alist))
           (record-provided (and record))
           (model (slot-value form 'model))
           (errors nil))

      ;; (log:debug "params with direct relations (no m2m fields): ~a" direct-params)

      ;; On error, preserve the current user inputs.
      ;; XXX: ensure user inputs are not lost.
      ;; So far:
      ;; - a text field value is saved
      ;; - a select is saved depending on the render-form-field method (see demo/form.lisp)
      ;; - a textarea initial value is lost.

      ;; Check the CSRF token:
      ;; This does the checks and aborts the request but
      ;; it shows a default, barebones Hunchentoot page
      ;; saying "you have no rights for this":
      ;; (require-session-csrf-token :post "cosmo-admin-session")
      (when *csrf-protection*
        (unless (and (boundp 'hunchentoot:*session*)
                     (equal (hunchentools:session-csrf-token)
                            csrf-token))
          (log:debug "~&--- Invalid CSRF token~&")
          (return-from save-record
            (dict
             :status :error
             :render (list *template-admin-create-record* nil
                           :csrf-token (and (boundp 'hunchentoot:*session*) (hunchentools:session-csrf-token))
                           ;; errors:
                           :errors (list "Invalid session token. Try refreshing the page.")
                           :form form
                           :target (if record
                                       (edit-form-target form (mito:object-id record))
                                       (form-target form))
                           :fields fields
                           :inputs inputs
                           :table table
                           ;; global display
                           :tables (tables)))))
        )

      ;;ONGOING: form validation…
      ;; (multiple-value-bind (status errors)
      (multiple-value-bind (status inputs)
          ;; (validate-form form params-symbols-alist)
          (validate-collect-slot-inputs form fields/values)
        (unless status
          ;; (log:debug status errors inputs)
          (return-from save-record
            (dict
             :status :error
             :render (list *template-admin-create-record* nil
                           :csrf-token (hunchentools:session-csrf-token)
                           ;; errors:
                           ;; :errors errors
                           :errors (list "Invalid form. Please fix the errors below.")
                           :form form
                           :target (if record
                                       (edit-form-target form (mito:object-id record))
                                       (form-target form))
                           :fields fields
                           :inputs inputs
                           :table table
                           ;; global display
                           :tables (ui-tables))))
          ))

      ;; Create or update?
      (cond
        ;; Create object, unless we are editing one.
        ((null record)
         (handler-bind
             ((error (lambda (c)
                       ;; Return our error when in development mode,
                       ;; inside handler-bind so we have the full backtrace of what happened
                       ;; before this point.
                       (unless *catch-errors*
                         (error c))
                       (log:error "create or update record error: " c)
                       (push (format nil "~a" c) errors))))

           ;; produce:
           ;; (MAKE-INSTANCE 'BOOK :TITLE "new title")
           ;; many-to-many fields are saved below, when the instance is saved in DB.
           (setf record
                 (apply #'make-instance model
                        (alexandria:flatten
                         (cleanup-params-keywords keywords))))

           ))
        ;; Update
        (t
         (update-record-with-params record params-symbols-alist)))

      (when errors
        (return-from save-record
          (dict
           :status :error
           ;; list of keys to call djula:render-template*
           :render (list *template-admin-create-record* nil
                         :csrf-token (hunchentools:session-csrf-token)
                         ;; errors:
                         :form-errors errors
                         :form form
                         :target (if record
                                     (edit-form-target form (mito:object-id record))
                                     (form-target form))
                         :fields fields
                         :inputs inputs
                         :table table
                         ;; global display
                         :tables (ui-tables)))))

      ;; Save record.
      (handler-bind ((error (lambda (c)
                              ;; dev
                              (unless *catch-errors*
                                (error c))
                              (push (format nil "~a" c) errors))))
        (progn
          (log:debug "saving record in DB…" record)
          (if record-provided
              ;; save (update)
              (mito:save-dao record)
              ;; create new.
              ;; This can fail for SQL reasons.
              (mito:insert-dao record))


          ;; Here, once the record has an ID,
          ;; populate all many-to-many relations.
          (let ((m2ms (find-m2m-fields table params)))
            ;; (log:debug " !!!!! we create the m2m relation with ~s~&" m2ms)
            (loop for m2m in m2ms
                  for val = (second m2m)
                  for constructor = (third m2m)
                  do
                     (funcall constructor record val))
            )))

      (when errors
        (return-from save-record
          (dict
           :status :error
           :render (list *template-admin-create-record* nil
                         :csrf-token (hunchentools:session-csrf-token)
                         ;; errors:
                         :errors errors
                         :form form
                         :target (if record
                                     (edit-form-target form (mito:object-id record))
                                     (form-target form))
                         :fields fields
                         :inputs inputs
                         :table table
                         ;; global display
                         :tables (ui-tables)))))

      ;; Success: redirect to the table view.
      (values
       (dict
        :status :success
        :redirect (if record
                      (view-record-target form (mito:object-id record))
                      (table-target form))
        ;; Use my messages.lisp helper?
        :successes (list "record created"))
       record)
      )))

#+(or)
(with-app (:cosmo-admin-demo)
  (save-record 'cosmo-admin-demo::book :params '(("TITLE" . "new book"))))


#|
This fails:

(apply #'make-instance 'cosmo-admin-demo::book (alexandria:flatten
                              (params-keywords '(("REVIEW" . "") ("COVER-URL" . "")
                                                 ("SHELF-ID" . "") ("SHELF" . "")
                                                  ("TITLE" . "crud")))))

(mito:insert-dao *)
=> error: mito.dao.mixin::ID missing from object

=> exclude relational columns for now.


DEVEL: use a test DB ;)

Works:
(apply #'make-instance 'cosmo-admin-demo::book (alexandria:flatten
                              (params-keywords '(("REVIEW" . "") ("COVER-URL" . "")
                                                 ;; ("SHELF-ID" . "")
                                                 ;; ("SHELF" . "")
                                                 ("TITLE" . "crud")))))

(mito:insert-dao *)

|#


;;;
;;; Edit
;;;

(defgeneric edit-record (table id)
  (:documentation "Edit record with a pre-filled form.")
  (:method (table id)
    (let* ((form (make-form table))
           (fields (form-fields form))
           ;; Getting a record should use the necessary :include to get related columns.
           ;; (with select-dao)
           ;; Otherwise, 'shelf is not bound to the record,
           ;; and it gets bound when we ask for it (log, break and print, etc).
           ;; See issue in render-widget for :select.
           (record (mito:find-dao table :id id))
           (inputs (collect-slot-inputs form fields :record record)))
      (render-app-template *template-admin-create-record* nil
                           :csrf-token (hunchentools:session-csrf-token)
                           :form form
                           :target (edit-form-target form id)
                           :cancel-url (view-record-target form id)
                           :fields fields
                           :inputs inputs
                           :table table
                           ;; global display
                           :tables (ui-tables)))))

(defgeneric update-record-with-params (record params)
  (:documentation "Update slots, don't save to DB.

   RECORD: DB object. PARAMS: alist with key (symbol), val.

   A related field relation may be deleted (set to NIL).

   many-to-many records are NOT saved and simply ignored,
   if their symbol naming the form field is like 'field[]', with '[]',
   like it happens with book tags that are handled and saved on the fly
   with the select2 widget, where the form name may be tags[].")
  (:method (record params)
    (loop for (key . val) in params
          unless (equal "ID" key)       ;; just in case.
          unless (str:containsp "[]" (princ-to-string key)) ;; like many-to-many tags
            do (setf (slot-value record key) val)
          )))
