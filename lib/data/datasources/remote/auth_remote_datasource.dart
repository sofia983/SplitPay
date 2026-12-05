import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../../core/storage/secure_storage_service.dart';

typedef UsuarioMap = Map<String, dynamic>;

class AuthRemoteDatasource {
  final SecureStorageService _secureStorage = SecureStorageService();

  bool get _hasFirebase => Firebase.apps.isNotEmpty;

  Future<UsuarioMap> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    if (email.trim().isEmpty || password.trim().length < 6) {
      throw Exception('Ingresa un correo válido y contraseña de mínimo 6 caracteres.');
    }
    if (!_hasFirebase) {
      final uid = 'local_${DateTime.now().millisecondsSinceEpoch}';
      await _secureStorage.saveSession(token: uid, role: role, email: email.trim());
      return {'uid': uid, 'name': name.trim(), 'email': email.trim(), 'role': role};
    }
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
    final uid = cred.user!.uid;
    final userData = {
      'uid': uid,
      'name': name.trim(),
      'email': email.trim(),
      'role': role,
      'created_at': DateTime.now().toIso8601String(),
    };
    await FirebaseFirestore.instance.collection('users').doc(uid).set(userData);
    await _secureStorage.saveSession(token: uid, role: role, email: email.trim());
    return userData;
  }

  Future<UsuarioMap> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.trim().isEmpty) {
      throw Exception('Completa correo y contraseña.');
    }
    if (!_hasFirebase) {
      final uid = 'local_${email.trim().hashCode}';
      await _secureStorage.saveSession(token: uid, role: 'admin', email: email.trim());
      return {'uid': uid, 'email': email.trim(), 'role': 'admin', 'name': email.split('@').first};
    }
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
    final uid = cred.user!.uid;
    final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final data = doc.data() ?? {'uid': uid, 'email': email.trim(), 'role': 'miembro'};
    await _secureStorage.saveSession(
      token: uid,
      role: data['role'] ?? 'miembro',
      email: email.trim(),
    );
    return data;
  }

  Future<void> logout() async {
    if (_hasFirebase) await FirebaseAuth.instance.signOut();
    await _secureStorage.clearSession();
  }
}
