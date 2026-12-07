(in-package :cosmo-admin)

;; API endpoint to update the many-to-many relationships.
;;
;; In the demo, this is for a book's tags, using the select2 widget.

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
      (log:warn "updating a book tag on the fly by book pk, but the book doesn't exist yet in DB: do nothing")
      (return-from api/m2m/update/POST))

    (when json
      (let* ((table-name (gethash "table_name" json))
             (slot-name (gethash "slot_name" json))
             (pk (gethash "pk" json))
             (data (gethash "data" json))
             (m2m (find-m2m-by-model-and-slot-name table-name slot-name))
             (updator (getf m2m :updator)))

        ;; (log:info json)

        (cond
          ((some #'null (list pk data))
           (log:warn "select2 POST API: the JSON is missing crucial data such as the pk or data.")
           (setf (gethash "status" result) 400)
           (setf (gethash "message" result) "We could not save the many-to-many relation."))

          ((some #'null (list table-name slot-name updator))
           (log:warn "in the select2's POST API: we couldn't find all the required parameters for the :updator function in the m2m defined by the table ~s, slot ~s: ~s" table-name slot-name m2m)
           (setf (gethash "status" result) 400)
           (setf (gethash "message" result) "We could not save the many-to-many relation."))

          (t
           (handler-case
               (progn
                 (funcall updator pk data)
                 ;; Example:
                 ;; (update-book-tags pk data)
                 )

             (error (c)
               (break)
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

(defun mito-results2select2 (records)
  "Return a hash-table with \"results\" and each result has a key id and a key text.

  Use PRINT-RECORD to get the record's text."
  (loop for record in records
        collect (dict "id" (mito:object-id record)
                      "text" (print-record record))
          into res
        finally (return (dict "results" res))))

(easy-routes:defroute api/search ("/cosmo-admin/api/search" :method :GET) (model q)
  "Used for a select2 single selection (shelf)."
  (log:info "API search on ~a for query ~s" model q)
  (with-app ()
    (let* ((table (alexandria:symbolicate (str:upcase model)))
           (records (search-records table q :page-size 15)))
      (log:info "found ~a results" (length records))
      (shasht:write-json* (mito-results2select2 records) :stream nil))))
