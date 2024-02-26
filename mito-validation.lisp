
(in-package :openbookstore.models)

;;;
;;; This is were cl-forms seems good at.
;;;


#+(or)
;; do we want this?
;; Actually, we want to infer field types from mito types.
(defform book ()
  ((name
    :constraints (list (clavier:not-blank))
    :formatter #'identity)))

#|
Mito metaclass: create relational reader methods.

(defmethod initialize-instance :around ((class dao-table-mixin) &rest initargs
                                        &key conc-name &allow-other-keys)
  (let ((*conc-name* (first conc-name)))
    (let ((class (apply #'call-next-method class initargs)))
      (add-relational-readers class initargs)
      class)))

(defmethod reinitialize-instance :around ((class dao-table-mixin) &rest initargs
                                          &key conc-name &allow-other-keys)
  (let ((*conc-name* (first conc-name)))
    (let ((class (apply #'call-next-method class initargs)))
      (add-relational-readers class initargs)
      class)))

(defun add-relational-readers (class initargs)
  (loop for column in (table-direct-column-slots class)
        for col-type = (table-column-type column)
        when (and (symbolp col-type)
                  (not (null col-type))
                  (not (keywordp col-type)))
        do (let* ((name (c2mop:slot-definition-name column))
                  ;; FIXME: find-class returns NIL if the class is this same class
                  (rel-class (find-class col-type)))
             (dolist (reader (c2mop:slot-definition-readers column))
               (make-relational-reader-method reader class name rel-class)))))

(defun make-relational-reader-method (func-name class slot-name rel-class)
  (let ((generic-function
          (ensure-generic-function func-name :lambda-list '(object))))
    (add-method
     generic-function
     (make-instance 'standard-method
                    :lambda-list '(object)
                    :qualifiers ()
                    :specializers (list class)
                    :function
                    (let ((calledp nil))
                      (lambda (object &rest ignore)
                        (declare (ignore ignore))
                        ;; etc
                        (values)))))))
|#

(eval-when (:compile-toplevel :load-toplevel :execute)
  (ql:quickload "clavier"))

#+(or)
(clavier:not-blank)
;; aka (make-instance 'clavier::not-blank-validator)
;; then (clavier:validate * "")
;; => 2 values: NIL and error message: "Should not be blank"

(defgeneric validators (obj)
  (:documentation "Return a hash-table of validators for this table's fields.")
  (:method (obj)
    (dict)))

(defmethod validators ((obj (eql 'place)))
  (dict 'name (list (clavier:not-blank)
                    (clavier:len :max 200)
                    (clavier:len :min 2))))

(defun field-validators (table field)
  ;; f**, access returns NIL,T ??
  (gethash field (validators table)))

(defgeneric validate-field (table field val)
  (:method (table field val)
    (let ((validators (field-validators table field))
          (messages '())
          (ok t))
      (loop for validator in validators
            do (multiple-value-bind (success msg)
                   (clavier:validate validator val)
                 (unless success
                   (setf ok nil)
                   (push (format nil "~a: ~a"
                                 (str:downcase field)
                                 (str:downcase msg))
                         messages))))
      (values ok messages))))

#+test-openbookstore
(validate-field 'place 'name "rst")

(defgeneric validate-form (form field/values)
  (:documentation "values: alist with field name (symbol) and its value.")
  (:method (form field/values)
    (let ((messages nil)
          (ok t)
          (table (slot-value form 'model)))
      (loop for (field . value) in field/values
            do (multiple-value-bind (status msgs)
                   (validate-field table field value)
                 (unless status
                   (setf ok nil)
                   ;; (push (list :name field
                   ;;             :status "error"
                   ;;             :message (format nil "~a: ~a"
                   ;;                              (str:downcase field)
                   ;;                              msg))
                   ;;       messages)
                   (setf messages
                         (append msgs messages)))))
      (values ok messages))))

#+test-openbookstore
(progn
  ;; ok:
  (validate-form (make-form 'place) '((name . "test")))
  ;; name too short:
  (validate-form (make-form 'place) '((name . "t")))
  )
