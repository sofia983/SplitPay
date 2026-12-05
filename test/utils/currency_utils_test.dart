import 'package:flutter_test/flutter_test.dart';
import 'package:gastofacil/utils/currency_utils.dart';

void main() {
  group('CurrencyUtils', () {
    test('Acepta las monedas soportadas', () {
      expect(CurrencyUtils.normalize('COP'), 'COP');
      expect(CurrencyUtils.normalize('USD'), 'USD');
      expect(CurrencyUtils.normalize('EUR'), 'EUR');
    });

    test('Normaliza espacios y minúsculas', () {
      expect(CurrencyUtils.normalize(' cop '), 'COP');
      expect(CurrencyUtils.normalize('usd'), 'USD');
      expect(CurrencyUtils.normalize(' Eur '), 'EUR');
    });

    test('Rechaza monedas no soportadas', () {
      expect(() => CurrencyUtils.normalize('XYZ'), throwsArgumentError);
    });

    test('Rechaza una moneda vacía', () {
      expect(() => CurrencyUtils.normalize('   '), throwsArgumentError);
    });

    test('Comprueba si una moneda está soportada', () {
      expect(CurrencyUtils.isSupported('COP'), isTrue);
      expect(CurrencyUtils.isSupported(' cop '), isTrue);
      expect(CurrencyUtils.isSupported('XYZ'), isFalse);
    });
  });
}
