/// Shared formatting for hydration values across Home, Water and Insights.
class WaterFormat {
  WaterFormat._();

  static String number(num value, {int decimals = 1}) {
    if (!value.isFinite) return '0';
    final safe = value.abs() < 0.0000001 ? 0.0 : value.toDouble();
    return safe
        .toStringAsFixed(decimals)
        .replaceFirst(RegExp(r'\.0+$'), '')
        .replaceFirst(RegExp(r'(\.\d*?)0+$'), r'$1');
  }

  static String glasses(num value) =>
      '${number(value)} ${value == 1 ? 'glass' : 'glasses'}';

  static String milliliters(num value) => '${value.round()} ml';
}
