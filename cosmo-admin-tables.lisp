
(in-package :cosmo-admin)

;; We have Mito *tables*
;; (BOOK PLACE PLACE-COPIES CONTACT CONTACT-COPIES BASKET BASKET-COPIES USER ROLE USER-ROLE ROLE-COPY SELL SOLD-CARDS SHELF PAYMENT-METHOD)

(djula:add-template-directory
 (print (asdf:system-relative-pathname "cosmo-admin" "templates/")))

(defparameter *admin-index* (djula:compile-template* "index.html"))
(defparameter *admin-table* (djula:compile-template* "table.html"))

;;; We might want a admin-page class and instances, to set parameters:
;;; - show the search input on the table view?
;;; - action buttons (to do)
;;; - more settings.

(defvar *tables* '()
  "List of tables names to include in the admin dashboard. Override with the COSMO-ADMIN:TABLES method.")

;; Specialize for an admin app?
(defgeneric tables ()
  (:documentation "List the tables of our app we want to see on our admin dashboard.

   Currently, this list is important in order to know when a field is a related column.
   This requirement of manual information might (and should) change.

   List of symbols.

   GOOD TO KNOW: This method is currently ignoring the current *app-package*. A redifinition affects all apps.")
  (:method ()
    *tables*))

(defmethod db-tables ()
  "Return the list of all columns names (symbols) of our application.

  This cleans up the list of (tables), in case we use the notation (table :internal)."
  (loop for table in (tables)
        collect (if (consp table) (first table) table)))

(defmethod ui-tables ()
  "Return a list of tables (symbols) to display in the admin UI. This ignores the :internal tables."
  (loop for table in (tables)
        unless (consp table)
          collect table))

(defgeneric render-index ()
  (:method ()
    (render-app-template *admin-index* nil
                         :tables (ui-tables))))

(defvar *pagination-template*)

(defun pagination-template ()
  (unless (boundp '*pagination-template*)
    (setf *pagination-template*
          (asdf:system-relative-pathname :cosmo-pagination
                                         "src/templates/pagination.html")))
  *pagination-template*)

;; XXX: wrap in function.
(djula:add-template-directory (asdf:system-relative-pathname :cosmo-pagination
                                                             "src/templates/"))

(defparameter *page-size* 50
  "Default page size when listing records.")

(defun table-records (table &key (page 1) (page-size *page-size*))
  ;; XXX: don't use offset.
  (let ((offset (* (1- page) page-size)))
    (mito:select-dao table
      (sxql:order-by (:desc :created-at))
      (sxql:limit page-size)
      (sxql:offset offset))))
#+test-openbookstore
(progn
  ;; latest books
  (table-records 'book)
  ;; older books:
  (table-records 'book :page 2)
  )

(defun href-format (base &key q)
  "Return something like: /admin/book/search?q=foo&page=2

  If no search query, no \"search?q\" part."
  ;; XXX: use a search URL and accessors on the table form.
  (str:concat base
              (if (str:non-blank-string-p q)
                  (format nil "/search?q=~a" q)
                  "?q=")))

#+test-openbookstore
(assert (equal (href-format "/admin/book" :q "foo")
               "/admin/book/search?q=foo"))

(defgeneric additional-search-columns (table)
  (:documentation "Optional: to display additional columns in the search results page, return a list of (fully qualified) symbols that correspond to a record's fields.

  Example:

   ;; in your application's in-package
   (defmethod cosmo-admin:additional-search-columns ((table (eql 'book)))
     '(shelf mito.dao.mixin::created-at read-date))
")
  (:method (table)
    (list)))


(defgeneric render-table (table &key records search-value page page-size) ;; &key (order-by :desc))
  (:method (table &key (records nil records-provided-p)
                    search-value
                    (page 1)
                    (page-size *page-size*))
    ;; Our Hunchentoot route ensures page and page-size are transformed to an integer.
    ;; The route always adds :page key params, so they can be null.
    ;; Set the default values there.
    (let* ((records (if records-provided-p
                        records
                        (table-records table :page (or page 1)
                                             :page-size (or page-size *page-size*))))
           (count (if (str:non-blank-string-p search-value)
                      (count-records table search-value)
                      (mito:count-dao table)))

           (pagination (cosmo/pagination:make-pagination
                        :href (href-format (format nil "/admin/~a" (str:downcase table))
                                           :q search-value)
                        :page (or page 1)
                        :page-size (or page-size *page-size*)
                        :nb-elements count))

           rows

           ;; XXX: add our message utility.
           ;; (messages (bookshops.messages:get-message/status))
           )

      ;; We return wrapper objects that contain the record and additional columns.
      ;;
      ;; There are missing or tedious Djula tags (get a sublist with the forloop counter, etc),
      ;; so we prefer to do the max on the lisp side.
      (setf rows
            (loop for record in records
                  for row = (dict)
                  with res
                  do
                     (setf (gethash :record row)
                           record)
                     (setf (gethash :primary-val row)
                           (print-record record))
                     (setf (gethash :additional-search-columns row)
                           ;; (loop for column in '(cosmo-admin-demo::shelf)
                           (loop for column in (additional-search-columns table)
                                 collect (render-slot record column)))
                     (push row res)
                  finally (return (reverse res))))

      (render-app-template *admin-table* nil
                           ;; :messages messages
                           :table table
                           :search-value search-value
                           :tables (ui-tables)
                           :rows rows
                           :additional-search-columns-labels (additional-search-columns table)
                           ;; :pagination-template (pagination-template)
                           :pagination-template
                           (djula:render-template* (pagination-template) nil
                                                   :pagination pagination)
                           ))))
