import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:args/command_runner.dart';
import 'package:flutter_ready/flutter_ready.dart';
import 'package:flutter_ready/src/app_alignment.dart';
import 'package:test/test.dart';

/// A minimal synthetic ELF with one `PT_LOAD` per entry of [alignments]
/// (same layout as the builder in elf_alignment_check_test.dart).
Uint8List _elf(List<int> alignments) {
  const ehsize = 64, phentsize = 56;
  final bytes = Uint8List(ehsize + phentsize * alignments.length);
  final data = ByteData.sublistView(bytes);
  bytes.setAll(0, [0x7f, 0x45, 0x4c, 0x46, 2, 1]);
  data.setUint64(32, ehsize, Endian.little);
  data.setUint16(54, phentsize, Endian.little);
  data.setUint16(56, alignments.length, Endian.little);
  for (var i = 0; i < alignments.length; i++) {
    final at = ehsize + i * phentsize;
    data.setUint32(at, 1, Endian.little);
    data.setUint64(at + 48, alignments[i], Endian.little);
  }
  return bytes;
}

final _aligned = _elf([0x4000]);
final _misaligned = _elf([0x1000]);

ArchiveFile _stored(String name, List<int> bytes) =>
    ArchiveFile(name, bytes.length, bytes)..compression = CompressionType.none;

ArchiveFile _deflated(String name, List<int> bytes) =>
    ArchiveFile(name, bytes.length, bytes)
      ..compression = CompressionType.deflate;

List<int> _zip(List<ArchiveFile> files) {
  final archive = Archive();
  files.forEach(archive.addFile);
  return ZipEncoder().encode(archive);
}

/// A STORED `libs/lib.so` whose data starts at [offset] (a multiple of the
/// zip header size plus a filler entry sized to land it exactly).
List<int> _zipWithLibAt(String libName, int offset, {bool stored = true}) {
  const filler = 'pad';
  final fillerSize = offset - 30 - libName.length - 30 - filler.length;
  return _zip([
    _stored(filler, Uint8List(fillerSize)),
    stored ? _stored(libName, _aligned) : _deflated(libName, _aligned),
  ]);
}

const _arm = 'lib/arm64-v8a/libbad.so';

void main() {
  group('checkAppAlignment', () {
    test('APK with a 4 KB-aligned arm64-v8a library fails and names it', () {
      final result = checkAppAlignment(_zip([_deflated(_arm, _misaligned)]));

      expect(result.passed, isFalse);
      expect(result.failures.single, contains('lib/arm64-v8a/libbad.so: 4096'));
    });

    test('all-aligned APK passes', () {
      final result = checkAppAlignment(
        _zipWithLibAt('lib/arm64-v8a/libok.so', 0x8000),
      );

      expect(result.passed, isTrue);
      expect(formatAppReport(result), contains('16 KB ready'));
    });

    test('AAB with a misaligned base/lib library fails like an APK', () {
      final result = checkAppAlignment(
        _zip([_deflated('base/lib/arm64-v8a/libbad.so', _misaligned)]),
      );

      expect(result.failures.single, contains('libbad.so: 4096'));
    });

    test('all-aligned AAB passes', () {
      final result = checkAppAlignment(
        _zipWithLibAt('base/lib/x86_64/libok.so', 0x8000),
      );

      expect(result.passed, isTrue);
    });

    test(
      'reports the smallest PT_LOAD alignment and every failing library',
      () {
        final result = checkAppAlignment(
          _zip([
            _deflated('lib/arm64-v8a/liba.so', _elf([0x10000, 0x1000, 0x4000])),
            _deflated('lib/x86_64/libb.so', _misaligned),
          ]),
        );

        expect(result.failures, hasLength(2));
        expect(result.failures.first, contains('liba.so: 4096'));
      },
    );

    test('32-bit ABIs are not judged', () {
      final result = checkAppAlignment(
        _zip([
          _deflated('lib/armeabi-v7a/libold.so', _misaligned),
          _deflated('lib/x86/libold.so', _misaligned),
        ]),
      );

      expect(result.passed, isTrue);
    });

    test('an app with no native libraries passes and says so', () {
      final result = checkAppAlignment(
        _zip([
          _stored('a.txt', [1]),
        ]),
      );

      expect(result.passed, isTrue);
      expect(formatAppReport(result), contains('No native libraries'));
    });

    test('a library that is not an ELF is reported unreadable', () {
      final result = checkAppAlignment(
        _zip([
          _deflated(_arm, [1, 2, 3]),
        ]),
      );

      expect(result.failures.single, contains('libbad.so: unreadable'));
    });
  });

  group('zip alignment of uncompressed libraries', () {
    test('an aligned ELF stored at a non-16 KB offset fails', () {
      final result = checkAppAlignment(_zipWithLibAt(_arm, 0x8000 + 0x1000));

      expect(result.passed, isFalse);
      expect(
        result.failures.single,
        contains('libbad.so: not 16 KB zip-aligned'),
      );
    });

    test('an aligned ELF stored at a 16 KB offset passes', () {
      expect(checkAppAlignment(_zipWithLibAt(_arm, 0x8000)).passed, isTrue);
    });

    test('a compressed entry at a non-16 KB offset is exempt', () {
      final bytes = _zipWithLibAt(_arm, 0x8000 + 0x1000, stored: false);

      expect(checkAppAlignment(bytes).passed, isTrue);
    });
  });

  test('the report quotes Google\'s rule and links its page', () {
    final report = formatAppReport(checkAppAlignment(_zip([])));

    expect(report, contains('https://developer.android.com/16kb-page-size'));
    for (final quote in googleRuleQuotes) {
      expect(report, contains(quote));
    }
  });

  group('check-app command', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('check_app_'));
    tearDown(() {
      exitCode = 0;
      dir.deleteSync(recursive: true);
    });

    Future<int> run(List<String> args) async {
      exitCode = 0;
      final runner = CommandRunner<void>('flutter_ready', 'test')
        ..addCommand(CheckCommand());
      await runner.run(['check-app', ...args]);
      return exitCode;
    }

    String write(String name, List<int> bytes) =>
        (File('${dir.path}/$name')..writeAsBytesSync(bytes)).path;

    test('exits 1 for a misaligned APK and 0 for an aligned one', () async {
      final bad = write('bad.apk', _zip([_deflated(_arm, _misaligned)]));
      final good = write('good.apk', _zipWithLibAt(_arm, 0x8000));

      expect(await run([bad]), 1);
      expect(await run([good]), 0);
    });

    test(
      'exits 2 for a missing file, a non-zip and a wrong extension',
      () async {
        expect(await run(['${dir.path}/none.apk']), 2);
        expect(
          await run([
            write('junk.apk', [1, 2, 3]),
          ]),
          2,
        );
        expect(
          await run([
            write('app.ipa', [1, 2, 3]),
          ]),
          2,
        );
      },
    );

    test('without a path it is a usage error', () {
      expect(run([]), throwsA(isA<UsageException>()));
    });
  });
}
