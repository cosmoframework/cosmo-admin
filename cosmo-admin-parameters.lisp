(in-package :cosmo-admin)

;; variables and parameters used throughout the admin files.
;;
;; Another strategy would be to double check the loading order of the .asd and find where those variables are first used.

(defvar *app-package* *package*
  "The app package name.

  It is necessary to register our app package, because many functions and methods manipulate symbols: in /admin/:table/:id, table is turned to the 'BOOK symbol, and this symbol exists in the application, not in cosmo-admin where the route is defined.")

(defun register-app (name)
  "Register the admin app. Required step.

  For now, the app NAME should be the same as the application's ASDF system name.

  This is needed to help find the application symbols across packages…

  Example:

    (cosmo-admin:register-app :cosmo-admin-demo)
   "
  ;; We then use find-package.
  (setf *app-package* name))

(defun app-name ()
  "Print the *app-package* keyword as a readable string.

  Example:

    :my-app => \"my app\""
  (str:downcase
   (str:replace-all
    "-" " "
    (princ-to-string *app-package*))))
