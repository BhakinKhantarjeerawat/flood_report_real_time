import 'package:location/location.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'current_location_provider.g.dart';

@Riverpod(keepAlive: true)
class CurrentLocationController extends _$CurrentLocationController {
  @override
  Future<LocationData> build() async {
    final location = Location();
    
    // Check if location service is enabled
    bool serviceEnabled = await location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await location.requestService();
      if (!serviceEnabled) {
        throw Exception(
          'Location service is disabled. Please enable location services in your device settings.'
        );
      }
    }

    // Check and request permission
    PermissionStatus permissionGranted = await location.hasPermission();
    if (permissionGranted == PermissionStatus.denied) {
      permissionGranted = await location.requestPermission();
      if (permissionGranted != PermissionStatus.granted) {
        throw Exception(
          'Location permission denied. The app works better with location access to show your position and help you report floods nearby.'
        );
      }
    }



    // Get current location
    try {
         final fallbackLocation = LocationData.fromMap({
        'latitude': 13.7563,
        'longitude': 100.5018,
        'time': DateTime.now().millisecondsSinceEpoch.toDouble(),
        'is_mock': true,
      });
      final locationData = await location.getLocation();
      return fallbackLocation;
    } catch (error) {
      throw Exception('Failed to get location: $error');
    }
  }

  // Method to refresh/get new location data
  Future<void> refreshLocation() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => build());
  }

  // Method to manually update location
  Future<void> getCurrentLocation() async {
    state = const AsyncValue.loading();
    try {
      final location = Location();
      final locationData = await location.getLocation();
      state = AsyncValue.data(locationData);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

    // Method to set manual location (useful for testing or user-selected locations)
  void setManualLocation({
    required double latitude,
    required double longitude,
    double? altitude,
    double? accuracy,
    double? bearing,
    double? speed,
    double? speedAccuracy,
    double? heading,
    int? time,
    bool? isMock,
    double? verticalAccuracy,
    double? headingAccuracy,
    double? elapsedRealtimeNanos,
    double? elapsedRealtimeUncertaintyNanos,
    double? satelliteNumber,
    String? provider,
  }) {
    final manualLocationData = LocationData.fromMap({
      'latitude': latitude,
      'longitude': longitude,
      'altitude': altitude,
      'accuracy': accuracy,
      'bearing': bearing,
      'speed': speed,
      'speed_accuracy': speedAccuracy,
      'heading': heading,
      'time': time ?? DateTime.now().millisecondsSinceEpoch.toDouble(),
      'is_mock': isMock ?? true, // Mark as mock since it's manually set
      'vertical_accuracy': verticalAccuracy,
      'heading_accuracy': headingAccuracy,
      'elapsed_realtime_nanos': elapsedRealtimeNanos,
      'elapsed_realtime_uncertainty_nanos': elapsedRealtimeUncertaintyNanos,
      'satellite_number': satelliteNumber,
      'provider': provider ?? 'manual',
    });

    state = AsyncValue.data(manualLocationData);
  }
}
