# Replace the placeholder targets with your project's commands.
# test-acceptance supports:
#   EXCLUDE=<change>   skip tests/acceptance/<change>/
#   ONLY="<files...>"  run only the listed test files
# ACCEPTANCE_RUNNER is the command that runs acceptance test files, e.g. "pytest" or "npx vitest run".

ACCEPTANCE_RUNNER ?=

.PHONY: build lint test scan test-acceptance

build:
	@echo "build: not configured yet"

lint:
	@echo "lint: not configured yet"

test:
	@echo "test: not configured yet"

scan:
	@echo "scan: not configured yet"

test-acceptance:
	@set -eu; \
	if [ -n "$(ONLY)" ]; then files="$(ONLY)"; \
	else files=$$(find tests/acceptance -type f ! -name '.gitkeep' \
	  $(if $(EXCLUDE),! -path 'tests/acceptance/$(EXCLUDE)/*') | sort); fi; \
	if [ -z "$$files" ]; then echo "test-acceptance: no tests to run"; exit 0; fi; \
	if [ -z "$(ACCEPTANCE_RUNNER)" ]; then \
	  echo "test-acceptance: set ACCEPTANCE_RUNNER in the Makefile"; exit 1; fi; \
	$(ACCEPTANCE_RUNNER) $$files
