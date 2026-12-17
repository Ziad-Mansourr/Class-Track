import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../models/location_model.dart';
import '../utils/app_exception.dart';

abstract class LocationRepository {
  Future<LocationModel> getLocation();

  double distanceBetween(double lat1, double lon1, double lat2, double lon2);
}

class GeolocatorLocationRepository implements LocationRepository {
  @override
  Future<LocationModel> getLocation() async {
    final serviceOn = await Geolocator.isLocationServiceEnabled();
    if (!serviceOn) {
      throw AppException('Location service is off. Turn it on and try again.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw AppException('Location permission was denied.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw AppException(
        'Location permission is blocked. Allow it in the app settings.',
      );
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocationModel(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        isMocked: position.isMocked,
      );
    } on TimeoutException {
      throw AppException('Could not get your location in time. Try again.');
    } on PermissionDeniedException {
      throw AppException('Location permission was denied.');
    }
  }

  @override
  double distanceBetween(double lat1, double lon1, double lat2, double lon2) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }
}
