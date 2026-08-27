import 'package:cloudspire_charge/core/day_key.dart';
import 'package:cloudspire_charge/data/models.dart';
import 'package:cloudspire_charge/data/oracle_catalog.dart';
import 'package:cloudspire_charge/data/trial_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('day keys round-trip', () {
    final DateTime date = DateTime(2026, 8, 5);
    expect(DayKey.of(date), '2026-08-05');
    expect(DayKey.parse('2026-08-05'), date);
  });

  test('trial ids are unique', () {
    final Set<String> ids = TrialCatalog.all
        .map((TrialTemplate t) => t.id)
        .toSet();
    expect(ids.length, TrialCatalog.all.length);
  });

  test('oracle reading is stable for a given day', () {
    final DateTime date = DateTime(2026, 8, 5);
    expect(
      OracleCatalog.readingFor(date).cardName,
      OracleCatalog.readingFor(date).cardName,
    );
    expect(OracleCatalog.readingFor(date).luckyNumber, inInclusiveRange(1, 49));
    expect(OracleCatalog.readingFor(date).energy, inInclusiveRange(35, 100));
  });

  test('every oracle card names a favored trial category', () {
    for (final OracleCard card in OracleCatalog.cards) {
      expect(card.favor, isNotNull);
    }
    final Set<TrialCategory> covered = OracleCatalog.cards
        .map((OracleCard c) => c.favor)
        .toSet();
    expect(covered, TrialCategory.values.toSet());
  });

  test('oracle favor is part of the daily reading', () {
    final DateTime date = DateTime(2026, 8, 5);
    final OracleReading reading = OracleCatalog.readingFor(date);
    expect(reading.favoredCategory, isA<TrialCategory>());
    expect(reading.favorLine, contains(reading.favoredCategory.label));
  });

  test('week start lands on Monday', () {
    expect(DayKey.weekStart(DateTime(2026, 8, 27)), DateTime(2026, 8, 24));
    expect(DayKey.weekKey(DateTime(2026, 8, 27)), '2026-08-24');
  });

  test('echo trial round-trips in a day record', () {
    final DayRecord record = DayRecord(
      date: '2026-08-27',
      echoTemplateId: 'body_steps_5000',
      echoDone: true,
      echoReward: 7,
    );
    final DayRecord restored = DayRecord.fromJson(record.toJson());
    expect(restored.echoTemplateId, 'body_steps_5000');
    expect(restored.echoDone, isTrue);
    expect(restored.echoReward, 7);
    expect(restored.allTrialsDone, isFalse);
  });
}
