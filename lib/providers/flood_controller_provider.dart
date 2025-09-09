import 'package:flood_report_real_time/models/flood.dart';
import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'flood_controller_provider.g.dart';

@riverpod
class FloodsController extends _$FloodsController {
  @override
  Future<List<Flood>> build() async {
    // ✅ Change to Flood
    final response = await Supabase.instance.client
        .from('floods')
        .select('*')
        .order('created_at', ascending: false);

    return response.map<Flood>((data) => Flood.fromMap(data)).toList();
  }

  Future<void> deleteFlood(String floodId) async {
    try {
      state = AsyncValue.data(
          state.value?.where((flood) => flood.id != floodId).toList() ?? []);

      await Supabase.instance.client
          .from('flood_reports')
          .delete()
          .eq('id', floodId);
    } catch (e) {
      debugPrint('error deleteFlood: $e');
      state = await AsyncValue.guard(() => build());
    }
  }

   Future<void> addFlood(Flood newFlood) async {
    try {
    state = AsyncValue.data([
      ...(state.value ?? []),
      newFlood,
    ]);

    await Supabase.instance.client
        .from('flood_reports')
        .insert(newFlood.toMap());

    } catch (e) {
      debugPrint('error addFlood: $e');
      state = await AsyncValue.guard(() => build());
    }
  }

     Future<void> updateFlood(String floodId, Flood updatedFlood) async {
    try {

     // Optimistic update - replace the flood in local list
    state = AsyncValue.data(
      (state.value ?? []).map((flood) {
        return flood.id == floodId ? updatedFlood : flood;
      }).toList()
    );

    // Update in Supabase database
    await Supabase.instance.client
        .from('flood_reports')
        .update(updatedFlood.toMap())
        .eq('id', floodId);

    } catch (e) {
      debugPrint('error addFlood: $e');
      state = await AsyncValue.guard(() => build());
    }
  }

  //   Future<void> emptyAllFloods() async {
  //   try {
  //     // ✅ Now this works correctly
  //     // state = AsyncValue.data(
  //     //     state.value?.where((flood) => flood.id != markerId).toList() ?? []);
  //     print('throw test');
  //     throw Exception('test');
  //     state = const  AsyncData([]);

  //     // await Supabase.instance.client
  //     //     .from('flood_reports')
  //     //     .delete()
  //     //     .eq('id', markerId);
  //   } catch (e) {
  //     // Revert on error
  //     state = await AsyncValue.guard(() => build());
  //   }
  // }

}

