# e7-s1 report — Correct deadline facts (INCOMPLETE, waiting on the owner)

- [ ] T1. 16 KB deadline is 1 Feb 2027, with a public source — data and panel done (`date` 2027-02-01, `sourceUrl` per deadline, every source rendered as a link, private source name removed), but not verified in a build.
- [ ] T2. Passed deadlines read as passed — title, description, plugin page and table header are now worded from the snapshot date. The hero headline is NOT done: it is rendered by `Hero` in `pages/index_page.dart` via `headlineText()` in `data/board.dart`, neither in this card's files.

## Blockers (asked via ask_owner, no answer yet)
- Scope request: edit `site/lib/data/board.dart` and `site/lib/pages/index_page.dart` so the hero uses `headlineSentence()` (already written in `headline_panel.dart`).
- `jaspr build` cannot run: port 8080 is held by a process outside this folder. So `tests/deadline_facts.test.mjs` was not run, and the before/after tile counts were not recorded.

## Done
- Test environment: the machine's dart is 3.3.2; installed the pinned Flutter 3.47.5 with `fvm install` and ran `dart test` with it. All pre-existing site tests pass.
- Unit tests: `site/test/deadline_wording_test.dart` (8 tests, pass).
- Not yet written: build-output tests for C1–C6 (need a build).
- Note: `headline_panel.dart` is over 100 lines because new files are outside the allowed list.
- Note: the Flutter blog `sourceUrl` is the generic https://blog.flutter.dev/ (exact post URL unverified).

## Criteria
- C1: not yet written
- C2: not yet written
- C3: not yet written
- C4: not yet written
- C5: site/test/deadline_wording_test.dart (unit level only)
- C6: site/test/deadline_wording_test.dart (unit level only)
