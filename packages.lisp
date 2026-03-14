
(uiop:define-package :mito-admin
    (:use :cl)
  (:import-from :serapeum
                :dict)
  (:import-from :access
                :access)
  (:import-from :easy-routes
                :defroute)
  (:import-from :hunchentools
                #:require-session-csrf-token)
  (:export #:print-record
           #:render-record
           #:class-direct-slot-names
           #:*test*
           #:slot-value?
           #:tables
           #:define-forms
           #:define-form
           #:form
           #:render-app-template
           #:register-m2m
           #:find-m2m-by-table-and-slot-names
           #:register-app
           #:clean-print-object))

(in-package :mito-admin)

(defparameter *test* t "test with docstring.")
