(in-package :mito-admin)

;; A class.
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
;; Column types:
;;
;;     :col-type (:varchar 128))
;;     :col-type (or :null shelf)

;; An object.
#+openbookstore
(defparameter p (make-instance 'book :title "clos introspection" :price "10k"))

;; The object's class.
#+openbookstore
(defparameter p-class (class-of p))
;; or
#+openbookstore
(defparameter p-class (find-class 'book))
;; #<MITO.DAO.TABLE:DAO-TABLE-CLASS OPENBOOKSTORE.MODELS:BOOK>

;; The class direct slots.
#+openbookstore
(defparameter slots
  (closer-mop:class-slots p-class))  ;; all slots, not only direct ones.
;; (#<SB-MOP:STANDARD-EFFECTIVE-SLOT-DEFINITION MITO.DAO.MIXIN::CREATED-AT>
;; #<SB-MOP:STANDARD-EFFECTIVE-SLOT-DEFINITION MITO.DAO.MIXIN::UPDATED-AT>
;; #<SB-MOP:STANDARD-EFFECTIVE-SLOT-DEFINITION MITO.DAO.MIXIN::SYNCED>
;; #<SB-MOP:STANDARD-EFFECTIVE-SLOT-DEFINITION MITO.DAO.MIXIN::ID>
;; #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS::DATASOURCE>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS:DETAILS-URL>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS:TITLE>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS::TITLE-ASCII>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS:ISBN>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS:PRICE>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS:DATE-PUBLICATION>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS:PUBLISHER>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS::PUBLISHER-ASCII>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS:AUTHORS>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS::AUTHORS-ASCII>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS::SHELF>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS::SHELF-ID>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS:COVER-URL>
;;  #<MITO.DAO.COLUMN:DAO-TABLE-COLUMN-CLASS OPENBOOKSTORE.MODELS::REVIEW>)

#+openbookstore
(defparameter slots *)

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


;;;
;;; Get slot values.
;;;
(defun slot-name (slot-definition)
  (sb-mop:slot-definition-name slot-definition))

#+(or)
(mapcar #'slot-name slots)
;; (DATASOURCE DETAILS-URL TITLE TITLE-ASCII ISBN PRICE DATE-PUBLICATION PUBLISHER
;; PUBLISHER-ASCII AUTHORS AUTHORS-ASCII SHELF SHELF-ID COVER-URL
;; REVIEW)

;; so:
(defun class-direct-slot-names (class)
  "class: symbol or class object.

  (class-direct-slot-names (class-of *book*))
  =
  (class-direct-slot-names 'book)"
  (when (null class)
    (error "This form's base model is unknown. You need to create a form with a :model key argument.

   Example:

   (make-instance 'book-form :model 'book)

   Or use :default-initargs in your class definition:

   (defclass book-form (mito-admin::form)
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
(class-slot-names 'book)

(defun clean-print-object (s)
  "Remove the #< and > part of the print-object result. Used for the default print-record."
  (if s
      (str:replace-using (list "#<" ""
                               ">" "")
                         s)
      ""))

(export 'print-record)
(defgeneric print-record (o)
  (:documentation "Pretty print this record for end-users. Used everywhere in the admin: list of search results, the title of the record's view page, etc.

  By default, it uses the print-object representation, but with the #< and the > stripped off.

  If my print-object method prints this:

    #<SHELF ID:1 - Programming>

  we'll see

    SHELF ID: 1 - Programming

  We can override this method to print precisely what we want.

  Example:

  (defmethod print-record ((obj shelf))
    (name obj))")
  (:method (o)
    (clean-print-object (princ-to-string o))))

#+openbookstore
(defmethod print-record ((o book))
  (or (title o)
      ;; and… just in case.
      (princ-to-string o)))

#+openbookstore
(defmethod print-record ((o place))
  (or (name o)
      (princ-to-string o)))

#+openbookstore
(defmethod print-record ((o shelf))
  (name o))

(defgeneric print-slot (o slot)
  (:documentation "String representation of this object slot to be shown on the record view page.

  It is usually the slot name, but in case of related columns, we need to return a string representing this column, instead of the unredeable object representation.

  To render HTML, use `render-slot'.

  Example:

  (slot-value *some-book* 'shelf) ;; => #<SHELF 3 - Littérature>

  but the object representation isn't good for a user-level view page, not considering the fact that the #<…> won't show up in some HTML. What we want is:

  (print-slot *some-book* 'shelf) ;; => \"Littérature\"

  Specialize methods for your database models like so:

  (defmethod ((obj book) (slot (eql 'field-name)))
    (when obj
      (access:accesses obj slot 'related-field-name)))

  Beware: this method is called by `slot-value?', so don't call it here.

  note: we strip the #< and > parts of the object representation for now, let's see in usage.
 ")
  (:method (o slot)
    (when (and o (slot-boundp o slot))
      (str:replace-using (list "#<" ""
                               ">" "")
                         (princ-to-string
                          (slot-value o slot))))))

#+openbookstore
(defmethod print-slot (o (slot (eql 'shelf)))
  (when o
    (access:accesses o slot 'name)))

;; or simply use pprint for a class object?!


#+(or)
(print-slot (mito:find-dao 'book :id 109) 'shelf)

(defun slot-value? (o slot)
  "Print this object's slot value.

  The slot can be either a symbol (as with cl:slot-value) but also a slot object (as from the MOP).

  Contrary to cl:slot-value, don't fail if the slot isn't bound aka doesn't exist.

  o : class symbol or Mito record.
  slot: slot-definition symbol or object (MOP)."
  ;; (log:info *package* o slot (slot-value o slot))
  ;; (log:info o)  ;; silly. Without it we won't get the shelf.
  ;; (describe o)
  (cond
    ((null o)
     (error "slot-value? object should not be null"))
    ((and (symbolp slot)
          ;; (symbolp o) ;; I saw this called with a Mito object. Correct?
          ;;
          ;; Example: TAGS refers to BOOK-TAGS which may be present in the (TABLES) list,
          ;; so this is true,
          ;; and TAGS will use its PRINT-SLOT method if defined.
          (field-is-related-column (if (symbolp o)
                                       o
                                       (type-of o)) ;; if book record, get 'book symbol.
                                   slot))
     ;; If the PRINT-SLOT method for TAGS wasn't defined
     ;; we would catch this case below, when looking for the fboundp TAGS.
     ;; (log:debug "render column with PRINT-SLOT for ~a" slot)
     (print-slot o slot))
    ;; that's just less natural to call:
    ;; (print-record (slot-value o slot)))
    ((and (symbolp slot)
          (slot-boundp o slot))
     (log:debug "slot ~a is bound in ~a" slot o)
     (slot-value o slot))
    ((and (symbolp slot)
          (not (slot-boundp o slot)))
     (log:debug "slot ~a is unbound in ~a. Try funcall-ing the slot symbol" slot o)
     ;; XXX: if slot as a function is bound, call it. Must be with the Fully Qualified Package.
     ;; see why (collect-fields-values *COOKBOOK* '(TAGS))
     ;; doesn't return any tags.
     ;; This does:
     ;; (mito-admin::collect-fields-values *COOKBOOK* '(COSMO-ADMIN-DEMO::TAGS))
     ;; (in uppercase of course).
     ;;
     ;; with-app didn't help?
     (when (fboundp slot)
       (funcall slot o))
     )
    ((not (symbolp slot))
     (let ((name (slot-name slot)))
       (log:debug "last case: slot-boundp avec " o slot name)
       (cond
         ((and name (slot-boundp o name))
          (slot-value o name))
         ((and name (fboundp name))
          ;; with a many 2 many, such as book tags: name = TAGS and the slot isn't bound.
          ;;
          ;; It is possible TAGS is rendered earlier, see beginning of function.
          (log:debug "the slot named ~a isn't bound, but we found a function bound with the same name => we are probably on a many-to-many relation with an intermediate table. We FUNCALL this function to get records." name)
          (let ((res (funcall name o)))
            res))
         (t
          (error "There is no function bound to ~a for a many2many relation. What shall we do? Specializing the PRINT-SLOT method might help. object is ~a" name o)))))
    (t
     (error "slot-value? doesn't know how to deal with object ~a of type ~a and the slot ~a of type ~a" o (type-of o) slot (type-of slot)))))

#++
(let ((book (mito:find-dao 'cosmo-admin-demo::book :id 1)))
  (slot-value? book 'COSMO-ADMIN-DEMO::shelf))

#+test-cosmo-admin-demo
(fiveam:def-test test-slot-value? ()
  (let ((book (mito:find-dao 'cosmo-admin-demo::book :id 2))
        (shelf nil)
        (tags nil))
    (setf shelf (slot-value? book 'COSMO-ADMIN-DEMO::shelf))
    (format t "shelf of ~a is: ~a" book shelf)
    (fiveam:is (str:non-blank-string-p shelf))

    (setf tags (slot-value? book 'COSMO-ADMIN-DEMO::tags))
    ;; 2 possibilities: the related column was rendered with print-slot, if it was
    ;; specialized for this slot.
    ;; In that case we get a string, comma-separated list of tags.
    ;; or we try calling a function of the same name.
    (format t "tags of ~a is: ~s" book tags)
    (fiveam:is (str:non-blank-string-p tags))
    ))

#++
(mapcar (^ (slot) (slot-value? p slot)) slots)
;; (NIL NIL "clos introspection" NIL NIL "10k" NIL NIL NIL NIL NIL NIL NIL NIL NIL)

(defun print-instance-slots (o &key (stream t))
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
;; DATASOURCE (SYMBOL) = NIL
;; DETAILS-URL (SYMBOL) = NIL
;; TITLE (SYMBOL) = "clos introspection"
;; TITLE-ASCII (SYMBOL) = NIL
;; ISBN (SYMBOL) = NIL
;; PRICE (SYMBOL) = "10k"
;; DATE-PUBLICATION (SYMBOL) = NIL
;; PUBLISHER (SYMBOL) = NIL
;; PUBLISHER-ASCII (SYMBOL) = NIL
;; AUTHORS (SYMBOL) = NIL
;; AUTHORS-ASCII (SYMBOL) = NIL
;; SHELF (SYMBOL) = NIL
;; SHELF-ID (SYMBOL) = NIL
;; COVER-URL (SYMBOL) = NIL
;; REVIEW (SYMBOL) = NIL
;; NIL

(defgeneric render-slot (object slot)
  (:documentation "Render a record's slot readibly.

  OBJECT: an existing record.
  SLOT: symbol.

  We don't render a form input, we simply print the value of this record's slot.

  We use this method for a record's page.

  We try to guess the best way to represent this slot:
  - if it's a :timestamp in the database (by FIELD-TYPE),
    show a short string representation in the format YYYY-MM-DD HH:MM.
  - …
  - by default, simply print the slot-value (with SLOT-VALUE?) to a string inside a <DIV>.

  We can specialize this method on a model and a field (symbols):

    (defmethod mito-admin::render-slot ((obj book) (slot (eql 'shelf)))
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
           (widget (input-field-widget record-class-name slot))
           (value (slot-value? object slot)))
      (declare (ignorable widget))
      (cond
        ;; If it's a Mito :timestamp, shall we render a date or datetime or… ?
        ;; Look at its widget.
        ((equal :timestamp field-type)
         ;; (log:debug "render-slot: timestamp and widget is: ~s" widget)
         (if value
             (short-timestamp value)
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
