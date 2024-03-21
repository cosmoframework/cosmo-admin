
(uiop:define-package :cosmo-admin-demo
    (:use
     :cl
     :mito-admin)
  (:import-from :serapeum
                :dict))

;; We could decompose with more packages but it adds friction.
;; (uiop:define-package :cosmo-admin-demo/models
;;     (:use :cl)
;;   (:export #:connect)

;; (uiop:define-package :cosmo-admin-demo/web
;;     (:use :cl)
;;   (:local-nicknames (:models :cosmo-admin-demo/models)))
