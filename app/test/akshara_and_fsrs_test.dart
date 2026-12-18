import 'package:akshara_telugu/core/fsrs/fsrs_engine.dart';
import 'package:akshara_telugu/core/telugu/akshara_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AksharaUtils.tokenize', () {
    test('splits simple Grade 1 Telugu words into single Akshara cells', () {
      expect(AksharaUtils.tokenize('పడవ'), ['ప', 'డ', 'వ']);
      expect(AksharaUtils.tokenize('పనస'), ['ప', 'న', 'స']);
      expect(AksharaUtils.hasGunintamOrOttu('పడవ'), isFalse);
    });

    test('keeps Gunintalu and Ottulu conjuncts intact as single cells', () {
      expect(AksharaUtils.tokenize('తెలుగు'), ['తె', 'లు', 'గు']);
      expect(AksharaUtils.tokenize('అమ్మ'), ['అ', 'మ్మ']);
      expect(AksharaUtils.tokenize('విద్యార్థి'), ['వి', 'ద్యా', 'ర్థి']);
      expect(AksharaUtils.tokenize('లక్ష్మి'), ['ల', 'క్ష్మి']);
      expect(AksharaUtils.tokenize('దండ'), ['దం', 'డ']);
      expect(AksharaUtils.tokenize('రాష్ట్రం'), ['రా', 'ష్ట్రం']);
      expect(AksharaUtils.hasGunintamOrOttu('తెలుగు'), isTrue);
      expect(AksharaUtils.hasGunintamOrOttu('అమ్మ'), isTrue);
    });
  });

  group('FsrsEngine', () {
    test('schedules increasing intervals for Good/Easy and shorter for Again', () {
      final t0 = DateTime.utc(2026, 12, 18, 12, 0);
      final newCard = FsrsCard(
        itemId: 'glyph_ప',
        itemType: 'glyph',
        dueAt: t0,
      );

      final afterGood = FsrsEngine.review(newCard, FsrsRating.good, now: t0);
      expect(afterGood.state, FsrsCardState.review);
      expect(afterGood.stability, greaterThan(1.0));
      expect(afterGood.dueAt.isAfter(t0), isTrue);

      final t1 = afterGood.dueAt;
      final afterSecondGood =
          FsrsEngine.review(afterGood, FsrsRating.good, now: t1);
      expect(afterSecondGood.stability, greaterThan(afterGood.stability));

      final afterLapse =
          FsrsEngine.review(afterSecondGood, FsrsRating.again, now: t1);
      expect(afterLapse.state, FsrsCardState.relearning);
      expect(afterLapse.lapses, 1);
      expect(afterLapse.stability, lessThan(afterSecondGood.stability));
    });
  });
}
