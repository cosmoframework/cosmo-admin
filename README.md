# cosmo-admin

> generate a CRUD database admin dashboard.

![](cosmo-admin.png)

features:

Define models (with the Mito ORM) and define forms (that inherit the models), you get:

- an admin dashboard
- search and filter records
  - choose fields to display in colums
- CRUD pages
- the one-to-many and many-to-many widgets use [select2](https://select2.org) and get the field options through an Ajax call (no slowdowns with many records)
- define many-to-many relations
- users and rights
- light and dark theme (Bulma)
- CSRF protection
- for Postgresql, SQLite3 and Mysql (through cl-dbi)

Open features and TODOs:

- more input types and widgets
- define the m2m directly in the model, contribute to Mito
- list of records: order by a field
- list of records: menu with actions (export to CSV…)
- more unit tests
- deploy and publish the app we dogfood this with.

In detail: see TODOs.org

`disclaimer: this app is alpha software.`


# Dependencies

Needs Quicklisp dist of 2026-11

(for Mito, Clavier, local-time, cosmo-pagination)

(we started a qlfile for [Qlot](https://github.com/fukamachi/qlot/), untested)


# Demo

Run the demo from the terminal with:

    make demo

aka

    sbcl --load demo1.lisp

and visit http://localhost:4284/admin/

With Qlot, run

    qlot exec sbcl --load demo1.lisp

When ready, you'll see a message giving you the application port:

    Application started on port 4285.

To load it manually from your editor, load `cosmo-admin.asd` then
`demo/cosmo-admin-demo.asd`, quickload the project, run its
`start-app` function (see `web.lisp`).

    (cosmo-admin-demo:start-app)

The port (`:port` key argument) defaults to 4284.

# Build the doc

## Trying sphinxcontrib-cldomain

(see dev/sphinx branch)

Install python libs:

    $ python3 -m venv env
    $ source env/bin/activate
    $ python3 -m pip  install sphinxcontrib-cldomain

then

    $ make html

At the first pass, it may install QL libraries one after the other, with a fail at each step…(?)

It will install dependencies with Roswell (so it might re-compile them again if you didn't use Roswell for your project).

> system djula:gettext not found


# Debugging

## I don't see the value of a field

Check that it doesn't return an unreadable object representation like

    #<SHELF 3 - Littérature>

since this won't show in the HTML page.

Use `print-slot` or `print-record`.

# License

AGPL-3 and proprietary commercial dual license.

# Contributing

Please prefer a GitHub "discussion" to ask questions or discuss ideas,
prefer "issues" for real bugs and be sure to show a reproducible
snippet.

Interested? We'll need your support.

If I reach the bar of [USD 100 a month](https://github.com/sponsors/vindarel/) in sponsorship,
I'll post bounties to speed this up.

# Lisp?!

Hell yeah.

- https://common-lisp.net/
- https://lisp-screenshots.org/
- [awesome-cl](https://github.com/CodyReichert/awesome-cl/)
- https://lispcookbook.github.io/cl-cookbook/
- [my Udemy Common Lisp course!](https://www.udemy.com/course/common-lisp-programming/?referralCode=2F3D698BBC4326F94358) ([learn more](https://github.com/vindarel/common-lisp-course-in-videos/)) It's (truly) the fastest way to learn Common Lisp today.
  - I also do 1-on-1 teaching, we settled on 40$ an hour. Thanks!
- me: [lisp-journey](https://lisp-journey.gitlab.io/)
