import 'package:flood_report_real_time/providers/current_location_provider.dart';
import 'package:flood_report_real_time/providers/flood_controller_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../providers/user_provider.dart';
import '../providers/flood_provider.dart';
import '../models/flood.dart';
import '../global_functions/get_marker_icon.dart';
import 'flood_report_screen.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    // Center map on user location once it's available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _centerMapOnUserLocation();
    });
  }

  void _centerMapOnUserLocation() {
    final locationAsync = ref.read(currentLocationControllerProvider);
    locationAsync.whenData((locationData) {
      if (mounted) {
        _mapController.move(
          LatLng(locationData.latitude!, locationData.longitude!),
          // LatLng(13.7563, 100.5718),

          15.0,
        );
      }
    });
  }

  List<Marker> _createFloodMarkers(List<Flood> floods) {
    return floods.map((flood) {
      Color markerColor;
      IconData markerIcon;
      
      switch (flood.severity) {
        case 'passable':
          markerColor = Colors.blue;
          markerIcon = Icons.directions_car;
          break;
        case 'blocked':
          markerColor = Colors.orange;
          markerIcon = Icons.block;
          break;
        case 'severe':
          markerColor = Colors.red;
          markerIcon = Icons.warning;
          break;
        default:
          markerColor = Colors.grey;
          markerIcon = Icons.water_drop;
      }

      return Marker(
        point: LatLng(flood.lat, flood.lng),
        width: 40,
        height: 40,
        child: GestureDetector(
          onTap: () => _showFloodDetails(flood),
          child: Container(
            decoration: BoxDecoration(
              color: markerColor,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              markerIcon,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      );
    }).toList();
  }

  void _showFloodDetails(Flood flood) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              flood.severity == 'passable' ? Icons.directions_car :
              flood.severity == 'blocked' ? Icons.block : Icons.warning,
              color: flood.severity == 'passable' ? Colors.blue :
                     flood.severity == 'blocked' ? Colors.orange : Colors.red,
            ),
            const SizedBox(width: 8),
            Text(flood.severity.toUpperCase()),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Location: ${flood.lat.toStringAsFixed(4)}, ${flood.lng.toStringAsFixed(4)}'),
            const SizedBox(height: 8),
            Text('Reported: ${_formatDateTime(flood.createdAt)}'),
            const SizedBox(height: 8),
            Text('Expires: ${_formatDateTime(flood.expiresAt)}'),
            const SizedBox(height: 8),
            Text('Confirmations: ${flood.confirms}'),
            const SizedBox(height: 8),
            Text('Status: ${flood.status}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          if (flood.status == 'active')
            ElevatedButton(
              onPressed: () {
                ref.read(floodProvider.notifier).confirmFlood(flood.id);
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Flood report confirmed!'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              child: const Text('Confirm'),
            ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  Widget _buildLegendItem(Color color, IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 10,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(userProvider);
    final locationAsync = ref.watch(currentLocationControllerProvider);
    final floods = ref.watch(floodsControllerProvider);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flood Report Map'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        actions: [
          // IconButton(
          //   onPressed: () {
          //     // ref.read(currentLocationProvider.notifier).refreshLocation();
          //     // _centerMapOnUserLocation();
          //   },
          //   icon: locationAsync.when(
          //     data: (location) => location != null 
          //         ? const Icon(Icons.my_location)
          //         : const Icon(Icons.location_searching),
          //     loading: () => const SizedBox(
          //       width: 20,
          //       height: 20,
          //       child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          //     ),
          //     error: (_, __) => const Icon(Icons.location_off),
          //   ),
          // ),
          // Text(floods.hasValue ? floods.value!.length.toString() : '0'),
          floods.when(
            data: (floods) => Text(floods.length.toString()),
            loading: () => const SizedBox.shrink(),
            error: (e,st) => Text(e.toString()),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'signout') {
                await ref.read(userProvider.notifier).signOut();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'signout',
                child: Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 8),
                    Text('Sign Out'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: userAsync.when(
        data: (user) => 
        
        locationAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(),
          ),
          error: (error, stack) => Center(
            child: Text('Error: $error'),
          ),
          data: (location) =>        Stack(
          children: [
            // Map
            FlutterMap(
              mapController: _mapController,
              options:  MapOptions(
                // initialCenter:  LatLng(13.7563, 100.5018), 
                initialCenter: LatLng(location.latitude!, location.longitude!),
                initialZoom: 13.0,
                minZoom: 5.0,
                maxZoom: 18.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.flood_report_real_time',
                ),
                // Markers layer (user location + flood reports)
                MarkerLayer(
                  markers: [
                    //* User location marker
                    Marker(
                      point: LatLng(location.latitude!, location.longitude!),
                      width: 30,
                      height: 30,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                    // Flood report markers
                    ...floods.hasValue ? floods.value!.map((flood) => Marker(
                      point: LatLng(flood.lat, flood.lng),
                      child: getMarkerIcon(flood.severity),
                    )).toList() : [],
                      
                    // Flood report markers
                    // ...floodsAsync.when(
                    //   data: (floods) => _createFloodMarkers(floods),
                    //   loading: () => [],
                    //   error: (_, __) => [],
                    // ),
                  ],
                ),
              ],
            ),
            // Floating Action Button
            Positioned(
              bottom: 20,
              right: 20,
              child: FloatingActionButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const FloodReportScreen(),
                    ),
                  );
                },
                backgroundColor: const Color(0xFF1976D2),
                child: const Icon(Icons.add_location, color: Colors.white),
              ),
            ),
            //* Legend overlay
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Flood Severity',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildLegendItem(Colors.blue, Icons.directions_car, 'Passable'),
                    _buildLegendItem(Colors.orange, Icons.block, 'Blocked'),
                    _buildLegendItem(Colors.red, Icons.warning, 'Severe'),
                  ],
                ),
              ),
            ),
            //* Location status overlay
            // Positioned(
            //   top: 10,
            //   right: 10,
            //   child: ConstrainedBox(
            //     constraints: const BoxConstraints(maxWidth: 200),
            //     child: locationAsync.when(
            //       data: (locationData) {
            //         if (locationData != null) {
            //           return Container(
            //             padding: const EdgeInsets.all(12),
            //             decoration: BoxDecoration(
            //               color: Colors.green.withOpacity(0.9),
            //               borderRadius: BorderRadius.circular(8),
            //               boxShadow: [
            //                 BoxShadow(
            //                   color: Colors.black.withOpacity(0.1),
            //                   blurRadius: 4,
            //                   offset: const Offset(0, 2),
            //                 ),
            //               ],
            //             ),
            //             child: Row(
            //               mainAxisSize: MainAxisSize.min,
            //               children: [
            //                 const Icon(Icons.location_on, color: Colors.white, size: 16),
            //                 const SizedBox(width: 8),
            //                 Expanded(
            //                   child: Text(
            //                     'Location: ${locationData.latitude!.toStringAsFixed(4)}, ${locationData.longitude!.toStringAsFixed(4)}',
            //                     style: const TextStyle(color: Colors.white, fontSize: 12),
            //                   ),
            //                 ),
            //               ],
            //             ),
            //           );
            //         }
            //         return const SizedBox.shrink();
            //       },
            //       loading: () => Container(
            //         padding: const EdgeInsets.all(12),
            //         decoration: BoxDecoration(
            //           color: Colors.orange.withOpacity(0.9),
            //           borderRadius: BorderRadius.circular(8),
            //         ),
            //         child: const Row(
            //           mainAxisSize: MainAxisSize.min,
            //           children: [
            //             SizedBox(
            //               width: 16,
            //               height: 16,
            //               child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            //             ),
            //             SizedBox(width: 8),
            //             Text(
            //               'Getting location...',
            //               style: TextStyle(color: Colors.white, fontSize: 12),
            //             ),
            //           ],
            //         ),
            //       ),
            //       error: (error, _) => Container(
            //         padding: const EdgeInsets.all(12),
            //         decoration: BoxDecoration(
            //           color: Colors.red.withOpacity(0.9),
            //           borderRadius: BorderRadius.circular(8),
            //         ),
            //         child: Row(
            //           mainAxisSize: MainAxisSize.min,
            //           children: [
            //             const Icon(Icons.location_off, color: Colors.white, size: 16),
            //             const SizedBox(width: 8),
            //             Expanded(
            //               child: Text(
            //                 'Location unavailable',
            //                 style: const TextStyle(color: Colors.white, fontSize: 12),
            //               ),
            //             ),
            //             TextButton(
            //               onPressed: () {
            //                 ref.read(currentLocationProvider.notifier).refreshLocation();
            //               },
            //               child: const Text(
            //                 'Retry',
            //                 style: TextStyle(color: Colors.white, fontSize: 12),
            //               ),
            //             ),
            //           ],
            //         ),
            //       ),
            //     ),
            //   ),
            // ),
          ],
        ),
        ),
        
 
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.refresh(userProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final initialCenterProvider = StateProvider<LatLng>((ref) {
  return const LatLng(13.7563, 100.5018);
});

final initialZoomProvider = StateProvider<double>((ref) {
  return 7.0;
});

///////////
////////////////
final tapPositionPointProvider = StateProvider<LatLng?>((ref) {
  return null;
});

final mapCameraProvider = StateProvider<MapCamera?>((ref) {
  return null;
});

final isMapReadyProvider = StateProvider<bool>((ref) {
  return false;
});
//////////
//////////

final markersProvider = StateProvider<List<Marker>>((ref) {
  return [];
});

final selectedMarkerProvider = StateProvider<Flood?>((ref) {
  return null;
});