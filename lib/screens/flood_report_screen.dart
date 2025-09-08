import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:location/location.dart';
import 'package:uuid/uuid.dart';
import '../models/flood.dart';
import '../providers/flood_provider.dart';
import '../providers/user_provider.dart';

class FloodReportScreen extends ConsumerStatefulWidget {
  const FloodReportScreen({super.key});

  @override
  ConsumerState<FloodReportScreen> createState() => _FloodReportScreenState();
}

class _FloodReportScreenState extends ConsumerState<FloodReportScreen> {
  final _formKey = GlobalKey<FormState>();
  String _selectedSeverity = 'passable';
  bool _isLoading = false;
  LocationData? _currentLocation;
  String? _locationError;

  final List<Map<String, dynamic>> _severityOptions = [
    {
      'value': 'passable',
      'label': 'Passable',
      'description': 'Water on road but vehicles can still pass',
      'color': Colors.blue,
      'icon': Icons.directions_car,
    },
    {
      'value': 'blocked',
      'label': 'Blocked',
      'description': 'Road is blocked, vehicles cannot pass',
      'color': Colors.orange,
      'icon': Icons.block,
    },
    {
      'value': 'severe',
      'label': 'Severe',
      'description': 'Dangerous flooding, avoid area completely',
      'color': Colors.red,
      'icon': Icons.warning,
    },
  ];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    try {
      setState(() {
        _isLoading = true;
        _locationError = null;
      });

      final location = Location();
      
      // Check if location service is enabled
      bool serviceEnabled = await location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await location.requestService();
        if (!serviceEnabled) {
          setState(() {
            _locationError = 'Location service is disabled. Please enable location services in settings.';
            _isLoading = false;
          });
          return;
        }
      }

      // Check permissions
      PermissionStatus permissionGranted = await location.hasPermission();
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await location.requestPermission();
        if (permissionGranted != PermissionStatus.granted) {
          setState(() {
            _locationError = 'Location permission denied. Please allow location access to report floods.';
            _isLoading = false;
          });
          return;
        }
      }

      // Get current location with timeout
      _currentLocation = await location.getLocation().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Location request timed out');
        },
      );
      
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _locationError = 'Failed to get location: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  void _showManualLocationDialog() {
    final latController = TextEditingController();
    final lngController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter Location Manually'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: latController,
              decoration: const InputDecoration(
                labelText: 'Latitude',
                hintText: 'e.g., 13.7563',
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: lngController,
              decoration: const InputDecoration(
                labelText: 'Longitude',
                hintText: 'e.g., 100.5018',
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final lat = double.tryParse(latController.text);
              final lng = double.tryParse(lngController.text);
              
              if (lat != null && lng != null) {
                setState(() {
                  _currentLocation = LocationData.fromMap({
                    'latitude': lat,
                    'longitude': lng,
                  });
                  _locationError = null;
                });
                Navigator.of(context).pop();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter valid coordinates'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Set Location'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;
    if (_currentLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please wait for location to be determined'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final userAsync = ref.read(userProvider);
      final user = userAsync.value;
      
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final flood = Flood(
        id: const Uuid().v4(),
        userId: user.id,
        lat: _currentLocation!.latitude!,
        lng: _currentLocation!.longitude!,
        severity: _selectedSeverity,
        createdAt: DateTime.now(),
        confirms: 0,
        status: 'active',
      );

      await ref.read(floodProvider.notifier).addFlood(flood);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Flood report submitted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Flood'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Location Status Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.location_on, color: Color(0xFF1976D2)),
                          const SizedBox(width: 8),
                          const Text(
                            'Current Location',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          if (_isLoading)
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_currentLocation != null)
                        Text(
                          'Lat: ${_currentLocation!.latitude!.toStringAsFixed(6)}\nLng: ${_currentLocation!.longitude!.toStringAsFixed(6)}',
                          style: const TextStyle(color: Colors.grey),
                        )
                      else if (_locationError != null)
                        Text(
                          _locationError!,
                          style: const TextStyle(color: Colors.red),
                        )
                      else
                        const Text(
                          'Getting your location...',
                          style: TextStyle(color: Colors.grey),
                        ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: _getCurrentLocation,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Refresh Location'),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: () {
                              // Allow manual location entry as fallback
                              _showManualLocationDialog();
                            },
                            icon: const Icon(Icons.edit_location),
                            label: const Text('Manual'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Severity Selection
              const Text(
                'Flood Severity',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              ..._severityOptions.map((option) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: RadioListTile<String>(
                  value: option['value'],
                  groupValue: _selectedSeverity,
                  onChanged: (value) {
                    setState(() {
                      _selectedSeverity = value!;
                    });
                  },
                  title: Row(
                    children: [
                      Icon(
                        option['icon'],
                        color: option['color'],
                      ),
                      const SizedBox(width: 8),
                      Text(
                        option['label'],
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  subtitle: Text(option['description']),
                  activeColor: option['color'],
                ),
              )),

              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1976D2),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Submit Flood Report',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
