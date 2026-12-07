
(load "cosmo-admin.asd")
(load "demo/cosmo-admin-demo.asd")

(ql:quickload '("cosmo-admin-demo"
                "fiveam"
                "dexador"
                "termp"
                ))

(load "tests.lisp")

(cosmo-admin-tests::main)
