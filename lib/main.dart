
import 'package:flood_report_real_time/screens/auth_screen.dart';
import 'package:flood_report_real_time/screens/map_screen.dart';
import 'package:flood_report_real_time/screens/flood_report_screen.dart';
import 'package:flood_report_real_time/config/supabase_config.dart';
import 'package:flood_report_real_time/providers/user_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase
  await SupabaseConfig.initialize();
  
  runApp(
    const ProviderScope(
      overrides: [],
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userProvider);
    
    return MaterialApp(
      title: 'Flood Report Real Time',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: userAsync.when(
        data: (user) => user != null ? const MapScreen() : const AuthScreen(),
        loading: () => const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
        error: (error, stack) => Scaffold(
          body: Center(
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
      ),
      routes: {
        '/map': (context) => const MapScreen(),
        '/auth': (context) => const AuthScreen(),
        '/report': (context) => const FloodReportScreen(),
      },
    );
  }
}
