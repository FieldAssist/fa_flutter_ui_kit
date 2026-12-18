import 'package:dio/dio.dart';
import 'package:fa_flutter_api_client/fa_flutter_api_client.dart';
import 'package:fa_flutter_ui_kit/design.dart';
import 'package:fa_flutter_ui_kit/src/core/location_info/location_exception.dart';
import 'package:flutter_test/flutter_test.dart';

RequestOptions get _ro => RequestOptions();

Response<dynamic> _res(Object? data, int code) =>
    Response(requestOptions: _ro, data: data, statusCode: code);

void main() {
  for (final (name, error, appStart, kind)
      in <(String, Object?, bool, FaErrorKind)>[
    (
      '403',
      UnauthorizedError(requestOptions: _ro),
      false,
      FaErrorKind.noAccess
    ),
    ('500', ServerError(requestOptions: _ro), false, FaErrorKind.systemDown),
    (
      '401',
      UnauthenticatedError(requestOptions: _ro),
      false,
      FaErrorKind.pageDidNotOpen
    ),
    (
      '400',
      ClientError(requestOptions: _ro),
      false,
      FaErrorKind.pageDidNotOpen
    ),
    (
      'no connection',
      NoInternetError(requestOptions: _ro),
      false,
      FaErrorKind.noInternet
    ),
    (
      'connect timeout',
      UnstableInternetError(requestOptions: _ro),
      false,
      FaErrorKind.noInternet
    ),
    ('string', 'No factory data', false, FaErrorKind.pageDidNotOpen),
    ('null', null, false, FaErrorKind.pageDidNotOpen),
    ('app start, string', 'boom', true, FaErrorKind.appDidNotOpen),
    (
      'app start, 500',
      ServerError(requestOptions: _ro),
      true,
      FaErrorKind.appDidNotOpen
    ),
    (
      'app start, no internet',
      NoInternetError(requestOptions: _ro),
      true,
      FaErrorKind.noInternet
    ),
    (
      'app start, unstable',
      UnstableInternetError(requestOptions: _ro),
      true,
      FaErrorKind.noInternet
    ),
    ('location', const LocationException('off'), false, FaErrorKind.location),
    (
      'app start, location',
      const LocationException('off'),
      true,
      FaErrorKind.location
    ),
  ]) {
    test('faErrorKindOf: $name -> $kind', () {
      expect(faErrorKindOf(error, appStart: appStart), kind);
    });
  }

  test('faRepFacingMessage: ClientError with {"message"} body', () {
    final e = ClientError(
        requestOptions: _ro, response: _res({'message': 'Beat locked'}, 400));
    expect(faRepFacingMessage(e), 'Beat locked');
  });
  test('faRepFacingMessage: UnauthorizedError with {"Message"} body', () {
    final e = UnauthorizedError(
        requestOptions: _ro, response: _res({'Message': 'Not allowed'}, 403));
    expect(faRepFacingMessage(e), 'Not allowed');
  });
  test('faRepFacingMessage: ServerError with a message body -> null', () {
    final e = ServerError(
        requestOptions: _ro, response: _res({'message': 'boom'}, 500));
    expect(faRepFacingMessage(e), isNull);
  });
  test('faRepFacingMessage: legacyMessage wins over body', () {
    final e = ClientError(
        requestOptions: _ro, response: _res({'message': 'body'}, 400));
    expect(faRepFacingMessage(e, legacyMessage: 'legacy'), 'legacy');
    expect(
        faRepFacingMessage(const LocationException('x'),
            legacyMessage: 'legacy'),
        'legacy');
  });
  test('faRepFacingMessage: String error returns itself', () {
    expect(faRepFacingMessage('No factory data', legacyMessage: 'legacy'),
        'No factory data');
  });
  test('faRepFacingMessage: empty/blank values count as absent', () {
    expect(faRepFacingMessage('', legacyMessage: 'legacy'), 'legacy');
    expect(faRepFacingMessage('  ', legacyMessage: ' '), isNull);
    final e = ClientError(
        requestOptions: _ro,
        response: _res({'message': ' ', 'Message': ''}, 400));
    expect(
        faRepFacingMessage(ClientError(
            requestOptions: _ro,
            response: _res({'message': '', 'Message': 'cap'}, 400))),
        'cap');
    expect(faRepFacingMessage(e), isNull);
    expect(
        faRepFacingMessage(
            ClientError(requestOptions: _ro, response: _res('plain', 400))),
        isNull);
    expect(faRepFacingMessage(null), isNull);
  });
}
