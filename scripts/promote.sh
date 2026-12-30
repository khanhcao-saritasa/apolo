#!/usr/bin/env bash
# promote.sh <change>   the only path that brings the agent's code to GitHub
set -euo pipefail
CHANGE="${1:?missing change name}"
MAIN="$(git rev-parse --show-toplevel)"; cd "$MAIN"
AGENT="${AGENT_DIR:-${MAIN}-${CHANGE}}"; REF="refs/agent/$CHANGE"
source scripts/contract.sh

# 1. Fetch the commits. No tags, because the agent can move tags in its clone
git fetch -q --no-tags "$AGENT" "+refs/heads/change/$CHANGE:$REF"
SHA=$(git rev-parse "$REF")
git merge-base --is-ancestor "spec/$CHANGE" "$SHA" \
  || { echo "REJECTED: branch does not start from the approved spec"; exit 1; }

# 2. The contract zone must be identical to what you approved
git diff --exit-code --stat "spec/$CHANGE" "$SHA" -- "${CONTRACT[@]}" \
  || { echo "REJECTED: contract zone was modified"; exit 1; }

# 3. No disabled tests. Adjust the pattern to your test framework
if git diff "spec/$CHANGE" "$SHA" \
  | grep -E '^\+.*(\.skip\(|\bxit\(|@Ignore|@Disabled|pytest\.mark\.skip)'; then
  echo "REJECTED: a test was disabled"; exit 1
fi

# 4. Full gate on a clean tree: no token, no network
OUT=$(mktemp -d); mkdir "$OUT/repo"
git archive "$SHA" | tar -x -C "$OUT/repo"
docker run --rm --init --user "$(id -u):$(id -g)" -e HOME=/tmp \
  --network "${GATE_NETWORK:-none}" -v "$OUT/repo:/repo" -w /repo \
  agent-box ./scripts/gate.sh --full

# 5. Claude verifies in fresh, read-only sessions
scripts/verify.sh "$CHANGE" "$SHA"

# 6. Only now does the code reach GitHub
git push origin "$SHA:refs/heads/change/$CHANGE"
gh pr comment "change/$CHANGE" --body-file ".sdd/$CHANGE/verify-$SHA/report.md"
echo "Pushed $SHA"
