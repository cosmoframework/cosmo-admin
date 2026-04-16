
(load "mito-admin.asd")
(load "demo/cosmo-admin-demo.asd")

(ql:quickload '("cosmo-admin-demo"
                "fiveam"
                "dexador"
                "termp"
                ))

(load "tests.lisp")

(mito-admin-tests::main)
