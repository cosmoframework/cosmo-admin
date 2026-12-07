(in-package :cosmo-admin)

;; Functions to introspect a model's columns types (:varchar, :timestamp, a relation…),
;; to infer how to print them to the user (the book page),
;; then to infer what HTML widget to use (that will be in mito-forms.lisp)

;; This source has developer notes used to learn Mito introspection.

;; Given a regular class definition.
;; book
;;
;; (defclass person ()
;;   ((name
;;     :initarg :name
;;     :accessor name)
;;    (lisper
;;     :initform nil
;;     :accessor lisper)))
;;
;; With Mito, we add column types:
;;
;;     :col-type (:varchar 128))   <---- a built-in type
;;     :col-type (or :null shelf)  <---- a relation to another model.

;; Create an object, for later manipulation.
#+(or)
(defparameter p (make-instance 'cosmo-admin-demo::book :title "clos introspection" :review "10k"))

;; Find back the object's class (from a record, find its model)
#+(or)
(defparameter p-class (class-of p))
;; or
#+(or)
(defparameter p-class (find-class 'book))
;; #<MITO.DAO.TABLE:DAO-TABLE-CLASS OPENBOOKSTORE.MODELS:BOOK>

;; List the class direct slots.
;; aka, how can we find the fields of a record.
#+(or)
(defparameter slots
  (closer-mop:class-direct-slots p-class))
;; =>
;; (#<SB-MOP:STANDARD-EFFECTIVE-SLOT-DEFINITION MITO.DAO.MIXIN::CREATED-AT>
;; #<SB-MOP:STANDARD-EFFECTIVE-SLOT-DEFINITION MITO.DAO.MIXIN::ID>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS:TITLE>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS::TITLE-ASCII>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS::SHELF>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS::SHELF-ID>
;;  …


;;;
;;; Utils
;;;

(defun short-timestamp (date &key (separator "-"))
  (local-time:format-timestring
     nil date :format `(:year ,separator (:month 2) ,separator (:day 2) " " (:hour 2) ":" (:min 2))))

(defun short-date-yyyy-mm-dd (date &key (separator "-"))
  "Print this date (timestamp) as YYYY-MM-DD.

  The - separator is important to populate the VALUE= attribute of a browser's date input.
  "
  (unless date
    (return-from short-date-yyyy-mm-dd))
  (local-time:format-timestring
     nil date :format `(:year ,separator (:month 2) ,separator (:day 2))))

(defun exists-in-db (object)
  "Is this object a 'flying' object, not saved to the DB,
  or an existing record that was already saved in DB?

  We check if the ID is bound."
  (slot-boundp object 'mito.dao.mixin::id))


;;;
;;; Get slot values.
;;;
(defun slot-name (slot-definition)
  "Return the name (symbol) of this slot.

  SLOT-DEFINITION is a result of CLOSER-MOP:CLASS-SLOTS

  Example:

     (slot-name #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS:TITLE>)
   =>
     'TITLE"
  (sb-mop:slot-definition-name slot-definition))

#+(or)
(mapcar #'slot-name slots)
;; (TITLE TITLE-ASCII SHELF SHELF-ID COVER-URL …)

;; so, put this together:
(defun class-direct-slot-names (class)
  "List all direct fields (symbols) of this class.
  E.g., for a BOOK class, get TITLE, SHELF etc.

  class: symbol or class object.

  (class-direct-slot-names (class-of *book*))
  =
  (class-direct-slot-names 'book)"
  ;; This function is called in initialize-instance :after of a form,
  ;; shall we do the null check there?
  (when (null class)
    (error "This form's base model is unknown. You need to create a form with DEFINE-FORM
   or to specify a :model key argument.

   Example:

   (define-form 'book)

   or use :default-initargs in your class definition:

   (defclass book-form (cosmo-admin::form)
     ()
     (:default-initargs
      :model 'book))

   and now

   (make-instance 'book-form)
   "))
  (let ((class (if (symbolp class)
                   (find-class class)
                   class)))
    (mapcar #'slot-name (mopp:class-direct-slots class))))

#+(or)
(class-direct-slot-names 'cosmo-admin-demo::book)

(defun clean-print-object (s)
  "Remove the #< and > part of the print-object result. Used for the default print-record."
  (if s
      (str:replace-using (list "#<" ""
                               ">" "")
                         s)
      ""))

(defun call-app-method (method-name o)
  "Call method METHOD-NAME (string, downcase or upper case) on object, a DB record,
  in the *app-package*.

  Used to see if this record has a TITLE or a NAME, as a shortcut
  before specializing PRINT-RECORD."
  (ignore-errors
   (let ((symbol (find-symbol (str:upcase method-name) *app-package*)))
     ;; (find-method fn nil (list object-class) nil))))
     (funcall symbol o))))

(defgeneric print-record (o)
  (:documentation "Pretty print this record for end-users. Used everywhere in the admin: list of search results, the title of the record's view page, etc.

  By default, it first tries to call a TITLE accessor on the record, then a NAME accessor,
  then, as a fallback, it uses the print-object representation, but with the #< and the > stripped off.

  If my print-object method prints this:

    #<SHELF ID:1 - Programming>

  we'll see

    SHELF ID: 1 - Programming

  We can override this method to print precisely what we want.

  Example:

  (defmethod print-record ((obj shelf))
    (name obj))")
  (:method (o)
    (or (call-app-method "TITLE" o)
        (call-app-method "NAME" o)
        (clean-print-object (princ-to-string o)))))


(defgeneric print-slot (o slot)
  (:documentation "String representation of this object slot to be shown on the record view page.

  Prefer using RENDER-SLOT.

  In case the slot refers to a related object,
  we try to call a TITLE or a NAME accessor on it,
  if we got a related object, we strip the #< and > parts of the object representation.

  As a fallback, called for non-relational columns, we call SLOT-VALUE.

  To render HTML and to have more control on the rendering, use `render-slot'.

  Example: specialize methods for your database models like so:

  (defmethod cosmo-admin::print-slot (o (slot (eql 'tags)))
    ;; user friendly, coma-separated list of tags
    ;; to represent a many-to-many relationship.
    (when o
      (str:join \", \" (mapcar #'name (tags o)))))


  Beware: this method is called by `slot-value?', so don't call it here.
 ")
  ;; DEVEL: in our app, what to print is usually the slot name.
  ;; But in case of related columns, we need to return a string representing this column, instead of the unreadable object representation.
  ;;
  ;;
  ;; <2026-07-14> Sometimes, you call this method and have no result
  ;; (for a related field)…
  ;; logging or printing the record before now gives a result (depending if your print-object accesses the slot).
  ;; Mito does lazy loading for relations.
  ;; print-slot only uses slot-value => not enough.
  ;; We should call accessors instead.
  ;;
  ;; The RENDER-SLOT method is more robust and doesn't have this issue.
  ;;
  ;;
  (:method (o slot)
    (if (and o (slot-boundp o slot))
      (let* ((relation (slot-value o slot))
             (title/name (ignore-errors
                          (or (call-app-method "TITLE" relation)
                              (call-app-method "NAME" relation)))))

        (or title/name
            (str:trim
             (ppcre:regex-replace "{.*}"
                                  (str:replace-using (list "#<" ""
                                                           ">" "")
                                                     (princ-to-string
                                                      (slot-value o slot)))
                                  ""))))
      (values nil
              (format nil "slot ~a is unbound in ~a. Try using slot-value? or, if it is a related field, access it before calling this method…" slot o)))))

#+(or)
(print-slot (mito:find-dao 'cosmo-admin-demo::book :id 9) 'cosmo-admin-demo::shelf)
;; => NIL again as of <2026-07-14> but ok, use slot-value? or render-slot.

(defun slot-value? (o slot)
  "Print this object's slot value.

  Contrary to CL:SLOT-VALUE, don't fail if the slot isn't bound aka doesn't exist.

  In addition, the slot can be either a symbol (as with CL:SLOT-VALUE) but also a slot object (as from the MOP).

  If the slot is a related column (including a many-to-many), it is possible the slot
  is currently unbound in the object (because Mito doesn't query related fields by default
  with mito:find-dao, by fear of N+1 issues).
  We try to get a readable value by binding this slot by assuming an accessor of the same name exists.

  XXX: we may do better and find the slot's getter/accessor.

  Example: a book has a shelf slot, defined with a \"shelf\" accessor.
  This allows binding the shelf and calling PRINT-RECORD on this shelf which, in turn,
  will try to infer a readable name from a TITLE or a NAME field.


  o : class symbol or Mito record.
  slot: slot-definition symbol or object (MOP)."
  ;; (log:info o)  ;; silly. Without it we won't get the shelf. NB <2026-04-11>: reload objects after edit.
  (cond
    ((null o)
     (error "Object does not exist? slot-value?'s object argument should not be null"))

    ;; related column?
    ((and (symbolp slot)
          ;; (symbolp o) ;; I saw this called with a Mito object. Correct?
          ;;
          ;; Example: TAGS refers to BOOK-TAGS which may be present in the (DB-TABLES) list,
          ;; so this is true,
          ;; and TAGS will use its PRINT-SLOT method if defined.
          (field-is-related-column (if (symbolp o)
                                       o
                                       (type-of o)) ;; if book record, get 'book symbol.
                                   slot))
     ;; If the PRINT-SLOT method for TAGS wasn't defined
     ;; we would catch this case below, when looking for the fboundp TAGS.
     ;; (log:info "render column with PRINT-SLOT " slot (funcall slot o))
     ;; <2026-04-18> We see if a SHELF / TAGS accessor exists,
     ;; then print-record looks for its title or name slot,
     ;; or calls its specialized method.
     ;; In the case of a many-to-many, we concatenate the many results into one string.
     (let ((accessor-value (ignore-errors
                            (str:join ", "
                                      (mapcar #'print-record
                                              (uiop:ensure-list
                                               (funcall slot o)))))))
       (or accessor-value
           (print-slot o slot))))
    ;; that's just less natural to call:
    ;; (print-record (slot-value o slot)))

    ;; nomal case: slot is bound.
    ((and (symbolp slot)
          (slot-boundp o slot))
     (slot-value o slot))

    ;; slot is unbound,
    ;; so surely a many-to-many relation
    ;; (although is that still necessary for them? Surely for the defaults <2026-04-11>)
    ;; OR
    ;; the object was not saved to the DB, so a related field such as SHELF-ID
    ;; will NOT be bound.
    ((and (symbolp slot)
          (not (slot-boundp o slot)))
     (log:debug "slot ~a is unbound in ~a. Try funcall-ing the slot symbol" slot o)
     ;; If slot as a function is bound, call it.
     ;; When testing manually, don't forget fully-qualified packages ;)
     ;; (cosmo-admin::collect-fields-values *COOKBOOK* '(COSMO-ADMIN-DEMO::TAGS))
     ;; => call the #'tags function. Must be user-defined.
     (when (fboundp slot)
       (funcall slot o)))

    ;; slot is not a symbol,
    ;; so surely a MOP object.
    ((not (symbolp slot))
     (let ((name (slot-name slot)))
       (log:debug "slot-value? last case: slot is not a symbol: " o slot name)

       ;; back to normal: recurse? (<2026-04-11>)
       (cond
         ((and name (slot-boundp o name))
          (slot-value o name))

         ((and name (fboundp name))
          ;; with a many 2 many, such as book tags: name = TAGS and the slot isn't bound.
          ;; (<2026-04-11> although that should depend of its initform ?)
          ;;
          ;; It is possible TAGS is rendered earlier, see beginning of function.
          (log:debug "the slot named ~a isn't bound, but we found a function bound with the same name => we are probably on a many-to-many relation with an intermediate table. We FUNCALL this function to get records." name)
          (let ((res (funcall name o)))
            res))

         ;; symbol is unbound: it's surely a field like SHELF-ID for an object that was not
         ;; saved to the database.
         ;; How do we know that?
         ;; The ID field is also unbound.
         ((and (not (slot-boundp o name))
               (not (exists-in-db o)))
          ;; check earlier?
          (log:debug "the slot ~a is unbound, but it seems this record wasn't saved in DB yet. Return nil" name)
          nil)

         (t
          (error "There is no function bound to ~a for a many2many relation. What shall we do? Specializing the PRINT-SLOT method might help. object is ~a" name o)))))
    (t
     (error "slot-value? doesn't know how to deal with object ~a of type ~a and the slot ~a of type ~a" o (type-of o) slot (type-of slot)))))

#++
(let ((book (mito:find-dao 'cosmo-admin-demo::book :id 1)))
  (slot-value? book 'cosmo-admin-demo::shelf))

#+test-cosmo-admin-demo
(fiveam:def-test test-slot-value? ()
  (let ((book (mito:find-dao 'cosmo-admin-demo::book :id 2))
        shelf
        tags)
    (setf shelf (slot-value? book 'cosmo-admin-demo::shelf))
    (format t "~&shelf of ~a is: ~a~&" book shelf)
    (fiveam:is (str:non-blank-string-p shelf))

    (setf tags (slot-value? book 'COSMO-ADMIN-DEMO::tags))
    ;; 2 possibilities: the related column was rendered with print-slot, if it was
    ;; specialized for this slot.
    ;; In that case we get a string, comma-separated list of tags.
    ;; or we try calling a function of the same name.
    (format t "~&tags of ~a is: ~s~&" book tags)
    (fiveam:is (str:non-blank-string-p tags))
    ))

#++
(mapcar (lambda (slot) (slot-value? p slot)) slots)
;; ("clos introspection" NIL NIL … "10k" NIL)

;;;
;;; Devel util:
;;;
(defun print-instance-slots (o &key (stream t))
  "For devel purposes: print the list of all slots with their value, as per SLOT-VALUE?."
  ;; This is a helper to quickly check the results of SLOT-VALUE?
  (let* ((class (class-of o))
         (slots (mopp:class-slots class)))
    (loop for slot in slots
          for name = (slot-name slot)
          for val = (slot-value? o slot)
          collect
             (format stream "~s (~a) = ~s~&" name (type-of name) val))))

#+(or)
(print-instance-slots p)
;; MITO.DAO.MIXIN::CREATED-AT (SYMBOL) = NIL  ;; <= don't print package.
;; MITO.DAO.MIXIN::UPDATED-AT (SYMBOL) = NIL
;; MITO.DAO.MIXIN::SYNCED (SYMBOL) = NIL
;; MITO.DAO.MIXIN::ID (SYMBOL) = NIL
;; TITLE (SYMBOL) = "clos introspection"
;; TITLE-ASCII (SYMBOL) = NIL
;; SHELF (SYMBOL) = NIL
;; SHELF-ID (SYMBOL) = NIL
;; REVIEW (SYMBOL) = NIL


;;;
;;; RENDER-SLOT: render with custom HTML according to the slot type,
;;; the field widget, etc.
;;;

(defgeneric render-slot (object slot)
  (:documentation "Render a record's slot readibly.

  OBJECT: an existing record.
  SLOT: symbol.

  We don't render a form input, we simply print the value of this record's slot.

  We use this method for a record's page.

  We try to guess the best way to represent this slot:
  - if it's a :timestamp in the database (by FIELD-TYPE),
    show a short string representation in the format YYYY-MM-DD
   (following the default :date widget, not :datetime-local).
  - …
  - by default, simply print the slot-value (with SLOT-VALUE?) to a string inside a <DIV>.

  We can specialize this method on a model and a field (symbols):

    (defmethod cosmo-admin::render-slot ((obj book) (slot (eql 'shelf)))
       (name (shelf obj)))

  See also PRINT-SLOT, which uses bare values and doesn't try to format the output.

  ")
  ;; TODO: guess more things, like in render-widget:
  ;; - if it's a related column, get the relation (shelf name)
  ;; - etc.

  (:method (object slot)
    ;; devel: see in the demo our needs to render tags. Be generic, as we do
    ;; with slot-value? and collect-fields-values.
    ;;
    ;; mmh maybe we just needed to return a string and not a #<..> object which is hidden html.

    ;; Try to guess how to render the slot.
    ;;
    (let* ((record-class-name (class-name (class-of object)))
           (field-type (field-type record-class-name slot))
           (widget (widget record-class-name slot))
           (value (slot-value? object slot)))
      (cond
        ;; If it's a Mito :timestamp, shall we render a date or datetime or… ?
        ;; Look at its widget.
        ((equal :timestamp field-type)
         (if value
             (case widget
               (:datetime-local
                (short-timestamp value))
               (t
                (short-date-yyyy-mm-dd value)))
             ""))

        (t
         ;; Simple rendering.
         (format nil " <div>~a</div>"
                 ;; trying:
                 (field-value-to-string (or value "")))))
      )))

(defmethod render-slot (obj (slot (eql 'mito.dao.mixin::created-at)))
  (let ((val (or (slot-value? obj slot) "")))
    (short-timestamp val)))

(defmethod render-slot (obj (slot (eql 'mito.dao.mixin::updated-at)))
  (let ((val (or (slot-value? obj slot) "")))
    (short-timestamp val)))

#++
(render-slot p 'title)

;; DEPRECATED
(defun collect-rendered-slots (o)
  (let* ((class (class-of o))
         (slots (mopp:class-slots class)))
    (loop for slot in slots
          for name = (slot-name slot)
          collect
          (list :name name
                :html (render-slot o name)))))

(defun collect-rendered-fields-values (o fields)
  "Similar as `collect-fields-values', but renders the HTML of fields with `render-slot'."
  (loop for field in fields
        collect (list :name field
                      :html (render-slot o field))))


;; DEPRECATED
(defun collect-slots-values (o)
  "Collect a plist of this record's slot names and values.
  But this collects *all* slots. Use `collect-fields-values' instead that takes the list of fields, given by `form-fields'.

  Thus, this function isn't useful to me anymore and is DEPRECATED."
  (let* ((class (class-of o))
         (slots (mopp:class-slots class)))
    (loop for slot in slots
          for name = (slot-name slot)
          for val = (slot-value? o slot)
          collect
            (list :name name :value val))))

(defun field-value-to-string (value)
  "Return value, or a comma-separated list of strings."
  (typecase value
    (string value)
    ;; print-record cleans up print-object,
    ;; it would be smarter to use print-slot.
    (cons (str:join ", " (mapcar #'print-record value)))
    (t
     (log:debug "we'll want to turn this into a string, don't we? ~s" value)
     value)))

(defun collect-fields-values (o fields)
  "Call slot-value? on all the given fields (symbols).

  We want to return strings, not lisp objects."
  (loop for field in fields
        for value = (slot-value? o field)
        collect (list :name field :value (field-value-to-string value))))


;; Don't re-do cl-forms!
;; But it doesn't totally do what we need: automatic form, exclude some fields.
