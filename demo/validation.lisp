
(in-package :cosmo-admin-demo)

(defmethod cosmo-admin::validators ((obj (eql 'book)))
  "To validate a book:

  - its title should not be equal to \"test\".

  Beware that we override the method COSMO-ADMIN::VALIDATORS."
  (serapeum:dict 'title (list
                         (clavier:~= "test"
                                     "this title is too common, please change it!")
                         (clavier:not-blank)
                         ;; Shall we make the difference between empty and blank in clavier?
                         ;; https://github.com/mmontone/clavier/issues/12 <2026-04-24>
                         ;; yes. PR merged. https://github.com/mmontone/clavier/pull/13
                         ;(clavier:fn #'str:non-blank-string-p "The title must not be blank")
                         )))

;; (these tests were ported to the test suite)

#+(or)
;; Must return NIL and the HTML contains a validation error:
(cosmo-admin::validate-collect-slot-inputs (make-instance 'cosmo-admin-demo::book-form) '((cosmo-admin-demo::title . "test")))

;; Empty string:
#+(or)
(cosmo-admin::validate-collect-slot-inputs (make-instance 'cosmo-admin-demo::book-form) '((cosmo-admin-demo::title . "")))

;; Blank string:
#+(or)
(cosmo-admin::validate-collect-slot-inputs (make-instance 'cosmo-admin-demo::book-form) '((cosmo-admin-demo::title . "   ")))

;; OK normal test:
#+(or)
(cosmo-admin::validate-collect-slot-inputs (make-instance 'cosmo-admin-demo::book-form) '((cosmo-admin-demo::title . "a correct title")))
