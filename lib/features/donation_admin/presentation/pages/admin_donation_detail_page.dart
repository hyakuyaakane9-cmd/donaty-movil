import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/constants/campaign_admin_endpoints.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/widgets/donation_location_map.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';
import 'package:donaty_movil/features/donation_admin/presentation/bloc/admin_donations_bloc.dart';
import 'package:donaty_movil/features/donation_admin/presentation/widgets/admin_donation_widgets.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_usecases.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_default_fields.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_widgets.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_trace_sections.dart';

class AdminDonationDetailPage extends StatefulWidget {
  final String donationId;

  const AdminDonationDetailPage({super.key, required this.donationId});

  @override
  State<AdminDonationDetailPage> createState() =>
      _AdminDonationDetailPageState();
}

class _AdminDonationDetailPageState extends State<AdminDonationDetailPage> {
  AdminDonation? _last;
  bool _detailLoading = true;
  String? _detailError;
  bool _campaignClosed = false;
  Timer? _collectorLocationTimer;
  bool _collectorLocationRequestInProgress = false;
  bool _collectorLocationLoading = false;
  String? _collectorLocationError;
  LatLng? _collectorLocation;
  DateTime? _collectorLocationUpdatedAt;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDonation());
  }

  @override
  void dispose() {
    _collectorLocationTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadDonation() async {
    setState(() {
      _detailLoading = true;
      _detailError = null;
    });
    try {
      final donation = await sl<GetDonationByIdUseCase>()(widget.donationId);
      if (donation.id != widget.donationId) {
        throw StateError('El servidor devolvió otra donación.');
      }
      if (!mounted) return;
      final adminDonation = AdminDonation.fromDonation(donation);
      setState(() {
        _last = adminDonation;
        _campaignClosed = _campaignClosed || donation.campanaCerrada;
        _detailLoading = false;
      });
      unawaited(_loadCollectorLocation(adminDonation));
      _collectorLocationTimer?.cancel();
      if (adminDonation.hasCollector && adminDonation.campanaId.isNotEmpty) {
        _collectorLocationTimer = Timer.periodic(
          const Duration(seconds: 10),
          (_) => unawaited(_loadCollectorLocation(adminDonation)),
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _detailError = error.toString().replaceFirst('Failure: ', '');
        _detailLoading = false;
      });
    }
  }

  Future<void> _loadCollectorLocation(AdminDonation donation) async {
    if (_collectorLocationRequestInProgress) return;
    if (!donation.hasCollector || donation.campanaId.isEmpty) {
      if (mounted) {
        setState(() {
          _collectorLocation = null;
          _collectorLocationUpdatedAt = null;
          _collectorLocationLoading = false;
          _collectorLocationError = null;
        });
      }
      return;
    }

    _collectorLocationRequestInProgress = true;
    if (mounted) {
      setState(() {
        _collectorLocationLoading = true;
        _collectorLocationError = null;
      });
    }

    try {
      final response = await sl<DioClient>().dio.get(
        CampaignAdminEndpoints.collectorLocations(donation.campanaId),
      );
      final body = response.data;
      final rawLocations = body is Map ? body['ubicaciones'] : null;
      if (rawLocations is! List) {
        throw const FormatException(
          'El servidor devolvió ubicaciones GPS no válidas.',
        );
      }

      Map? latestLocation;
      DateTime? latestCaptureDate;
      for (final raw in rawLocations.whereType<Map>()) {
        final collector = raw['recolector'];
        final point = raw['punto'];
        final collectorId = collector is Map
            ? (collector['_id'] ?? collector['id'])?.toString()
            : null;
        final pointId = point is Map
            ? (point['_id'] ?? point['id'])?.toString()
            : null;
        if (collectorId != donation.recolectorId ||
            (donation.collectionPointId.isNotEmpty &&
                pointId != donation.collectionPointId)) {
          continue;
        }

        final capturedAt = DateTime.tryParse(
          (raw['capturadoEn'] ?? raw['actualizadoEn'])?.toString() ?? '',
        );
        if (latestLocation == null ||
            (capturedAt != null &&
                (latestCaptureDate == null ||
                    capturedAt.isAfter(latestCaptureDate)))) {
          latestLocation = raw;
          latestCaptureDate = capturedAt;
        }
      }

      final coordinates = latestLocation?['coordenadas'];
      final latitude = coordinates is Map
          ? double.tryParse(coordinates['latitud']?.toString() ?? '')
          : null;
      final longitude = coordinates is Map
          ? double.tryParse(coordinates['longitud']?.toString() ?? '')
          : null;
      final location =
          latitude != null &&
              longitude != null &&
              latitude.isFinite &&
              longitude.isFinite &&
              latitude >= -90 &&
              latitude <= 90 &&
              longitude >= -180 &&
              longitude <= 180
          ? LatLng(latitude, longitude)
          : null;

      if (mounted) {
        setState(() {
          _collectorLocation = location;
          _collectorLocationUpdatedAt = latestCaptureDate?.toLocal();
          _collectorLocationLoading = false;
          _collectorLocationError = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _collectorLocationLoading = false;
          _collectorLocationError = error is FormatException
              ? error.message
              : 'No se pudo consultar la ubicación del recolector.';
        });
      }
    } finally {
      _collectorLocationRequestInProgress = false;
    }
  }

  AdminDonation? _find(AdminDonationsState state) {
    if (state is! AdminDonationsLoaded) return null;
    for (final donation in state.items) {
      if (donation.id == widget.donationId) return donation;
    }
    return null;
  }

  Future<void> _pickAndAssign(AdminDonation donation) async {
    if (_campaignClosed || donation.campanaCerrada) return;
    final collector = await showCollectorPicker(context, donation: donation);
    if (collector == null || !mounted) return;

    context.read<AdminDonationsBloc>().add(
      AdminDonationAssignRequested(donation: donation, collector: collector),
    );
  }

  String _blockedMessage(AdminDonation donation) {
    switch (donation.status) {
      case DonationStatus.delivered:
        return 'Esta donación ya fue recolectada y entregada, por lo que no se '
            'puede reasignar.';
      case DonationStatus.returning:
      case DonationStatus.returned:
        return 'Esta donación está en proceso de devolución al donante, por lo '
            'que no se puede asignar.';
      default:
        return 'Esta donación está en estado "${donation.status.label}" y no '
            'admite asignación.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD1D7DE), // Fondo general suave M3
      appBar: const DonatyAppBar(
        title: 'Detalle de Donación',
        subtitle: 'Seguimiento y trazabilidad de donaciones',
      ),
      body: SafeArea(
        child: BlocConsumer<AdminDonationsBloc, AdminDonationsState>(
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;

            if (state is AdminAssignSuccess) {
              AppDialog.success(
                context,
                state.message,
                title: 'Asignación guardada',
              );
            } else if (state is AdminAssignFailure) {
              AppDialog.info(
                context,
                state.message,
                title: 'No se pudo asignar',
              );
            }
          },
          builder: (context, state) {
            if (_detailLoading) {
              return const Center(
                child: CircularProgressIndicator(color: CampaignColors.primary),
              );
            }
            if (_detailError != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_detailError!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _loadDonation,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              );
            }
            final found = _find(state);
            if (found != null) _last = found;
            final donation = found ?? _last;

            if (donation == null) {
              return const Center(
                child: Text(
                  'Donación no encontrada',
                  style: TextStyle(color: Color(0xFF566575)),
                ),
              );
            }

            final busy =
                state is AdminDonationsBusy && state.busyId == donation.id;
            final created = donation.createdAt;
            final campaignClosed = _campaignClosed || donation.campanaCerrada;
            final canAssign = !campaignClosed && donation.canAssign;
            final canReassign = !campaignClosed && donation.canReassign;
            final campaignName = donation.campanaNombre.isNotEmpty
                ? donation.campanaNombre
                : donation.campanaId.isNotEmpty
                ? 'Campaña (${donation.campanaId})'
                : 'Sin campaña';

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: CampaignColors.surfaceContainerLow,
                          border: Border.all(color: CampaignColors.border),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: CampaignColors.primary.withValues(
                                alpha: 0.06,
                              ),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 64,
                                height: 64,
                                child: donation.imagenUrl.isEmpty
                                    ? ColoredBox(
                                        color: CampaignColors.surfaceContainer,
                                        child: Icon(
                                          Icons.card_giftcard_outlined,
                                          size: 28,
                                          color:
                                              CampaignColors.primaryContainer,
                                        ),
                                      )
                                    : Image.network(
                                        donation.imagenUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            const ColoredBox(
                                              color: CampaignColors
                                                  .surfaceContainer,
                                              child: Icon(
                                                Icons.broken_image_outlined,
                                                color: CampaignColors.muted,
                                              ),
                                            ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              CampaignColors.surfaceContainer,
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: SelectableText(
                                          '#${donation.id.toUpperCase()}',
                                          style: const TextStyle(
                                            color:
                                                CampaignColors.primaryContainer,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ),
                                      DonationStatusChip(
                                        status: donation.status,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    donation.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: CampaignColors.primary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Cantidad: ${donation.cantidad}',
                                    style: const TextStyle(
                                      color: CampaignColors.primaryContainer,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Donante: ${donation.donanteNombre.isEmpty ? 'Sin datos' : donation.donanteNombre}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: CampaignColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: canAssign
                              ? CampaignColors.secondaryFixed.withValues(
                                  alpha: 0.5,
                                )
                              : canReassign
                              ? CampaignColors.surfaceContainerHigh
                              : CampaignColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: canAssign || canReassign
                                    ? CampaignColors.secondaryContainer
                                          .withValues(alpha: 0.3)
                                    : CampaignColors.surfaceContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                canAssign || canReassign
                                    ? Icons.assignment_late_outlined
                                    : Icons.verified_user_outlined,
                                size: 22,
                                color: canAssign || canReassign
                                    ? CampaignColors.onSecondaryFixed
                                    : CampaignColors.onTertiaryFixedVariant,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    canAssign
                                        ? 'Pendiente de asignación'
                                        : canReassign
                                        ? 'Reasignación disponible'
                                        : 'Seguimiento protegido',
                                    style: TextStyle(
                                      color: canAssign
                                          ? CampaignColors.onSecondaryFixed
                                          : CampaignColors.primary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    canAssign
                                        ? 'Donación pendiente. Selecciona un recolector '
                                              'autorizado para iniciar la cadena de custodia.'
                                        : canReassign
                                        ? 'La donación está asignada y todavía puede cambiarse '
                                              'de recolector.'
                                        : 'El estado actual mantiene la asignación protegida.',
                                    style: TextStyle(
                                      color: canAssign
                                          ? const Color(0xFF566575)
                                          : CampaignColors.muted,
                                      fontSize: 12,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      TraceSection(
                        title: 'Custodia y Recolección',
                        icon: Icons.badge_outlined,
                        adminStyle: true,
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: CampaignColors.tertiaryFixed.withValues(
                              alpha: 0.3,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                size: 13,
                                color: CampaignColors.onTertiaryFixedVariant,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Acreditados',
                                style: TextStyle(
                                  color: CampaignColors.onTertiaryFixedVariant,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        child: Column(
                          children: [
                            TraceActor(
                              icon: Icons.volunteer_activism_outlined,
                              role: 'Donante',
                              name: donation.donanteNombre.isEmpty
                                  ? 'Sin datos'
                                  : donation.donanteNombre,
                              detail: donation.donanteEmail.isEmpty
                                  ? null
                                  : donation.donanteEmail,
                              complete: true,
                              last: !donation.hasCollector,
                              adminStyle: true,
                            ),
                            if (donation.hasCollector)
                              TraceActor(
                                icon: Icons.local_shipping_outlined,
                                role: 'Recolector asignado',
                                name: donation.recolectorNombre,
                                detail: donation.recolectorTelefono.isEmpty
                                    ? null
                                    : donation.recolectorTelefono,
                                active:
                                    donation.status ==
                                        DonationStatus.assigned ||
                                    donation.status ==
                                        DonationStatus.pendingPickup ||
                                    donation.status == DonationStatus.collected,
                                last: true,
                                adminStyle: true,
                              ),
                            const SizedBox(height: 12),
                            if (canAssign || canReassign)
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor:
                                        CampaignColors.primaryContainer,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  onPressed: busy
                                      ? null
                                      : () => _pickAndAssign(donation),
                                  icon: busy
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.person_add_alt_1_outlined,
                                          size: 19,
                                        ),
                                  label: Text(
                                    canAssign
                                        ? 'Seleccionar recolector'
                                        : 'Cambiar recolector',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                            else
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: CampaignColors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _blockedMessage(donation),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: CampaignColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            if (canReassign) ...[
                              const SizedBox(height: 8),
                              const Text(
                                'Puedes reasignarla mientras el recolector no la haya recolectado.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: CampaignColors.muted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      DonationTrace(status: donation.status, adminStyle: true),
                      const SizedBox(height: 12),
                      Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: CampaignColors.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: CampaignColors.primary.withValues(
                                alpha: 0.04,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                14,
                                14,
                                10,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.inventory_2_outlined,
                                    size: 20,
                                    color: CampaignColors.primaryContainer,
                                  ),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Detalle del aporte',
                                      style: TextStyle(
                                        color: CampaignColors.primary,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            DonationDefaultPhotoField(
                              title: 'Fotografía del bien donado',
                              readOnly: true,
                              imageHeight: 180,
                              image: donation.imagenUrl.isEmpty
                                  ? const ColoredBox(
                                      color: CampaignColors.surfaceContainerLow,
                                      child: Center(
                                        child: Icon(
                                          Icons.add_a_photo_outlined,
                                          color: CampaignColors.muted,
                                          size: 32,
                                        ),
                                      ),
                                    )
                                  : Image.network(
                                      donation.imagenUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Center(
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          color: CampaignColors.muted,
                                          size: 32,
                                        ),
                                      ),
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  DonationDefaultTextField(
                                    label: 'Nombre del bien donado',
                                    icon: Icons.inventory_2_outlined,
                                    value: donation.nombreBien.isNotEmpty
                                        ? donation.nombreBien
                                        : donation.title,
                                    placeholder: 'Sin nombre registrado',
                                    readOnly: true,
                                  ),
                                  const SizedBox(height: 12),
                                  DonationDefaultTextField(
                                    label: 'Cantidad de unidades',
                                    icon: Icons.numbers_outlined,
                                    value: donation.cantidad.toString(),
                                    readOnly: true,
                                  ),
                                  if (donation.descripcion.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    DonationDefaultTextField(
                                      label: 'Descripción del bien donado',
                                      icon: Icons.notes_outlined,
                                      value: donation.descripcion,
                                      readOnly: true,
                                      maxLines: 3,
                                    ),
                                  ],
                                  if (donation.categoria.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    DonationDefaultTextField(
                                      label: 'Categoría',
                                      icon: Icons.category_outlined,
                                      value: donation.categoria,
                                      readOnly: true,
                                    ),
                                  ],
                                  if (campaignName.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.campaign_outlined,
                                          size: 16,
                                          color: CampaignColors.secondary,
                                        ),
                                        const SizedBox(width: 5),
                                        Expanded(
                                          child: Text(
                                            campaignName,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: CampaignColors.secondary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      TraceSection(
                        title: 'Ficha técnica de donación',
                        icon: Icons.fact_check_outlined,
                        adminStyle: true,
                        child: Column(
                          children: [
                            TraceTechnicalRow(
                              label: 'Campaña',
                              value: campaignName,
                              emphasize: true,
                              adminStyle: true,
                            ),
                            if (donation.categoria.isNotEmpty)
                              TraceTechnicalRow(
                                label: 'Categoría',
                                value: donation.categoria,
                                adminStyle: true,
                              ),
                            if (donation.direccionEntrega.isNotEmpty)
                              TraceTechnicalRow(
                                label: 'Destino previsto',
                                value: donation.direccionEntrega,
                                adminStyle: true,
                              ),
                            if (created != null)
                              TraceTechnicalRow(
                                label: 'Registrada el',
                                value: formatDonationDate(created),
                                adminStyle: true,
                              ),
                          ],
                        ),
                      ),
                      if (donation.direccionEntrega.isNotEmpty ||
                          donation.collectionBuildingName.isNotEmpty ||
                          donation.collectionBuildingId != null ||
                          donation.hasCollector) ...[
                        const SizedBox(height: 12),
                        TraceSection(
                          title: 'Ubicación de recolección',
                          icon: Icons.location_on_outlined,
                          adminStyle: true,
                          child: DonationLocationMap(
                            address: donation.direccionEntrega,
                            buildingId: donation.collectionBuildingId,
                            buildingName: donation.collectionBuildingName,
                            showCollectorLocation: donation.hasCollector,
                            collectorLocation: _collectorLocation,
                            collectorLocationUpdatedAt:
                                _collectorLocationUpdatedAt,
                            collectorLocationLoading: _collectorLocationLoading,
                            collectorLocationError: _collectorLocationError,
                            onRefreshCollectorLocation: () =>
                                _loadCollectorLocation(donation),
                          ),
                        ),
                      ],
                      if (donation.motivoDevolucion.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        TraceSection(
                          title: 'Motivo de devolución',
                          icon: Icons.assignment_return_outlined,
                          adminStyle: true,
                          child: Text(
                            donation.motivoDevolucion,
                            style: const TextStyle(color: CampaignColors.text),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
