#!/usr/bin/env bash
# box.sh <change> <command...>   run a command inside the agent's container
set -euo pipefail
CHANGE="${1:?missing change name}"; shift
MAIN="$(git rev-parse --show-toplevel)"
AGENT="${AGENT_DIR:-${MAIN}-${CHANGE}}"
source "$MAIN/scripts/contract.sh"
ARGS=(--rm -i --init --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$AGENT:/repo" -w /repo)
for p in "${CONTRACT[@]}"; do
  [ ! -e "$AGENT/$p" ] || ARGS+=(-v "$AGENT/$p:/repo/$p:ro")
done
# Only the Claude session gets the token; the gate and git do not
[ -z "${BOX_AUTH:-}" ] || ARGS+=(-e CLAUDE_CODE_OAUTH_TOKEN)
exec docker run "${ARGS[@]}" agent-box "$@"
