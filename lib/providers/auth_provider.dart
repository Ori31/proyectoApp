import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

/// Provider encargado del estado de autenticación (Firebase Auth + perfil PostgreSQL).
class AuthProvider extends ChangeNotifier {
  static const String genericLoginError =
      'Credenciales inválidas. Verifica tu correo y contraseña.';

  final AuthService _authService;

  AppUser? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider({AuthService? authService})
    : _authService = authService ?? AuthService();

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => FirebaseAuth.instance.currentUser != null;

  Future<void> syncCurrentSession() async {
    if (FirebaseAuth.instance.currentUser == null) {
      _currentUser = null;
      notifyListeners();
      return;
    }

    try {
      _currentUser = await _authService.fetchCurrentUserProfile();
      _errorMessage = null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'No se pudo sincronizar el perfil con el servidor.';
    }
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      _currentUser = await _authService.signIn(
        email: email,
        password: password,
      );
      return true;
    } on FirebaseAuthException {
      // OWASP A07:2021: mensaje único genérico ante fallos de credenciales
      _errorMessage = genericLoginError;
      return false;
    } on ApiException catch (e) {
      // Si falló la sincronización con Spring Boot, cerramos la sesión parcial
      await _authService.signOut();
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = genericLoginError;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      _currentUser = await _authService.register(
        name: name,
        email: email,
        password: password,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapRegisterError(e.code);
      return false;
    } on ApiException catch (e) {
      await _authService.signOut();
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'No fue posible completar el registro.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> resetPassword(String email) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await _authService.sendPasswordReset(email);
      return true;
    } on FirebaseAuthException {
      _errorMessage =
          'No se pudo enviar el correo de recuperación. Verifica el correo ingresado.';
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo enviar el correo de recuperación.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    await _authService.signOut();
    _currentUser = null;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  String _mapRegisterError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Ya existe una cuenta registrada con ese correo.';
      case 'invalid-email':
        return 'El formato del correo electrónico no es válido.';
      case 'weak-password':
        return 'La contraseña es demasiado débil (mínimo 6 caracteres).';
      default:
        return 'No fue posible registrar la cuenta.';
    }
  }
}
