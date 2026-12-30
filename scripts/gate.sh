#!/usr/bin/env bash
# gate.sh --full                  run everything
# gate.sh <change> [test...]      skip the acceptance tests of <change>, except the listed ones
set -euo pipefail
MODE="${1:?missing change name or --full}"; shift
make build lint test scan          # replace with your project's commands
if [ "$MODE" = "--full" ]; then
  make test-acceptance
else
  make test-acceptance EXCLUDE="$MODE"
  [ $# -eq 0 ] || make test-acceptance ONLY="$*"
fi
