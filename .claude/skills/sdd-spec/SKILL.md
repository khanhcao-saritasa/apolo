---
name: sdd-spec
description: Draft the spec and acceptance tests for a change
argument-hint: <change-name>
disable-model-invocation: true
---
Change: $ARGUMENTS. Do not write feature code.
1. Read the relevant code and specs/current/. Ask me one question at a time with
   AskUserQuestion until scope, edge cases, errors, authorization and out-of-scope items are clear.
2. Write into specs/changes/$ARGUMENTS/:
   - proposal.md: why, what is in scope and out of scope.
   - spec.md: sections "## ADDED|MODIFIED|REMOVED Requirements", each
     "### Requirement:" uses SHALL, each "#### Scenario:" has WHEN and THEN.
     Scenario names must be unique.
   - design.md: approach, files expected to change, risks, how to roll back.
3. Write tests into tests/acceptance/$ARGUMENTS/, one test per Scenario, with the Scenario
   name in the test name. Run them: they must be red because the feature is missing,
   not because of syntax errors.
4. Call the spec-critic subagent. Give me its critique verbatim, then fix it together with me.
5. Stop. Do not commit, do not tag.
