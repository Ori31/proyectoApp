import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

/// Excepción controlada para errores HTTP o de red al comunicarse con Spring Boot.
class ApiException implements Exception {
  final int statusCode;
  final String message;
  final List<String> details;

  const ApiException({
    required this.statusCode,
    required this.message,
    this.details = const [],
  });

  @override
  String toString() {
    if (details.isEmpty) return message;
    return '$message (${details.join(', ')})';
  }
}

/// Cliente HTTP centralizado para la API REST de Spring Boot.
/// Adjunta automáticamente el ID Token JWT de Firebase en cada petición.
class ApiClient {
  static const Duration _timeout = Duration(seconds: 15);
  final http.Client _httpClient;

  ApiClient({http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  Future<dynamic> get(String path) async {
    final headers = await _buildHeaders();
    return _send(
      () => _httpClient.get(_buildUri(path), headers: headers).timeout(_timeout),
    );
  }

  Future<dynamic> post(String path, {Object? body}) async {
    final headers = await _buildHeaders();
    return _send(
      () => _httpClient
          .post(
            _buildUri(path),
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(_timeout),
    );
  }

  Future<dynamic> put(String path, {Object? body}) async {
    final headers = await _buildHeaders();
    return _send(
      () => _httpClient
          .put(
            _buildUri(path),
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(_timeout),
    );
  }

  Future<void> delete(String path) async {
    final headers = await _buildHeaders();
    await _send(
      () => _httpClient
          .delete(_buildUri(path), headers: headers)
          .timeout(_timeout),
    );
  }

  Uri _buildUri(String path) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('${ApiConfig.baseUrl}$normalizedPath');
  }

  Future<Map<String, String>> _buildHeaders() async {
    final user = FirebaseAuth.instance.currentUser;
    final token = await user?.getIdToken();

    if (token == null || token.isEmpty) {
      throw const ApiException(
        statusCode: 401,
        message: 'No hay una sesión activa. Inicia sesión nuevamente.',
      );
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> _send(Future<http.Response> Function() requestFn) async {
    try {
      final response = await requestFn();
      final bodyText = utf8.decode(response.bodyBytes);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (bodyText.trim().isEmpty) return null;
        return jsonDecode(bodyText);
      }

      throw _parseError(response.statusCode, bodyText);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException(
        statusCode: 0,
        message:
            'No se pudo conectar con el servidor Spring Boot en ${ApiConfig.baseUrl}. Verifica que esté encendido y accesible.',
      );
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'El servidor tardó demasiado en responder.',
      );
    } on FormatException {
      throw const ApiException(
        statusCode: 500,
        message: 'La respuesta del servidor no tiene un formato JSON válido.',
      );
    }
  }

  ApiException _parseError(int statusCode, String bodyText) {
    try {
      final decoded = jsonDecode(bodyText);
      if (decoded is Map<String, dynamic>) {
        final message = (decoded['message'] as String?)?.trim();
        final rawDetails = decoded['details'];
        final details = rawDetails is List
            ? rawDetails.map((e) => e.toString()).toList()
            : const <String>[];

        if (message != null && message.isNotEmpty) {
          return ApiException(
            statusCode: statusCode,
            message: message,
            details: details,
          );
        }
      }
    } catch (_) {
      // Si el cuerpo no es JSON, se devuelve un mensaje genérico por código HTTP.
    }

    if (statusCode == 401 || statusCode == 403) {
      return ApiException(
        statusCode: statusCode,
        message: 'Sesión expirada o sin permisos para acceder al servidor.',
      );
    }

    return ApiException(
      statusCode: statusCode,
      message: 'Error del servidor (código $statusCode).',
    );
  }
}
