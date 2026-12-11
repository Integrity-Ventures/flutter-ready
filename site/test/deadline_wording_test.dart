import 'package:site/components/deadlines_panel.dart';
import 'package:site/components/headline_panel.dart';
import 'package:site/data/models.dart';
import 'package:test/test.dart';

Deadline _d(String id, String title, String? date, {String? extended}) =>
    Deadline(id: id, title: title, date: date, extendedDate: extended, source: 's', check: 'c');

final _deadlines = [
  _d('cocoapods-readonly', 'CocoaPods registry goes read-only', '2026-12-02'),
  _d('play-target-api-36', 'Target API 36', '2026-08-31', extended: '2026-11-01'),
  _d('play-16kb-alignment', 'Native .so libraries must be 16 KB page-aligned', '2027-02-01'),
];
final _today = DateTime.utc(2026, 12, 11);
final _futureTense = RegExp(r'goes read-only|going read-only|before CocoaPods|will be|by 2 Dec|due 2 Dec');

void main() {
  test('formatDeadlineDate writes 1 Feb 2027', () {
    expect(formatDeadlineDate('2027-02-01'), '1 Feb 2027');
  });

  group('headlineSentence', () {
    String headline(List<Deadline> d, DateTime t) =>
        headlineSentence(blockedCount: 3, totalPlugins: 100, deadlines: d, today: t);

    test('names the next upcoming deadline, not the passed one', () {
      final text = headline(_deadlines, _today);
      expect(text, contains('16 KB'));
      expect(text, contains('1 Feb 2027'));
      expect(text, isNot(contains('2 Dec 2026')));
      expect(text, isNot(contains(_futureTense)));
    });

    test('when every deadline has passed it says so', () {
      final text = headline(_deadlines, DateTime.utc(2027, 3, 1));
      expect(text, contains('passed'));
      expect(text, isNot(contains('2027')));
    });

    test('two deadlines on one date resolve in a fixed order', () {
      final tied = [_d('b', 'Bravo', '2027-03-01'), _d('a', 'Alpha', '2027-03-01')];
      expect(nextDeadline(tied, _today)!.id, 'a');
    });

    test('no blocked plugins gives a plain sentence', () {
      final text = headlineSentence(blockedCount: 0, totalPlugins: 5, deadlines: _deadlines, today: _today);
      expect(text, contains('No plugin'));
    });
  });

  group('CocoaPods wording', () {
    test('past tense once the date has passed', () {
      expect(swiftPmColumnHeader(_deadlines, _today), 'SwiftPM (CocoaPods read-only since 2 Dec 2026)');
      expect(cocoaPodsQuestionClause(_deadlines, _today), isNot(contains(_futureTense)));
    });

    test('before the date it is still upcoming', () {
      final early = DateTime.utc(2026, 11, 1);
      expect(swiftPmColumnHeader(_deadlines, early), 'SwiftPM (CocoaPods read-only 2 Dec 2026)');
      expect(cocoaPodsQuestionClause(_deadlines, early), contains('going read-only'));
    });

    test('on the deadline day it counts as passed, never both', () {
      final day = DateTime.utc(2026, 12, 2);
      expect(cocoaPodsReadOnlyHasPassed(_deadlines, day), isTrue);
      expect(nextDeadline(_deadlines, day)!.id, 'play-16kb-alignment');
    });
  });
}
