import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/constants/epn_campus_geofence.dart';
import 'package:donaty_movil/features/qr_scan/domain/entities/scanned_donation.dart';

class ScannedDonationLocationSection extends StatelessWidget {
  static const _locationFreshnessLimit = Duration(minutes: 5);

  final ScannedDonation donation;
  final String pointLabel;
  final String? refreshError;
  final bool showCollectorLocationOutsideCampus;

  const ScannedDonationLocationSection({
    super.key,
    required this.donation,
    required this.pointLabel,
    this.refreshError,
    this.showCollectorLocationOutsideCampus = false,
  });

  @override
  Widget build(BuildContext context) {
    final locationAvailable = donation.hasCollectorCoordinates;
    final mapAvailable = locationAvailable || donation.hasPickupCoordinates;
    final outsideCampus =
        locationAvailable &&
        !isInsideEpnCampus(
          donation.latitudRecolector!,
          donation.longitudRecolector!,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mapAvailable)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CollectorLocationMap(
                donation: donation,
                pointLabel: pointLabel,
                showCollectorLocationOutsideCampus:
                    showCollectorLocationOutsideCampus,
              ),
              if (donation.hasPickupCoordinates ||
                  pointLabel.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _openNavigation(context, donation, pointLabel),
                    icon: const Icon(Icons.directions),
                    label: const Text('Abrir navegación'),
                  ),
                ),
              ],
            ],
          )
        else
          Text(
            donation.hasCollector
                ? 'La ubicación GPS del recolector asignado no está disponible actualmente.'
                : 'Aún no se ha asignado un recolector a esta donación.',
            style: TextStyle(color: CampaignColors.muted, fontSize: 13),
          ),
        if (outsideCampus) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE7A33E)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFF9A5200),
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Alerta: la ubicación GPS del recolector está fuera del campus EPN.',
                    style: TextStyle(
                      color: Color(0xFF743F00),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (!locationAvailable && donation.hasPickupCoordinates) ...[
          const SizedBox(height: 8),
          const Text(
            'No hay coordenadas GPS del recolector para esta asignación. '
            'El marcador azul indica únicamente el punto de recolección.',
            style: TextStyle(color: CampaignColors.muted, fontSize: 12),
          ),
        ],
        if (locationAvailable) ...[
          const SizedBox(height: 8),
          Text(
            _gpsStatusText(),
            style: const TextStyle(color: CampaignColors.muted, fontSize: 12),
          ),
        ],
        if (refreshError != null) ...[
          const SizedBox(height: 8),
          Text(
            refreshError!,
            style: const TextStyle(color: CampaignColors.muted, fontSize: 12),
          ),
        ],
      ],
    );
  }

  String _gpsStatusText() {
    final updatedAt = donation.gpsActualizadoEn;
    final age = updatedAt == null ? null : DateTime.now().difference(updatedAt);
    final locationIsFresh =
        age != null &&
        !age.isNegative &&
        age <= _locationFreshnessLimit &&
        donation.gpsActivo == true;
    final ageText = age == null
        ? ''
        : age.isNegative
        ? 'hora de captura futura'
        : age.inSeconds < 60
        ? 'hace ${age.inSeconds} s'
        : age.inMinutes < 60
        ? 'hace ${age.inMinutes} min'
        : 'hace ${age.inHours} h';
    if (donation.gpsActivo == true) {
      return updatedAt == null
          ? 'GPS activo; el servidor no informó la hora de actualización.'
          : locationIsFresh
          ? 'GPS activo • $ageText • ${_formatDateTime(updatedAt)}'
          : 'GPS reportado activo; última ubicación recibida $ageText. '
                'Puede no ser reciente • ${_formatDateTime(updatedAt)}';
    }
    if (updatedAt != null) {
      return 'Última ubicación recibida $ageText • '
          '${_formatDateTime(updatedAt)}. Se conserva en el mapa, pero puede '
          'estar desactualizada.';
    }
    return 'El servidor no confirmó que el GPS esté activo ni informó '
        'la hora de esta ubicación.';
  }

  Future<void> _openNavigation(
    BuildContext context,
    ScannedDonation donation,
    String pointLabel,
  ) async {
    final destination = donation.hasPickupCoordinates
        ? '${donation.latitudPunto!.toStringAsFixed(7)},'
              '${donation.longitudPunto!.toStringAsFixed(7)}'
        : pointLabel.trim();
    if (destination.isEmpty) return;

    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination='
      '${Uri.encodeComponent(destination)}&travelmode=driving',
    );
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se pudo abrir la aplicación de navegación.'),
            ),
          );
        }
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo abrir la aplicación de navegación.'),
          ),
        );
      }
    }
  }

  String _formatDateTime(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }
}

class _CollectorLocationMap extends StatefulWidget {
  final ScannedDonation donation;
  final String pointLabel;
  final bool showCollectorLocationOutsideCampus;

  const _CollectorLocationMap({
    required this.donation,
    required this.pointLabel,
    required this.showCollectorLocationOutsideCampus,
  });

  @override
  State<_CollectorLocationMap> createState() => _CollectorLocationMapState();
}

