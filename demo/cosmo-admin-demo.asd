
(in-package :asdf-user)

(defsystem :cosmo-admin-demo
  :version "0"
  :author "vindarel"
  :license "AGPL3 and commercial"
  :description ""
  :homepage ""
  :bug-tracker ""
  :source-control (:git "")

  :depends-on (
               ;; :cosmo-admin
               :cosmo-admin
               )
  :components ((:file "packages")
               (:file "models")
               (:file "database")
               (:file "web")
               (:file "admin")
               (:file "form")
               (:file "validation")
               ))
