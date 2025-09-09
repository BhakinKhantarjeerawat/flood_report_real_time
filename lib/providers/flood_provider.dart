import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/flood.dart';
import '../config/supabase_config.dart';

// Provider for flood operations
final floodProvider = StateNotifierProvider<FloodNotifier, AsyncValue<List<Flood>>>((ref) {
  return FloodNotifier();
});

class FloodNotifier extends StateNotifier<AsyncValue<List<Flood>>> {
  FloodNotifier() : super(const AsyncValue.loading()) {
    _loadFloods();
    _subscribeToChanges();
  }

  final SupabaseClient _supabase = SupabaseConfig.client;

  Future<void> _loadFloods() async {
    try {
      final response = await _supabase
          .from('floods')
          .select()
          .order('created_at', ascending: false);

      final allFloods = (response as List)
          .map((data) => Flood.fromMap(data))
          .toList();

      // Filter out expired floods
      final now = DateTime.now();
      final activeFloods = allFloods.where((flood) => 
        flood.status == 'active' && flood.expiresAt.isAfter(now)
      ).toList();

      state = AsyncValue.data(activeFloods);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  void _subscribeToChanges() {
    _supabase
        .from('floods')
        .stream(primaryKey: ['id'])
        .listen((data) {
      if (data.isNotEmpty) {
        final allFloods = data.map((item) => Flood.fromMap(item)).toList();
        
        // Filter out expired floods
        final now = DateTime.now();
        final activeFloods = allFloods.where((flood) => 
          flood.status == 'active' && flood.expiresAt.isAfter(now)
        ).toList();
        
        state = AsyncValue.data(activeFloods);
      }
    });
  }

  Future<void> addFlood(Flood flood) async {
    try {
      await _supabase.from('floods').insert(flood.toMap());
      // The stream subscription will automatically update the state
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  Future<void> confirmFlood(String floodId) async {
    try {
      await _supabase.rpc('increment_confirms', params: {'flood_id': floodId});
      // The stream subscription will automatically update the state
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  Future<void> resolveFlood(String floodId) async {
    try {
      await _supabase
          .from('floods')
          .update({'status': 'resolved'})
          .eq('id', floodId);
      // The stream subscription will automatically update the state
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    await _loadFloods();
  }
}
