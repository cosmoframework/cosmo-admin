
(uiop:define-package :cosmo-admin-demo
    (:use
     :cl
     :cosmo-admin)
  (:import-from :serapeum
   :dict)
  (:export
   #:book
   #:start-app
   #:tags  ;; does this export help for collect-fields-values ? Pretty sure no.
   ))

;; We could decompose with more packages but it adds friction.
;; (uiop:define-package :cosmo-admin-demo/models
;;     (:use :cl)
;;   (:export #:connect)

;; (uiop:define-package :cosmo-admin-demo/web
;;     (:use :cl)
;;   (:local-nicknames (:models :cosmo-admin-demo/models)))
