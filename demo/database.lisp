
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

(defun connect (&optional (db-name *db-name*))
  "Connect to the DB.

  ;; - DB-NAME: database name, relative to the curretn directory or a full path (string).

  XXX: we look for mito-admin/demo/db.db"
  ;; also use mito:*connection*
  (let ((file (asdf:system-relative-pathname :cosmo-admin-demo
                                             db-name)))
    (unless (uiop:file-exists-p file)
      (log:info "Creating DB in ~a…" file)
      (create-db))
    (log:info "Connecting to ~a ~&" file)
  (setf *db* (mito:connect-toplevel :sqlite3 :database-name file))))

;;
;; This is usual Mito ceremony: create tables, migrate tables.
;;

(defun ensure-tables-exist ()
  "Create our application DB tables, as well as the required users and roles tables."
  (unless mito::*connection*
    (connect))
  (mapcar #'mito:ensure-table-exists (mito-admin::tables)))

(defun migrate-all ()
  "Migrate the Book table after we changed the class definition."
  ;; We'd rather use a "with-connexion" style to drop the connection afterwards.
  ;; Use mito:*auto-migration-mode* to nil to delete migration intermediate tables used with sqlite3.
  (unless mito::*connection*
    (connect))
  (ensure-tables-exist)
  (mapcar #'mito:migrate-table (mito-admin::tables)))

(defun create-db ()
  "Create the DB file, create tables, migrate."
  (connect)
  (ensure-tables-exist)

  (migrate-all)

  ;; XXX: the user should not have to type this ceremony.
  ;; users and roles:
  (log:info "creating users and roles tables…")
  (mito-admin-auth/v1::ensure-users-and-roles)
  (mito-admin-auth/v1::migrate-users-and-roles)

  ;; create base roles.
  (log:info "creating base roles…")
  (mito-admin-auth/v1::bootstrap-base-roles)
  )
