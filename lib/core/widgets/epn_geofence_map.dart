import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'package:donaty_movil/core/constants/epn_campus_geofence.dart';

class EpnGeofenceMap extends StatefulWidget {
  final LatLng? location;
  final String? markerLabel;
  final bool locationIsSimulated;
  final LatLng? realLocation;
  final String? realLocationLabel;
  final LatLng? pickupLocation;
  final String pickupLocationLabel;
  final double height;
  final bool interactive;
  final bool showCampusBoundary;
  final bool fitLocations;
  final MapController? controller;

  const EpnGeofenceMap({
    super.key,
    this.location,
    this.markerLabel,
    this.locationIsSimulated = false,
    this.realLocation,
    this.realLocationLabel,
    this.pickupLocation,
    this.pickupLocationLabel = 'Punto de recolección',
    this.height = 260,
    this.interactive = false,
    this.showCampusBoundary = true,
    this.fitLocations = false,
    this.controller,
  });

  @override
  State<EpnGeofenceMap> createState() => _EpnGeofenceMapState();
}

class _EpnGeofenceMapState extends State<EpnGeofenceMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _movement;
  LatLng? _fromLocation;
  LatLng? _toLocation;
  LatLng? _fromRealLocation;
  LatLng? _toRealLocation;

  @override
  void initState() {
    super.initState();
    _fromLocation = _toLocation = widget.location;
    _fromRealLocation = _toRealLocation = widget.realLocation;
    _movement = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant EpnGeofenceMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentLocation = _positionAt(_fromLocation, _toLocation);
    final currentRealLocation = _positionAt(_fromRealLocation, _toRealLocation);
    if (!_samePoint(currentLocation, widget.location) ||
        !_samePoint(currentRealLocation, widget.realLocation)) {
      _fromLocation = currentLocation;
      _toLocation = widget.location;
      _fromRealLocation = currentRealLocation;
      _toRealLocation = widget.realLocation;
      if ((currentLocation == null && widget.location != null) ||
          (currentRealLocation == null && widget.realLocation != null)) {
        _movement.value = 1;
      } else {
        _movement.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _movement.dispose();
    super.dispose();
  }

  bool _samePoint(LatLng? first, LatLng? second) =>
      first?.latitude == second?.latitude &&
      first?.longitude == second?.longitude;

  LatLng? _positionAt(LatLng? from, LatLng? to) {
    if (from == null || to == null) return to;
    final progress = Curves.easeInOutCubic.transform(_movement.value);
    return LatLng(
      from.latitude + (to.latitude - from.latitude) * progress,
      from.longitude + (to.longitude - from.longitude) * progress,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bounds = LatLngBounds.fromPoints(epnCampusBoundary);
    final visibleBounds = widget.fitLocations
        ? LatLngBounds.fromPoints([
            ...epnCampusBoundary,
            if (widget.location != null) widget.location!,
            if (widget.realLocation != null) widget.realLocation!,
            if (widget.pickupLocation != null) widget.pickupLocation!,
            if (_fromLocation != null) _fromLocation!,
            if (_fromRealLocation != null) _fromRealLocation!,
          ])
        : bounds;
    final options = widget.interactive
        ? MapOptions(
            initialCenter: widget.location ?? visibleBounds.center,
            initialZoom: 16,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all,
            ),
          )
        : MapOptions(
            initialCameraFit: CameraFit.bounds(
              bounds: visibleBounds,
              padding: const EdgeInsets.all(24),
            ),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: widget.height,
        child: FlutterMap(
          key: const ValueKey('epn-geofence-map'),
          mapController: widget.controller,
          options: options,
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.donaty_movil',
            ),
            if (widget.showCampusBoundary)
              PolygonLayer(
                polygons: [
                  Polygon(
                    points: epnCampusBoundary,
                    color: const Color(0x33008A62),
                    borderColor: const Color(0xFF008A62),
                    borderStrokeWidth: 3,
                  ),
                ],
              ),
            AnimatedBuilder(
              animation: _movement,
              builder: (context, _) {
                final location = _positionAt(_fromLocation, _toLocation);
                final realLocation = _positionAt(
                  _fromRealLocation,
                  _toRealLocation,
                );
                final markers = <Marker>[
                  if (location != null)
                    _buildMarker(
                      location,
                      widget.markerLabel ?? 'Ubicación',
                      widget.locationIsSimulated
                          ? const Color(0xFF7B1FA2)
                          : const Color(0xFF008A62),
                    ),
                  if (realLocation != null &&
                      (widget.locationIsSimulated || realLocation != location))
                    _buildMarker(
                      realLocation,
                      widget.realLocationLabel ?? 'Ubicación GPS real',
                      const Color(0xFF008A62),
                    ),
                  if (widget.pickupLocation != null)
                    _buildMarker(
                      widget.pickupLocation!,
                      widget.pickupLocationLabel,
                      const Color(0xFF1565C0),
                    ),
                ];
                return markers.isEmpty
                    ? const SizedBox.shrink()
                    : MarkerLayer(markers: markers);
              },
            ),
            RichAttributionWidget(
              attributions: [
                TextSourceAttribution('OpenStreetMap contributors'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Marker _buildMarker(LatLng point, String label, Color color) {
    return Marker(
      point: point,
      width: 44,
      height: 48,
      child: Tooltip(
        message: label,
        child: Icon(Icons.location_pin, color: color, size: 42),
      ),
    );
  }
}
