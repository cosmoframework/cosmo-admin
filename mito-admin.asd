
;; XXX: not portable.
(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; for dev:
  ;; (asdf:load-asd "/home/vince/bacasable/lisp-projects/djula/djula.asd")
  ;; (asdf:load-asd "/home/vince/bacasable/lisp-projects/djula/djula-gettext.asd")
  (asdf:load-asd "~/projets/cosmoframework/src/pagination/cosmo-pagination.asd")
  )

(require :asdf)
(in-package :asdf-user)

(defsystem "mito-admin"
  :version "0.1"
  :author "vindarel"
  :license "AGPL3 and commercial"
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
               (:file "mito-admin-parameters")
               (:file "mito-admin-auth")
               (:file "mito-database")
               (:file "mito-admin-auth-web")
               (:file "mito-admin-tables")
               (:file "mito-admin-search")
               (:file "mito-admin-records")
               (:file "mito-admin")
               (:file "mito-admin-routes")
               (:file "mito-admin-api")
               (:file "mito-validation")
               (:file "mito-forms")
               ))

(defsystem "mito-admin/tests"
  :depends-on (
               :mito-admin
               :dexador
               :fiveam)
  )
