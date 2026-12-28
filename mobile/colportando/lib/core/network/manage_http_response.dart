import 'dart:convert';
import 'package:colportando/core/error/result.dart';
import 'package:http/http.dart' as http;

const _statusMessages = {
  400:
      'Algunos datos no son válidos. Revisa la información e intenta de nuevo.',
  401: 'Tu sesión expiró o las credenciales no son válidas.',
  403: 'No tienes permisos suficientes para realizar esta acción.',
  404: 'No encontramos la información solicitada.',
  409: 'Esta acción entra en conflicto con el estado actual o ya existe.',
  422: 'Revisa los datos ingresados e intenta nuevamente.',
  429: 'Demasiados intentos seguidos. Espera un momento antes de reintentar.',
};

// Detecta mensajes técnicos en inglés del contrato OpenAPI para mostrar español claro.
bool _isTechnicalEnglish(String text) => RegExp(
  r'\b(invalid|failed|missing|conflict|rate limit|unexpected|not found|unauthorized|forbidden|unavailable|validation|must be|required)\b',
  caseSensitive: false,
).hasMatch(text);

Result<T> manageHttpResponse<T>({
  required http.Response response,
  T Function(dynamic json)? fromJson,
}) {
  dynamic body;
  try {
    if (response.body.isNotEmpty) body = jsonDecode(response.body);
  } catch (_) {
    body = response.body;
  }

  if (response.statusCode >= 200 && response.statusCode < 300) {
    if (fromJson == null) return Result.success(body as T);
    try {
      return Result.success(
        fromJson(body is Map ? (body['data'] ?? body) : body),
      );
    } catch (_) {
      return Result.failure('No se pudo procesar la respuesta del servidor.');
    }
  }

  final errorObj = body is Map && body['error'] is Map
      ? body['error'] as Map
      : null;
  final raw =
      (errorObj?['message'] ?? (body is Map ? body['message'] : null))
          ?.toString()
          .trim() ??
      '';
  final fallback = response.statusCode >= 500
      ? 'Ocurrió un problema inesperado en el servidor. Intenta más tarde.'
      : (_statusMessages[response.statusCode] ??
            'No se pudo completar la solicitud.');

  return Result.failure(
    raw.isNotEmpty && !_isTechnicalEnglish(raw) ? raw : fallback,
  );
}
