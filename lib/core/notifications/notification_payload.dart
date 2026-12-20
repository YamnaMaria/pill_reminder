import 'dart:convert';

/// Structured payload attached to every local notification for routing and
/// background isolate action handling.
class NotificationPayload {
  const NotificationPayload({
    required this.type,
    this.medicineId,
    this.blockId,
    this.slotIndex,
    this.dayOffset,
    this.dayKey,
    this.amountMl,
    this.title,
    this.isCritical = false,
  });

  /// One of: 'pill', 'pill_followup', 'water', 'bmi_checkin',
  /// 'engagement', 'low_stock', 'missed_summary', 'daily_overview', 'test'.
  final String type;
  final String? medicineId;
  final int? blockId;
  final int? slotIndex;
  final int? dayOffset;
  final String? dayKey;
  final int? amountMl;
  final String? title;
  final bool isCritical;

  String encode() => jsonEncode({
        'type': type,
        if (medicineId != null) 'medicineId': medicineId,
        if (blockId != null) 'blockId': blockId,
        if (slotIndex != null) 'slotIndex': slotIndex,
        if (dayOffset != null) 'dayOffset': dayOffset,
        if (dayKey != null) 'dayKey': dayKey,
        if (amountMl != null) 'amountMl': amountMl,
        if (title != null) 'title': title,
        if (isCritical) 'isCritical': true,
      });

  static NotificationPayload? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return null;
      return NotificationPayload(
        type: map['type']?.toString() ?? 'engagement',
        medicineId: map['medicineId']?.toString(),
        blockId: (map['blockId'] as num?)?.toInt(),
        slotIndex: (map['slotIndex'] as num?)?.toInt(),
        dayOffset: (map['dayOffset'] as num?)?.toInt(),
        dayKey: map['dayKey']?.toString(),
        amountMl: (map['amountMl'] as num?)?.toInt(),
        title: map['title']?.toString(),
        isCritical: map['isCritical'] == true,
      );
    } catch (_) {
      return null;
    }
  }
}
