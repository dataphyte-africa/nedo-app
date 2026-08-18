import 'package:geolocator/geolocator.dart';

import '../network/api_exception.dart';

class SubmissionCoordinates {
  const SubmissionCoordinates({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;

  Map<String, dynamic> toPayload() => {
    'latitude': latitude,
    'longitude': longitude,
  };
}

class SubmissionLocationService {
  const SubmissionLocationService();

  Future<SubmissionCoordinates> currentCoordinates() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const ApiException('Turn on location services before submitting.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const ApiException('Location permission is required to submit.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const ApiException(
        'Location permission is disabled. Enable it in device settings.',
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return SubmissionCoordinates(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      throw const ApiException(
        'Unable to get your current location. Please try again.',
      );
    }
  }
}
