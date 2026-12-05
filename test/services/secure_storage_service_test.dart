import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gastofacil/services/secure_storage_service.dart';

class FakeFlutterSecureStorage implements FlutterSecureStorage {
  final Map<String, String> _values = {};

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
  }) async {
    if (value == null) {
      _values.remove(key);
    } else {
      _values[key] = value;
    }
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
  }) async {
    return _values[key];
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
  }) async {
    _values.remove(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
  }) async {
    _values.clear();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

void main() {
  late SecureStorageService service;
  late FakeFlutterSecureStorage fakeStorage;

  setUp(() {
    fakeStorage = FakeFlutterSecureStorage();
    service = SecureStorageService(storage: fakeStorage);
  });

  group('SecureStorageService', () {
    test('debe guardar y recuperar un valor', () async {
      await service.saveValue('auth_token', 'token_prueba');

      expect(await service.getValue('auth_token'), 'token_prueba');
    });

    test('debe devolver null cuando la clave no existe', () async {
      expect(await service.getValue('clave_inexistente'), isNull);
    });

    test('debe eliminar un valor específico', () async {
      await service.saveValue('auth_token', 'token_prueba');

      await service.deleteValue('auth_token');

      expect(await service.getValue('auth_token'), isNull);
    });

    test('debe rechazar una clave vacía al guardar', () {
      expect(() => service.saveValue('', 'valor'), throwsArgumentError);
    });

    test('debe rechazar una clave con espacios al recuperar', () {
      expect(() => service.getValue('   '), throwsArgumentError);
    });

    test('debe rechazar una clave vacía al eliminar', () {
      expect(() => service.deleteValue(''), throwsArgumentError);
    });

    test('debe eliminar todos los valores', () async {
      await service.saveValue('auth_token', 'token_prueba');
      await service.saveValue('user_id', 'usuario_123');

      await service.deleteAll();

      expect(await service.getValue('auth_token'), isNull);
      expect(await service.getValue('user_id'), isNull);
    });
  });
}
