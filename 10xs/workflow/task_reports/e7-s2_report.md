# e7-s2: Check a built app for 16 KB

- [x] T1. flutter_ready check-app <app.apk|app.aab> — app_alignment.dart reads the lib/<abi>/ native libraries (and <module>/lib/<abi>/ in an AAB) with package:archive and reuses checkSoAlignment(). Exit 1 if a 64-bit library (arm64-v8a, x86_64) is under 16 KB, 0 if all are aligned, 2 for file or zip errors, 64 for usage.
- [x] T2. check-app: zip alignment of uncompressed native libs — a STORED .so with an aligned ELF whose data offset (local header offset + 30 + name length + extra length) is not a multiple of 16384 fails and is named. Compressed entries are exempt.

## Google's rule (https://developer.android.com/16kb-page-size)

- "all apps targeting Android 15 (API level 35) and higher must support 16 KB memory page sizes on 64-bit devices"
- "16 KB devices require apps that ship with uncompressed shared libraries to align them on a 16 KB zip-aligned boundary."

The zip-alignment rule applies, so T2 is implemented.

## Criteria
- C1: packages/flutter_ready/test/app_alignment_test.dart (also tests/check_app.test.mjs)
- C2: packages/flutter_ready/test/app_alignment_test.dart
- C3: packages/flutter_ready/test/app_alignment_test.dart
- C4: packages/flutter_ready/test/app_alignment_test.dart (analyze --fatal-infos and dart test pass in flutter_ready and snapshot_job)
- C5: packages/flutter_ready/test/app_alignment_test.dart
- C6: packages/flutter_ready/test/app_alignment_test.dart

## Notes
- Baseline: the system Dart (3.3.2) can't resolve the project (needs >=3.13), so I installed Flutter 3.47.5 (Dart 3.13.4) with fvm, per .fvmrc. One test then failed before any change: package_archive_test.dart "zero-padded gzip archives". The decoder in lib/src/readiness/package_archive.dart assumed a padded prefix throws, but archive 4.7.1 reports it as incomplete. I fixed the decoder (it now tries prefix lengths near the last non-zero byte). No test was changed, skipped or weakened. That file is outside the card's target files; it was needed for a green baseline.
- Scope request: bin/flutter_ready.dart registers only CheckCommand and isn't ours to edit. So CheckCommand has the alias `check-app` and runs the app check when invoked under that name. A dedicated command registered in bin would be cleaner; say if you want that.
- Mutation: dropping the `% 16384` test turns red: "zip alignment of uncompressed libraries an aligned ELF stored at a non-16 KB offset fails". Restored afterwards.
- Results: dart analyze --fatal-infos clean and dart test all pass (flutter_ready 111 tests, snapshot_job 10). tests/check_app.test.mjs passes.
