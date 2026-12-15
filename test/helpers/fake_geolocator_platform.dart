import 'package:fa_flutter_core/fa_flutter_core.dart';

/// Answers `isLocationServiceEnabled` with whatever the test supplies, grants
/// location permission, counts requests to open the location settings page,
/// and serves [positionStream] as the live position stream when given.
class FakeGeolocatorPlatform extends GeolocatorPlatform {
  FakeGeolocatorPlatform(this._isLocationServiceEnabled, {this.positionStream});

  final Future<bool> Function() _isLocationServiceEnabled;

  final Stream<Position>? positionStream;

  int openLocationSettingsCalls = 0;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<bool> isLocationServiceEnabled() => _isLocationServiceEnabled();

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalls++;
    return true;
  }

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) =>
      positionStream ??
      super.getPositionStream(locationSettings: locationSettings);
}
