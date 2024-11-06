# mito-admin

> generate a CRUD database admin dashboard.

![](mito-admin.png)

features: see TODOs.org

# Dependencies

Needs the latest https://github.com/cosmoframework/cosmo-pagination

# Demo

Load `demo/cosmo-admin-demo.asd`, quickload the project, run its
`start-app` function. The port (`:port` key argument) defaults to 4284.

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
    (codex:document :mito-admin)

Codex:

- no cross-references?
- I can't render symbols of mito-admin…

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
