
(uiop:define-package :mito-admin
    (:use :cl)
  (:import-from :serapeum
                :dict)
  (:import-from :access
                :access)
  (:export #:print-record
           #:render-record
           #:class-direct-slot-names
           #:*test*))

(in-package :mito-admin)

(defparameter *test* t "test with docstring.")
