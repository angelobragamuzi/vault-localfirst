import 'dart:async';

import 'package:geolocator/geolocator.dart';

class LocationSnapshot {
  const LocationSnapshot({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
  });

  final double latitude;
  final double longitude;
  final double accuracy;

  String get displayLabel {
    return '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
  }
}

enum LocationFailureAction { none, openAppSettings, openLocationSettings }

class LocationServiceException implements Exception {
  const LocationServiceException(
    this.message, {
    this.action = LocationFailureAction.none,
  });

  final String message;
  final LocationFailureAction action;

  @override
  String toString() => message;
}

class LocationService {
  static const double accessRadiusMeters = 10;

  Future<LocationSnapshot> getCurrentLocation() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw const LocationServiceException(
        'Ative a localização do aparelho para detectar este local.',
        action: LocationFailureAction.openLocationSettings,
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw const LocationServiceException(
        'Permita acesso à localização para usar o Vault deste local.',
      );
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationServiceException(
        'A permissão de localização está bloqueada. Ative o acesso nas configurações do app.',
        action: LocationFailureAction.openAppSettings,
      );
    }

    late final Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on TimeoutException {
      throw const LocationServiceException(
        'Não conseguimos obter sua posição a tempo. Verifique o sinal e tente novamente.',
      );
    } on LocationServiceDisabledException {
      throw const LocationServiceException(
        'Ative a localização do aparelho para detectar este local.',
        action: LocationFailureAction.openLocationSettings,
      );
    } on PermissionDefinitionsNotFoundException {
      throw const LocationServiceException(
        'As permissões de localização não foram encontradas na configuração nativa do app.',
      );
    } on PermissionDeniedException {
      throw const LocationServiceException(
        'Permita acesso à localização para usar o Vault deste local.',
        action: LocationFailureAction.openAppSettings,
      );
    } on Object catch (error) {
      throw LocationServiceException('Falha ao obter localização: $error');
    }

    return LocationSnapshot(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
    );
  }

  Future<bool> openSettingsFor(LocationFailureAction action) {
    return switch (action) {
      LocationFailureAction.openAppSettings => Geolocator.openAppSettings(),
      LocationFailureAction.openLocationSettings =>
        Geolocator.openLocationSettings(),
      LocationFailureAction.none => Future.value(false),
    };
  }

  double distanceBetweenMeters({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }
}
