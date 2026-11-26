// PANTALLA: Detalle de la donación para el donante.
// FUNCIÓN: Mostrar los datos disponibles de su donación y el código QR.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/widgets/donation_location_map.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_usecases.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donor_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/pages/donation_form_page.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_default_fields.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_qr_widget.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_widgets.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_trace_sections.dart';

class DonorDonationDetailPage extends StatefulWidget {
  final String donationId;
  final GetDonationByIdUseCase? getDonationByIdUseCase;

  const DonorDonationDetailPage({
    super.key,
    required this.donationId,
    this.getDonationByIdUseCase,
  });

  @override
  State<DonorDonationDetailPage> createState() =>
      _DonorDonationDetailPageState();
}

class _DonorDonationDetailPageState extends State<DonorDonationDetailPage> {
  Donation? _last;
  bool _detailLoading = true;
  String? _detailError;
  bool _campaignClosed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDonation());
  }

  Future<void> _loadDonation() async {
    setState(() {
      _detailLoading = true;
      _detailError = null;
    });
    try {
      final getDonationById =
          widget.getDonationByIdUseCase ?? sl<GetDonationByIdUseCase>();
      final donation = await getDonationById(widget.donationId);
      if (donation.id != widget.donationId) {
        throw StateError('El servidor devolvió otra donación.');
      }
      if (!mounted) return;
      setState(() {
        _last = donation;
        _campaignClosed = _campaignClosed || donation.campanaCerrada;
        _detailLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _detailError = error.toString().replaceFirst('Failure: ', '');
        _detailLoading = false;
      });
    }
  }

  Donation? _find(DonorDonationsState state) {
    if (state is! DonorDonationsLoaded) return null;
    for (final donation in state.items) {
      if (donation.id == widget.donationId) return donation;
    }
    return null;
  }

  void _notAllowed(Donation donation, String action) {
    AppDialog.info(
      context,
      'No puedes $action esta donación porque está en estado '
      '"${donation.status.label}". Puedes hacerlo mientras esté pendiente o '
      'asignada, antes de que sea recolectada.',
      title: 'Acción no permitida',
    );
  }

  void _edit(Donation donation) {
    if (_campaignClosed || !donation.canModify) {
      _notAllowed(donation, 'editar');
      return;
    }
    final bloc = context.read<DonorDonationsBloc>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: DonationFormPage(donation: donation),
        ),
      ),
    );
  }

  Future<void> _delete(Donation donation) async {
    if (_campaignClosed || !donation.canCancel) {
      _notAllowed(donation, 'cancelar');
      return;
    }
    final ok = await showDonationConfirm(
      context,
      title: 'Cancelar donación',
      message:
          '¿Cancelar "${donation.title}"? La donación se eliminará y esta '
          'acción no se puede deshacer.',
      confirmLabel: 'Cancelar donación',
      destructive: true,
    );
    if (!ok || !mounted) return;
    context.read<DonorDonationsBloc>().add(DonationDeleteRequested(donation));
  }

  Future<void> _onDeleted(BuildContext context, String message) async {
    await AppDialog.success(context, message, title: 'Donación eliminada');
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CampaignColors.background,
      appBar: DonatyAppBar(
        title: 'Detalle de donación',
        subtitle: 'Datos registrados y código QR',
        centerTitle: false,
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(
            Icons.arrow_back,
            color: CampaignColors.primaryDark,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<DonorDonationsBloc, DonorDonationsState>(
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;
            if (state is DonorActionSuccess &&
                state.kind == DonorActionKind.deleted) {
              _onDeleted(context, state.message);
            } else if (state is DonorActionFailure) {
              AppDialog.info(
                context,
                state.message,
                title: 'No se pudo completar la acción',
              );
            }
          },
          builder: (context, state) {
            if (_detailLoading) {
              return const Center(
                child: CircularProgressIndicator(
                  color: CampaignColors.primaryDark,
                ),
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
              if (state is DonorDonationsFailure) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: CampaignColors.muted),
                    ),
                  ),
                );
              }
              return const Center(
                child: CircularProgressIndicator(
                  color: CampaignColors.primaryDark,
                ),
              );
            }

            final busy =
                state is DonorDonationsBusy && state.busyId == donation.id;
            final canModify = !_campaignClosed && donation.canModify;
            final canCancel = !_campaignClosed && donation.canCancel;
            final collectorLocationDate = donation.gpsRecolectorActualizadoEn;
            final collectorLocationAge = collectorLocationDate == null
                ? null
                : DateTime.now().difference(collectorLocationDate);
            final collectorLocationIsCurrent =
                donation.gpsRecolectorActivo == true &&
                collectorLocationAge != null &&
                !collectorLocationAge.isNegative &&
                collectorLocationAge <= const Duration(minutes: 5);

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                DonationDefaultPhotoField(
                  title: 'Fotografía del bien donado',
                  readOnly: true,
                  imageHeight: 210,
                  image: donation.imagenUrl.isEmpty
                      ? const ColoredBox(
                          color: CampaignColors.surfaceContainer,
                          child: Center(
                            child: Icon(
                              Icons.inventory_2_outlined,
                              color: CampaignColors.muted,
                              size: 40,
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
                              size: 40,
                            ),
                          ),
                        ),
                ),
                Card(
                  color: CampaignColors.surfaceContainerLow,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.tag_outlined),
                        title: const Text('Identificador'),
                        subtitle: SelectableText(donation.id),
                      ),
                      if (donation.categoria.isNotEmpty)
                        ListTile(
                          leading: const Icon(Icons.category_outlined),
                          title: const Text('Categoría'),
                          subtitle: Text(donation.categoria),
                        ),
                      if (donation.subcategoria.isNotEmpty)
                        ListTile(
                          leading: const Icon(Icons.label_outline),
                          title: const Text('Subcategoría'),
                          subtitle: Text(donation.subcategoria),
                        ),
                      ListTile(
                        leading: const Icon(Icons.inventory_2_outlined),
                        title: const Text('Bien donado'),
                        subtitle: Text(
                          donation.nombreBien.isNotEmpty
                              ? donation.nombreBien
                              : donation.title,
                        ),
                      ),
                      if (donation.descripcion.isNotEmpty)
                        ListTile(
                          leading: const Icon(Icons.description_outlined),
                          title: const Text('Descripción'),
                          subtitle: Text(donation.descripcion),
                        ),
                      if (donation.cantidad != null)
                        ListTile(
                          leading: const Icon(Icons.numbers_outlined),
                          title: const Text('Cantidad'),
                          subtitle: Text('${donation.cantidad}'),
                        ),
                    ],
                  ),
                ),
                if (donation.hasCollector) ...[
                  const SizedBox(height: 16),
                  TraceSection(
                    title: 'Ubicación del recolector',
                    icon: Icons.location_searching_outlined,
                    child:
                        donation.hasCollectorCoordinates &&
                            collectorLocationDate != null
                        ? DonationLocationMap(
                            address: '',
                            showCollectorLocation: true,
                            collectorLocation: LatLng(
                              donation.latitudRecolector!,
                              donation.longitudRecolector!,
                            ),
                            collectorLocationLabel: collectorLocationIsCurrent
                                ? 'Ubicación actual del recolector'
                                : 'Última ubicación GPS reportada; no se considera actual',
                            collectorLocationUpdatedAt: collectorLocationDate,
                          )
                        : const Text(
                            'La ubicación GPS del recolector no está disponible o no tiene fecha de captura para confirmar su vigencia.',
                            style: TextStyle(
                              color: CampaignColors.muted,
                              fontSize: 13,
                            ),
                          ),
                  ),
                ],
                const SizedBox(height: 16),
                DonationDeliverySection(donation: donation),
                const SizedBox(height: 20),
                Text(
                  'Código QR',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: CampaignColors.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                DonationQrWidget(donationId: donation.id),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const ValueKey('donor-edit-donation'),
                  onPressed: !canModify || busy ? null : () => _edit(donation),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Editar donación'),
                ),
                const SizedBox(height: 10),
                if (canCancel) ...[
                  OutlinedButton.icon(
                    key: const ValueKey('donor-delete-donation'),
                    onPressed: busy ? null : () => _delete(donation),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Cancelar donación'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
                if (busy) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(
                    color: CampaignColors.primaryDark,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
