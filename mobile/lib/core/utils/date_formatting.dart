import 'package:intl/intl.dart';

/// Helpers de formateo de fechas usados por las pantallas de detalle de
/// expediente y de notificaciones. Se centralizan aquí para mantener un
/// formato consistente y traducible en toda la app.
class DateFormatting {
  DateFormatting._();

  static final _dateFormatter = DateFormat('dd/MM/yyyy', 'es');
  static final _dateTimeFormatter = DateFormat('dd/MM/yyyy HH:mm', 'es');

  static String formatDate(DateTime? value) {
    if (value == null) return '—';
    return _dateFormatter.format(value.toLocal());
  }

  static String formatDateTime(DateTime? value) {
    if (value == null) return '—';
    return _dateTimeFormatter.format(value.toLocal());
  }

  /// Intenta parsear un String ISO 8601 a DateTime. Si no se puede, retorna
  /// null en lugar de explotar — útil para tolerar respuestas inesperadas.
  static DateTime? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }
}
