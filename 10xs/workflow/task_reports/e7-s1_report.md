# e7-s1 report — Correct deadline facts

- [x] T1. 16 KB deadline is 1 Feb 2027, with a public source — `sourceUrl` per deadline, rendered as links; Flutter blog link is the generic https://blog.flutter.dev/ (exact post URL not found)
- [x] T2. Passed deadlines read as passed — title, plugin page, table header and hero headline worded from the snapshot date (hero now uses `headlineSentence()` via index_page.dart, scope granted)

## Criteria
- C1: tests/deadline_facts.test.mjs
- C2: tests/deadline_facts.test.mjs
- C3: tests/deadline_build_output.test.mjs
- C4: tests/deadline_build_output.test.mjs
- C5: site/test/deadline_wording_test.dart
- C6: site/test/deadline_wording_test.dart

## Tile counts on /
Before and after: Blocked 83, Unclear 8, Ready 45, Not affected 9 (the change touches wording only; the after-build counts match).

## Notes
- Tests ran with the pinned SDK (fvm 3.47.5): `dart test` all pass; `jaspr build -p 18931` (port 8080 is held by another process).
- No stale tests: `headlineText()` in board.dart is now unused by the page, but its test still passes.
- headline_panel.dart is over 100 lines (new files are outside the allowed list).
