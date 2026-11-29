import 'dart:async';
import 'dart:convert';
import 'package:colportando/core/error/exception_error.dart';
import 'package:colportando/core/error/result.dart';
import 'package:colportando/core/network/api_constants.dart';
import 'package:colportando/core/network/manage_http_response.dart';
import 'package:colportando/core/storage/secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

class ApiClient {
  // Mantiene una conexión HTTP persistente para optimizar el rendimiento de red.
  final http.Client _client = http.Client();
  final Uuid _uuid = const Uuid();
  final _sessionExpiredController = StreamController<void>.broadcast();
  Future<String?>? _refreshInProgress;

  // Emite un evento cuando el refresh token caduca o es rechazado.
  Stream<void> get onSessionExpired => _sessionExpiredController.stream;

  Map<String, String> _headers(String method, [String? token]) => {
    "Content-Type": "application/json; charset=utf-8",
    if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
    if (method == "POST" || method == "PUT") "idempotency-key": _uuid.v4(),
  };

  Future<http.Response> _send(
    String method,
    Uri uri,
    String? token,
    String? encodedBody,
  ) {
    final headers = _headers(method, token);
    return switch (method) {
      "GET" => _client.get(uri, headers: headers),
      "POST" => _client.post(uri, headers: headers, body: encodedBody),
      "PUT" => _client.put(uri, headers: headers, body: encodedBody),
      "DELETE" => _client.delete(uri, headers: headers, body: encodedBody),
      _ => throw UnsupportedError("Método no soportado: $method"),
    };
  }

  // Renueva el accessToken una sola vez usando el refreshToken almacenado.
  Future<String?> _performRefresh() async {
    final refreshToken = await SecureStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await SecureStorage.clearRefreshToken();
      _sessionExpiredController.add(null);
      return null;
    }

    try {
      final response = await _client.post(
        Uri.parse('$uriProduction/auth/refresh'),
        headers: _headers("POST"),
        body: jsonEncode({"refreshToken": refreshToken}),
      );
      final result = manageHttpResponse<Map<String, dynamic>>(
        response: response,
        fromJson: (json) => json as Map<String, dynamic>,
      );

      final data = result.data;
      final newAccess = data?['accessToken'] as String?;
      final newRefresh = data?['refreshToken'] as String?;
      if (result.isFailure || newAccess == null || newRefresh == null) {
        await SecureStorage.clearRefreshToken();
        _sessionExpiredController.add(null);
        return null;
      }

      SecureStorage.accessToken = newAccess;
      await SecureStorage.writeRefreshToken(newRefresh);
      return newAccess;
    } catch (_) {
      return null;
    }
  }

  // Ejecuta la petición HTTP y renueva el token una sola vez ante un 401.
  Future<Result<T>> _request<T>(
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
    T Function(dynamic json)? fromJson,
  }) async {
    try {
      final uri = Uri.parse('$uriProduction$endpoint');
      final encodedBody = body != null ? jsonEncode(body) : null;
      var response = await _send(method, uri, token, encodedBody);

      if (response.statusCode == 401 && token != null && token.isNotEmpty) {
        final newToken = await (_refreshInProgress ??= _performRefresh()
            .whenComplete(() => _refreshInProgress = null));
        if (newToken != null) {
          response = await _send(method, uri, newToken, encodedBody);
        }
      }

      return manageHttpResponse<T>(response: response, fromJson: fromJson);
    } catch (e) {
      return exceptionError<T>(e);
    }
  }

  Future<Result<T>> get<T>(
    String endpoint, {
    String? token,
    T Function(dynamic json)? fromJson,
  }) => _request("GET", endpoint, token: token, fromJson: fromJson);

  Future<Result<T>> post<T>(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
    T Function(dynamic json)? fromJson,
  }) =>
      _request("POST", endpoint, body: body, token: token, fromJson: fromJson);

  Future<Result<T>> put<T>(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
    T Function(dynamic json)? fromJson,
  }) => _request("PUT", endpoint, body: body, token: token, fromJson: fromJson);

  Future<Result<T>> delete<T>(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
    T Function(dynamic json)? fromJson,
  }) => _request(
    "DELETE",
    endpoint,
    body: body,
    token: token,
    fromJson: fromJson,
  );

  // Cierra el cliente HTTP liberando conexiones activas.
  void close() {
    _sessionExpiredController.close();
    _client.close();
  }
}

// Proveedor global del cliente HTTP reutilizable por toda la aplicación.
final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  ref.onDispose(() => client.close());
  return client;
});
