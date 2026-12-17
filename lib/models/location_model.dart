class LocationModel {
  final double latitude;
  final double longitude;
  final double accuracy;
  final bool isMocked;

  LocationModel({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    this.isMocked = false,
  });
}
