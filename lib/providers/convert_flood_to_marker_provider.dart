// / Convert Flood objects to clickable map markers
import 'package:flood_report_real_time/global_functions/get_marker_icon.dart';
import 'package:flood_report_real_time/providers/flood_controller_provider.dart';
import 'package:flood_report_real_time/screens/map_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

@riverpod
Future<List<Marker>> convertFloodsToMarkers(Ref ref) async {
  final floods = await ref.watch(floodsControllerProvider.future);

  return floods.map((flood) {
    return Marker(
      point: LatLng(flood.lat, flood.lng),
      child: GestureDetector(
        onTap: () {
          // Set the selected marker for popup display
          ref.read(selectedMarkerProvider.notifier).state = flood;
        },
        child: getMarkerIcon(flood.severity),
      ),
    );
  }).toList();
}