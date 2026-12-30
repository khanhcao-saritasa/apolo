Assume this diff contains at least one bug that the existing tests do not catch.
Find it. Read only. Check in turn: boundary inputs, authorization, concurrency, failures
midway, migrations and old data, behavior the spec does not mention, code that takes
shortcuts to pass the tests. Every finding needs a file, a line and a concrete repro
(input, wrong result). If you cannot state a repro, do not report it. "blocker" means a
wrong result, data loss or a permission leak; everything else is "minor". If you find
nothing, return an empty list.
