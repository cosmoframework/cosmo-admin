
(in-package :cosmo-admin-demo)

(defparameter *db-name* "db.db"
  "SQLite DB name.")

(defvar *db* nil
  "DB connection object.")

(defclass shelf ()
  ((name
    :initarg :shelf
    :accessor name
    :initform ""
    :col-type (or :null (:varchar 128))))
  (:metaclass mito:dao-table-class)
  (:documentation "Shelf: where is the book located.")
  (:unique-keys name))

(defun create-base-shelves ()
  (let ((shelves (list "programming" "histoire")))
    (dolist (name shelves)
      (mito:create-dao 'shelf :name name))
    shelves))

(defmethod print-object ((obj shelf) stream)
  (print-unreadable-object (obj stream :type t :identity t)
    (format stream "ID: ~a - ~a"
            (mito:object-id obj)
            (if (str:non-blank-string-p (name obj))
                (name obj)
                ""))))

;; (order matters: define shelf before book)

;; IGNORE for now: future good CRUD helper… or not.
(defmacro define-crud-dao (table)
  `(defun ,(alexandria:symbolicate "SAVE-" table) (name)
     (mito:save-dao (make-instance ',table :name ,'name)))

  `(defun ,(alexandria:symbolicate "SELECT-" table) (&rest query)
    (mito:select-dao ',table ,'query))

  `(defun ,(alexandria:symbolicate "ALL-" table "S")  ()
     (mito:select-dao ',table))
  )

;; To define many-to-many relationships,
;; see also https://github.com/fukamachi/mito/discussions/161

(defclass tag ()
  ((name
    :initarg :name
    :accessor name
    :initform nil
    :col-type (or :null (:varchar 128))))
  (:metaclass mito:dao-table-class)
  (:documentation "A book can have many tags (categories).")
  (:unique-keys name))

(defun create-base-tags ()
  (let ((tags (list "awesome" "must-read" "tag-from-ui")))
    (dolist (name tags)
      (mito:create-dao 'tag :name name))
    tags))

(defmethod print-object ((obj tag) stream)
  (print-unreadable-object (obj stream :type t :identity t)
    (with-slots (name) obj
      (format stream "~a" name))))

;; see book-tags below… important loading order.


#|
<2025-06-04>
I once defined :references :book (instead of :references (book id) as per the doc)
and either it's its fault, either an error when populating my DB,
but it was very bad, each "book" was a string, gotten from print-object, which is very wrong and fragile.

with book :col-type book we get a book-id field in the DB, and Mito creates a book field which remains unbound.
Better with :references ?

(mito:select-dao 'book-tags
             (sxql:where (:= :book book)))
(#<BOOK-TAGS {1007CD71C3}> #<BOOK-TAGS {1007CD8573}>)
#<SXQL-STATEMENT: SELECT * FROM book_tags WHERE (book = '#<BOOK id 2 - Common Lisp Recipes SHELF: Programming>')>
^^^ PRINT-OBJECT you'd rather not have :identity t !

<2025-06-04> using :references (book id) makes it impossible to create a DB from scratch, error on the initial migration.

Error while parsing arguments to DESTRUCTURING-BIND:
  too few elements in
    ()
  to satisfy lambda list
    (TYPE &OPTIONAL ARGS &REST ATTRS):
  at least 1 expected, but got 0

      [No Locals]
  1: (SXQL.CLAUSE::MAKE-SQL-COLUMN-TYPE-FROM-LIST NIL)
      Locals:
        VAL = NIL
  2: (SXQL.CLAUSE:MAKE-COLUMN-DEFINITION-CLAUSE #S(SXQL.SQL-TYPE:SQL-SYMBOL :NAME "book" :TOKENS ("book")) :TYPE NIL :AUTO-INCREMENT NIL :PRIMARY-KEY NIL :NOT-NULL T)
      Locals:
        ARGS = (:TYPE NIL :AUTO-INCREMENT NIL :PRIMARY-KEY NIL ...)
        COLUMN-NAME = #S(SXQL.SQL-TYPE:SQL-SYMBOL :NAME "book" :TOKENS ("book"))

|#

;; #+nil
;; (mito:select-dao 'BOOK-TAGS (sxql:where (:= :book-id 27)))

;; (defmethod print-object ((obj book-tags) stream)
;;   (print-unreadable-object (obj stream :type t :identity t)
;;     (format stream "BOOK ~a TAG ~a"
;;             (slot-value obj 'book-id)
;;             ;; book and tag accessors are not defined, so unbound.
;;             (slot-value obj 'tag-id))))

(defclass book-tags ()
  ()
  (:metaclass mito:dao-table-class)) ;; fix loading order? <2026-01-27>

(defclass book ()
  ((title
    :accessor title
    :initarg :title
    :initform nil
    :type string
    :col-type (:varchar 128))

   (shelf
    :accessor shelf
    :initform nil
    :col-type (or :null shelf) ;; shelf must be defined before (?).
    :documentation "A card has only one shelf.")

   (tags
    ;; This column could be optional, we could do everything with the intermediate table
    ;; and a method that collects the tags for a book,
    ;; but of course we need a "tags" slot to see a "tags" widget in the app.
    ;;
    ;; This slot won't be populated by Mito, we'll see "slot unbound".
    ;; We use another "tags" function to get the many-to-many results.
    ;;
    ;; :accessor tags  ;; no need of this accessor. Define a tags function later.
    :initform nil
    :col-type (or :null book-tags)  ;; loading order: book-tags isn't defined.
    ;; We mention book-tags for introspection, to find out that this is a related column.
    ;; Should we rather ditch the col-type and use another bindings/parameter
    ;; to specify many-to-many relations?

    :documentation "A book can have many tags, aka categories. Don't use accessors to access tags, it isn't populated by Mito.")

   (cover-url
    :accessor cover-url
    :initarg :cover-url
    :initform nil
    :type (or string null)
    :col-type (or (:varchar 1024) :null))

   (review
    :accessor review
    :initarg :review
    :initform nil
    :type (or string null)
    :col-type (or :text :null)
    :documentation "Let's write reviews about our favourite books."))

  (:metaclass mito:dao-table-class)
  (:documentation   "Book class, simplified.

  The shelf refers to another table.

  After modification of the DB schema, run (migrate-all)."))

(defclass book-tags ()
  ((book :col-type book
         :accessor book)
   (tag :col-type tag
        :accessor tag))
  (:metaclass mito:dao-table-class))

(defgeneric name (obj)
  (:documentation "Calling the NAME accessor on a null object or a blank string would fail, since the method is expecting either a book or a shelf object. We define a default implementation that returns NIL instead of erroring out.

  Specially useful for print-object of a book that has no shelf.
  Or… just have a check in print-object before calling the NAME method.")
  (:method (obj)
    nil))

(defmethod print-object ((book book) stream)
  ;; devel: I once got issues from :identity t,
  ;; because in book-tags Mito created "book" from print-object
  ;; (but only book_id is a DB field).
  (print-unreadable-object (book stream :type t :identity t)
    (with-accessors ((id mito:object-id) (title title) (shelf shelf)) book
      (format stream "id ~a - ~a SHELF: ~a" id title (if shelf (name shelf) "")))))


#+not-necessary
(defun find-book-with-tags (&rest query)
  (let ((book (apply #'mito:find-dao (cons 'book query))))
    (when book
      ;; It isn't really necessary to setf the tags on the book.
      ;; We can use a method.
      (setf (tags book)
            (mito:select-dao 'book-tags
              (sxql:where (:= :book-id
                              (mito:object-id book)))))
      book)))

(defmethod tags (obj)
  "null case."
  nil)

(defmethod tags ((obj book))
  "Return a list of tags (TAG objects) of this book."
  ;; Get BOOK-TAGS intermediate table.
  (let ((book-tags
          (or
           (mito:select-dao 'book-tags
             (sxql:where (:= :book-id
                             (mito:object-id obj))))
           ;; one day the above with book-id works, one day :book works… <2025-05-19>
           (mito:select-dao 'book-tags
             ;; an issue? Check that "book" isn't a string from print-object.
             (sxql:where (:= :book obj))))
          ))
    ;; Return TAG objects.
    (when book-tags
      ;; #'tag is or isn't created from the mito class definition… use the accessor, right?
      ;; caution: here too I saw tag set to NIL in a book-tag object but the tag-id being set.
      (mapcar #'tag book-tags))))

(defun get-or-create-book-tag (book tag)
  (let ((res (mito:find-dao 'book-tags :book book :tag tag)))
    (if res
        res
        (mito:create-dao 'book-tags :book book :tag tag))))

(defun delete-book-tag (book tag)
  (let ((obj (mito:find-dao 'book-tags :book book :tag tag)))
    (when obj
      (log:debug "deleting tag in book: ~a" tag)
      (mito:delete-dao obj))))

(defun create-tag (name)
  "Create a new TAG with this name and return it.

  If the name already exists, this will error out with an SQLITE:SQLITE-CONSTRAINT-ERROR condition."
  ;; Shall we catch the error?
   (mito:create-dao 'tag :name name))

(defmethod get-or-create-tag ((id number))
  (mito:find-dao 'tag :id id))

(defmethod get-or-create-tag ((id/name string))
  (let ((id (ignore-errors
             (parse-integer id/name))))
    (if id
        (get-or-create-tag id)
        (or (mito:find-dao 'tag :name id/name)
            (create-tag id/name)))))

(defmethod get-or-create-tag ((tag tag))
  (log:debug "lol")
  tag)


;; ; from TAG names
(defgeneric update-book-tags-from-names (book tag-names)
  ;; XXX: we should surely update with IDs, not names. See select2 options.
  (:documentation "Update a book's tags from a list of tag names. Create new TAGs if necessary.

  BOOK: ID (integer) or book object
  TAG-NAMES: strings. "))

(defmethod update-book-tags-from-names ((pk string) names)
  (update-book-tags-from-names (parse-integer pk) names))

(defmethod update-book-tags-from-names ((pk integer) names)
  (let ((book (mito:find-dao 'book :id pk)))
    (when book
      (update-book-tags-from-names book names))))

(defmethod update-book-tags-from-names ((book book) (names vector))
  (update-book-tags-from-names book (coerce names 'list)))

(defmethod update-book-tags-from-names ((book book) (names list))
  (assert book)
  (let ((existing (tags book))
        (tags (loop for name in names
                    collect (get-or-create-tag name)))
        to-delete)

    ;; delete
    (setf to-delete (set-difference existing tags :key #'mito:object-id))
    (log:info to-delete)
    (loop for tag in to-delete
          do (delete-book-tag book tag))

    ;; create
    (loop for tag in tags
          do (get-or-create-book-tag book tag))
    tags))

;; ;;;;;;;;;;;;;;;;;;;;;;
;; from TAG IDs
;; ;;;;;;;;;;;;;;;;;;;;;;
(defgeneric update-book-tags (book tag-names)
  (:documentation "Update a book's tags from a list of tag IDs. Create new TAGs if necessary.

  BOOK: ID (integer) or book object
  TAG-NAMES: ID (string or integer)."))

(defmethod update-book-tags ((pk string) names)
  (update-book-tags (parse-integer pk) names))

(defmethod update-book-tags ((pk integer) names)
  (let ((book (mito:find-dao 'book :id pk)))
    (when book
      (update-book-tags book names))))

(defmethod update-book-tags ((book book) (names vector))
  (update-book-tags book (coerce names 'list)))

(defmethod update-book-tags ((book book) (tags-refs list))
  (assert book)
  (let ((existing
          ;; removing null: might be sign of another issue, but also defensive.
          (remove-if #'null (tags book)))
        (tags (remove-if #'null
                         (loop for ref in tags-refs
                               collect (get-or-create-tag ref))))
        to-delete)

    ;; delete
    ;; ;XXX: we get NIL in a list of tags from select2, why?
    ;; (log:info existing tags to-delete)
    (setf to-delete (set-difference existing tags :key #'mito:object-id))
    (loop for tag in to-delete
          do (delete-book-tag book tag))

    ;; create
    (loop for tag in tags
          do (get-or-create-book-tag book tag))
    tags))

#+test-cosmo-admin-demo
(fiveam:def-test test-update-book-tags ()
  ;; test setup: create objects.
  (let* ((book (mito:create-dao 'book :title "test-title"))
         (tag (mito:create-dao 'tag :name "test-tag1")))
    (get-or-create-book-tag book tag)

    (fiveam:is (equal (mito:object-id tag)
                      (mito:object-id
                       (first
                        (tags book)))))

    ;; test:
    ;; "1" refers to an existing ID, a new TAG is created on the fly.
    (update-book-tags book (list "1" "test-tag2"))
    (fiveam:is (equal 2
                      (length (tags book))))

    ;; "test-tag2" should now be removed from the relation.
    (update-book-tags book (list "1"))
    (fiveam:is (equal 1
                      (length (tags book))))

    ;; test tear down.
    (mito:delete-dao tag)
    (mito:delete-dao book)
    (mito:delete-dao (mito:find-dao 'tag :name "test-tag2"))
    ))

;; API endpoint.

(easy-routes:defroute api/m2m/update/GET ("/cosmo-admin/api/m2m/update/" :method :GET) ()
  ;; For test / demo / devel purposes. We don't need nor use this GET endpoint.
  (shasht:write-json* (dict :message "Nothing to do. The app uses POST requests.") :stream nil))

(easy-routes:defroute api/m2m/update/POST ("/cosmo-admin/api/m2m/update/" :method :POST) ()
  "Update the many-to-many relations of an existing object.
  For example, this is used in the demo to update the TAGS of a BOOK.

  Used when we EDIT a record with the select2 widget.

  When we CREATE a new record, the select2 widget is used but this api call exits early.
  Indeed, the way this works, we need the pk of an existing object in the DB.
  The select2 widget still works with existing many-to-many relations (tags) because
  existing relations are rendered in the template.

  So, it is only when we EDIT an existing record in DB (a book) that
  we can create new objects (new tags) on the fly, from the select2 input.

   POST request.

   Parameters go in the request body, as JSON, in a hash-table with the following keys:

   - \"table_name\": the model that is represented on the form (string). Ex: \"BOOK\".
      This is defined in the form with the function REGISTER-M2M and its :table-name argument.
   - \"slot_name\": the slot name (string) of this form input. This corresponds to the slot name in the model definition. Ex: \"TAGS\".
      This is defined in the form with the function REGISTER-M2M and its :slot-name argument.
   - \"pk\": the book ID (int). If this book doesn't exist yet in the DB, do nothing.
   - \"data\": array of strings. Each element is either the ID of an existing target object,
       either the string of what the user typed in the select2 input. These represent the
       model's many-to-many, so the 'updator' function might have to delete the relations that
       are not in this array of IDs anymore.

       For example: the TAGS input has 2 existing entries and the user types the name of a new tag. The data key will look like #(\"3\" \"8\" \"new-tag\").

   The developer must have defined before a many-to-many relationship with these keys:

              :table-name \"BOOK\" :slot-name \"TAGS\"
              :updator #'update-book-tags

  :updator is a function that does the update, removal and/or creation of relations (tags).
  It must accept two arguments: the form model's pk (string) and a list of strings (IDs or new inputs). For example:

  (defmethod update-book-tags ((pk string) ids-or-names)

  This function is responsible to update the object's many-to-many: to remove relations,
  to add the relation to an existing object, to create an object on the fly
  and add that relation. We suggest an implementation in our demo app.
 "
  (let ((json (ignore-errors
               (shasht:read-json (hunchentoot:raw-post-data :force-text t))))
        (result (dict "status" 200
                      "message" "OK")))
    (when (equal :null (gethash "pk" json))
      (log:info "updating a book tag on the fly by book pk, but the book doesn't exist yet in DB: do nothing")
      (return-from api/m2m/update/POST))

    (log:info json)

    (when json
      (let* ((table-name (gethash "table_name" json))
             (slot-name (gethash "slot_name" json))
             (m2m (find-m2m-by-table-and-slot-names table-name slot-name))
             (updator (getf m2m :updator)))

        (cond
          ((some #'null (list table-name slot-name updator))
           (log:warn "in the select2's POST API: we couldn't find the :updator function in the m2m defined by the table ~s, slot ~s: ~s" table-name slot-name m2m)
           (setf (gethash "status" result) 400)
           (setf (gethash "message" result) "We could not save the many-to-many relation."))

          (t
           (handler-case
               (progn
                 (funcall updator (gethash "pk" json) (gethash "data" json))
                 ;; Example:
                 ;; (update-book-tags (gethash "pk" json) (gethash "data" json))
                 )

             (error (c)
               (setf (gethash "message" result)
                     (format nil "Internal error: ~a were not saved." (str:downcase slot-name)))
               (setf (gethash "status" result) 500)
               (log:warn "Error updating the relation ~s has-many ~s: ~a" table-name slot-name c)
               (unless hunchentoot:*catch-errors-p*
                 (error c))))
           )))

      (shasht:write-json* result :stream nil))))

#|
Our api/tags JSON body:

 (dict
  "pk" "2"
  "tags" #("1" "2" "new-tag-name")
  )

|#
