# Admin dashboard: list, create, edit and delete records with minimum code

## List available tables on the table of content

Specialize the `(tables)` method for your app.


~~~lisp
(defmethod cosmo-admin::tables ()
  '(
    book
    shelf
    tag
    (book-tags :internal)  ;; needed for migrations, but we don't want it to show in the app.
    ))
~~~

We need to list all our database's tables, in order for our DB setup
and DB migrations to work.

But, there are some tables that we don't need to show in the admin web
UI, such as the `book-tags` intermediate table of our many-to-many
relationship. Use the `(book-tags :internal)` notation to exclude it from the UI.


## Create a form

A form is necessary to display as well as to edit a record's fields.

Create a form and specify the `model` slot:

```lisp
(defclass book-form (cosmo-admin::form)
  ()
  (:default-initargs
   :model 'book))

;; or, we can use the DEFINE-FORMS macro:
(cosmo-admin:define-forms '(shelf tag))
```

A form defines:

- the list of fields (inferred from the class slots) to render when displaying a record
- the list of input fields, when creating or editing a record
- a list of fields to exclude
- a list of fields to use when searching for records, when the user uses the search field on the page listing records. Defaults to the `title` or `name` slots if they exist in the model.
- a list of validators, for each input field, to validate the creation and edit of records.
- the URL mapping. Defaults to `"/admin/:table/"`

## List records

The page listing records is automatically created on the `/admin/:table/` URL.

It provides a search input and buttons to create, edit and delete recors.

## Search records

When the user uses the search field, records are filtered using the
`title` or `name` field if the exist.

To choose what field(s) to search on, specialize `search-fields` on your form class:


~~~lisp
(defmethod cosmo-admin::search-fields ((form book-form))
  "The fields we search on from the text search input."
  '(title))
~~~

You must return a list of slot symbols.

The SQL query is a string match (`%query%`).


## Show a record

Displaying a record's fields is normally all inferred.

You shouldn't have to define anything else.

It works for many-to-many fields, if and only if a function of the
same name of the field returns the related objects.

Example: a book has a `tags` field (class slot), and a `tags` function or method
that does the right database query and returns a list of `tag`
objects. Then, the default `print-slot` method returns a list of
strings to represent the tags, given their `print-object`
representation.

This `print-object` method tries to use a `title` or a `name`
column if they are present, which they are in our demo.

methods at play:

`cosmo-admin::slot-value?`: returns bare values. You don't have to touch it.

`cosmo-admin::print-slot`: returns a string. You can specialize it for your fields.

`cosmo-admin::render-slot`: returns custom HTML. You can specialize it.

You can specialize one of these methods on your class, and on one of
its slots. For example:

~~~lisp
(defmethod cosmo-admin::render-slot ((obj book) (slot (eql 'title)))
  "We simply render a book title in a div."
  (format nil "<div> ~a </div>"
          (if (slot-boundp obj slot)
              (slot-value obj slot)
              "")))
~~~

When you want to render model fields that were added automatically by
Mito, such as the `created-at` field, don't forget to fully name
`created-at` with its package, which gives:

~~~lisp
(defmethod cosmo-admin::render-slot ((obj book) (slot (eql 'mito.dao.mixin::created-at)))
  …)
~~~

In the demo: see `admin.lisp`.

## Create or edit a record

To create or edit a record, we need to render each field with an appropriate HTML input widget.

Basic fields are inferred (text, textarea, date, number…). One-to-many fields use a HTML select.

many-to-many fields need special care.

methods at play:

`cosmo-admin:widgets`: in a hash-table, for each field specify its widget, a list of validators, etc.

`cosmo-admin::render-form-field`: full control to render custom HTML for each form field. Usually, the developer would choose the widget type and let the default rendering.

You specialize the method on a class slot.

```lisp
(defclass tag ()
  ((name
    :initarg :name
    :accessor name
    :initform nil
    :col-type (or :null (:varchar 128))))
  (:metaclass mito:dao-table-class)
  (:documentation "A book can have many tags (categories).")
  (:unique-keys name))

(defclass book-tags ()
  ()
  (:metaclass mito:dao-table-class)) ;; fix loading order?

(deftable book ()
  ((title
    :accessor title
    :col-type (:varchar 128)))
   (tags
    ;; :accessor tags ;; optional, since we'll use another function to access tags.
    :col-type (or :null book-tags)))

(defclass book-tags ()
  ((book :col-type book
         :accessor book)
   (tag :col-type tag
        :accessor tag))
  (:metaclass mito:dao-table-class))
```

To render the `book` table, you can specialize on the `title` field
and on `tags` (they are the slots' names).

### Many-to-many input fields

Below we render a `:select2` widget and use our own functions to get
all existing tags and the record's tags:

We use

```lisp
(mito:select-dao 'tag)
```

to get all the tags in DB.

We get the record's tags like this. Mito doesn't give built-in
functions for this but they are quick to add.

```lisp
(defmethod tags ((obj book))
  "Return a list of tags (TAG objects) of this book."
  ;; Get BOOK-TAGS intermediate table.
  (let ((book-tags
           (mito:select-dao 'book-tags
              (sxql:where (:= :book-id (mito:object-id obj))))
            ))
    ;; Return TAG objects.
    (when book-tags
      ;; #'tag is or isn't created from the mito class definition… use the accessor, right?
     (mapcar #'tag book-tags))))
```

So we render the `*template-select2-input*` template and we give it
the existing `:record-options` (the select options that must be
selected already) and the `:remaining-options`, that are available.


```lisp
(defmethod cosmo-admin::render-form-field ((form book-form) (field (eql 'tags)) &key record errors value)
  (let* ((all-options (mito:select-dao 'tag))
         (record-options (tags record))
         (remaining-options (set-difference all-options record-options :key #'mito:object-id)))
    (log:info all-options record-options remaining-options)
    (djula:render-template* cosmo-admin::*template-select2-input* nil
                            :name field
                            :record-options record-options
                            :remaining-options remaining-options
                            :record (or record value)
                            :empty-choice t
                            :empty-choice-label "-- choose tags… --"
                            :label "select tags"
                            :select-id "tags-select")))
```

in the demo: see `forms.lisp`
