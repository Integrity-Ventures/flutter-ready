import 'dart:convert';
import 'dart:io';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:path/path.dart' as p;

import '../constants/theme.dart';
import '../data/models.dart';

/// The deadlines this board covers, read from `data/deadlines.json` (SPEC §1,
/// open decision 6: deadlines are listed as data so a new season's deadlines
/// can be added without code changes).
class DeadlinesPanel extends StatelessComponent {
  const DeadlinesPanel({required this.deadlines, this.sourceUrls, super.key});

  final List<Deadline> deadlines;

  /// Public source URL per deadline id; read from `data/deadlines.json`
  /// (`sourceUrl`) when null.
  final Map<String, String>? sourceUrls;

  @override
  Component build(BuildContext context) {
    final urls = sourceUrls ?? readSourceUrls();
    return section(classes: 'deadlines-panel', [
      h2([.text('The deadlines')]),
      ul([for (final deadline in deadlines) _item(deadline, urls[deadline.id])]),
    ]);
  }

  Component _item(Deadline deadline, String? url) {
    final when = _when(deadline);
    return li([
      .text('${deadline.title} — $when. '),
      span(classes: 'source', [
        .text('Source: '),
        if (url != null)
          a(href: url, target: .blank, attributes: {'rel': 'noopener noreferrer'}, [.text(deadline.source)])
        else
          .text(deadline.source),
      ]),
    ]);
  }

  String _when(Deadline deadline) {
    final date = deadline.date;
    if (date == null) return 'date not settled';
    final extended = deadline.extendedDate;
    if (extended == null) return formatDeadlineDate(date);
    return '${formatDeadlineDate(date)}, extended to ${formatDeadlineDate(extended)}';
  }

  @css
  static List<StyleRule> get styles => [
    css('.deadlines-panel', [
      css('&').styles(
        maxWidth: 48.rem,
        margin: .symmetric(horizontal: .auto),
      ),
      css('h2').styles(fontSize: 1.1.rem),
      css('li').styles(margin: .only(bottom: 0.5.em)),
      css('.source').styles(color: textMuted, fontSize: 0.85.rem),
    ]),
  ];
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// `2027-02-01` -> `1 Feb 2027`.
String formatDeadlineDate(String iso) {
  final d = DateTime.parse(iso);
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

File get _deadlinesFile => File(p.join(Directory.current.path, '..', 'data', 'deadlines.json'));

List<Map<String, dynamic>> _rawDeadlines() {
  final json = jsonDecode(_deadlinesFile.readAsStringSync()) as Map<String, dynamic>;
  return [for (final d in json['deadlines'] as List) d as Map<String, dynamic>];
}

/// The deadlines straight from `data/deadlines.json`, for pages that are not
/// handed the list.
List<Deadline> readDeadlines() => [for (final d in _rawDeadlines()) Deadline.fromJson(d)];

/// Deadline id -> public source URL, from the `sourceUrl` field.
Map<String, String> readSourceUrls() => {
  for (final d in _rawDeadlines())
    if (d['sourceUrl'] is String) d['id'] as String: d['sourceUrl'] as String,
};
