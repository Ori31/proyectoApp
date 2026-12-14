import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import 'api_client.dart';

/// Servicio de identidad: autentica con Firebase Auth y sincroniza el perfil
/// con PostgreSQL a través de los endpoints `/auth/sync` y `/auth/me`.
class AuthService {
  final ApiClient _apiClient;

  AuthService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return syncUserProfile();
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);
    await credential.user?.updateDisplayName(name.trim());
    return syncUserProfile(name: name.trim());
  }

  Future<AppUser> syncUserProfile({String? name}) async {
    final payload = (name != null && name.trim().isNotEmpty)
        ? {'name': name.trim()}
        : null;
    final json = await _apiClient.post('/auth/sync', body: payload);
    return AppUser.fromJson(json as Map<String, dynamic>);
  }

  Future<AppUser?> fetchCurrentUserProfile() async {
    if (FirebaseAuth.instance.currentUser == null) {
      return null;
    }
    final json = await _apiClient.get('/auth/me');
    return AppUser.fromJson(json as Map<String, dynamic>);
  }

  Future<void> sendPasswordReset(String email) {
    return FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() {
    return FirebaseAuth.instance.signOut();
  }
}
