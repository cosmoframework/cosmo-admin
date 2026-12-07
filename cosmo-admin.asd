
;; XXX: not portable.
(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; for dev:
  ;; (asdf:load-asd "/home/vince/bacasable/lisp-projects/djula/djula.asd")
  ;; (asdf:load-asd "/home/vince/bacasable/lisp-projects/djula/djula-gettext.asd")
  (asdf:load-asd "~/projets/cosmoframework/src/pagination/cosmo-pagination.asd")
  )

(require :asdf)
(in-package :asdf-user)

(defsystem "cosmo-admin"
  :version "0.1"
  :author "vindarel"
  :license "AGPLv3 and proprietary dual licence"
  :description ""
  :homepage ""
  :bug-tracker ""
  :source-control (:git "")

  :depends-on (
               :mito
               :mito-auth           ;; auth
               :can                 ;; auth
               :hunchentoot
               :hunchentoot-errors  ;; augment stacktrace with request data: params, headers…
               :hunchentools
               :djula
               :djula-gettext
               :local-time
               :log4cl
               :easy-routes
               :shasht  ;; JSON

               ;; form validation
               :clavier

               ;; utilities
               :cosmo-pagination        ;; not in QL as of <2024-03-21>
               :access
               :serapeum
               :str
               :trivial-backtrace
               :find-port
               ;; :cl-slug

               ;; needed  only for inline snippets:
               ;; :openbookstore
               )
  :components ((:file "packages")
               (:file "cosmo-admin-parameters")
               (:file "cosmo-admin-auth")
               (:file "mito-database")
               (:file "cosmo-admin-auth-web")
               (:file "cosmo-admin-tables")
               (:file "cosmo-admin-search")
               (:file "cosmo-admin-records")
               (:file "cosmo-admin")
               (:file "cosmo-admin-routes")
               (:file "cosmo-admin-api")
               (:file "mito-validation")
               (:file "mito-forms")
               ))

(defsystem "cosmo-admin/tests"
  :depends-on (
               :cosmo-admin
               :dexador
               :fiveam)
  )
