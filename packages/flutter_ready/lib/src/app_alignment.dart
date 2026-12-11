import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'readiness/elf_alignment_check.dart';

/// Google's page-size guidance, which this check enforces.
const googleRuleUrl = 'https://developer.android.com/16kb-page-size';

/// Quoted verbatim from [googleRuleUrl].
const googleRuleQuotes = [
  'all apps targeting Android 15 (API level 35) and higher must support '
      '16 KB memory page sizes on 64-bit devices',
  '16 KB devices require apps that ship with uncompressed shared libraries '
      'to align them on a 16 KB zip-aligned boundary.',
];

/// Only 64-bit ABIs are judged; Play's rule covers 64-bit devices.
const _judgedAbis = {'arm64-v8a', 'x86_64'};

/// `lib/<abi>/x.so` in an APK, `<module>/lib/<abi>/x.so` in an AAB.
final _nativeLibrary = RegExp(r'^(?:[^/]+/)?lib/([^/]+)/[^/]+\.so$');

const _storedMethod = 0;
const _localHeaderFixedSize = 30;

/// What [checkAppAlignment] found in a built app.
class AppAlignmentResult {
  const AppAlignmentResult({
    required this.libraryCount,
    required this.judgedCount,
    required this.failures,
  });

  /// Every native library found, in any ABI.
  final int libraryCount;

  /// The 64-bit libraries that were checked.
  final int judgedCount;

  /// One line per failing library, e.g. `lib/arm64-v8a/libfoo.so: 4096`.
  final List<String> failures;

  bool get passed => failures.isEmpty;
}

/// Checks the native libraries of an APK or AAB given as zip [bytes].
/// Throws [ArchiveException] or [FormatException] when it is not a zip.
AppAlignmentResult checkAppAlignment(List<int> bytes) {
  _requireZipEnd(bytes);
  final decoder = ZipDecoder();
  final archive = decoder.decodeBytes(bytes);
  final headers = {
    for (final header in decoder.directory.fileHeaders) header.filename: header,
  };
  final failures = <String>[];
  var libraries = 0;
  var judged = 0;
  for (final file in archive.files) {
    final abi = _nativeLibrary.firstMatch(file.name)?[1];
    if (abi == null || !file.isFile) continue;
    libraries++;
    if (!_judgedAbis.contains(abi)) continue;
    judged++;
    final failure = _libraryFailure(file, headers[file.name]!, bytes);
    if (failure != null) failures.add(failure);
  }
  return AppAlignmentResult(
    libraryCount: libraries,
    judgedCount: judged,
    failures: failures,
  );
}

/// A zip ends with an end-of-central-directory record (`PK\x05\x06`) within
/// its last 22 + 65535 bytes; without one it is not a zip (or is truncated).
void _requireZipEnd(List<int> bytes) {
  final from = bytes.length > 65557 ? bytes.length - 65557 : 0;
  for (var i = bytes.length - 22; i >= from; i--) {
    if (bytes[i] == 0x50 &&
        bytes[i + 1] == 0x4b &&
        bytes[i + 2] == 5 &&
        bytes[i + 3] == 6) {
      return;
    }
  }
  throw const FormatException('not a zip file');
}

String? _libraryFailure(
  ArchiveFile file,
  ZipFileHeader header,
  List<int> zipBytes,
) {
  try {
    final elf = checkSoAlignment(file.name, file.content as List<int>);
    if (!elf.aligned) {
      final alignment = elf.minLoadSegmentAlignment!;
      return '${file.name}: $alignment (${alignment ~/ 1024} KB)';
    }
    if (header.compressionMethod != _storedMethod) return null;
    final offset = _dataOffset(header, zipBytes);
    if (offset % requiredLoadSegmentAlignment == 0) return null;
    return '${file.name}: not 16 KB zip-aligned '
        '(stored uncompressed at offset $offset)';
  } catch (_) {
    return '${file.name}: unreadable (not a valid ELF file)';
  }
}

/// Where an entry's data starts: its local header offset + 30 + name length
/// + extra length (the lengths are read from the local header itself).
int _dataOffset(ZipFileHeader header, List<int> zipBytes) {
  final start = header.localHeaderOffset;
  final local = ByteData.sublistView(
    Uint8List.fromList(zipBytes.sublist(start, start + _localHeaderFixedSize)),
  );
  final nameLength = local.getUint16(26, Endian.little);
  final extraLength = local.getUint16(28, Endian.little);
  return start + _localHeaderFixedSize + nameLength + extraLength;
}

/// The report text printed for [result].
String formatAppReport(AppAlignmentResult result) {
  final lines = <String>[];
  if (result.libraryCount == 0) {
    lines.add('No native libraries to check.');
  } else if (result.passed) {
    lines.add(
      '16 KB ready: all ${result.judgedCount} 64-bit native '
      'libraries are aligned.',
    );
  } else {
    lines
      ..add(
        'Not 16 KB ready: ${result.failures.length} native '
        'librar${result.failures.length == 1 ? 'y' : 'ies'} failed:',
      )
      ..addAll(result.failures.map((f) => '  $f'));
  }
  lines
    ..add('')
    ..add("Google's rule ($googleRuleUrl):")
    ..addAll(googleRuleQuotes.map((q) => '  "$q"'));
  return lines.join('\n');
}
