import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:gastofacil/services/preferences_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PreferencesService service;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();

    service = PreferencesService();
  });

  group('PreferencesService', () {
    test('debe devolver COP como moneda predeterminada', () async {
      expect(await service.getCurrency(), 'COP');
    });

    test('debe guardar y recuperar la moneda', () async {
      await service.saveCurrency('USD');

      expect(await service.getCurrency(), 'USD');
    });

    test('debe rechazar monedas no compatibles', () async {
      expect(() => service.saveCurrency('GBP'), throwsArgumentError);
    });

    test('debe devolver false como tema predeterminado', () async {
      expect(await service.getDarkMode(), false);
    });

    test('debe guardar y recuperar el tema oscuro', () async {
      await service.saveDarkMode(true);

      expect(await service.getDarkMode(), true);
    });

    test('debe eliminar las preferencias guardadas', () async {
      await service.saveCurrency('EUR');
      await service.saveDarkMode(true);

      await service.clearPreferences();

      expect(await service.getCurrency(), 'COP');
      expect(await service.getDarkMode(), false);
    });
  });
}
