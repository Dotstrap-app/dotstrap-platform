# Path:    Makefile
# Purpose: Convenience aliases over /scripts (cross-platform entrypoints).
# Owner:   PLT
.PHONY: bootstrap setup doctor lint test dev release validate
bootstrap: ; ./scripts/bootstrap.sh
setup:     ; ./scripts/setup.sh
doctor:    ; ./scripts/doctor.sh
lint:      ; ./scripts/lint.sh
test:      ; ./scripts/test.sh
dev:       ; ./scripts/dev.sh
release:   ; ./scripts/release.sh
validate:  ; node ./scripts/validate/index.mjs
