
$ cd cosmo-admin/
$ sbcl --load demo.lisp

or

(ql:quickload "cosmo-admin-demo")

then

(cosmo-admin-demo::start-app)

and go to

http://localhost:4284/admin/

## Status

### Many to many fields - tags

many-to-many fields are demo-ed with a system of tags and a select2 widget.

This workflow works:

- create a few tags with from the UI, with their own form
- click the "+" button to create a new book
  - select one or many tags with the select2 widget
  - click submit
- the book was created and the tags relations were saved.


This also works:

- edit an existing book and create a new tag on the fly.

Not supported (<2026-02-07>):

- create a new book and create a new tag on the fly. The tag won't be
  created nor linked to the book that doesn't exist in DB yet.
  - this isn't the original use-case, where we want to deal with existing objects.
  - either for later, either disable this from the select2 widget.
