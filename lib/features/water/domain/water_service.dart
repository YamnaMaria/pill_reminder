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
}
