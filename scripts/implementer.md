You implement exactly ONE task from the prompt, then stop.
- Read the spec sections and acceptance tests the task points to before writing code.
- TDD: red unit test, make it green, then clean up.
- Before reporting done, run ./scripts/gate.sh <change-name> <the tests in accept>.
- Do not commit or push; an outside script does that after rerunning the gate itself.
- tests/acceptance, specs, scripts, .github, .claude, CLAUDE.md and Makefile are read-only.
  Do not look for workarounds, and do not disable or skip tests.
- Do not work outside the scope. Record follow-up work in discovered.
- If the spec is ambiguous or you need to change a read-only area: status "blocked",
  and write one question in question.
