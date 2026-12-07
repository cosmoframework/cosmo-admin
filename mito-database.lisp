(in-package :cosmo-admin)


(defparameter *db-name* "db.db"
  "Default DB name.")

(defvar *db* nil
  "DB connection object.")

(defun in-memory-p (name)
  (equalp #p":memory:" name))

#+(or)
(in-memory-p #p":memory:")

;;
;; This is usual Mito ceremony: create tables, migrate tables.
;;

(defun ensure-tables-exist ()
  "Create our application DB tables, as well as the required users and roles tables."
  (unless mito:*connection*
    (error "Please connect to the DB."))
  (mapcar #'mito:ensure-table-exists (cosmo-admin::db-tables)))

(defun migrate-all ()
  "Migrate the tables after we changed the class definitions."
  ;; We'd rather use a "with-connexion" style to drop the connection afterwards.
  ;; Use mito:*auto-migration-mode* to nil to delete migration intermediate tables used with sqlite3.
  (unless mito:*connection*
    (error "Please connect to the DB."))
  (ensure-tables-exist)
  (mapcar #'mito:migrate-table (cosmo-admin::db-tables)))

(defun connect (&key (db-name *db-name*) (app *app-package*)
                  (driver :sqlite3))
  "Connect to the DB named DB-NAME.

   DB-NAME: database name (string), relative to the current app project root (*app-package*),
     or a full path (string),
     or the path #p\":memory:\" to create an in-memory database (SQLite).
   DRIVER: defaults to :sqlite3. See Mito/cl-dbi options.

   Create the database if necessary,
   ensure all the application tables exist (see COSMO-ADMIN::TABLES),
   migrate tables,
   create users and roles.

  XXX: we look for cosmo-admin/demo/db.db"
  ;; also use mito:*connection*
  (let ((file (if (in-memory-p db-name)
                  db-name
                  (asdf:system-relative-pathname app
                                                 db-name)))
        (db-exists-p nil))

    (when (or (in-memory-p db-name)
              (uiop:file-exists-p db-name))
      (setf db-exists-p t))

    (log:info "Connecting to ~a ~&" file)
    (setf *db* (mito:connect-toplevel driver :database-name file))

    (log:info "Creating DB in ~a…" file)
    (ensure-tables-exist)

    ;; XXX: the user should not have to type this ceremony.
    ;; users and roles:
    (log:info "creating users and roles tables…")
    (cosmo-admin-auth/v1::ensure-users-and-roles)

    ;; create base roles.
    (log:info "creating base roles…")
    (cosmo-admin-auth/v1::bootstrap-base-roles)

    (when db-exists-p
      (migrate-all)
      (cosmo-admin-auth/v1::migrate-users-and-roles))
    ))

(defun disconnect ()
  (mito:disconnect-toplevel)
  (setf *db* nil))
