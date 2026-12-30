#!/usr/bin/env bash
# run-tasks.sh <change>   one fresh Claude session per task, inside the container
set -euo pipefail
CHANGE="${1:?missing change name}"
cd "$(git rev-parse --show-toplevel)"
Q=".sdd/$CHANGE/tasks.json"; RUNS=".sdd/$CHANGE/runs"; mkdir -p "$RUNS"
MODELS=("${MODEL:-claude-sonnet-5-6}" "${RETRY_MODEL:-claude-opus-5-6}")
SCHEMA='{"type":"object","required":["status","summary"],"properties":{
  "status":{"enum":["done","blocked"]},"summary":{"type":"string"},
  "question":{"type":"string"},"discovered":{"type":"array","items":{"type":"string"}}}}'

mark() { local t; t=$(mktemp)
  jq --arg id "$1" --arg s "$2" '(.tasks[]|select(.id==$id)|.status)=$s' "$Q" >"$t"
  mv "$t" "$Q"; }

for _ in $(seq 1 "${MAX_TASKS:-10}"); do
  TASK=$(jq -c '[.tasks[]|select(.status=="done")|.id] as $d
    | first(.tasks[]|select(.status=="todo" and ((.needs//[])-$d)==[])) // empty' "$Q")
  if [ -z "$TASK" ]; then
    jq -r '.tasks[]|"\(.status)\t\(.id)\t\(.title)"' "$Q"
    jq -e 'all(.tasks[]; .status=="done")' "$Q" >/dev/null \
      && { echo "All tasks done"; exit 0; }
    echo "Tasks remain but are blocked"; exit 1
  fi
  ID=$(jq -r .id <<<"$TASK"); TITLE=$(jq -r .title <<<"$TASK")
  # Tests that must be green = this task's tests + tests of finished tasks
  mapfile -t ACCEPT < <(jq -r --arg id "$ID" \
    '[.tasks[]|select(.status=="done" or .id==$id)|.accept[]?]|unique[]' "$Q")
  OK=""; FEEDBACK=""
  for TRY in 0 1; do
    OUT="$RUNS/$ID-$TRY.json"; GATE="$RUNS/$ID-$TRY.gate.log"
    echo "== $ID $TITLE (${MODELS[$TRY]})"
    BOX_AUTH=1 scripts/box.sh "$CHANGE" claude -p "Change: $CHANGE
Task: $TASK
$FEEDBACK" --append-system-prompt-file scripts/implementer.md --model "${MODELS[$TRY]}" \
      --permission-mode bypassPermissions --permission-prompts none \
      --disallowedTools "Bash(git commit *)" "Bash(git push *)" \
      --strict-mcp-config --max-turns "${MAX_TURNS:-80}" \
      --max-budget-usd "${TASK_BUDGET:-5}" \
      --output-format json --json-schema "$SCHEMA" </dev/null >"$OUT" || true
    # Login broken or quota exhausted: stop, leave the task as todo
    if ! jq -e . "$OUT" >/dev/null 2>&1 || jq -e '.is_error and .subtype=="success"' "$OUT" >/dev/null; then
      echo "Claude session failed to run:"; jq -r '.result' "$OUT" 2>/dev/null || cat "$OUT"; exit 2
    fi
    if [ "$(jq -r '.structured_output.status // empty' "$OUT" 2>/dev/null)" = blocked ]; then
      jq -r '.structured_output.question // .structured_output.summary' "$OUT"
      mark "$ID" blocked; exit 1
    fi
    # The script runs the gate itself; it does not trust the agent's "done"
    if scripts/box.sh "$CHANGE" ./scripts/gate.sh "$CHANGE" ${ACCEPT[@]+"${ACCEPT[@]}"} \
      </dev/null >"$GATE" 2>&1; then OK=1; break; fi
    FEEDBACK="The gate was red last time. Tail of the log:
$(tail -n 60 "$GATE")"
  done
  [ -n "$OK" ] || { mark "$ID" blocked; echo "Gate red twice on $ID: $GATE"; exit 1; }
  scripts/box.sh "$CHANGE" sh -c 'git add -A && git commit -q -m "$1" --trailer "Task: $2"' \
    _ "$TITLE" "$ID" </dev/null || { mark "$ID" blocked; echo "$ID has nothing to commit"; exit 1; }
  mark "$ID" done
  jq -r '.structured_output.discovered[]? | "Discovered task: \(.)"' "$OUT"
done
echo "Reached the task limit"
