(ql:quickload "mito")
(setf mito:*auto-migration-mode* T)
(mito:connect-toplevel :sqlite3
                       :database-name ":memory:")

(defclass user ()
  ((name :col-type (or :null :text)))
  (:metaclass mito:dao-table-class))

(mito:ensure-table-exists 'user)

(defclass book ()
  ((name :col-type (or :null :text)))
  (:metaclass mito:dao-table-class))

(defclass user-book ()
  ((user :col-type (or :null user))
   (book :col-type (or :null book)))
  (:metaclass mito:dao-table-class))

(mito:ensure-table-exists 'book)
(mito:ensure-table-exists 'user-book)


(defvar *robert* (mito:insert-dao (make-instance 'user :name "robert ludlum")))
(defvar *supremacy* (mito:insert-dao (make-instance 'book :name "bourne supremacy")))
(defvar *ultimatum* (mito:insert-dao (make-instance 'book :name "bourne ultimatum")))
(defvar *r-s* (mito:insert-dao (make-instance 'user-book :user *robert* :book *supremacy*)))
(defvar *r-u* (mito:insert-dao (make-instance 'user-book :user *robert* :book *ultimatum*)))
