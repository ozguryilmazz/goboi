import 'package:goboi_core/goboi_core.dart';
import 'package:test/test.dart';

void main() {
  group('Elmas kuralları', () {
    test('varsayılan puanlar 10 soru, toplam 100, hepsi çift', () {
      expect(defaultSetPoints, hasLength(10));
      expect(defaultSetPoints.reduce((a, b) => a + b), 100);
      expect(defaultSetPoints.every((p) => p.isEven), isTrue);
    });

    test('ilk denemede doğru tam puan verir', () {
      final q = QuestionProgress.start(points: 18, correctIndex: 2).pick(2);
      expect(q.isFinished, isTrue);
      expect(q.earned, 18);
    });

    test('ikinci denemede doğru yarım puan verir', () {
      final q = QuestionProgress.start(points: 18, correctIndex: 2).pick(0).pick(2);
      expect(q.isFinished, isTrue);
      expect(q.earned, 9);
    });

    test('iki yanlış 0 verir ve sebep sorulmadan bitmez', () {
      final q = QuestionProgress.start(points: 10, correctIndex: 3).pick(0).pick(1);
      expect(q.isAnswered, isTrue);
      expect(q.needsWrongReason, isTrue);
      expect(q.isFinished, isFalse);
      expect(q.earned, 0);

      final withReason = q.giveWrongReason('yanlis-okudum');
      expect(withReason.isFinished, isTrue);
      expect(withReason.earned, wrongReasonBonus);
    });

    test('cevaplanmış soru tekrar cevaplanamaz', () {
      final q = QuestionProgress.start(points: 4, correctIndex: 0).pick(0);
      expect(() => q.pick(1), throwsStateError);
    });

    test('aynı yanlış şık iki kez seçilemez', () {
      final q = QuestionProgress.start(points: 4, correctIndex: 0).pick(1);
      expect(() => q.pick(1), throwsStateError);
    });

    test('doğru cevapta sebep sorulmaz', () {
      final q = QuestionProgress.start(points: 4, correctIndex: 0).pick(0);
      expect(() => q.giveWrongReason('x'), throwsStateError);
    });
  });

  group('Günlük seri', () {
    final d1 = DateTime(2026, 12, 1, 20);

    test('ardışık günler seriyi uzatır, aynı gün değiştirmez', () {
      var s = StreakState.empty.solvedOn(d1);
      s = s.solvedOn(DateTime(2026, 12, 1, 22));
      expect(s.length, 1);
      s = s.solvedOn(DateTime(2026, 12, 2, 8));
      expect(s.length, 2);
    });

    test('boş geçen gün seriyi bozar', () {
      final s = StreakState.empty.solvedOn(d1).solvedOn(DateTime(2026, 12, 3));
      expect(s.length, 1);
    });

    test('çözülecek soru olmayan gün seriyi dondurur', () {
      final s = StreakState.empty
          .solvedOn(d1)
          .solvedOn(DateTime(2026, 12, 3), frozenDays: (d) => d == DateTime(2026, 12, 2));
      expect(s.length, 2);
    });

    test('3. günde 5 elmas bonus', () {
      var s = StreakState.empty;
      for (var i = 0; i < 3; i++) {
        s = s.solvedOn(DateTime(2026, 12, 1 + i));
      }
      expect(s.length, 3);
      expect(s.bonus, 5);
    });

    test('ay sonu geçişi', () {
      final s = StreakState.empty.solvedOn(DateTime(2026, 11, 30)).solvedOn(DateTime(2026, 12, 1));
      expect(s.length, 2);
    });
  });

  group('Efektli metin', () {
    test('JSON gidiş-dönüş', () {
      const text = EffectText([
        RichSegment('...hangisi '),
        RichSegment('olmamalıdır',
            bold: true,
            color: '#E53935',
            effects: [
              Effect(TextEffectType.shake, speed: EffectSpeed.fast),
              Effect(TextEffectType.pulse),
            ]),
        RichSegment('?'),
      ]);
      final back = EffectText.fromJson(text.toJson());
      expect(back.plain, '...hangisi olmamalıdır?');
      expect(back.segments[1].bold, isTrue);
      expect(back.segments[1].effects, text.segments[1].effects);
      expect(back.segments[0].isPlain, isTrue);
    });
  });
}
