(in-package :mito-admin)

;; variables and parameters used throughout the admin files.
;;
;; Another strategy would be to double check the loading order of the .asd and find where those variables are first used.

(defparameter *app-package* *package*
  "The app package name.

  It is necessary to register our app package, because many functions and methods manipulate symbols: in /admin/:table/:id, table is turned to the 'BOOK symbol, and this symbol exists in the application, not in mito-admin where the route is defined.")

(defun register-app (name)
  ;; We then use find-package.
  (setf *app-package* name))
