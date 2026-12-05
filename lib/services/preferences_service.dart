import 'package:shared_preferences/shared_preferences.dart';

import '../utils/currency_utils.dart';

class PreferencesService {
  static const String _currencyKey = 'preferred_currency';
  static const String _themeKey = 'dark_mode';

  final SharedPreferencesAsync _preferences;

  PreferencesService({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  Future<void> saveCurrency(String currency) async {
    final normalizedCurrency = CurrencyUtils.normalize(currency);

    await _preferences.setString(_currencyKey, normalizedCurrency);
  }

  Future<String> getCurrency() async {
    final savedCurrency = await _preferences.getString(_currencyKey);

    if (savedCurrency == null) {
      return 'COP';
    }

    try {
      return CurrencyUtils.normalize(savedCurrency);
    } on ArgumentError {
      // Recuperación ante preferencias antiguas o valores inválidos.
      return 'COP';
    }
  }

  Future<void> saveDarkMode(bool enabled) async {
    await _preferences.setBool(_themeKey, enabled);
  }

  Future<bool> getDarkMode() async {
    return await _preferences.getBool(_themeKey) ?? false;
  }

  Future<void> clearPreferences() async {
    await _preferences.remove(_currencyKey);
    await _preferences.remove(_themeKey);
  }
}
