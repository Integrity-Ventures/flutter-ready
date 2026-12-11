import 'dart:io';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../data/board.dart';
import '../data/models.dart';
import 'blocked_list.dart';
import 'cli_box.dart';
import 'count_tiles.dart';
import 'deadlines_panel.dart';

/// The headline block above the table (SPEC: "showcase the Reds on top"):
/// one tile per board category, then the blocked names (SPEC: the first
/// screen shows name+question, headline, tiles — nothing else — so the
/// blocked-names list moves below the tiles). The headline sentence itself
/// now lives in the page hero (the "one hero, not two" rework), so this
/// panel only holds what follows it. [CliBox] sits right after the tiles
/// (owner request 2026-09-29) so it never pushes them down.
class HeadlinePanel extends StatelessComponent {
  const HeadlinePanel({required this.blocked, required this.counts, super.key});

  final List<PluginEntry> blocked;
  final BoardCounts counts;

  @override
  Component build(BuildContext context) {
    return section(classes: 'headline-panel', [
      CountTiles(counts: counts),
      const CliBox(),
      if (blocked.isNotEmpty) BlockedList(blocked: blocked),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.headline-panel', [
      css('&').styles(
        maxWidth: 56.rem,
        margin: .symmetric(horizontal: .auto),
        textAlign: .center,
      ),
    ]),
  ];
}

/// The snapshot date: `SNAPSHOT_DATE` (yyyy-mm-dd) when set, else today.
DateTime snapshotDate() {
  final fixed = Platform.environment['SNAPSHOT_DATE'];
  if (fixed != null) return DateTime.parse(fixed);
  final now = DateTime.now().toUtc();
  return DateTime.utc(now.year, now.month, now.day);
}

/// The date a deadline bites: the extension when there is one.
DateTime? _effectiveDate(Deadline d) {
  final iso = d.extendedDate ?? d.date;
  return iso == null ? null : DateTime.parse(iso);
}

/// The earliest deadline still to come (after [today]); ties go by id.
Deadline? nextDeadline(List<Deadline> deadlines, DateTime today) {
  final upcoming = [
    for (final d in deadlines)
      if (_effectiveDate(d) case final date? when date.isAfter(today)) d,
  ]..sort((x, y) {
      final byDate = _effectiveDate(x)!.compareTo(_effectiveDate(y)!);
      return byDate != 0 ? byDate : x.id.compareTo(y.id);
    });
  return upcoming.firstOrNull;
}

/// The board's headline, worded from the deadlines and the snapshot date.
String headlineSentence({
  required int blockedCount,
  required int totalPlugins,
  required List<Deadline> deadlines,
  required DateTime today,
}) {
  if (blockedCount == 0) {
    return 'No plugin among the $totalPlugins most-downloaded iOS plugins checked here blocks iOS apps today.';
  }
  final count = '$blockedCount of the $totalPlugins most-downloaded iOS plugins checked here still block iOS apps';
  final next = nextDeadline(deadlines, today);
  if (next == null) return '$count. Every known deadline has passed.';
  return '$count. Next deadline: ${next.title}, ${formatDeadlineDate(next.extendedDate ?? next.date!)}.';
}

Deadline? _cocoaPods(List<Deadline> deadlines) => deadlines.where((d) => d.id == 'cocoapods-readonly').firstOrNull;

/// Is the CocoaPods read-only date on or before [today]?
bool cocoaPodsReadOnlyHasPassed(List<Deadline> deadlines, DateTime today) {
  final date = _cocoaPods(deadlines)?.date;
  return date != null && !DateTime.parse(date).isAfter(today);
}

String _cocoaPodsDate(List<Deadline> deadlines) => formatDeadlineDate(_cocoaPods(deadlines)!.date!);

/// Table column header for the SwiftPM check.
String swiftPmColumnHeader(List<Deadline> deadlines, DateTime today) {
  final when = _cocoaPodsDate(deadlines);
  return cocoaPodsReadOnlyHasPassed(deadlines, today)
      ? 'SwiftPM (CocoaPods read-only since $when)'
      : 'SwiftPM (CocoaPods read-only $when)';
}

/// "Is X ready for ...?" question on a plugin page and the site description.
String cocoaPodsQuestionClause(List<Deadline> deadlines, DateTime today) =>
    cocoaPodsReadOnlyHasPassed(deadlines, today) ? 'CocoaPods now being read-only' : 'CocoaPods going read-only';