class _CollectorLocationMapState extends State<_CollectorLocationMap>
    with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  late final List<LatLng> _cameraBoundsPoints;
  late final AnimationController _movement;
  LatLng? _fromCollectorPosition;
  LatLng? _toCollectorPosition;

  LatLng? _collectorPosition(ScannedDonation donation) =>
      donation.hasCollectorCoordinates
      ? LatLng(donation.latitudRecolector!, donation.longitudRecolector!)
      : null;

  @override
  void initState() {
    super.initState();
    _fromCollectorPosition = _toCollectorPosition = _collectorPosition(
      widget.donation,
    );
    final pickupPosition = _pickupPosition(widget.donation);
    _cameraBoundsPoints = [
      ...epnCampusBoundary,
      if (_toCollectorPosition != null) _toCollectorPosition!,
      if (pickupPosition != null) pickupPosition,
    ];
    _movement = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant _CollectorLocationMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextPosition = _collectorPosition(widget.donation);
    _includeCameraBoundPoint(nextPosition);
    _includeCameraBoundPoint(_pickupPosition(widget.donation));
    if (!_samePoint(_toCollectorPosition, nextPosition)) {
      final currentPosition = _positionAt(
        _fromCollectorPosition,
        _toCollectorPosition,
      );
      _fromCollectorPosition = currentPosition;
      _toCollectorPosition = nextPosition;
      if (currentPosition == null || nextPosition == null) {
        _movement.value = 1;
      } else {
        _movement.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _movement.dispose();
    _mapController.dispose();
    super.dispose();
  }

  LatLng? _pickupPosition(ScannedDonation donation) =>
      donation.hasPickupCoordinates
      ? LatLng(donation.latitudPunto!, donation.longitudPunto!)
      : null;

  void _includeCameraBoundPoint(LatLng? point) {
    if (point == null ||
        _cameraBoundsPoints.any((existing) => _samePoint(existing, point))) {
      return;
    }
    _cameraBoundsPoints.add(point);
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
    final pickupPosition = _pickupPosition(widget.donation);
    final cameraBounds = LatLngBounds.fromPoints(_cameraBoundsPoints);

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: 250,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final minZoom = _minimumContainedZoom(
              cameraBounds,
              constraints.biggest,
            );
            return FlutterMap(
              key: const ValueKey('donation-trace-location-map'),
              mapController: _mapController,
              options: MapOptions(
                initialCenter: cameraBounds.center,
                initialZoom: minZoom,
                maxZoom: 22,
                cameraConstraint: const CameraConstraint.unconstrained(),
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.donaty_movil',
                ),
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
                    final collectorPosition = _positionAt(
                      _fromCollectorPosition,
                      _toCollectorPosition,
                    );
                    final updatedAt = widget.donation.gpsActualizadoEn;
                    final locationAge = updatedAt == null
                        ? null
                        : DateTime.now().difference(updatedAt);
                    final locationIsFresh =
                        widget.donation.gpsActivo == true &&
                        locationAge != null &&
                        !locationAge.isNegative &&
                        locationAge <=
                            ScannedDonationLocationSection
                                ._locationFreshnessLimit;
                    final markers = <Marker>[
                      if (collectorPosition != null)
                        _traceMarker(
                          collectorPosition,
                          locationIsFresh
                              ? 'Ubicación actual del recolector'
                              : 'Última ubicación recibida del recolector',
                          locationIsFresh
                              ? const Color(0xFF008A62)
                              : const Color(0xFF8A5A00),
                        ),
                      if (pickupPosition != null)
                        _traceMarker(
                          pickupPosition,
                          widget.pointLabel.isEmpty
                              ? 'Punto de recolección'
                              : widget.pointLabel,
                          const Color(0xFF1565C0),
                        ),
                    ];
                    return MarkerLayer(markers: markers);
                  },
                ),
                RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('OpenStreetMap contributors'),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static Marker _traceMarker(LatLng point, String label, Color color) {
    return Marker(
      point: point,
      width: 220,
      height: 82,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            constraints: const BoxConstraints(maxWidth: 210),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 6),
              ],
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
          Icon(Icons.location_pin, color: color, size: 36),
        ],
      ),
    );
  }

  static double _minimumContainedZoom(LatLngBounds bounds, Size size) {
    const tileSize = 256.0;
    final width = size.width.isFinite ? size.width : 360;
    final height = size.height.isFinite ? size.height : 250;
    final longitudeSpan = bounds.east - bounds.west;
    final northMercator = _mercatorY(bounds.north);
    final southMercator = _mercatorY(bounds.south);
    final latitudeSpan = (northMercator - southMercator).abs();
    final widthScale = width * 360 / (tileSize * longitudeSpan);
    final heightScale = height * 2 * math.pi / (tileSize * latitudeSpan);
    return math.max(0, math.log(math.max(widthScale, heightScale)) / math.ln2);
  }

  static double _mercatorY(double latitude) {
    final radians = latitude * math.pi / 180;
    return math.log(math.tan(math.pi / 4 + radians / 2));
  }
}
