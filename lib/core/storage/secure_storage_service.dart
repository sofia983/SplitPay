import 'package:flutter_secure_storage/flutter_secure_storage.dart';

typedef SesionMap = Map<String, String?>;

class SecureStorageService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<void> saveSession({
    required String token,
    required String role,
    required String email,
  }) async {
    await _storage.write(key: 'auth_token', value: token);
    await _storage.write(key: 'user_role', value: role);
    await _storage.write(key: 'user_email', value: email);
  }

  Future<SesionMap> getSession() async {
    final token = await _storage.read(key: 'auth_token');
    final role = await _storage.read(key: 'user_role');
    final email = await _storage.read(key: 'user_email');
    return {'token': token, 'role': role, 'email': email};
  }

  Future<void> clearSession() async {
    await _storage.delete(key: 'auth_token');
    await _storage.delete(key: 'user_role');
    await _storage.delete(key: 'user_email');
  }

  Future<void> writeSecure(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  Future<String?> readSecure(String key) async {
    return await _storage.read(key: key);
  }

  Future<void> deleteSecure(String key) async {
    await _storage.delete(key: key);
  }
}
