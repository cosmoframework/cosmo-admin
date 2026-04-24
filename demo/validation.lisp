
(in-package :cosmo-admin-demo)

(defmethod mito-admin::validators ((obj (eql 'book)))
  "To validate a book:

  - its title should not be equal to \"test\".

  Beware that we override the method MITO-ADMIN::VALIDATORS."
  (serapeum:dict 'title (list
                         (clavier:~= "test"
                                     "this title is too common, please change it!")
                         (clavier:not-blank)
                         ;; Shall we make the difference between empty and blank in clavier?
                         ;; https://github.com/mmontone/clavier/issues/12 <2026-04-24>
                         (clavier:fn #'str:non-blank-string-p "The title must not be blank"))))

#+(or)
;; Must return NIL and the HTML contains a validation error:
(validate-collect-slot-inputs (make-instance 'cosmo-admin-demo::book-form) '((cosmo-admin-demo::title . "test")))

;; Empty string:
#+(or)
(validate-collect-slot-inputs (make-instance 'cosmo-admin-demo::book-form) '((cosmo-admin-demo::title . "")))

;; Blank string:
#+(or)
(validate-collect-slot-inputs (make-instance 'cosmo-admin-demo::book-form) '((cosmo-admin-demo::title . "   ")))
