import 'package:supabase_flutter/supabase_flutter.dart';
import '../consts/keys.dart';

class SupabaseConfig {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseURL,
      anonKey: supabaseAnonKey,
    );
  }
  
  static SupabaseClient get client {
    try {
      return Supabase.instance.client;
    } catch (e) {
      throw Exception('Supabase not initialized. Call SupabaseConfig.initialize() first.');
    }
  }
}
