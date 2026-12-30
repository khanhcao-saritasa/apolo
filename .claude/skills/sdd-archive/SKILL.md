---
name: sdd-archive
description: Merge the spec of a merged change into the current spec
argument-hint: <change-name>
disable-model-invocation: true
---
Merge specs/changes/$ARGUMENTS/spec.md into specs/current/: add ADDED sections, replace
MODIFIED sections, remove REMOVED sections. Move the change directory to
specs/archive/<date>-$ARGUMENTS/. Touch only specs/. Stop so I can read the diff.
