(in-package :mito-admin)

;;; Functions to deal with single records.
;;; (more are in mito-forms)

(defparameter *admin-record* (djula:compile-template* "record.html"))

(defun url-parameter (name)
  "Get Hunchentoot's parameter NAME if we are inside a web request, otherwise return NIL."
  ;; Helps accessing URL parameters from inside say render-record
  ;; without adding too many key arguments to the generic method.
  ;; So this should be used for optional parameters, like ?debug=t.
  (if (boundp 'hunchentoot:*request*)
      (hunchentoot:parameter name)
      (log:debug "not inside a web request, cannot get parameter ~a" name)))

(defgeneric render-record (table id)
  (:documentation "Render a record of id ID from TABLE to HTML. This method renders a Djula template.

  If 'debug' is an URL parameter, also display the raw fields and values. XXX: this should be behind a DEVEL flag)

  Note for template authors: be aware that using Djula's dot notation to call a function on an object like this:

   {{ book.print-record }}

  requires to set djula:*template-package* (cl-user by default) to the package where the function belongs.
  We don't mess with this for now and don't set djula:*template-package*.

  To circuvent the potential issue, use a Djula filter:

   {{ book | filter-calling-print-record }}

  where the filter calls the appropriate function.
  ")
  (:method (table id)
    ;; A little macro to abstract this?
    (let* ((form (make-form table))
           (record (mito:find-dao table :id id))
           (raw (print-instance-slots record :stream nil))
           ;; (fields (collect-slots-values record))
           ;; created-at and updated-at.
           (fields/values (collect-fields-values record (append (dao-fields form)
                                                                (form-fields form))))
           ;; (rendered-fields (collect-rendered-slots record)))
           (rendered-fields/values
             (collect-rendered-fields-values record (append (dao-fields form)
                                                            (form-fields form)))))

      ;; Currently we don't use Djula's *template-package* but stay aware of it
      ;; for dot notation like {{ book.print-record }} (prefer filters they are simpler).
      (djula:render-template* *admin-record* nil
                              ;; :fields fields
                              :fields fields/values
                              ;; :rendered-fields rendered-fields
                              :rendered-fields rendered-fields/values
                              :table table
                              :tables (tables)
                              :record record
                              ;; debug
                              :raw raw
                              :debug (url-parameter "debug")
                              )
      )))

(defgeneric delete-record (table id &key params &allow-other-keys)
  (:documentation "Delete record.

    Return a hash-table to tell the route what to do: render a template or redirect.")
  (:method (table id &key params &allow-other-keys)
    (declare (ignorable params))
    ;; (log:info table id)

    (handler-case
        ;; (let ((record (mito:find-dao table id)))
        ;;   (unless record
        ;;     (return-from delete-record
        ;;       (dict :status :error
        ;;             :message (format nil "The record of ID ~a doesn't exist." id)
        ;;             :render (list *admin-table* nil
        ;;                           ;; errors:
        ;;                           :table table
        ;;                           ;; global display
        ;;                           :tables (tables))))))

        (progn
          ;; This doesn't throw any error or warning on non-existing record,
          ;; nor does it return anything on success.
          (mito:delete-by-values table :id id)

          (dict :status :success
                :redirect (str:concat "/admin/" (str:downcase table))))

      (error (c)
        (log:error c)
        (dict :status :error
              :redirect (str:concat "/admin/" (str:downcase table)))))))
