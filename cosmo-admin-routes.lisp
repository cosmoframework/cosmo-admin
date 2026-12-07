
;; bug? lol
#+openbookstore
(defun openbookstore::render-index ()
  (openbookstore.models::render-index))

(in-package :cosmo-admin)

;;; Djula filters

;; This filter shouldn't be needed.
;; In Djula templates we should be able to call methods like:
;; {{ record.print-record }}
;; but… if it doesn't work => use *djula-execute-package*
;; Djula also needs to know the current package in which to find the print-record to call…
;; book.print-record is executed in the demo app but print-record is in the core admin.
;;
;; This filter always works.
;; (because print-record is in the right package)
(djula:def-filter :print-record (obj)
  (print-record obj))

(djula:def-filter :readable (s)
  (str:replace-using '("-" " ") s))

(defmacro with-app ((&optional name) &body body)
  "Run BODY under our app registered with REGISTER-APP."
  ;; However, the Djula templates are rendered in cosmo-admin and not the demo,
  ;; so that it can access print-record and other methods… (see render-app-template).
  ;; Fix the mess?
  ;;
  ;; The issue is manipulating symbols, in the cosmo-admin package,
  ;; that exist in another package/app.
  ;; Instead of alexandria:symbolicate we'd need (find-symbol "BOOK" *my-app-package*).
  ;; The crux of the issue is slot-value obj slot:
  ;; wether slot is 'book or cosmo-admin-demo::book is not the same.
  `(let ((*package* (find-package (or ,name *app-package*))))
    (progn ,@body)))

(defmacro with-csrf (() &body body)
  "Ensure a session was started and store a CSRF token in a cookie.

  Get the current CSRF value with (session-csrf-token).

  Check for the token with (require-session-csrf-token :post)"
  `(progn
     (hunchentoot:start-session)
     (hunchentools:harden-session-cookie :name "cosmo-admin-session")
     ,@body))

;;;
;;; Render our templates with a set of variables: users, app package...
;;;
(defun render-app-template (template &optional stream &rest template-arguments)
  "A simple wrapper around djula:render-template* to always give a set of variables to the templates:
  - current-user
  - current-user-roles
  - request-uri
  - *app-package* as a readable string (for the templates' title)

  The Djula templates are rendered inside the cosmo-admin package context, so than it can access the print-record methods, and all."
  (let ((template-arguments
          (list*
           :app-name (app-name)
           :current-user (cosmo-admin-auth-web/v1::current-user)
           :current-user-roles (mapcar #'string-downcase
                                       (can:user-roles
                                        (cosmo-admin-auth-web/v1::current-user)))
           :request-uri (if (boundp 'hunchentoot:*request*)
                            (hunchentoot:request-uri*)
                            "# no request #")
           template-arguments)))
    ;; package handling: the print-record methods are in the :cosmo-admin package,
    ;; not in the demo.
    (let ((djula:*template-package* (find-package :cosmo-admin)))
      (apply (alexandria:curry #'djula:render-template* template stream)
             template-arguments))))


  ;;
  ;; Set up roles and rights.
  ;;

  (cosmo-admin-auth/v1::define-role-access protected-route :view :editor)

;; Now protect each route with
;; :decorators ((@check-roles protected-route))
;;
;; DEV: marche pas mal, sauf une exception quand on accède à la route… "current-user" is not defined => après recompilation, marche bien ! Success !! Merci à OpenBookStore et @gnuxie
;; TODO: ajouter droit d'accès à toutes les routes.

(defroute route-admin-index ("/admin/" :method :get
                                                   :decorators ((cosmo-admin-auth-web/v1::@check-roles protected-route))
                                                   ) ()
  "Admin index: show our database tables and a simple dashboard."
  (with-app ()
    (render-index)))

(defroute route-admin-redirect ("/admin" :metho :get) ()
    (hunchentoot:redirect "/admin/"))

(defroute route-admin-table ("/admin/:table"
                             :method :get
                             :decorators ((cosmo-admin-auth-web/v1::@check-roles protected-route)))
    (q (page :parameter-type 'integer) (page-size :parameter-type 'integer))
  "List this table's records with pagination."
  (with-app ()
    (render-table (alexandria:symbolicate (str:upcase table))
                  :search-value q
                  :page page
                  :page-size page-size)))

(defroute route-admin-record ("/admin/:table/:id" :method :get) ()
  "Show record."
  (with-app ()
    (if (str:blankp id)
        ;; Happens with /admin/book/
        ;; we should define a route with regexp and optional trailing /
        (hunchentoot:redirect (easy-routes:genurl* 'route-admin-table :table table))
        (render-record (print (alexandria:symbolicate (str:upcase table))) id))))

(defroute route-admin-record-create ("/admin/:table/create" :method :get) ()
  "Create a record: show a form."
  (with-app ()
    (with-csrf ()
      (create-record (alexandria:symbolicate (str:upcase table))))))

(defroute route-admin-record-create/post ("/admin/:table/create" :method :post) ()
  "Create record (POST).

  Return to the table view or display the same form with errors."
  (with-app ()
    (let ((action (save-record (alexandria:symbolicate (str:upcase table))
                               :params (hunchentoot:post-parameters*))))
      (cond
        ((equal :error (access action :status))
         (log:debug "create/post error: return and render template…")
         (apply #'djula:render-template* (access action :render)))
        (t
         ;; Does my messages helper work? nope
         ;; Does it in the session activated?
         ;; XXX: add our messages utility.
         ;; (mapcar #'bookshops.messages:add-message (access action :successes))
         (hunchentoot:redirect (access action :redirect)))))))

(defroute route-admin-record-delete/post ("/admin/:table/:id/delete" :method :post)
    ()
  "Delete record."
  (with-app ()
    (let ((action (delete-record (alexandria:symbolicate (str:upcase table))
                                 id
                                 :params (hunchentoot:post-parameters*))))
      (cond
        ((equal :error (access action :status))
         (hunchentoot:redirect (access action :redirect)))
        (t
         ;; Does my messages helper work? nope
         ;; Does it in the session activated?
         ;; XXX: add our messages utility.
         ;; (mapcar #'bookshops.messages:add-message (access action :messages))
         (hunchentoot:redirect (access action :redirect)))))))

(defroute route-admin-record-edit ("/admin/:table/:id/edit" :method :get) ()
  "Edit record: show a pre-filled form."
  (with-app ()
    (with-csrf ()
      (edit-record (alexandria:symbolicate (str:upcase table))
                   id))))

(defroute route-admin-record-edit/post ("/admin/:table/:id/edit" :method :post) ()
  "Save edited record (POST)."
  ;; (log:debug table id (hunchentoot:post-parameters*))
  (with-app ()
    (let* ((table (alexandria:symbolicate (str:upcase table)))
           (record (mito:find-dao table :id id))
           (action (save-record table
                                :params (hunchentoot:post-parameters*)
                                :record record)))
      (cond
        ((equal :error (access action :status))
         ;; why did I have redirect here?
         ;; (hunchentoot:redirect (access action :redirect)))
         (apply #'djula:render-template* (access action :render)))

        (t
         ;; Does my messages helper work? nope
         ;; Does it in the session activated?
         ;; XXX: add our messages utility.
         ;; (mapcar #'bookshops.messages:add-message (access action :messages))
         (hunchentoot:redirect (or (access action :redirect)
                                   (error "The URL to redirect to is null."))))))
    ))


;;;
;;; section: search
;;;

(defroute route-admin-table-search ("/admin/:table/search" :method :get)
  (q (page :parameter-type 'integer) (page-size :parameter-type 'integer))
  "Search records.

  Search on the table or form `search-fields'."
  (with-app ()
    (let* ((table (alexandria:symbolicate (str:upcase table)))
           (records (search-records table q :page (or page 1) :page-size (or page-size *page-size*))))
      (render-table table
                    :records records
                    :search-value q))))

(defun toggle-devel-profile (&optional (val nil val-p))
  "Show Lisp errors in the browser."
  ;; XXX: do better.
  (setf hunchentoot:*catch-errors-p* (if val-p val t))
  (setf hunchentoot:*show-lisp-errors-p* (if val-p val t)))

#+(or)
(toggle-devel-profile nil)
