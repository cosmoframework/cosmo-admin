
(in-package :cosmo-admin-demo)

;;
;; Setup the DB connection, migrations.
;;

;; This overrides the method. We might want to specialize for a given admin app.
(defmethod cosmo-admin::tables ()
  '(
    book
    shelf
    tag
    (book-tags :internal)  ;; needed for migrations, but we don't want it to show in the app.
    ;; Instead of using 2 separate lists:
    ;; - the list of tables of the DB, for migrations
    ;; - the list of tables for the dashboard,
    ;; we use this :internal notation. Let's try.
    ;; Mito doesn't help with retrieving the list of tables, we'd need our macro.
    ))


;; Create a demo user.
;; (just call this manually if needed)
(defun create-base-superuser ()
  (cosmo-admin-auth/v1::create-superuser "demo" "demo@demo.com" "demo"))

