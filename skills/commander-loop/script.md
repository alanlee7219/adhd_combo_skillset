# Scripted green check

To save one model launch, the existing runner may execute a reviewed read-only command directly. Pin the command, manifest and independent expected result before launch. No generated code, discretionary interpretation, external effects or extra access. Missing pins or runner → use normal routing.

To catch silent omissions require exit zero, exact nonempty ID set, each ID once, no skipped or failed records and independent output match. Capture command, input, output and check digests. On mismatch stop with evidence. Never retry to get preferred data. Record one green gate round. Writing fixes, yellow review and red actions cannot use this shortcut.
