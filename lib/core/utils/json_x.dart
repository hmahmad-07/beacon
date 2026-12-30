import 'package:intl/intl.dart';

/// Safe reading of a JSON object from the unified backend. A missing or
/// unexpected value gives an empty result instead of an exception.
extension type const J(Map<String, dynamic> raw) {
  static J of(Object? value) => J(value is Map ? Map<String, dynamic>.from(value) : const {});

  bool get isEmpty => raw.isEmpty;
  bool has(String key) => raw[key] != null;

  /// Text, or null when missing or blank.
  String? s(String key) {
    final text = raw[key]?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  num? n(String key) {
    final value = raw[key];
    return value is num ? value : num.tryParse('${value ?? ''}');
  }

  int i(String key) => n(key)?.round() ?? 0;
  bool b(String key) => raw[key] == true;
  J j(String key) => J.of(raw[key]);

  List<J> l(String key) {
    final value = raw[key];
    return value is List ? [for (final x in value) J.of(x)] : const [];
  }

  List<String> strings(String key) {
    final value = raw[key];
    return value is List
        ? [
            for (final x in value)
              if (x != null) '$x',
          ]
        : const [];
  }
}

final _money = NumberFormat('#,##0');
final _rate = NumberFormat('#,##0.##');

/// 12345.6 -> "12,346"
String money(num? value) => _money.format(value ?? 0);

/// 1299.5 -> "1,299.5"
String rate(num? value) => _rate.format(value ?? 0);

/// 11100 -> "3h 05m"; null -> "–"
String duration(num? seconds) {
  if (seconds == null) return '–';
  final total = seconds.round();
  final h = total ~/ 3600, m = (total % 3600) ~/ 60;
  if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
  return m > 0 ? '${m}m' : '${total}s';
}

/// Time at a shop: 106 -> "1m 46s"
String stayText(num? seconds) {
  if (seconds == null) return '–';
  final total = seconds.round();
  if (total >= 3600) return duration(total);
  return '${total ~/ 60}m ${(total % 60).toString().padLeft(2, '0')}s';
}

String bytes(num? value) {
  if (value == null) return '–';
  var size = value.toDouble();
  for (final unit in ['B', 'KB', 'MB', 'GB']) {
    if (size < 1024) {
      return '${size.toStringAsFixed(unit == 'B' || unit == 'KB' ? 0 : 1)} $unit';
    }
    size /= 1024;
  }
  return '${size.toStringAsFixed(1)} TB';
}

/// A server time in Pakistan time, whatever the phone's own time zone is.
String when(String? iso, [String pattern = 'd MMM, hh:mm a']) {
  final time = iso == null ? null : DateTime.tryParse(iso);
  if (time == null) return '–';
  return DateFormat(pattern).format(time.toUtc().add(const Duration(hours: 5)));
}

/// A plain date ("2026-12-30") as text.
String dayText(String? iso, [String pattern = 'EEE, d MMM yyyy']) {
  final day = iso == null ? null : DateTime.tryParse(iso);
  return day == null ? '–' : DateFormat(pattern).format(day);
}

String isoDay(DateTime day) => DateFormat('yyyy-MM-dd').format(day);
String isoMonth(DateTime day) => DateFormat('yyyy-MM').format(day);

/// Today in Pakistan, where the work happens.
DateTime pkToday() {
  final now = DateTime.now().toUtc().add(const Duration(hours: 5));
  return DateTime(now.year, now.month, now.day);
}

/// "HAMZA tariq" -> "Hamza Tariq"
String titleCase(String text) => text
    .trim()
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
    .join(' ');
