
(in-package :cosmo-admin-demo)

;;
;; Setup the DB connection, migrations.
;;

;; This overrides the method. We might want to specialize for a given admin app.
(defmethod mito-admin::tables ()
  '(
    book
    shelf
    tag
    book-tags ;; for migrations, but we don't want it in the app.
    ;; So, we'll need 2 parameters:
    ;; - the list of tables of the DB, for migrations
    ;; - the list of tables for the dashboard.
    ;; Mito doesn't help with retrieving the list of tables, does it?
    ))

(defun in-memory-p (name)
  (equalp #p":memory:" name))

#+(or)
(in-memory-p #p":memory:")

(defun connect (&optional (db-name *db-name*))
  "Connect to the DB.

   Create it if necessary, ensure all tables exist, migrate tables, create users and roles.

  ;; - DB-NAME: database name, relative to the curretn directory or a full path (string).

  XXX: we look for mito-admin/demo/db.db"
  ;; also use mito:*connection*
  (let ((file (if (in-memory-p db-name)
                  db-name
                  (asdf:system-relative-pathname :cosmo-admin-demo
                                                 db-name)))
        (db-exists-p nil))

    (when (or (in-memory-p db-name)
              (uiop:file-exists-p db-name))
      (setf db-exists-p t))

    (log:info "Connecting to ~a ~&" file)
    (setf *db* (mito:connect-toplevel :sqlite3 :database-name file))

    (log:info "Creating DB in ~a…" file)
    (ensure-tables-exist)

    ;; XXX: the user should not have to type this ceremony.
    ;; users and roles:
    (log:info "creating users and roles tables…")
    (mito-admin-auth/v1::ensure-users-and-roles)

    ;; create base roles.
    (log:info "creating base roles…")
    (mito-admin-auth/v1::bootstrap-base-roles)

    (when db-exists-p
      (migrate-all)
      (mito-admin-auth/v1::migrate-users-and-roles))
    ))

;;
;; This is usual Mito ceremony: create tables, migrate tables.
;;

(defun ensure-tables-exist ()
  "Create our application DB tables, as well as the required users and roles tables."
  (unless mito:*connection*
    (error "Please connect to the DB."))
  (mapcar #'mito:ensure-table-exists (mito-admin::tables)))

(defun migrate-all ()
  "Migrate the tables after we changed the class definitions."
  ;; We'd rather use a "with-connexion" style to drop the connection afterwards.
  ;; Use mito:*auto-migration-mode* to nil to delete migration intermediate tables used with sqlite3.
  (unless mito:*connection*
    (error "Please connect to the DB."))
  (ensure-tables-exist)
  (mapcar #'mito:migrate-table (mito-admin::tables)))

(defun create-base-superuser ()
  (mito-admin-auth/v1::create-superuser "demo" "demo@demo.com" "demo"))
