/// Günlük seri kuralları (proje dokümanı, "Motivasyon"):
/// - O gün en az 1 soru çözülürse seri devam eder.
/// - Çözülecek soru kalmadığı günler seriyi bozmaz, seri donar.
/// - 3, 7, 14 ve 30. günlerde bonus elmas verilir.
library;

const Map<int, int> streakBonuses = {3: 5, 7: 10, 14: 20, 30: 40};

/// Tarihleri gün olarak karşılaştırmak için saat bilgisini atar.
DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

class StreakState {
  const StreakState({required this.length, required this.lastActiveDay});

  static const empty = StreakState(length: 0, lastActiveDay: null);

  final int length;
  final DateTime? lastActiveDay;

  /// [day] günü soru çözüldüğünde yeni seri.
  ///
  /// [frozenDays], aradaki günlerden hangilerinde çözülecek soru olmadığını
  /// söyler; o günler seriyi bozmaz.
  StreakState solvedOn(DateTime day, {bool Function(DateTime day)? frozenDays}) {
    final today = dayOf(day);
    final last = lastActiveDay;
    if (last == null) return StreakState(length: 1, lastActiveDay: today);
    if (!today.isAfter(last)) return this; // aynı gün ya da geçmiş: değişmez

    var gap = DateTime(last.year, last.month, last.day + 1);
    while (gap.isBefore(today)) {
      if (frozenDays == null || !frozenDays(gap)) {
        return StreakState(length: 1, lastActiveDay: today); // seri bozuldu
      }
      gap = DateTime(gap.year, gap.month, gap.day + 1);
    }
    return StreakState(length: length + 1, lastActiveDay: today);
  }

  /// Bu seri uzunluğuna yeni ulaşıldıysa verilecek bonus, yoksa 0.
  int get bonus => streakBonuses[length] ?? 0;
}
