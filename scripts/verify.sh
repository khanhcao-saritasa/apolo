#!/usr/bin/env bash
# verify.sh <change> <sha>   two independent reads; the script decides the verdict, not the model
set -euo pipefail
CHANGE="${1:?missing change name}"; SHA="$(git rev-parse "${2:?missing sha}^{commit}")"
cd "$(git rev-parse --show-toplevel)"
D="$PWD/.sdd/$CHANGE/verify-$SHA"; mkdir -p "$D"
W=$(mktemp -d); mkdir "$W/repo"; trap 'rm -rf "$W"' EXIT
git archive "$SHA" | tar -x -C "$W/repo"
git diff "spec/$CHANGE" "$SHA" >"$W/repo/CHANGE.diff"

for LENS in coverage adversary; do
  [ ! -s "$D/$LENS.json" ] || continue      # already read for this exact SHA
  ( cd "$W/repo" && claude -p "Change name: $CHANGE. The diff is in CHANGE.diff." \
      --restricted --safe-mode --strict-mcp-config --tools "Read,Grep,Glob" \
      --permission-mode dontAsk --model "${VERIFY_MODEL:-claude-opus-5-6}" \
      --effort "${VERIFY_EFFORT:-high}" --max-budget-usd "${VERIFY_BUDGET:-5}" \
      --no-session-persistence --output-format json \
      --append-system-prompt "$(cat "$OLDPWD/scripts/verify/$LENS.md")" \
      --json-schema "$(cat "$OLDPWD/scripts/verify/$LENS.schema.json")" </dev/null ) >"$W/out.json" \
    || { cat "$W/out.json"; echo "Pass $LENS failed to run"; exit 2; }
  jq -e '.is_error|not' "$W/out.json" >/dev/null \
    && jq -e '.structured_output' "$W/out.json" >"$W/ok.json" \
    || { echo "Pass $LENS returned no valid result"; exit 2; }
  mv "$W/ok.json" "$D/$LENS.json"
done

# The Scenario list comes from the spec, so the verifier cannot skip any
grep -rhE '^#### Scenario: ' "$W/repo/specs/changes/$CHANGE/" \
  | sed -E 's/^#### Scenario: *//; s/[[:space:]]+$//' | sort -u >"$W/want"
jq -r '.rows|group_by(.scenario)[]|select(all(.verdict=="pass"))|.[0].scenario' \
  "$D/coverage.json" | sort -u >"$W/got"
{ echo "### Scenario coverage"; echo "| Scenario | Implementation | Test | Verdict |"; echo "| --- | --- | --- | --- |"
  jq -r '.rows[]|"| \(.scenario) | \(.code) | \(.test) | \(.verdict) |"' "$D/coverage.json"
  echo; echo "### Findings"
  jq -r '.findings[]|"- [\(.severity)] \(.file):\(.line) \(.claim) Repro: \(.repro)"' "$D/adversary.json"
} >"$D/report.md"
cat "$D/report.md"
[ -s "$W/want" ] || { echo "The spec has no Scenarios"; exit 1; }
MISSING=$(comm -23 "$W/want" "$W/got")
[ -z "$MISSING" ] || { printf 'FAIL, Scenarios not met:\n%s\n' "$MISSING"; exit 1; }
if jq -e 'any(.findings[]; .severity=="blocker")' "$D/adversary.json" >/dev/null; then
  [ "${ACCEPT_FINDINGS:-}" = "$SHA" ] || { echo "FAIL, blocker findings at $SHA"; exit 1; }
  echo "You reviewed and accepted the findings above" | tee -a "$D/report.md"
fi
echo "PASS"
