
.PHONY: demo

demo:
	sbcl --load demo1.lisp

test:
	sbcl --disable-debugger --load run-tests.lisp
