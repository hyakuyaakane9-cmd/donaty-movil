import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/constants/epn_campus_geofence.dart';
import 'package:donaty_movil/core/widgets/epn_geofence_map.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/epn_campus_map.dart';

class DonationLocationMap extends StatelessWidget {
  final String address;
  final int? buildingId;
  final String buildingName;
  final bool showCollectorLocation;
  final LatLng? collectorLocation;
  final String collectorLocationLabel;
  final DateTime? collectorLocationUpdatedAt;
  final bool collectorLocationLoading;
  final String? collectorLocationError;
  final VoidCallback? onRefreshCollectorLocation;

  const DonationLocationMap({
    super.key,
    required this.address,
    this.buildingId,
    this.buildingName = '',
    this.showCollectorLocation = false,
    this.collectorLocation,
    this.collectorLocationLabel = 'Ubicación GPS del recolector',
    this.collectorLocationUpdatedAt,
    this.collectorLocationLoading = false,
    this.collectorLocationError,
    this.onRefreshCollectorLocation,
  });

  EpnCampusBuilding? get _selectedCampusBuilding {
    final id = buildingId;
    if (id != null) {
      for (final building in epnCampusBuildings) {
        if (building.number == id && building.configuredForCollection) {
          return building;
        }
      }
    }

    final name = buildingName.trim();
    if (name.isNotEmpty) {
      final building = epnBuildingForLabel(name);
      if (building != null) return building;
    }

    return epnBuildingForLabel(address.split('·').last.trim());
  }

  @override
  Widget build(BuildContext context) {
    final selectedBuilding = _selectedCampusBuilding;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: showCollectorLocation
              ? EpnGeofenceMap(
                  location: collectorLocation,
                  markerLabel: collectorLocationLabel,
                  height: 280,
                  interactive: true,
                  showCampusBoundary: false,
                )
              : EpnCampusMap(
                  selectedBuilding: selectedBuilding,
                  points: const [],
                  onFacilityTapped: (_) {},
                  height: 210,
                  readOnly: true,
                  highlightOnlySelected: true,
                ),
        ),
        if (showCollectorLocation) ...[
          if (collectorLocation != null &&
              !isInsideEpnCampus(
                collectorLocation!.latitude,
                collectorLocation!.longitude,
              )) ...[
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
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  collectorLocationLabel,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              if (onRefreshCollectorLocation != null)
                IconButton(
                  tooltip: 'Actualizar ubicación',
                  onPressed: collectorLocationLoading
                      ? null
                      : onRefreshCollectorLocation,
                  icon: const Icon(Icons.refresh),
                ),
            ],
          ),
          if (collectorLocationLoading)
            const LinearProgressIndicator(minHeight: 2),
          if (collectorLocationError != null)
            Text(
              collectorLocationError!,
              style: const TextStyle(
                color: CampaignColors.primaryDark,
                fontSize: 12,
              ),
            )
          else if (collectorLocation == null && !collectorLocationLoading)
            const Text(
              'El recolector aún no ha enviado una ubicación GPS para esta asignación.',
              style: TextStyle(fontSize: 12, color: CampaignColors.muted),
            )
          else if (collectorLocation != null) ...[
            Text(
              'Coordenadas: ${collectorLocation!.latitude.toStringAsFixed(6)}, '
              '${collectorLocation!.longitude.toStringAsFixed(6)}',
              style: const TextStyle(fontSize: 12),
            ),
            if (collectorLocationUpdatedAt != null)
              Text(
                'Actualizada: ${_formatDate(collectorLocationUpdatedAt!)}',
                style: const TextStyle(fontSize: 12),
              ),
            const Text(
              'Mapa © OpenStreetMap contributors. Puedes moverlo y acercar o alejar.',
              style: TextStyle(fontSize: 12, color: CampaignColors.muted),
            ),
          ],
        ],
        if (address.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.place_outlined,
                size: 18,
                color: CampaignColors.primaryDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(address, style: const TextStyle(fontSize: 13)),
              ),
            ],
          ),
        ],
        if (!showCollectorLocation && selectedBuilding == null)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'No se recibió el edificio de recolección; el plano se muestra '
              'sin un punto seleccionado.',
              style: TextStyle(fontSize: 12, color: CampaignColors.muted),
            ),
          ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }
}
