/// Pure hydration calculations shared by the tracker and Insights.
class WaterService {
  const WaterService();

  int entryMillilitres(Map<String, dynamic> entry, {required int glassSizeMl}) {
    final snapshot = entry['mlSnapshot'];
    if (snapshot is num) return snapshot.round();
    final glasses = entry['glasses'];
    if (glasses is num) return (glasses * glassSizeMl).round();
    return (entry['ml'] as num?)?.round() ?? 0;
  }

  int totalMillilitres(
    Iterable<Map<String, dynamic>> entries, {
    required int glassSizeMl,
  }) =>
      entries.fold<int>(
        0,
        (total, entry) =>
            total + entryMillilitres(entry, glassSizeMl: glassSizeMl),
      );

  double entryGlasses(
    Map<String, dynamic> entry, {
    required int glassSizeMl,
  }) {
    // Glasses are an independent tracking unit. Millilitre entries must never
    // be converted using the *current* glass size (that creates decimals and
    // makes changing glass capacity rewrite historical glass totals).
    if (entry['unit'] == 'ml') return 0;
    final glasses = entry['glasses'];
    if (glasses is num) return glasses.toDouble();
    return 0;
  }

  double totalGlasses(
    Iterable<Map<String, dynamic>> entries, {
    required int glassSizeMl,
  }) =>
      entries.fold<double>(
        0,
        (total, entry) =>
            total + entryGlasses(entry, glassSizeMl: glassSizeMl),
      );
}
