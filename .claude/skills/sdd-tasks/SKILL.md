---
name: sdd-tasks
description: Split an approved spec into a task queue
argument-hint: <change-name>
disable-model-invocation: true
---
Read specs/changes/$ARGUMENTS/ and tests/acceptance/$ARGUMENTS/. Write
.sdd/$ARGUMENTS/tasks.json, do not write code:
{"change":"$ARGUMENTS","tasks":[{"id":"T1","title":"...","needs":[],
 "spec":["Requirement or Scenario name"],"accept":["test path"],
 "files":["files expected to change"],"notes":"...","status":"todo"}]}
- Each task fits one session, under half a working day. Merge tiny tasks.
- needs lists the ids of tasks that must finish first. No cycles.
- Every acceptance test belongs to the accept list of exactly one task: the task that turns it green.
- notes records what the implementer cannot see from the spec: functions to reuse, traps, decisions.
When done, print a table of id, title, needs, accept for me to review.
