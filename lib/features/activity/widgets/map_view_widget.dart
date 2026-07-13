// lib/features/activity/widgets/map_view_widget.dart
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapViewWidget extends StatelessWidget {
  final LatLng initialPosition;
  final Function(GoogleMapController) onMapCreated;

  const MapViewWidget({
    super.key,
    required this.initialPosition,
    required this.onMapCreated,
  });

  @override
  Widget build(BuildContext context) {
    // Menyesuaikan deteksi tema agar konsisten dengan halaman ActivityScreen
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: 180, // Disamakan tingginya dengan Container pembungkus di ActivityScreen (180)
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20), // Konsisten menggunakan radius 20
        child: GoogleMap(
          initialCameraPosition: CameraPosition(target: initialPosition, zoom: 16.5), // Zoom disamakan dengan mode tracking (16.5)
          onMapCreated: onMapCreated,
          zoomControlsEnabled: false,
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
        ),
      ),
    );
  }
}