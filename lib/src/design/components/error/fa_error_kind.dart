import 'package:dio/dio.dart' show DioException;
import 'package:fa_flutter_api_client/fa_flutter_api_client.dart';

import '../../../core/location_info/location_exception.dart';

/// The error screens `FaErrorView` can show. `noInternet` covers both the
/// "no connection" and "unstable connection" screens (chosen at runtime).
enum FaErrorKind {
  appDidNotOpen,
  pageDidNotOpen,
  noAccess,
  loginEnded,
  systemDown,
  noInternet,
  phoneSettings,
  location,
}

/// Picks the screen for [error]. A 401 ([UnauthenticatedError]) maps to
/// `pageDidNotOpen`: it shows only for the moment before the host's
/// interceptor opens the login-ended screen.
FaErrorKind faErrorKindOf(Object? error, {bool appStart = false}) {
  if (error is LocationException) return FaErrorKind.location;
  if (error is NoInternetError || error is UnstableInternetError) {
    return FaErrorKind.noInternet;
  }
  if (appStart) return FaErrorKind.appDidNotOpen;
  if (error is UnauthorizedError) return FaErrorKind.noAccess;
  if (error is ServerError) return FaErrorKind.systemDown;
  return FaErrorKind.pageDidNotOpen;
}

String? _text(String? s) => (s == null || s.trim().isEmpty) ? null : s;

/// HTTP status phrases some gateways send as the whole message. They tell the
/// rep nothing, so the screen keeps its own line.
const _statusPhrases = {
  'bad request',
  'unauthorized',
  'forbidden',
  'not found',
  'method not allowed',
  'conflict',
  'too many requests',
};

/// A message the field rep should read, or null. Order: a [String] error,
/// [legacyMessage], then the `message` / `Message` field of a 4xx body
/// ([ClientError], [UnauthorizedError]); GT reads both spellings. Empty or
/// whitespace-only text counts as absent at every step, and so does a body
/// that is only an HTTP status phrase ("Forbidden").
String? faRepFacingMessage(Object? error, {String? legacyMessage}) {
  final direct = _text(error is String ? error : null) ?? _text(legacyMessage);
  if (direct != null) return direct;
  if (error is ClientError || error is UnauthorizedError) {
    final data = (error as DioException).response?.data;
    if (data is Map) {
      for (final key in const ['message', 'Message']) {
        final v = data[key];
        if (v is String &&
            _text(v) != null &&
            !_statusPhrases.contains(v.trim().toLowerCase())) {
          return v;
        }
      }
    }
  }
  return null;
}
