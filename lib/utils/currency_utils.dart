class CurrencyUtils {
  CurrencyUtils._();

  static const List<String> supportedCurrencies = ['COP', 'USD', 'EUR'];

  /// Normaliza y valida un código de moneda.
  ///
  /// Acepta, por ejemplo, " cop " y devuelve "COP".
  /// Rechaza monedas que no estén soportadas.
  static String normalize(String currency) {
    final normalized = currency.trim().toUpperCase();

    if (!supportedCurrencies.contains(normalized)) {
      throw ArgumentError('Moneda no compatible: $currency');
    }

    return normalized;
  }

  /// Comprueba si una moneda está soportada.
  static bool isSupported(String currency) {
    final normalized = currency.trim().toUpperCase();
    return supportedCurrencies.contains(normalized);
  }
}
