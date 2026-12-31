import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// GPS de mentira para os testes: demora [fixDelay] para responder, como um
/// aparelho dentro de casa, e falha por timeout quando [current] é nulo.
class FakeGps extends GeolocatorPlatform {
  FakeGps({
    this.last,
    this.current,
    this.granted = true,
    this.fixDelay = const Duration(seconds: 8),
  });

  /// Última posição que o aparelho conhece.
  final LatLng? last;

  /// Posição que o GPS acha depois de [fixDelay].
  final LatLng? current;

  final bool granted;
  final Duration fixDelay;

  /// Quantas vezes alguém pediu uma posição.
  int reads = 0;

  /// Passa a responder por `Geolocator`.
  void install() => GeolocatorPlatform.instance = this;

  @override
  Future<LocationPermission> checkPermission() async =>
      granted ? LocationPermission.whileInUse : LocationPermission.denied;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async {
    reads++;
    return last == null ? null : _position(last!);
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    reads++;
    await Future<void>.delayed(fixDelay);
    if (current == null) throw StateError('GPS sem resposta');
    return _position(current!);
  }

  Position _position(LatLng at) => Position(
        latitude: at.latitude,
        longitude: at.longitude,
        timestamp: DateTime(2026),
        accuracy: 10,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
}
