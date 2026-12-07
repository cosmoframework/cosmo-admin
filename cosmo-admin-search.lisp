
(in-package :cosmo-admin)

(defparameter *page-size* 50
  "Default page size of search results.")

(defun join-query-by-% (q)
  "Intersect \"%\" signs in the search query (string)
  so the SQL search is non exact.

  Example:

  (join-query-by-% \"foo bar\")
  ;; => \"%foo%bar%\""
  (if (str:non-blank-string-p q)
      (str:concat "%" (str:join "%" (str:words q)) "%")
      ""))

#+test-openbookstore
(and
 (assert (equal (join-query-by-% "foo")
                "%foo%"))
 (assert (equal (join-query-by-% "foo bar")
                "%foo%bar%"))
 (assert (equal (join-query-by-% "")
                "")))

;; Example working query:
#++
(mito:select-dao 'book
  (sxql:where
   (:or
    (:like 'title "%foo%")
    (:like 'name "%foo%")))
  (sxql:order-by (:desc :id)))

(defun %build-sxql-like-query (s fields)
  "S: the SQL-ready search term, prepared from the search query.
  FIELDS: list of field names (symbols or keywords).

  Example: S is \"%foo%\"."
  (loop for field in fields
        collect `(:like ,field ,s)))
#++
(%build-sxql-like-query "%foo%" '(:title :name))
;; ((:LIKE :TITLE "%foo%") (:LIKE :NAME "%foo%"))

(defun %join-or (clauses)
  "join list of clauses with a :OR.

  Useful to join the clauses of a text query together, when we don't need
to join them with another filter."
  `(:or
    ,@(loop for clause in clauses
         collect clause)))
#++(%join-or (%build-sxql-like-query "%foo%" '(:title :name)))
;; (:OR (:LIKE :TITLE "%foo%") (:LIKE :NAME "%foo%"))

;; You don't imagine the time I needed to figure this out ;) (years ago as a Lisp newcomer, but still)

(defun select-query-by-fields (table q fields &key offset limit (order-by '(:desc :id)))
  ;;XXX: don't use offset
  (let* ((fields (uiop:ensure-list fields))
         (sql-query (join-query-by-% q)))
    (mito:select-dao table
      (sxql:where
       (%join-or
        (%build-sxql-like-query sql-query fields)))
      (sxql:order-by order-by)
      (when limit
        (sxql:limit limit))
      (when offset
        (sxql:offset offset)))))
#++
(select-query-by-fields 'cosmo-admin-demo:book "foo" '(title name))
;; (#<BOOK 121 - foo. SHELF: Histoire> #<BOOK 120 - foo. SHELF: NIL>)
;; #<SXQL-STATEMENT: SELECT * FROM book WHERE ((title LIKE '%foo%') OR (name LIKE '%foo%')) ORDER BY id DESC>

#+test-openbookstore
;; Searching for books with "lisp" in title should return results.
(assert
 (select-query-by-fields 'cosmo-admin-demo:book "lisp" '(title name))
 )

(defun %parse-order-by-string-to-cons (s)
  "Allow to write the order-by parameters as a string with an optional minus sign,
  as in \"-title\",
  to order by decreasing title.

  This is transformed to '(:DESC :TITLE) which is needed by the following SQL queries."
  (cond
    ((str:starts-with-p "-" s)
     `(:desc ,(alexandria:make-keyword (str:upcase (subseq s 1)))))
    ((str:starts-with-p "+" s)
     ;; the + sign is not needed. Just in case…
     `(:asc ,(alexandria:make-keyword (str:upcase (subseq s 1)))))
    (t
     `(:asc ,(alexandria:make-keyword (str:upcase s))))))

(defgeneric search-records (table q &key page page-size order-by)
  (:documentation "Search records in TABLE by the query Q (string).

  When the query is blank (empty string or only whitespaces), return the first PAGE-SIZE records.
  Otherwise, search query Q in the table's search fields (it can be a name or title and more
  fields).

  :page-size defaults to *page-size*.

  :order-by can be a cons like '(:desc :id) or a string like \"-title\".")
  (:method (table q &key page (page-size *page-size*) (order-by '(:desc :id)))
    (cond
      ((stringp order-by)
       (setf order-by (%parse-order-by-string-to-cons order-by)))
      ((consp order-by) ;; normal case.
       (values))
      (t
       (error "order-by must be a string where a minus sign is allowed, like \"-title\", or a cons with an order and a field name, for example: '(:desc :id)")))
    (let* ((search-fields (search-fields table))
           (offset (when page
                     (* (1- page) page-size))))
      (cond
        ((str:blankp q)
         (mito:select-dao table (sxql:limit page-size)))
        (t
         (select-query-by-fields table q search-fields
                                 :offset offset
                                 :limit page-size
                                 :order-by order-by))))))

#+(or)
(search-records 'cosmo-admin-demo:book "lisp" :order-by "-title")


(defun count-query-by-fields (table q fields)
  "Build our lax search query across those fields, but count the result only."
  ;; mito:count-dao is too simple, doesn't allow to filter.
  ;; https://github.com/fukamachi/mito/issues/110
  (let* ((fields (uiop:ensure-list fields))
         (sql-query (join-query-by-% q)))
    (cadr (first
           ;; result is like ((:|COUNT(*)| 6))
           (mito:retrieve-by-sql
            (sxql:select ((:count :*))
              (sxql:from table)
              (sxql:where
               (%join-or
                (%build-sxql-like-query sql-query fields)))))))))
#++
(progn
  (count-query-by-fields 'cosmo-admin-demo:book "lisp" '(title name))
  ;; 0 result with an author search?
  (count-query-by-fields 'cosmo-admin-demo:book "me" '(title name authors-ascii))
  )

(defgeneric count-records (table q)
  (:documentation "Filter results by the query Q and count the number of results.")
  (:method (table q)
    (count-query-by-fields table q (search-fields table))))
