# cosmo-admin

> generate a CRUD database admin dashboard.

![](cosmo-admin.png)

features: see TODOs.org

# Dependencies

Needs the latest https://github.com/cosmoframework/cosmo-pagination

We have a qlfile for [Qlot](https://github.com/fukamachi/qlot/).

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

## Trying Codex (stalled)

Run

    (setf codex:*skip-undocumented* t)
    (codex:document :cosmo-admin)

Codex:

- no cross-references?
- I can't render symbols of cosmo-admin…

Et sphinxcontrib ?

- cross-référence
- meilleur affichage des docstrings sans scriba

https://sphinxcontrib-cldomain.russellsim.org/


# Debugging

## I don't see the value of a field

Check that it doesn't return an unreadable object representation like

    #<SHELF 3 - Littérature>

since this won't show in the HTML page.

Use `print-slot` or `print-record`.
