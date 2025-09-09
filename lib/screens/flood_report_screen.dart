import 'package:flood_report_real_time/providers/current_location_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:location/location.dart';
import 'package:uuid/uuid.dart';
import '../models/flood.dart';
import '../providers/flood_provider.dart';
import '../providers/user_provider.dart';
import '../providers/location_provider.dart';

class FloodReportScreen extends ConsumerStatefulWidget {
  const FloodReportScreen({super.key});

  @override
  ConsumerState<FloodReportScreen> createState() => _FloodReportScreenState();
}

class _FloodReportScreenState extends ConsumerState<FloodReportScreen> {
  final _formKey = GlobalKey<FormState>();
  String _selectedSeverity = 'passable';
  bool _isLoading = false;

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
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: lngController,
              decoration: const InputDecoration(
                labelText: 'Longitude',
                hintText: 'e.g., 100.5018',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                // Create a mock LocationData for manual entry
                final mockLocationData = LocationData.fromMap({
                  'latitude': lat,
                  'longitude': lng,
                });
                // Update the location provider with manual data
                ref.read(currentLocationControllerProvider.notifier).setManualLocation( latitude: lat, longitude: lng);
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
    
    final locationAsync = ref.read(currentLocationControllerProvider);
    final locationData = locationAsync.value;
    
    if (locationData == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please wait for location to be determined or enter location manually'),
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

      final now = DateTime.now();
      final flood = Flood(
        id: const Uuid().v4(),
        userId: user.id,
        lat: locationData.latitude!,
        lng: locationData.longitude!,
        severity: _selectedSeverity,
        createdAt: now,
        expiresAt: now.add(const Duration(hours: 6)), // Expires in 6 hours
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
    final locationAsync = ref.watch(currentLocationControllerProvider);
    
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
                          locationAsync.when(
                            data: (location) => location != null 
                                ? const Icon(Icons.check_circle, color: Colors.green)
                                : const Icon(Icons.location_off, color: Colors.red),
                            loading: () => const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            error: (_, __) => const Icon(Icons.error, color: Colors.red),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      locationAsync.when(
                        data: (locationData) {
                          if (locationData != null) {
                            return Text(
                              'Lat: ${locationData.latitude!.toStringAsFixed(6)}\nLng: ${locationData.longitude!.toStringAsFixed(6)}',
                              style: const TextStyle(color: Colors.grey),
                            );
                          }
                          return const Text(
                            'Location not available',
                            style: TextStyle(color: Colors.red),
                          );
                        },
                        loading: () => const Text(
                          'Getting your location...',
                          style: TextStyle(color: Colors.grey),
                        ),
                        error: (error, _) => Text(
                          'Location error: ${error.toString().length > 50 ? error.toString().substring(0, 50) + '...' : error.toString()}',
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              ref.read(currentLocationControllerProvider.notifier).refreshLocation();
                            },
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
