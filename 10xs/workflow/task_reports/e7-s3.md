# e7-s3: Board redesign mock-up

- [x] T1. Mock-up of the refreshed board — four PNGs rendered by headless Chrome from `evidence/mockup-src/gen.py` (real `data/latest.json`, `data/deadlines.json`; plugin: `flutter_js`).

## Images (10xs/workflow/evidence/)
- mockup-index-1280x800.png, mockup-index-400x800.png
- mockup-plugin-1280x800.png, mockup-plugin-400x800.png

## Element → data source (each is also labelled in the image)
| Element | Source |
|---|---|
| Title, updated date | latest.json generatedAt |
| Plugin count | latest.json plugins[] (count) |
| Plugin list + blocked/ok | latest.json plugins[].name, swiftpm.tag/.archive/.nativeIos |
| Plugin name, version | latest.json plugins[].name, .version |
| Blocked status | latest.json plugins[].swiftpm.tag / .archive |
| Native iOS flag | latest.json plugins[].swiftpm.nativeIos |
| .so alignment | latest.json plugins[].alignment.soFiles[].aligned / .minAlign |
| compileSdk, AGP | latest.json plugins[].android.compileSdk / .agp |
| Downloads, likes | latest.json plugins[].downloadCount30Days / .likeCount |
| CocoaPods read-only: Passed — 2 Dec 2026 | deadlines.json deadlines[].date (cocoapods-readonly) |
| 16 KB: 1 Feb 2027 + link to https://developer.android.com/16kb-page-size | deadlines.json deadlines[].date (play-16kb-alignment; date per e7-s1) |
| Check box | CLI output: flutter_ready check |

No prices appear. No changes under site/ (`git diff --exit-code -- site/` passes). Older evidence images are untouched.

## Criteria
- C1: tests/board_mockup_criteria.test.mjs (also tests/board_mockup.test.mjs)
- C2: tests/board_mockup_criteria.test.mjs
- C3: tests/board_mockup_criteria.test.mjs
- C4: tests/board_mockup_criteria.test.mjs
