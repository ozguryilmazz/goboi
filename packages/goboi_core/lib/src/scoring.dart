/// Elmas kuralları (proje dokümanı, "Soru akışı ve elmas kuralları"):
/// - İlk denemede doğru: tam puan
/// - İkinci denemede doğru: yarım puan
/// - İki deneme de yanlış: 0, doğru cevap gösterilir
/// - İki yanlıştan sonra "neden yanlış" sebebi seçilirse: +1
library;

/// Bir setin varsayılan puanları, kolaydan zora. Toplam 100; hepsi çift
/// olduğundan yarım puan her zaman tam sayıdır.
const List<int> defaultSetPoints = [4, 6, 6, 8, 10, 10, 12, 12, 14, 18];

/// "Neden yanlış yaptın?" sorusuna cevap verildiğinde kazanılan elmas.
const int wrongReasonBonus = 1;

/// Bir soruya verilen cevapların durumu. Değişmez; her adım yeni bir
/// nesne döndürür.
class QuestionProgress {
  const QuestionProgress._({
    required this.points,
    required this.correctIndex,
    required this.picks,
    required this.wrongReasonId,
  });

  /// Henüz cevaplanmamış bir soru.
  factory QuestionProgress.start({required int points, required int correctIndex}) {
    if (points < 0) throw ArgumentError.value(points, 'points', 'negatif olamaz');
    if (correctIndex < 0 || correctIndex > 3) {
      throw RangeError.range(correctIndex, 0, 3, 'correctIndex');
    }
    return QuestionProgress._(
      points: points,
      correctIndex: correctIndex,
      picks: const [],
      wrongReasonId: null,
    );
  }

  final int points;
  final int correctIndex;

  /// Seçilen şıkların sırası (en fazla 2).
  final List<int> picks;

  /// İki yanlıştan sonra seçilen sebebin kimliği.
  final String? wrongReasonId;

  bool get answeredCorrectly => picks.isNotEmpty && picks.last == correctIndex;

  /// Doğru cevap verildi ya da iki hak bitti.
  bool get isAnswered => answeredCorrectly || picks.length >= 2;

  /// İki yanlıştan sonra sebep sorulacak mı?
  bool get needsWrongReason => isAnswered && !answeredCorrectly && wrongReasonId == null;

  /// "Sonraki" butonu açılabilir mi? Sebep alanı açıksa önce o cevaplanır.
  bool get isFinished => isAnswered && !needsWrongReason;

  /// Bu sorudan şu ana kadar kazanılan elmas.
  int get earned {
    if (!isAnswered) return 0;
    if (answeredCorrectly) return picks.length == 1 ? points : points ~/ 2;
    return wrongReasonId == null ? 0 : wrongReasonBonus;
  }

  QuestionProgress pick(int option) {
    if (isAnswered) throw StateError('Soru zaten cevaplandı');
    if (option < 0 || option > 3) throw RangeError.range(option, 0, 3, 'option');
    if (picks.contains(option)) throw StateError('Bu şık zaten denendi');
    return QuestionProgress._(
      points: points,
      correctIndex: correctIndex,
      picks: List.unmodifiable([...picks, option]),
      wrongReasonId: wrongReasonId,
    );
  }

  QuestionProgress giveWrongReason(String reasonId) {
    if (!needsWrongReason) throw StateError('Sebep şu an sorulmuyor');
    return QuestionProgress._(
      points: points,
      correctIndex: correctIndex,
      picks: picks,
      wrongReasonId: reasonId,
    );
  }
}
