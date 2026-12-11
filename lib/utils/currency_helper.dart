import 'package:intl/intl.dart';

class CurrencyHelper {
  static final NumberFormat _copFormat = NumberFormat.currency(
    locale: 'es_CO',
    symbol: '\$',
    decimalDigits: 0,
  );

  /// Formatea un valor numérico a Pesos Colombianos. Ej: `$ 1.250.000`
  static String formatCOP(num amount, {bool showCode = false}) {
    final formatted = _copFormat.format(amount.round()).replaceAll('\u00A0', ' ');
    return showCode ? '$formatted COP' : formatted;
  }

  /// Formato compacto para gráficos/tarjetas. Ej: `$1,2M` o `$450k`
  static String formatCompactCOP(num amount) {
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 1000000) {
      final value = (abs / 1000000).toStringAsFixed(abs % 1000000 == 0 ? 0 : 1);
      return '$sign\$${value.replaceAll('.', ',')}M';
    }
    if (abs >= 1000) {
      final value = (abs / 1000).toStringAsFixed(0);
      return '$sign\$${value}k';
    }
    return formatCOP(amount);
  }

  /// Parsea texto ingresado por el usuario permitiendo puntos o comas.
  static double? parseAmount(String raw) {
    final cleaned = raw.trim().replaceAll(' ', '').replaceAll('\$', '');
    if (cleaned.isEmpty) return null;

    // Si tiene puntos como separadores de miles (ej: 1.500.000)
    final dotCount = '.'.allMatches(cleaned).length;
    if (dotCount > 1) {
      return double.tryParse(cleaned.replaceAll('.', '').replaceAll(',', '.'));
    }

    if (dotCount == 1) {
      final parts = cleaned.split('.');
      // Ej: 50.000 -> separador de miles colombiano
      if (parts.last.length == 3 && !cleaned.contains(',')) {
        return double.tryParse(cleaned.replaceAll('.', ''));
      }
    }

    return double.tryParse(cleaned.replaceAll(',', '.'));
  }

  static String greetingByHour() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buenos días';
    if (hour < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }
}
