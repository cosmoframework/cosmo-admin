
(ql:quickload "cosmo-pagination")
(ql:quickload "mito-admin")
(ql:quickload "cosmo-admin-demo")
(ql:quickload "find-port")

(cosmo-admin-demo::start-app :port (find-port:find-port :min 4284))
