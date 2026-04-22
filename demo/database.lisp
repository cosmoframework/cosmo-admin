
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


;; Create a demo user.
;; (just call this manually if needed)
(defun create-base-superuser ()
  (mito-admin-auth/v1::create-superuser "demo" "demo@demo.com" "demo"))


(defun connect ()
  (mito-admin::connect :db-name "db.db" :driver :sqlite3))
