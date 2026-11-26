import 'dart:async';

import 'package:flutter/material.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/campaigns/domain/usecases/campaign_usecases.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_widgets.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_trace_sections.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_qr_widget.dart';
import 'package:donaty_movil/features/qr_scan/data/datasources/qr_remote_datasource.dart';
import 'package:donaty_movil/features/qr_scan/domain/entities/scanned_donation.dart';
import 'package:donaty_movil/features/qr_scan/presentation/widgets/scanned_donation_location_section.dart';

class ScannedDonationPage extends StatefulWidget {
  final ScannedDonation donation;
  final String viewerRole;

  const ScannedDonationPage({
    super.key,
    required this.donation,
    this.viewerRole = '',
  });

  @override
  State<ScannedDonationPage> createState() => _ScannedDonationPageState();
}

class _ScannedDonationPageState extends State<ScannedDonationPage>
    with WidgetsBindingObserver {
  static const _locationRefreshInterval = Duration(seconds: 5);
  late ScannedDonation _donation;
  late final ValueNotifier<ScannedDonation> _locationDonation;
  late final ValueNotifier<String?> _locationRefreshError;
  late final ValueNotifier<bool> _refreshingNotifier;
  CampaignDelivery? _campaignDelivery;
  bool _campaignDeliveryLoading = false;
  String? _campaignDeliveryError;
  Timer? _refreshTimer;
  bool _updating = false;

  bool get _isDonor =>
      AppRoles.normalize(widget.viewerRole) == AppRoles.donante;

  bool get _canRefreshLocation => const {
    AppRoles.donante,
    AppRoles.recolector,
    AppRoles.admin,
  }.contains(AppRoles.normalize(widget.viewerRole));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _donation = widget.donation;
    _locationDonation = ValueNotifier(_donation);
    _locationRefreshError = ValueNotifier(null);
    _refreshingNotifier = ValueNotifier(false);
    unawaited(_loadCampaignDelivery());
    _startLocationRefresh();
  }

  Future<void> _loadCampaignDelivery() async {
    final campaignId = _donation.campanaId.trim();
    if (campaignId.isEmpty || _campaignDeliveryLoading) return;
    setState(() {
      _campaignDeliveryLoading = true;
      _campaignDeliveryError = null;
    });
    try {
      final delivery = await sl<GetCampaignDeliveryUseCase>()(campaignId);
      if (!mounted) return;
      setState(() {
        _campaignDelivery =
            delivery != null &&
                delivery.registered &&
                (delivery.campaignId.isEmpty ||
                    delivery.campaignId == campaignId)
            ? delivery
            : null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _campaignDeliveryError = error.toString().replaceFirst('Failure: ', '');
      });
    } finally {
      if (mounted) setState(() => _campaignDeliveryLoading = false);
    }
  }

  void _startLocationRefresh() {
    if (!_canRefreshLocation || _refreshTimer != null) return;
    _refreshTimer = Timer.periodic(
      _locationRefreshInterval,
      (_) => _refreshFromServer(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startLocationRefresh();
      if (_canRefreshLocation) _refreshFromServer();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _refreshTimer?.cancel();
      _refreshTimer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _locationDonation.dispose();
    _locationRefreshError.dispose();
    _refreshingNotifier.dispose();
    super.dispose();
  }

  Future<void> _refreshFromServer() async {
    if (_updating) return;
    _updating = true;
    _refreshingNotifier.value = true;
    try {
      final refreshed = await sl<QrRemoteDataSource>().lookup(
        'DONATY:${_donation.id}',
      );
      if (refreshed.id != _donation.id) {
        throw StateError('El QR devolvió otra donación.');
      }
      if (mounted) {
        final campaignChanged = refreshed.campanaId != _donation.campanaId;
        final detailsChanged =
            refreshed.estadoRaw != _donation.estadoRaw ||
            refreshed.historial != _donation.historial ||
            refreshed.evidencias != _donation.evidencias ||
            refreshed.recolectorNombre != _donation.recolectorNombre ||
            refreshed.recolectoresRelacionados !=
                _donation.recolectoresRelacionados ||
            refreshed.receptorNombre != _donation.receptorNombre ||
            refreshed.receptorIdentificacion !=
                _donation.receptorIdentificacion ||
            refreshed.receptorInstitucion != _donation.receptorInstitucion ||
            refreshed.fechaEntrega != _donation.fechaEntrega;
        _donation = refreshed;
        _locationDonation.value = refreshed;
        _locationRefreshError.value = null;
        if (detailsChanged) setState(() {});
        if (campaignChanged) unawaited(_loadCampaignDelivery());
      }
    } catch (error) {
      if (mounted) {
        _locationRefreshError.value =
            'No se pudo actualizar la información de ubicación. '
            'La última actualización recibida se indica en el mapa.';
      }
    } finally {
      _updating = false;
      if (mounted) _refreshingNotifier.value = false;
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

  String _collectorPointLabel() {
    final parts = <String>[
      _donation.puntoNombre,
      if (_donation.edificioId.isNotEmpty) 'Edificio ${_donation.edificioId}',
      _donation.nombreEdificio,
      if (_donation.edificioId.isEmpty && _donation.nombreEdificio.isEmpty)
        _donation.edificio,
      if (_donation.piso.isNotEmpty) 'Piso ${_donation.piso}',
      if (_donation.aula.isNotEmpty) 'Aula ${_donation.aula}',
    ];
    return parts
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toSet()
        .join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final created = _donation.createdAt;
    final amount = _donation.amountLabel;
    final quantity = _donation.cantidad;
    final pointLabel = _collectorPointLabel();

    return Scaffold(
      backgroundColor: kDonationBg,
      appBar: DonatyAppBar(
        title: 'Trazabilidad de la donación',
        subtitle: 'Información consultada mediante código QR',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: CampaignColors.primary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_canRefreshLocation)
            ValueListenableBuilder<bool>(
              valueListenable: _refreshingNotifier,
              builder: (context, refreshing, _) => IconButton(
                tooltip: 'Actualizar ubicación',
                onPressed: refreshing ? null : _refreshFromServer,
                icon: refreshing
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshFromServer,
          color: CampaignColors.primaryDark,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              TraceIdentityCard(
                id: _donation.id,
                title: _donation.title,
                status: _donation.status,
              ),
              DonationQrWidget(donationId: _donation.id),
              if (_hasDeliveryDetails) ...[
                const SizedBox(height: 12),
                TraceSection(
                  title: 'Detalle de entrega',
                  icon: Icons.volunteer_activism_outlined,
                  child: Column(
                    children: [
                      if (_donation.receptorNombre.isNotEmpty)
                        DonationInfoRow(
                          icon: Icons.person_outline,
                          label: 'Entregada a',
                          value: _donation.receptorNombre,
                        ),
                      if (_donation.receptorIdentificacion.isNotEmpty)
                        DonationInfoRow(
                          icon: Icons.badge_outlined,
                          label: 'Identificación',
                          value: _donation.receptorIdentificacion,
                        ),
                      if (_donation.receptorInstitucion.isNotEmpty)
                        DonationInfoRow(
                          icon: Icons.account_balance_outlined,
                          label: 'Institución',
                          value: _donation.receptorInstitucion,
                        ),
                      if (_donation.fechaEntrega != null)
                        DonationInfoRow(
                          icon: Icons.event_outlined,
                          label: 'Fecha de entrega',
                          value: formatDonationDate(_donation.fechaEntrega!),
                        ),
                    ],
                  ),
                ),
              ],
              if (_campaignDelivery != null) ...[
                const SizedBox(height: 12),
                CampaignDeliveryRegistrationSection(
                  delivery: _campaignDelivery!,
                ),
              ] else if (_campaignDeliveryLoading) ...[
                const SizedBox(height: 12),
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: CircularProgressIndicator(),
                  ),
                ),
              ] else if (_campaignDeliveryError != null) ...[
                const SizedBox(height: 12),
                TraceSection(
                  title: 'Registro de entrega de campaña',
                  icon: Icons.volunteer_activism_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No se pudo consultar el registro: '
                        '$_campaignDeliveryError',
                      ),
                      TextButton.icon(
                        onPressed: _loadCampaignDelivery,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Volver a consultar'),
                      ),
                    ],
                  ),
                ),
              ] else if (_donation.status == DonationStatus.delivered &&
                  _donation.campanaId.isNotEmpty) ...[
                const SizedBox(height: 12),
                TraceSection(
                  title: 'Registro de entrega de campaña',
                  icon: Icons.volunteer_activism_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'El servidor no devolvió el registro de entrega '
                        'para esta campaña.',
                      ),
                      TextButton.icon(
                        onPressed: _loadCampaignDelivery,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Volver a consultar'),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TraceSection(
                title: 'Información de la donación',
                icon: Icons.inventory_2_outlined,
                trailing: quantity == null
                    ? null
                    : TraceQuantityBadge(quantity: quantity),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_donation.imagenUrl.isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Image.network(
                          _donation.imagenUrl,
                          height: 190,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (_donation.descripcion.isNotEmpty)
                      DonationInfoRow(
                        icon: Icons.notes_outlined,
                        label: 'Descripción',
                        value: _donation.descripcion,
                      ),
                    if (_donation.categoria.isNotEmpty)
                      DonationInfoRow(
                        icon: Icons.category_outlined,
                        label: 'Categoría',
                        value: _donation.categoria,
                      ),
                    for (final field in _donation.campos)
                      if (field.displayValue.isNotEmpty)
                        DonationInfoRow(
                          icon: Icons.tune_outlined,
                          label: field.label,
                          value: field.displayValue,
                        ),
                    DonationInfoRow(
                      icon: Icons.campaign_outlined,
                      label: 'Campaña',
                      value: _donation.campanaNombre.isEmpty
                          ? 'Sin campaña'
                          : _donation.campanaNombre,
                    ),
                    if (amount != null)
                      DonationInfoRow(
                        icon: Icons.payments_outlined,
                        label: 'Monto',
                        value: amount,
                      ),
                    if (created != null)
                      DonationInfoRow(
                        icon: Icons.event_available_outlined,
                        label: 'Registrada el',
                        value: _formatDateTime(created),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TraceSection(
                title: 'Historial de trazabilidad',
                icon: Icons.timeline,
                child: _donation.historial.isEmpty
                    ? const Text(
                        'El servidor no devolvió movimientos de trazabilidad.',
                        style: TextStyle(
                          color: CampaignColors.muted,
                          fontSize: 13,
                        ),
                      )
                    : Column(
                        children: [
                          for (
                            var index = 0;
                            index < _donation.historial.length;
                            index++
                          )
                            _TraceHistoryItem(
                              record: _donation.historial[index],
                              isLast: index == _donation.historial.length - 1,
                              formatDateTime: _formatDateTime,
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              TraceSection(
                title: 'Punto de recolección',
                icon: Icons.location_on_outlined,
                child: pointLabel.isEmpty
                    ? Text(
                        _donation.hasPickupPoint
                            ? 'La donación tiene un punto asociado, pero el servidor no devolvió sus datos.'
                            : 'Esta donación no tiene un punto de recolección asociado.',
                        style: TextStyle(
                          color: CampaignColors.muted,
                          fontSize: 13,
                        ),
                      )
                    : Text(
                        pointLabel,
                        style: const TextStyle(
                          color: CampaignColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              TraceSection(
                title: 'Recolector responsable',
                icon: Icons.local_shipping_outlined,
                child: _collectorSection(),
              ),
              const SizedBox(height: 12),
              TraceSection(
                title: 'Ubicación del recolector',
                icon: Icons.map_outlined,
                child: ValueListenableBuilder<ScannedDonation>(
                  valueListenable: _locationDonation,
                  builder: (context, donation, _) =>
                      ValueListenableBuilder<String?>(
                        valueListenable: _locationRefreshError,
                        builder: (context, refreshError, _) =>
                            ScannedDonationLocationSection(
                              donation: donation,
                              pointLabel: pointLabel,
                              refreshError: refreshError,
                              showCollectorLocationOutsideCampus: true,
                            ),
                      ),
                ),
              ),
              if (!_isDonor &&
                  (_donation.direccionEntrega.isNotEmpty ||
                      _donation.telefonoContacto.isNotEmpty ||
                      _donation.methodLabel.isNotEmpty ||
                      _donation.updatedAt != null ||
                      _donation.motivoDevolucion.isNotEmpty)) ...[
                const SizedBox(height: 12),
                TraceSection(
                  title: 'Información adicional',
                  icon: Icons.assignment_outlined,
                  child: Column(
                    children: [
                      if (_donation.methodLabel.isNotEmpty)
                        DonationInfoRow(
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'Método de pago',
                          value: _donation.methodLabel,
                        ),
                      if (_donation.direccionEntrega.isNotEmpty)
                        DonationInfoRow(
                          icon: Icons.place_outlined,
                          label: 'Dirección de recolección',
                          value: _donation.direccionEntrega,
                        ),
                      if (_donation.telefonoContacto.isNotEmpty)
                        DonationInfoRow(
                          icon: Icons.phone_outlined,
                          label: 'Teléfono de contacto',
                          value: _donation.telefonoContacto,
                        ),
                      if (_donation.updatedAt != null)
                        DonationInfoRow(
                          icon: Icons.update,
                          label: 'Última actualización',
                          value: _formatDateTime(_donation.updatedAt!),
                        ),
                      if (_donation.motivoDevolucion.isNotEmpty)
                        DonationInfoRow(
                          icon: Icons.assignment_return_outlined,
                          label: 'Motivo de devolución',
                          value: _donation.motivoDevolucion,
                        ),
                    ],
                  ),
                ),
              ],
              if (!_isDonor &&
                  (_donation.donanteNombre.isNotEmpty ||
                      _donation.donanteEmail.isNotEmpty ||
                      _donation.donanteTelefono.isNotEmpty ||
                      _donation.recolectorTelefono.isNotEmpty)) ...[
                const SizedBox(height: 12),
                TraceSection(
                  title: 'Contactos',
                  icon: Icons.people_outline,
                  child: Column(
                    children: [
                      if (_donation.donanteNombre.isNotEmpty)
                        DonationInfoRow(
                          icon: Icons.person_outline,
                          label: 'Donante',
                          value: _donation.donanteNombre,
                        ),
                      if (_donation.donanteEmail.isNotEmpty)
                        DonationInfoRow(
                          icon: Icons.email_outlined,
                          label: 'Correo del donante',
                          value: _donation.donanteEmail,
                        ),
                      if (_donation.donanteTelefono.isNotEmpty)
                        DonationInfoRow(
                          icon: Icons.phone_outlined,
                          label: 'Teléfono del donante',
                          value: _donation.donanteTelefono,
                        ),
                      if (_donation.recolectorTelefono.isNotEmpty)
                        DonationInfoRow(
                          icon: Icons.phone_outlined,
                          label: 'Teléfono del recolector',
                          value: _donation.recolectorTelefono,
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: CampaignColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Escanear otro código'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _hasDeliveryDetails =>
      _donation.receptorNombre.isNotEmpty ||
      _donation.receptorIdentificacion.isNotEmpty ||
      _donation.receptorInstitucion.isNotEmpty ||
      _donation.fechaEntrega != null;

  Widget _collectorSection() {
    final responsibleName = _donation.recolectorNombre;
    final collectors = _donation.recolectoresRelacionados;
    if (responsibleName.isEmpty && collectors.isEmpty) {
      return const Text(
        'El servidor no identificó un recolector responsable para esta donación.',
        style: TextStyle(color: CampaignColors.muted, fontSize: 13),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (responsibleName.isNotEmpty)
          DonationInfoRow(
            icon: Icons.verified_user_outlined,
            label: 'Responsable de atender la donación',
            value: responsibleName,
          ),
        if (collectors.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text(
            'Recolectores relacionados con el punto',
            style: TextStyle(
              color: CampaignColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          for (final collector in collectors)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                collector.name == responsibleName
                    ? Icons.verified_user_outlined
                    : Icons.person_outline,
                color: CampaignColors.primaryContainer,
              ),
              title: Text(
                collector.label.isEmpty ? 'Recolector' : collector.label,
              ),
              subtitle: collector.name == responsibleName
                  ? const Text('Responsable')
                  : null,
            ),
        ],
      ],
    );
  }
}

class _TraceHistoryItem extends StatelessWidget {
  final ScannedTraceRecord record;
  final bool isLast;
  final String Function(DateTime) formatDateTime;

  const _TraceHistoryItem({
    required this.record,
    required this.isLast,
    required this.formatDateTime,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                const Icon(
                  Icons.circle,
                  size: 12,
                  color: CampaignColors.primaryContainer,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: CampaignColors.surfaceContainerHigh,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _traceLabel(record),
                    style: const TextStyle(
                      color: CampaignColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    record.changedAt == null
                        ? 'Fecha no disponible en el registro'
                        : formatDateTime(record.changedAt!),
                    style: const TextStyle(
                      color: CampaignColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  if (record.responsible.isNotEmpty)
                    Text(
                      donationStatusFromString(record.status) ==
                              DonationStatus.delivered
                          ? 'Entregada por: ${record.responsible}'
                          : 'Responsable: ${record.responsible}',
                      style: const TextStyle(
                        color: CampaignColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  if (record.observation.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      record.observation,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                  if (record.imageUrls.isNotEmpty ||
                      record.imageUrl.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    if ((record.imageUrls.isEmpty
                                ? [record.imageUrl]
                                : record.imageUrls)
                            .length ==
                        1)
                      TraceEvidenceImage(
                        url: record.imageUrls.isEmpty
                            ? record.imageUrl
                            : record.imageUrls.single,
                        width: double.infinity,
                        height: 180,
                      )
                    else
                      SizedBox(
                        height: 150,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: record.imageUrls.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) => TraceEvidenceImage(
                            url: record.imageUrls[index],
                            width: 220,
                            height: 150,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _traceLabel(ScannedTraceRecord record) {
    if (record.kind == 'collector') return record.status;
    if (record.kind == 'evidence') {
      final stage = record.status.replaceFirst('Evidencia de ', '');
      return 'Fotografía · ${_stageLabel(stage)}';
    }
    if (record.status.isEmpty) return 'Cambio de estado';
    final status = donationStatusFromString(record.status);
    return status == DonationStatus.unknown ? record.status : status.label;
  }

  String _stageLabel(String stage) {
    final normalized = stage
        .trim()
        .toLowerCase()
        .replaceAll('_', '')
        .replaceAll('-', '');
    return switch (normalized) {
      'recepcion' || 'reception' || 'recolectada' => 'de recolección',
      'entrega' ||
      'delivery' ||
      'finalizacion' ||
      'finalization' => 'de entrega',
      'devolucion' || 'return' => 'de devolución',
      _ => stage.isEmpty ? 'de etapa no informada' : 'de $stage',
    };
  }
}
