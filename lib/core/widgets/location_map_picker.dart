import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/config/app_environment.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/epn_campus_map.dart';

class LocationMapPicker extends StatefulWidget {
  final bool collectorMode;

  const LocationMapPicker({super.key, this.collectorMode = false});

  @override
  State<LocationMapPicker> createState() => _LocationMapPickerState();
}

enum LocationSelectionSource { realGps, simulated, map }

class LocationSelection {
  final String address;
  final LatLng coordinates;
  final LocationSelectionSource source;
  final EpnCampusBuilding? building;

  const LocationSelection({
    required this.address,
    required this.coordinates,
    required this.source,
    this.building,
  });

  bool get isSimulated => source == LocationSelectionSource.simulated;
}

class _LocationMapPickerState extends State<LocationMapPicker> {
  static const LatLng _defaultCenter = LatLng(-0.1807, -78.4678);
  static const LatLng _insideTestPoint = LatLng(-0.210145, -78.488712);
  static const LatLng _outsideTestPoint = LatLng(-0.1807, -78.4678);

  late final Geocoding _geocoding = Geocoding();
  LatLng? _selectedPoint;
  LocationSelectionSource? _selectionSource;
  bool _loadingLocation = false;
  bool _resolvingAddress = false;

  Future<void> _useCurrentLocation() async {
    setState(() => _loadingLocation = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('Activa la ubicación del dispositivo.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('No se concedió permiso para obtener la ubicación.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      setState(() {
        _selectedPoint = LatLng(position.latitude, position.longitude);
        _selectionSource = LocationSelectionSource.realGps;
      });
    } catch (error) {
      if (!mounted) return;
      AppDialog.info(
        context,
        error.toString().replaceFirst('Exception: ', ''),
        title: 'No se pudo obtener la ubicación',
      );
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  void _simulateLocation(LatLng point) {
    if (!gpsSimulatorEnabled) return;
    setState(() {
      _selectedPoint = point;
      _selectionSource = LocationSelectionSource.simulated;
    });
  }

  void _selectMapPoint(LatLng point) {
    if (widget.collectorMode) return;
    setState(() {
      _selectedPoint = point;
      _selectionSource = LocationSelectionSource.map;
    });
  }

  Future<void> _confirmLocation() async {
    final point = _selectedPoint;
    if (point == null || _resolvingAddress) {
      return;
    }

    if (widget.collectorMode) {
      if (_selectionSource != LocationSelectionSource.realGps) {
        await AppDialog.info(
          context,
          'Obtén la ubicación actual por GPS antes de confirmarla.',
          title: 'Ubicación GPS requerida',
        );
        return;
      }
      final coordinateLabel =
          'Lat ${point.latitude.toStringAsFixed(6)}, '
          'Lon ${point.longitude.toStringAsFixed(6)}';
      _returnSelection(
        LocationSelection(
          address: _selectionSource == LocationSelectionSource.simulated
              ? 'SIMULACIÓN (no GPS real) · $coordinateLabel'
              : coordinateLabel,
          coordinates: point,
          source: _selectionSource!,
        ),
      );
      return;
    }

    setState(() => _resolvingAddress = true);
    try {
      final placemarks = await _geocoding.placemarkFromCoordinates(
        point.latitude,
        point.longitude,
      );
      final place = placemarks.isEmpty ? null : placemarks.first;
      final address = place == null ? '' : _formatAddress(place);
      if (!mounted) return;

      final coordinateLabel =
          'Lat ${point.latitude.toStringAsFixed(6)}, '
          'Lon ${point.longitude.toStringAsFixed(6)}';
      final resolvedAddress = address.isNotEmpty ? address : coordinateLabel;
      _returnSelection(
        LocationSelection(
          address: _selectionSource == LocationSelectionSource.simulated
              ? 'SIMULACIÓN (no GPS real) · $resolvedAddress'
              : resolvedAddress,
          coordinates: point,
          source: _selectionSource!,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      if (_selectionSource == LocationSelectionSource.simulated) {
        _returnSelection(
          LocationSelection(
            address:
                'SIMULACIÓN (no GPS real) · '
                'Lat ${point.latitude.toStringAsFixed(6)}, '
                'Lon ${point.longitude.toStringAsFixed(6)}',
            coordinates: point,
            source: LocationSelectionSource.simulated,
          ),
        );
      } else {
        AppDialog.info(
          context,
          'No se pudo obtener la dirección de este punto. Selecciona otro '
          'punto o intenta de nuevo.',
          title: 'Dirección no disponible',
        );
      }
    } finally {
      if (mounted) setState(() => _resolvingAddress = false);
    }
  }

  void _returnSelection(LocationSelection selection) {
    if (widget.collectorMode) {
      Navigator.of(context).pop<LocationSelection>(selection);
    } else {
      Navigator.of(context).pop<String>(selection.address);
    }
  }

  String _formatAddress(Placemark place) {
    final parts = <String>[
      place.street ?? '',
      place.subLocality ?? '',
      place.locality ?? '',
      place.administrativeArea ?? '',
      place.country ?? '',
    ].map((part) => part.trim()).where((part) => part.isNotEmpty).toSet();
    return parts.join(', ');
  }

  Widget _testLocationControls() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Modo de prueba (no envía GPS real)',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: _loadingLocation ? null : _useCurrentLocation,
                child: const Text('GPS real'),
              ),
              OutlinedButton(
                onPressed: () => _simulateLocation(_insideTestPoint),
                child: const Text('Simular dentro de la EPN'),
              ),
              OutlinedButton(
                onPressed: () => _simulateLocation(_outsideTestPoint),
                child: const Text('Simular fuera de la EPN'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedPoint = _selectedPoint;
    final canConfirm = selectedPoint != null && !_resolvingAddress;

    return Dialog.fullscreen(
      child: Scaffold(
        appBar: DonatyAppBar(
          title: widget.collectorMode
              ? 'Ubicación de recolección'
              : 'Seleccionar Ubicación',
          subtitle: widget.collectorMode
              ? 'Confirma dónde se recogerá la donación'
              : 'Marca el punto de recolección en el mapa',
          leading: IconButton(
            tooltip: 'Cerrar mapa',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
          actions: [
            IconButton(
              tooltip: 'Usar mi ubicación',
              onPressed: _loadingLocation ? null : _useCurrentLocation,
              icon: _loadingLocation
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_outlined),
            ),
          ],
        ),
        body: Column(
          children: [
            if (!widget.collectorMode && gpsSimulatorEnabled)
              _testLocationControls(),
            Expanded(
              child: Stack(
                children: [
                  _buildGeographicMap(selectedPoint),
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFFF2F4F7,
                          ).withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(_statusText, textAlign: TextAlign.center),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: canConfirm ? _confirmLocation : null,
            icon: _resolvingAddress
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check),
            label: Text(
              _resolvingAddress
                  ? 'Obteniendo dirección...'
                  : widget.collectorMode
                  ? 'Revisar y confirmar'
                  : 'Confirmar punto',
            ),
          ),
        ),
      ),
    );
  }

  String get _statusText {
    if (_selectedPoint == null) {
      return widget.collectorMode
          ? 'Marca el punto de recolección en OpenStreetMap.'
          : 'Selecciona una ubicación.';
    }
    final simulated = _selectionSource == LocationSelectionSource.simulated;
    if (widget.collectorMode) {
      return 'Punto marcado en OpenStreetMap'
          '${simulated ? ' · Ubicación simulada' : ''}';
    }
    return 'Ubicación seleccionada${simulated ? ' · Ubicación simulada' : ''}';
  }

  Widget _buildGeographicMap(LatLng? selectedPoint) {
    return FlutterMap(
      key: ValueKey(
        selectedPoint == null
            ? 'default-map'
            : '${selectedPoint.latitude}_${selectedPoint.longitude}',
      ),
      options: MapOptions(
        initialCenter: selectedPoint ?? _defaultCenter,
        initialZoom: selectedPoint == null ? 13 : 16,
        interactionOptions: InteractionOptions(
          flags: widget.collectorMode
              ? InteractiveFlag.none
              : InteractiveFlag.all,
        ),
        onTap: widget.collectorMode
            ? null
            : (_, point) => _selectMapPoint(point),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.donaty_movil',
        ),
        if (selectedPoint != null)
          MarkerLayer(
            markers: [
              Marker(
                point: selectedPoint,
                width: 44,
                height: 52,
                child: const Icon(
                  Icons.location_pin,
                  color: CampaignColors.primary,
                  size: 44,
                ),
              ),
            ],
          ),
        RichAttributionWidget(
          attributions: [TextSourceAttribution('OpenStreetMap contributors')],
        ),
      ],
    );
  }
}
