
(in-package :cosmo-admin)

;;;
;;; This is were cl-forms seems good at.
;;;

#+(or)
(clavier:not-blank)
;; aka (make-instance 'clavier::not-blank-validator)
;; then (clavier:validate * "")
;;                          ^^ empty string with no whitespaces
;; => 2 values: NIL and error message: "Should not be blank"

(defgeneric validators (obj)
  (:documentation "Return a hash-table of validators for this table's fields.")
  (:method (obj)
    (dict)))

#|
I want to simplify this:

(defparameter *validator* (clavier:||
                                   (clavier:blank)
                                   (clavier:&& (clavier:is-a-string)
                                               (clavier:len :min 10)))
  "Allow blank. When non blank validate.")

to this, a list and a new keyword:

(list :allow-blank (clavier:len :min 10))

sent PR: https://github.com/mmontone/clavier/pull/10
but not accepted.
|#

(defun field-validators (table field)
  (uiop:ensure-list
   (gethash field (validators table))))

(defun validate-all (validators object)
  "Run all validators in turn. Return two values: the status (boolean), and a list of messages.

  Allow a keyword validator: :allow-blank. Accepts a blank value. If not blank, validate."
  ;; I wanted this to be part of clavier, but well.
  ;; https://github.com/mmontone/clavier/pull/10
  (let ((messages nil)
        (valid t))
    (loop for validator in validators
          if (and (eql :allow-blank validator)
                  (str:blankp object))
            return t
          else
            do (unless (symbolp validator)
                 (multiple-value-bind (status message)
                     (clavier:validate validator object :error-p nil)
                   (unless status
                     (setf valid nil))
                   (when message
                     (push message messages)))))
    (values valid
            (reverse (uiop:ensure-list messages)))))

;; TODO: allow blank field and validate only if non blank.


(defgeneric validate-field (table field val)
  (:documentation "Return two values: T if the field passes validation, a list of messages.")
  (:method (table field val)
    (validate-all (field-validators table field) val)))

(defgeneric validate-form (form field/values)
  (:documentation "values: alist with field name (symbol) and its value.

  We prefer to use `validate-collect-slot-inputs'.")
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

(defgeneric validate-collect-slot-inputs (form fields/values)
  (:documentation "Return two values: t if all fields pass validation and a plist of field inputs. When the field isn't validated against the given input value, add an error message under the field input.")
  (:method (form fields/values)
    (let ((inputs nil)
          (status t)
          (table (slot-value form 'model)))
      (loop for (field . value) in fields/values
            do (multiple-value-bind (field-status msgs)
                   (validate-field table field value)
                 (unless field-status
                   (setf status nil))
                 (push (list :name field
                             :html (render-form-field form field :errors msgs :value value))
                       inputs)))
      (values status (reverse inputs)))))
