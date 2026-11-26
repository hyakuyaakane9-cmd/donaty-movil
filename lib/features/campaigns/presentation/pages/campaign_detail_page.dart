// PANTALLA: Detalle de campaña para donantes y recolectores.
// FUNCIÓN: Mostrar la información y permitir elegir una categoría.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/constants/campaign_admin_endpoints.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/location/collector_location_tracking_policy.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/widgets/epn_geofence_map.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/presentation/widgets/campaign_cover_image.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_assignment_models.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/collector_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donation_categories_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donor_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/pages/campaign_category_donations_page.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_donations_page.dart';
import 'package:donaty_movil/features/donations/presentation/pages/donor_donations_page.dart';

class CampaignDetailPage extends StatelessWidget {
  final Campaign campaign;
  final String role;
  final String userId;

  const CampaignDetailPage({
    super.key,
    required this.campaign,
    required this.role,
    this.userId = '',
  });

  void _openCategory(BuildContext context, DonationCategory category) {
    final canRegisterDonations = campaign.canAcceptDonationsAt(DateTime.now());
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CampaignCategoryDonationsPage(
          campaignId: campaign.id,
          campaignName: campaign.titulo,
          role: role,
          category: category,
          canRegisterDonations: canRegisterDonations,
          donationUnavailableMessage:
              campaign.canAcceptDonations && !canRegisterDonations
              ? 'Fuera del horario de atención. Revisa los días y horas indicados en la campaña para registrar donaciones.'
              : null,
        ),
      ),
    );
  }

  void _openCampaignDonations(BuildContext context) {
    final canRegisterDonations = campaign.canAcceptDonationsAt(DateTime.now());
    if (AppRoles.normalize(role) == AppRoles.donante) {
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider<DonorDonationsBloc>(
            create: (_) =>
                sl<DonorDonationsBloc>()..add(const DonorDonationsRequested()),
            child: DonorDonationsPage(campaignId: campaign.id),
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<CollectorDonationsBloc>(
          create: (_) =>
              sl<CollectorDonationsBloc>()
                ..add(const CollectorDonationsRequested()),
          child: CollectorDonationsPage(
            campaignId: campaign.id,
            campaignName: campaign.titulo,
            canRegisterDonations: canRegisterDonations,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final normalizedRole = AppRoles.normalize(role);
    final canDonate =
        normalizedRole == AppRoles.donante ||
        normalizedRole == AppRoles.recolector;
    final isPublicView = canDonate;
    final active = campaign.canAcceptDonations;
    final canRegisterDonations = campaign.canAcceptDonationsAt(DateTime.now());
    final isOutsideAttentionHours = active && !canRegisterDonations;

    return Scaffold(
      backgroundColor: const Color(0xFFD1D7DE), // Fondo general suave M3
      appBar: DonatyAppBar(
        title: campaign.titulo.isEmpty ? 'Detalle de Campaña' : campaign.titulo,
        subtitle: 'Información y categorías de la campaña',
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Imagen principal de cabecera con bordes sutiles y sombra
            Container(
              height: 220,
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: double.infinity,
                  child: CampaignCoverImage(imageUrl: campaign.imagenUrl),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    campaign.titulo.isEmpty
                        ? 'Campaña sin título'
                        : campaign.titulo,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF2B3440),
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Descripción
                  const Text(
                    'Sobre esta campaña',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2B3440),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    campaign.descripcion.isEmpty
                        ? 'Sin descripción disponible.'
                        : campaign.descripcion,
                    style: const TextStyle(
                      height: 1.6,
                      color: Color(0xFF566575),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (isPublicView && campaign.ubicacion.trim().isNotEmpty)
                    _DetailRow(
                      icon: Icons.place_outlined,
                      text: 'Punto de recolección: ${campaign.ubicacion}',
                    ),

                  if (normalizedRole == AppRoles.recolector)
                    _AssignedCollectionPointSection(
                      campaignId: campaign.id,
                      collectorId: userId,
                    ),

                  if (isPublicView)
                    if (campaign.createdAt != null ||
                        campaign.dateRangeLabel != null ||
                        campaign.periodoAcademico.isNotEmpty ||
                        campaign.diasAtencion.isNotEmpty ||
                        campaign.dailyScheduleLabel != null)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F4F7),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFF9AA6B2)),
                        ),
                        child: Column(
                          children: [
                            if (campaign.createdAt != null)
                              _DetailRow(
                                icon: Icons.schedule_outlined,
                                text:
                                    'Creada el ${formatCampaignDate(campaign.createdAt!)}',
                              ),
                            if (campaign.createdAt != null &&
                                campaign.dateRangeLabel != null)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Divider(
                                  height: 1,
                                  color: Color(0xFF9AA6B2),
                                ),
                              ),
                            if (campaign.dateRangeLabel != null)
                              _DetailRow(
                                icon: Icons.calendar_month_outlined,
                                text: campaign.dateRangeLabel!,
                              ),
                            if (campaign.dailyScheduleLabel != null)
                              _DetailRow(
                                icon: Icons.schedule_outlined,
                                text: campaign.dailyScheduleLabel!,
                              ),
                            if (campaign.periodoAcademico.isNotEmpty)
                              _DetailRow(
                                icon: Icons.school_outlined,
                                text:
                                    'Período académico: ${campaign.periodoAcademico}',
                              ),
                            if (campaign.diasAtencion.isNotEmpty)
                              _DetailRow(
                                icon: Icons.event_available_outlined,
                                text:
                                    'Días de atención: ${formatCampaignAttentionDays(campaign.diasAtencion)}',
                              ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F4F7),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFF9AA6B2)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _DetailRow(
                              icon: Icons.flag_outlined,
                              text: switch (campaign.status) {
                                CampaignStatus.active => 'Estado: En curso',
                                CampaignStatus.upcoming =>
                                  'Estado: Próximamente',
                                CampaignStatus.finished => 'Estado: Finalizada',
                              },
                            ),
                            if (campaign.dateRangeLabel != null)
                              _DetailRow(
                                icon: Icons.calendar_month_outlined,
                                text: campaign.dateRangeLabel!,
                              ),
                            if (campaign.periodoAcademico.isNotEmpty ||
                                campaign.diasAtencion.isNotEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Divider(
                                  height: 1,
                                  color: Color(0xFF9AA6B2),
                                ),
                              ),
                            if (campaign.periodoAcademico.isNotEmpty)
                              _DetailRow(
                                icon: Icons.school_outlined,
                                text:
                                    'Período académico: ${campaign.periodoAcademico}',
                              ),
                            if (campaign.diasAtencion.isNotEmpty)
                              _DetailRow(
                                icon: Icons.event_available_outlined,
                                text:
                                    'Días de atención: ${formatCampaignAttentionDays(campaign.diasAtencion)}',
                              ),
                            if (campaign.horaInicio.isNotEmpty ||
                                campaign.horaFin.isNotEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Divider(
                                  height: 1,
                                  color: Color(0xFF9AA6B2),
                                ),
                              ),
                            if (campaign.horaInicio.isNotEmpty ||
                                campaign.horaFin.isNotEmpty)
                              _DetailRow(
                                icon: Icons.schedule_outlined,
                                text:
                                    'Horario (America/Guayaquil): '
                                    '${campaign.horaInicio.isEmpty ? 'No definido' : campaign.horaInicio}'
                                    '–${campaign.horaFin.isEmpty ? 'No definido' : campaign.horaFin}',
                              ),
                            if (campaign.categoria.isNotEmpty ||
                                campaign.ubicacion.isNotEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Divider(
                                  height: 1,
                                  color: Color(0xFF9AA6B2),
                                ),
                              ),
                            if (campaign.categoria.isNotEmpty)
                              _DetailRow(
                                icon: Icons.category_outlined,
                                text: campaign.categoria,
                              ),
                            if (campaign.ubicacion.isNotEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Divider(
                                  height: 1,
                                  color: Color(0xFF9AA6B2),
                                ),
                              ),
                            if (campaign.ubicacion.isNotEmpty)
                              _DetailRow(
                                icon: Icons.location_on_outlined,
                                text: campaign.ubicacion,
                              ),
                            if (campaign.meta != null ||
                                campaign.numeroRecolectores != null ||
                                campaign.totalPuntosRecoleccion > 0) ...[
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Divider(
                                  height: 1,
                                  color: Color(0xFF9AA6B2),
                                ),
                              ),
                              if (campaign.meta != null)
                                _DetailRow(
                                  icon: Icons.flag_circle_outlined,
                                  text:
                                      'Meta de donaciones: ${campaign.meta!.toInt()}',
                                ),
                              if (campaign.numeroRecolectores != null)
                                _DetailRow(
                                  icon: Icons.people_outline,
                                  text:
                                      'Capacidad de recolectores: ${campaign.numeroRecolectores}',
                                ),
                              if (campaign.totalPuntosRecoleccion > 0)
                                _DetailRow(
                                  icon: Icons.place_outlined,
                                  text:
                                      'Puntos de recolección activos: ${campaign.totalPuntosRecoleccion}',
                                ),
                            ],
                          ],
                        ),
                      ),

                  if (canDonate) ...[
                    const SizedBox(height: 24),
                    _CampaignCategorySection(
                      campaign: campaign,
                      donorView: isPublicView,
                      onSelect: (category) => _openCategory(context, category),
                    ),
                    if (!active) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F4F7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF9AA6B2)),
                        ),
                        child: Text(
                          campaign.isFinalized
                              ? 'Esta campaña ha finalizado. Ya no se pueden registrar más donaciones.'
                              : campaign.isInactive
                              ? 'Esta campaña está inactiva. No se pueden registrar más donaciones.'
                              : 'Esta campaña todavía no está activa. No se pueden registrar más donaciones.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF566575),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                    if (isOutsideAttentionHours) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4E5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE6A23C)),
                        ),
                        child: const Text(
                          'Fuera del horario de atención. Puedes consultar la campaña, pero no registrar donaciones hasta el próximo horario habilitado.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF704B00),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _openCampaignDonations(context),
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: Text(
                        normalizedRole == AppRoles.donante
                            ? 'Ver mis donaciones de esta campaña'
                            : 'Consultar donaciones de esta campaña',
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssignedCollectionPointSection extends StatefulWidget {
  final String campaignId;
  final String collectorId;

  const _AssignedCollectionPointSection({
    required this.campaignId,
    required this.collectorId,
  });

  @override
  State<_AssignedCollectionPointSection> createState() =>
      _AssignedCollectionPointSectionState();
}

class _AssignedCollectionPointSectionState
    extends State<_AssignedCollectionPointSection> {
  static const _locationRefreshInterval = Duration(seconds: 5);
  static const _locationFreshnessLimit = Duration(minutes: 5);

  Timer? _locationRefreshTimer;
  List<Map<String, dynamic>> _assignments = const [];
  CampaignAssignmentSnapshot? _responsibles;
  LatLng? _collectorLocation;
  DateTime? _collectorLocationCapturedAt;
  bool _loadingAssignments = true;
  bool _loadingLocation = false;
  String? _assignmentError;
  bool _loadingResponsibles = true;
  bool _responsiblesUnavailable = false;
  String? _locationError;
  bool _locationIsSimulated = false;

  @override
  void initState() {
    super.initState();
    if (widget.collectorId.isEmpty) {
      _loadingAssignments = false;
      _loadingResponsibles = false;
      return;
    }
    _loadAssignments();
    _loadResponsibles();
    _loadCollectorLocation();
    _locationRefreshTimer = Timer.periodic(
      _locationRefreshInterval,
      (_) => _loadCollectorLocation(),
    );
  }

  @override
  void didUpdateWidget(covariant _AssignedCollectionPointSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.campaignId != widget.campaignId ||
        oldWidget.collectorId != widget.collectorId) {
      if (widget.collectorId.isEmpty) {
        setState(() {
          _loadingAssignments = false;
          _loadingResponsibles = false;
        });
        return;
      }
      _loadAssignments();
      _loadResponsibles();
    }
  }

  @override
  void dispose() {
    _locationRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadAssignments() async {
    setState(() {
      _loadingAssignments = true;
      _assignmentError = null;
    });
    try {
      final response = await sl<DioClient>().dio.get(
        '/api/recolector/asignaciones-vigentes',
      );
      final body = response.data;
      final items = body is Map ? body['items'] : null;
      if (items is! List) {
        throw const FormatException(
          'El servidor devolvió una respuesta de asignaciones no válida.',
        );
      }
      final assignments = items
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .where((item) => item['campanaId']?.toString() == widget.campaignId)
          .toList();
      if (mounted) setState(() => _assignments = assignments);
    } catch (error) {
      debugPrint(
        'No se pudo consultar el punto asignado de la campaña '
        '${widget.campaignId}: $error',
      );
      if (mounted) {
        setState(() {
          _assignmentError =
              'No se pudo cargar tu punto de recolección. Inténtalo de nuevo.';
        });
      }
    } finally {
      if (mounted) setState(() => _loadingAssignments = false);
    }
  }

  Future<void> _loadResponsibles() async {
    if (mounted) {
      setState(() {
        _loadingResponsibles = true;
        _responsiblesUnavailable = false;
      });
    }
    try {
      final response = await sl<DioClient>().dio.get(
        CampaignAdminEndpoints.collectorDistribution(widget.campaignId),
      );
      final snapshot = CampaignAssignmentSnapshot.fromJson(response.data);
      if (snapshot.campaignId.isNotEmpty &&
          snapshot.campaignId != widget.campaignId) {
        throw const FormatException(
          'La respuesta de responsables corresponde a otra campaña.',
        );
      }
      if (!mounted) return;
      setState(() {
        _responsibles = snapshot;
        _responsiblesUnavailable = false;
      });
    } catch (error) {
      debugPrint(
        'No se pudo consultar a los responsables de la campaña '
        '${widget.campaignId}: $error',
      );
      if (mounted) setState(() => _responsiblesUnavailable = true);
    } finally {
      if (mounted) setState(() => _loadingResponsibles = false);
    }
  }

  Widget _responsiblesSection() {
    if (_loadingResponsibles) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_responsiblesUnavailable || _responsibles == null) {
      return Row(
        children: [
          const Expanded(
            child: Text(
              'No se pudo cargar quiénes están asignados a tu punto.',
              style: TextStyle(color: Color(0xFF566575)),
            ),
          ),
          TextButton(
            onPressed: _loadResponsibles,
            child: const Text('Reintentar'),
          ),
        ],
      );
    }
    final points = _responsibles!.points
        .where(
          (point) =>
              point.collectors.any(
                (collector) => collector.id == widget.collectorId,
              ) ||
              point.principalCollectorId == widget.collectorId,
        )
        .toList();
    if (points.isEmpty) {
      return const Text(
        'No hay responsables asignados a tu punto en esta campaña.',
        style: TextStyle(color: Color(0xFF566575)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Responsables de mi punto',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        for (final point in points) ...[..._pointResponsibleLines(point)],
      ],
    );
  }

  List<Widget> _pointResponsibleLines(CampaignPointAssignment point) {
    final principalName = point.principalCollector?.fullName ?? '';
    final secondaryNames = point.secondaryCollectors
        .map((collector) => collector.fullName)
        .where((name) => name.isNotEmpty)
        .toList();
    final hasUnnamedSecondary = point.secondaryCollectors.any(
      (collector) => collector.fullName.isEmpty,
    );
    return [
      const SizedBox(height: 8),
      Text(
        point.pointName.isNotEmpty ? point.pointName : point.pointId,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      Text(
        point.principalCollectorId == widget.collectorId
            ? 'Tu rol: Recolector principal'
            : 'Tu rol: Recolector secundario',
      ),
      Text(
        principalName.isEmpty
            ? 'Principal: nombre no disponible'
            : 'Principal: $principalName',
      ),
      Text(
        point.secondaryCollectors.isEmpty
            ? 'Secundarios: Ninguno'
            : 'Secundarios: ${secondaryNames.isEmpty ? 'nombres no disponibles' : secondaryNames.join(', ')}'
                  '${hasUnnamedSecondary ? ' (faltan nombres en los datos recibidos)' : ''}',
      ),
    ];
  }

  Future<void> _loadCollectorLocation() async {
    if (_loadingLocation) return;
    if (mounted) setState(() => _loadingLocation = true);
    try {
      final response = await sl<DioClient>().dio.get(
        '/api/recolectores/ubicacion',
      );
      final body = response.data;
      if (body is! Map) {
        throw const FormatException(
          'El servidor devolvió una ubicación no válida.',
        );
      }
      final rawLocation = body['ubicacion'];
      LatLng? position;
      DateTime? capturedAt;
      if (rawLocation is Map) {
        final latitude = double.tryParse(
          rawLocation['latitud']?.toString() ?? '',
        );
        final longitude = double.tryParse(
          rawLocation['longitud']?.toString() ?? '',
        );
        if (latitude != null &&
            longitude != null &&
            latitude >= -90 &&
            latitude <= 90 &&
            longitude >= -180 &&
            longitude <= 180) {
          position = LatLng(latitude, longitude);
        }
        final capturedAtRaw =
            rawLocation['capturadoEn'] ?? rawLocation['actualizadoEn'];
        if (capturedAtRaw is String) {
          capturedAt = DateTime.tryParse(capturedAtRaw)?.toLocal();
        }
      }
      if (!mounted) return;
      setState(() {
        _collectorLocation = position;
        _collectorLocationCapturedAt = capturedAt;
        _locationIsSimulated = body['simulada'] == true;
        _locationError = null;
      });
    } catch (error) {
      if (mounted) setState(() => _locationError = error.toString());
    } finally {
      if (mounted) {
        setState(() => _loadingLocation = false);
      } else {
        _loadingLocation = false;
      }
    }
  }

  bool get _locationIsFresh {
    final capturedAt = _collectorLocationCapturedAt;
    if (capturedAt == null || _collectorLocation == null) return false;
    final age = DateTime.now().difference(capturedAt);
    return !age.isNegative && age <= _locationFreshnessLimit;
  }

  String _locationAgeLabel() {
    final capturedAt = _collectorLocationCapturedAt;
    if (capturedAt == null) return 'No hay una ubicación GPS registrada.';
    final age = DateTime.now().difference(capturedAt);
    if (age.isNegative) return 'La fecha de ubicación no es válida.';
    if (age.inMinutes < 1) return 'Actualizada hace menos de un minuto.';
    return 'Última captura hace ${age.inMinutes} min.';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.collectorId.isEmpty) return const SizedBox.shrink();
    final ownPointContent = <Widget>[];
    if (_loadingAssignments) {
      ownPointContent.add(
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    } else if (_assignmentError != null) {
      ownPointContent.add(
        _assignmentMessage(_assignmentError!, icon: Icons.error_outline),
      );
      ownPointContent.add(
        TextButton.icon(
          onPressed: _loadAssignments,
          icon: const Icon(Icons.refresh),
          label: const Text('Volver a cargar mi punto'),
        ),
      );
    } else if (_assignments.isEmpty) {
      ownPointContent.add(
        const Text(
          'No tienes un punto de recolección asignado en esta campaña.',
        ),
      );
    } else {
      ownPointContent.addAll([
        const Text(
          'Mi punto de recolección',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2B3440),
          ),
        ),
        const SizedBox(height: 10),
        for (final item in _assignments) _assignmentCard(context, item),
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...ownPointContent,
        const SizedBox(height: 12),
        _responsiblesSection(),
      ],
    );
  }

  Widget _assignmentCard(BuildContext context, Map<String, dynamic> item) {
    String read(String key) => item[key]?.toString().trim() ?? '';
    final building = read('edificio');
    final floor = read('piso');
    final classroom = read('aula');
    final rawSchedule = item['horariosAtencion'];
    const weekdays = {
      1: 'Lunes',
      2: 'Martes',
      3: 'Miércoles',
      4: 'Jueves',
      5: 'Viernes',
      6: 'Sábado',
      7: 'Domingo',
    };
    final latitude = double.tryParse(read('latitud'));
    final longitude = double.tryParse(read('longitud'));
    final pickupLocation =
        latitude != null &&
            longitude != null &&
            latitude >= -90 &&
            latitude <= 90 &&
            longitude >= -180 &&
            longitude <= 180
        ? LatLng(latitude, longitude)
        : null;
    final details = [
      'Fecha de asignación: ${formatCollectorAssignmentDate(parseCollectorAssignmentDate(item['fechaAsignacion']))}',
      if (building.isNotEmpty) 'Edificio: $building',
      if (floor.isNotEmpty) 'Piso: $floor',
      if (classroom.isNotEmpty) 'Aula: $classroom',
      if (rawSchedule is List && rawSchedule.isNotEmpty)
        'Horarios de atención (America/Guayaquil): ${rawSchedule.whereType<Map>().map((schedule) => '${weekdays[int.tryParse('${schedule['diaSemana']}')] ?? 'Día no válido'} ${schedule['horaInicio'] ?? ''}–${schedule['horaFin'] ?? ''}').join('; ')}',
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      color: const Color(0xFFF2F4F7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: EpnGeofenceMap(
              location: _locationIsFresh && !_locationIsSimulated
                  ? _collectorLocation
                  : null,
              markerLabel: 'Ubicación GPS actual del recolector',
              pickupLocation: pickupLocation,
              pickupLocationLabel: read('puntoNombre').isEmpty
                  ? 'Punto de recolección asignado'
                  : read('puntoNombre'),
              fitLocations: true,
              interactive: true,
              height: 260,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _locationIsFresh && !_locationIsSimulated
                      ? _locationAgeLabel()
                      : _locationIsSimulated
                      ? 'La ubicación simulada no se muestra como GPS real.'
                      : _collectorLocation == null
                      ? 'No hay coordenadas GPS actuales para mostrar.'
                      : '${_locationAgeLabel()} No se muestra como ubicación actual.',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (_locationError != null)
                  Text(
                    'No se pudo actualizar la ubicación: $_locationError',
                    style: const TextStyle(color: Color(0xFFBA1A1A)),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _loadingLocation ? null : _loadCollectorLocation,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Actualizar ubicación'),
                  ),
                ),
                for (final detail in details)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      detail,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _assignmentMessage(String message, {required IconData icon}) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF2F4F7),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF566575)),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      );
}

class _CampaignCategorySection extends StatefulWidget {
  final Campaign campaign;
  final bool donorView;
  final ValueChanged<DonationCategory> onSelect;

  const _CampaignCategorySection({
    required this.campaign,
    required this.donorView,
    required this.onSelect,
  });

  @override
  State<_CampaignCategorySection> createState() =>
      _CampaignCategorySectionState();
}

class _CampaignCategorySectionState extends State<_CampaignCategorySection> {
  late final DonationCategoriesBloc _categoriesBloc;

  @override
  void initState() {
    super.initState();
    _categoriesBloc = sl<DonationCategoriesBloc>()
      ..add(DonationCategoriesRequested(campaignId: widget.campaign.id));
  }

  @override
  void dispose() {
    _categoriesBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DonationCategoriesBloc>.value(
      value: _categoriesBloc,
      child: BlocBuilder<DonationCategoriesBloc, DonationCategoriesState>(
        builder: (context, state) {
          final categories = state is DonationCategoriesLoaded
              ? state.categories.where((category) => category.active).toList()
              : const <DonationCategory>[];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              const Text(
                'Categorías de donación',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2B3440),
                ),
              ),
              const SizedBox(height: 12),
              if (state is DonationCategoriesInitial ||
                  state is DonationCategoriesLoading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: CircularProgressIndicator(color: Color(0xFF2B3440)),
                  ),
                )
              else if (state is DonationCategoriesFailure)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFDAD6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        state.message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF93000A),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFF2F4F7),
                          foregroundColor: const Color(0xFF2B3440),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () =>
                            context.read<DonationCategoriesBloc>().add(
                              DonationCategoriesRequested(
                                campaignId: widget.campaign.id,
                              ),
                            ),
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text(
                          'Reintentar',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                )
              else if (categories.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 24,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F4F7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF9AA6B2)),
                  ),
                  child: const Text(
                    'Esta campaña aún no tiene categorías activas.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF566575),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              else
                ...categories.map((category) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF9AA6B2)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          onTap: () => widget.onSelect(category),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF2F4F7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              _iconFor(category.iconKey),
                              color: const Color(0xFF2B3440),
                              size: 20,
                            ),
                          ),
                          title: Text(
                            category.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2B3440),
                            ),
                          ),
                          subtitle:
                              widget.donorView || category.description.isEmpty
                              ? null
                              : Text(
                                  category.description,
                                  style: const TextStyle(
                                    color: Color(0xFF566575),
                                  ),
                                ),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: Color(0xFF566575),
                          ),
                        ),
                        if (!widget.donorView &&
                            (category.formDescription.isNotEmpty ||
                                category.subcategories.isNotEmpty ||
                                category.fields.isNotEmpty ||
                                category.maxUnitsPerDonation != null))
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (category.formDescription.isNotEmpty)
                                  Text(
                                    category.formDescription,
                                    style: const TextStyle(
                                      color: Color(0xFF566575),
                                      height: 1.4,
                                    ),
                                  ),
                                if (category.subcategories.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Subcategorías: ${category.subcategories.map((item) => item.name).join(', ')}',
                                    style: const TextStyle(
                                      color: Color(0xFF2B3440),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                if (category.fields.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Información solicitada: ${category.fields.map((field) => field.label).join(', ')}',
                                    style: const TextStyle(
                                      color: Color(0xFF2B3440),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                if (category.maxUnitsPerDonation != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Máximo por donación: ${category.maxUnitsPerDonation} unidades',
                                    style: const TextStyle(
                                      color: Color(0xFF2B3440),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }

  IconData _iconFor(String key) => switch (key.trim().toLowerCase()) {
    'shirt' => Icons.checkroom_outlined,
    'coat' => Icons.dry_cleaning_outlined,
    _ => Icons.category_outlined,
  };
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _DetailRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F4F7),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFF2B3440)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFF2B3440),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
