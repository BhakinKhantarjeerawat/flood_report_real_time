// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:location/location.dart';

// // Provider for location service
// final locationServiceProvider = Provider<Location>((ref) => Location());

// // Provider for current location state
// final currentLocationProvider = StateNotifierProvider<LocationNotifier, AsyncValue<LocationData?>>((ref) {
//   return LocationNotifier(ref.read(locationServiceProvider));
// });

// class LocationNotifier extends StateNotifier<AsyncValue<LocationData?>> {
//   final Location _location;
  
//   LocationNotifier(this._location) : super(const AsyncValue.loading()) {
//     _requestLocationPermission();
//   }

//   Future<void> _requestLocationPermission() async {
//     try {
//       state = const AsyncValue.loading();
      
//       // Check if location service is enabled
//       bool serviceEnabled = await _location.serviceEnabled();
//       if (!serviceEnabled) {
//         serviceEnabled = await _location.requestService();
//         if (!serviceEnabled) {
//           state = AsyncValue.error('Location service is disabled. Please enable location services in your device settings.', StackTrace.current);
//           return;
//         }
//       }

//       // Check and request permission
//       PermissionStatus permissionGranted = await _location.hasPermission();
//       if (permissionGranted == PermissionStatus.denied) {
//         permissionGranted = await _location.requestPermission();
//         if (permissionGranted != PermissionStatus.granted) {
//           state = AsyncValue.error('Location permission denied. The app works better with location access to show your position and help you report floods nearby.', StackTrace.current);
//           return;
//         }
//       }

//       // Get current location
//       final locationData = await _location.getLocation();
//       state = AsyncValue.data(locationData);
      
//     } catch (error, stackTrace) {
//       state = AsyncValue.error('Failed to get location: $error', stackTrace);
//     }
//   }

//   Future<void> refreshLocation() async {
//     await _requestLocationPermission();
//   }

//   bool get hasLocation => state.value != null;
//   LocationData? get currentLocation => state.value;
  
//   void setManualLocation(LocationData locationData) {
//     state = AsyncValue.data(locationData);
//   }
// }
