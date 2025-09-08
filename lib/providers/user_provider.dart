import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/anonymous_user.dart';
import '../config/supabase_config.dart';

// Provider for Supabase client
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return SupabaseConfig.client;
});

// Provider for current user state
final userProvider = StateNotifierProvider<UserNotifier, AsyncValue<AnonymousUser?>>((ref) {
  return UserNotifier(ref.read(supabaseClientProvider));
});

class UserNotifier extends StateNotifier<AsyncValue<AnonymousUser?>> {
  final SupabaseClient _supabase;
  
  UserNotifier(this._supabase) : super(const AsyncValue.loading()) {
    _init();
  }
  
  void _init() {
    // Listen to auth state changes
    _supabase.auth.onAuthStateChange.listen((data) {
      final session = data.session;
      if (session?.user != null) {
        state = AsyncValue.data(AnonymousUser.fromSupabase(session!.user.toJson()));
      } else {
        state = const AsyncValue.data(null);
      }
    });
    
    // Check current session
    final session = _supabase.auth.currentSession;
    if (session?.user != null) {
      state = AsyncValue.data(AnonymousUser.fromSupabase(session!.user.toJson()));
    } else {
      state = const AsyncValue.data(null);
    }
  }
  
  Future<void> signInAnonymously() async {
    try {
      state = const AsyncValue.loading();
      final response = await _supabase.auth.signInAnonymously();
      
      if (response.user != null) {
        state = AsyncValue.data(AnonymousUser.fromSupabase(response.user!.toJson()));
      } else {
        state = AsyncValue.error('Failed to sign in anonymously', StackTrace.current);
      }
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }
  
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
      state = const AsyncValue.data(null);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }
  
  bool get isSignedIn => state.value != null;
}
