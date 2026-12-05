import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  final FlutterSecureStorage _storage;

  SecureStorageService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  Future<void> saveValue(String key, String value) async {
    if (key.trim().isEmpty) {
      throw ArgumentError('La clave no puede estar vacía.');
    }

    await _storage.write(key: key, value: value);
  }

  Future<String?> getValue(String key) async {
    if (key.trim().isEmpty) {
      throw ArgumentError('La clave no puede estar vacía.');
    }

    return _storage.read(key: key);
  }

  Future<void> deleteValue(String key) async {
    if (key.trim().isEmpty) {
      throw ArgumentError('La clave no puede estar vacía.');
    }

    await _storage.delete(key: key);
  }

  Future<void> deleteAll() async {
    await _storage.deleteAll();
  }
}
