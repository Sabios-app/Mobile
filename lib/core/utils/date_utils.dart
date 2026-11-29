class AppDateUtils {
  static const Duration _brasiliaOffset = Duration(hours: -3);

  /// Horário de Brasília representado como DateTime sem fuso.
  static DateTime nowInBrazil() {
    final brt = DateTime.now().toUtc().add(_brasiliaOffset);
    return DateTime(
      brt.year,
      brt.month,
      brt.day,
      brt.hour,
      brt.minute,
      brt.second,
    );
  }

  /// Lê um horário de agenda sem fuso como horário de parede de Brasília.
  static DateTime? parseBrazilWallTime(dynamic raw) {
    if (raw == null) return null;
    final str = raw.toString().trim();
    if (str.isEmpty) return null;
    final parsed = DateTime.tryParse(str);
    if (parsed == null) return null;
    if (str.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(str)) {
      return parseUtcToLocal(str);
    }
    return DateTime(
      parsed.year,
      parsed.month,
      parsed.day,
      parsed.hour,
      parsed.minute,
      parsed.second,
    );
  }

  static String formatTimeOfDay(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  static String formatBrazilIso(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}T${formatTimeOfDay(dt.hour, dt.minute)}:${dt.second.toString().padLeft(2, '0')}-03:00';

  /// Converte qualquer string ISO-8601 vinda da API para o horário de Brasília (UTC-3).
  static DateTime? parseUtcToLocal(dynamic raw) {
    if (raw == null) return null;

    DateTime? parsed;
    if (raw is DateTime) {
      parsed = raw;
    } else {
      final str = raw.toString().trim();
      if (str.isEmpty) return null;

      final hasOffset =
          str.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(str);
      final normalized = hasOffset ? str : '${str}Z';
      parsed = DateTime.tryParse(normalized);
    }

    if (parsed == null) return null;

    // Converte para UTC puro e aplica UTC-3 (Brasília)
    final brt = parsed.toUtc().subtract(const Duration(hours: 3));
    return DateTime(
      brt.year,
      brt.month,
      brt.day,
      brt.hour,
      brt.minute,
      brt.second,
    );
  }

  /// Ex: "30/11/2026 às 11:00"
  static String formatFullDateTime(
    DateTime? dt, {
    String fallback = 'Data a definir',
  }) {
    if (dt == null) return fallback;
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} às ${formatHour(dt)}';
  }

  /// Ex: "30/11 às 11:00"
  static String formatShortDateTime(
    DateTime? dt, {
    String fallback = 'A definir',
  }) {
    if (dt == null) return fallback;
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month às ${formatHour(dt)}';
  }

  /// Ex: "11:00"
  static String formatHour(DateTime? dt, {String fallback = 'A definir'}) {
    if (dt == null) return fallback;
    return formatTimeOfDay(dt.hour, dt.minute);
  }
}
