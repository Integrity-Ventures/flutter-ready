import 'dart:typed_data';

import 'package:archive/archive.dart';

Archive _decodePackageArchive(List<int> archiveBytes) {
  final tarBytes = _decodeGZipMember(archiveBytes);
  return TarDecoder().decodeBytes(tarBytes);
}

/// Decodes the first gzip member in [archiveBytes], tolerating trailing
/// zero-byte padding after it (pub.dev serves some archives padded with
/// zeros up to a tar record boundary, which dart:io's ZLibDecoder otherwise
/// rejects with "Filter error, bad data"). Trailing bytes that are not all
/// zero, or a member that never completes, still throw.
Uint8List _decodeGZipMember(List<int> archiveBytes) {
  final bytes = Uint8List.fromList(archiveBytes);

  Uint8List? tryDecodePrefix(int length) {
    final input = InputMemoryStream(bytes.sublist(0, length));
    final output = OutputMemoryStream();
    final complete = GZipDecoder().decodeStream(input, output);
    return complete ? output.getBytes() : null;
  }

  try {
    final wholeInput = tryDecodePrefix(bytes.length);
    if (wholeInput != null) return wholeInput;
  } on FormatException {
    // Extra trailing bytes after a complete member: find where the member
    // actually ends below, via a search over prefix lengths.
  }

  // Zero padding after the member: the member's own trailer (CRC32 + size)
  // may end in zero bytes too, so the member ends within a few bytes of the
  // last non-zero byte. Try those few prefix lengths.
  var lastNonZero = bytes.length - 1;
  while (lastNonZero >= 0 && bytes[lastNonZero] == 0) {
    lastNonZero--;
  }
  final firstCandidate = lastNonZero + 1;
  final lastCandidate = (firstCandidate + 8).clamp(0, bytes.length);
  for (var length = firstCandidate; length <= lastCandidate; length++) {
    try {
      final decoded = tryDecodePrefix(length);
      if (decoded != null) return decoded;
    } on FormatException {
      // Not the member's end; try the next length.
    }
  }
  throw const FormatException('Truncated gzip archive');
}

/// The entry paths inside a pub.dev package archive (a gzip-compressed tar),
/// without extracting any file contents.
List<String> listArchiveEntryPaths(List<int> archiveBytes) {
  return _decodePackageArchive(archiveBytes).files
      .map((file) => file.name)
      .toList();
}

/// The contents of every entry inside a pub.dev package archive whose path
/// satisfies [predicate], keyed by entry path.
Map<String, List<int>> extractArchiveEntries(
  List<int> archiveBytes,
  bool Function(String path) predicate,
) {
  final archive = _decodePackageArchive(archiveBytes);
  return {
    for (final file in archive.files)
      if (predicate(file.name)) file.name: file.content as List<int>,
  };
}
