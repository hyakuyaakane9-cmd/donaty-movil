// PANTALLA: Detalle de donación para el recolector.
// FUNCIÓN: Consultar la donación asignada y mostrar las acciones permitidas.
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_classification.dart';
import 'package:donaty_movil/features/campaigns/domain/usecases/campaign_usecases.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/widgets/donation_location_map.dart';
import 'package:donaty_movil/core/utils/collector_location_access.dart';
import 'package:donaty_movil/features/chat/presentation/pages/chats_page.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_usecases.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/collector_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_location_page.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/collector_evidence_picker.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/classified_products_dialog.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_default_fields.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_widgets.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_qr_widget.dart';
import 'package:donaty_movil/features/donations/presentation/services/donation_receipt_pdf.dart';
import 'package:donaty_movil/features/donations/presentation/services/selected_donation_image.dart';
import 'package:donaty_movil/features/qr_scan/domain/entities/scanned_donation.dart';
import 'package:donaty_movil/features/qr_scan/data/datasources/qr_remote_datasource.dart';
import 'package:donaty_movil/features/qr_scan/presentation/widgets/scanned_donation_location_section.dart';

class CollectorDonationDetailPage extends StatefulWidget {
  final String donationId;
  final ScannedDonation? traceDonation;
  final bool readOnly;

  const CollectorDonationDetailPage({
    super.key,
    required this.donationId,
    this.traceDonation,
    this.readOnly = false,
  });

  @override
  State<CollectorDonationDetailPage> createState() =>
      _CollectorDonationDetailPageState();
}

class _CollectorDonationDetailPageState
    extends State<CollectorDonationDetailPage>
    with WidgetsBindingObserver {
  static const _receptionStage = 'recepcion';
  static const _returnStage = 'devolucion';

  Donation? _last;
  bool _lastIsMine = false;
  bool _dialogOpen = false;
  final Map<String, List<XFile>> _evidenceDrafts = {};
  final Map<String, String> _evidenceKeys = {};
  final Random _secureRandom = Random.secure();
  String? _pendingEvidenceStage;
  bool _checkingLocation = false;
  bool _locationAllowed = false;
  bool _locationCheckStarted = false;
  bool _detailLoading = false;
  String? _detailError;
  bool _campaignClosed = false;
  bool _printingReceipt = false;
  Donation? _classificationToRefresh;
  ScannedDonation? _traceDonation;
  Timer? _traceLocationTimer;
  bool _traceLocationRequestInProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _traceDonation = widget.traceDonation;
    if (!widget.readOnly) unawaited(_checkLocation());
    unawaited(_loadDonationDetail());
    if (_traceDonation != null) {
      _traceLocationTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _refreshTraceLocation(),
      );
    }
  }

  Future<void> _loadDonationDetail() async {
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
      setState(() {
        _last = donation;
        _campaignClosed = _campaignClosed || donation.campanaCerrada;
        if (widget.readOnly) _lastIsMine = true;
        _detailLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _detailError = error.toString().replaceFirst('Failure: ', '');
        _detailLoading = false;
      });
      if (!widget.readOnly) {
        debugPrint('No se pudo actualizar el detalle de la donación: $error');
      }
    }
  }

  String _pickupPointLabel(Donation donation) {
    final trace = _traceDonation;
    final parts = <String>[
      donation.puntoRecoleccionNombre.isNotEmpty
          ? donation.puntoRecoleccionNombre
          : trace?.puntoNombre ?? '',
      if ((donation.puntoRecoleccionEdificioId.isNotEmpty
              ? donation.puntoRecoleccionEdificioId
              : trace?.edificioId ?? '')
          .isNotEmpty)
        'Edificio ${donation.puntoRecoleccionEdificioId.isNotEmpty ? donation.puntoRecoleccionEdificioId : trace!.edificioId}',
      donation.puntoRecoleccionNombreEdificio.isNotEmpty
          ? donation.puntoRecoleccionNombreEdificio
          : trace?.nombreEdificio ?? '',
      donation.puntoRecoleccionEdificio.isNotEmpty
          ? donation.puntoRecoleccionEdificio
          : trace?.edificio ?? '',
      if ((donation.puntoRecoleccionPiso.isNotEmpty
              ? donation.puntoRecoleccionPiso
              : trace?.piso ?? '')
          .isNotEmpty)
        'Piso ${donation.puntoRecoleccionPiso.isNotEmpty ? donation.puntoRecoleccionPiso : trace!.piso}',
      if ((donation.puntoRecoleccionAula.isNotEmpty
              ? donation.puntoRecoleccionAula
              : trace?.aula ?? '')
          .isNotEmpty)
        'Aula ${donation.puntoRecoleccionAula.isNotEmpty ? donation.puntoRecoleccionAula : trace!.aula}',
    ];
    final pointLabel = parts
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toSet()
        .join(' • ');
    if (pointLabel.isNotEmpty) return pointLabel;
    return donation.puntoRecoleccionId.isEmpty
        ? ''
        : 'Punto (${donation.puntoRecoleccionId})';
  }

  Future<void> _printDonationReceipt() async {
    if (_printingReceipt) return;
    setState(() => _printingReceipt = true);
    try {
      final donation = await sl<GetDonationByIdUseCase>()(widget.donationId);
      if (donation.id != widget.donationId) {
        throw StateError('El servidor devolvió otra donación.');
      }
      if (!mounted) return;
      setState(() {
        _last = donation;
      });
      if (!DonationReceiptPdf.canPrint(donation)) {
        AppDialog.message(
          context,
          'El comprobante solo se puede imprimir mientras la donación '
          'está recolectada.',
        );
        return;
      }

      final bytes = await DonationReceiptPdf.generate(donation);
      await Printing.layoutPdf(
        name: 'comprobante-donacion-${donation.id}.pdf',
        format: PdfPageFormat.a4,
        onLayout: (_) async => bytes,
      );
    } catch (error) {
      debugPrint('No se pudo generar el comprobante QR: $error');
      if (!mounted) return;
      AppDialog.message(
        context,
        'No se pudo generar el comprobante: '
        '${error.toString().replaceFirst('Failure: ', '')}',
      );
    } finally {
      if (mounted) setState(() => _printingReceipt = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_locationCheckStarted) _checkLocation(force: true);
      _refreshTraceLocation();
    }
  }

  Future<void> _refreshTraceLocation() async {
    final current = _traceDonation;
    if (current == null || _traceLocationRequestInProgress) return;
    _traceLocationRequestInProgress = true;
    try {
      final refreshed = await sl<QrRemoteDataSource>().lookup(
        'DONATY:${current.id}',
      );
      if (refreshed.id != current.id) {
        throw StateError('El QR devolvió otra donación.');
      }
      if (mounted) setState(() => _traceDonation = refreshed);
    } catch (error) {
      debugPrint('No se pudo actualizar la ubicación de trazabilidad: $error');
    } finally {
      _traceLocationRequestInProgress = false;
    }
  }

  Future<void> _checkLocation({bool force = false}) async {
    if (_checkingLocation && _locationCheckStarted) return;
    if (_locationCheckStarted && !force) return;
    _locationCheckStarted = true;
    if (mounted) {
      setState(() {
        _checkingLocation = true;
        _locationAllowed = false;
      });
    }
    final allowed = await ensureCollectorLocationReady(context);
    if (!mounted) return;
    setState(() {
      _checkingLocation = false;
      _locationAllowed = allowed;
    });
  }

  Future<void> _openLocationRegistration() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const CollectorLocationPage()),
    );
    if (!mounted) return;
    _locationCheckStarted = false;
    await _checkLocation(force: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _traceLocationTimer?.cancel();
    for (final images in _evidenceDrafts.values) {
      for (final image in images) {
        unawaited(SelectedDonationImage.deletePath(image.path));
      }
    }
    super.dispose();
  }

  Donation? _find(CollectorDonationsLoaded state) {
    for (final donation in state.data.assigned) {
      if (donation.id == widget.donationId) return donation;
    }
    return null;
  }

  bool _isMine(CollectorDonationsLoaded state) {
    return state.data.assigned.any(
      (donation) => donation.id == widget.donationId,
    );
  }

  String _newIdempotencyKey() => List.generate(
    16,
    (_) => _secureRandom.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  void _onEvidenceChanged(String stage, List<XFile> images) {
    setState(() {
      _evidenceDrafts[stage] = images;
      if (images.isEmpty) {
        _evidenceKeys.remove(stage);
      } else {
        _evidenceKeys[stage] = _newIdempotencyKey();
      }
    });
  }

  void _run(
    Donation donation,
    CollectorAction action, {
    String reason = '',
    String evidenceStage = '',
    Map<String, String> deliveryDetails = const {},
  }) {
    if (!mounted) return;

    final evidence = _evidenceDrafts[evidenceStage] ?? const <XFile>[];
    if (action == CollectorAction.collect &&
        (evidence.isEmpty || evidence.length > 2)) {
      AppDialog.message(
        context,
        'Adjunta una o dos fotografías de recepción para recolectar.',
      );
      return;
    }
    if ((action == CollectorAction.returnToDonor ||
            action == CollectorAction.confirmReturn) &&
        (evidence.isEmpty || evidence.length > 2)) {
      AppDialog.message(
        context,
        'Adjunta una o dos fotografías para completar la devolución.',
      );
      return;
    }

    final bloc = context.read<CollectorDonationsBloc>();
    final state = bloc.state;

    // Evita enviar otra acción mientras se procesa una petición
    // para la misma donación.
    if (state is CollectorDonationsBusy && state.busyId == donation.id) {
      return;
    }

    final evidenceKey = evidence.isEmpty
        ? ''
        : (_evidenceKeys[evidenceStage] ??= _newIdempotencyKey());
    _pendingEvidenceStage = evidence.isEmpty ? null : evidenceStage;

    bloc.add(
      CollectorActionRequested(
        donation: donation,
        action: action,
        reason: reason,
        evidencePaths: evidence.map((image) => image.path).toList(),
        idempotencyKey: evidenceKey,
        deliveryDetails: deliveryDetails,
      ),
    );
  }

  Future<void> _confirmTransition(
    Donation donation, {
    required CollectorAction action,
    required String title,
    required String message,
    required String confirmLabel,
    String evidenceStage = '',
  }) async {
    if (_dialogOpen) return;
    _dialogOpen = true;

    try {
      final ok = await showDonationConfirm(
        context,
        title: title,
        message: message,
        confirmLabel: confirmLabel,
      );

      if (!mounted || ok != true) return;

      _run(donation, action, evidenceStage: evidenceStage);
    } finally {
      _dialogOpen = false;
    }
  }

  Future<void> _classify(Donation donation) async {
    if (_dialogOpen) return;
    _dialogOpen = true;
    try {
      var classifications = <CampaignClassification>[];
      String? summaryError;
      final campaignId = donation.campanaId.trim();
      final pointId = donation.puntoRecoleccionId.trim();
      debugPrint(
        'Cargando clasificaciones: campanaId="$campaignId", '
        'puntoId="$pointId", puntoId enviado=(omitido; sesión del recolector)',
      );
      if (campaignId.isNotEmpty) {
        try {
          classifications = await sl<GetCampaignClassificationsUseCase>()(
            campaignId: campaignId,
          );
          debugPrint(
            'Clasificaciones recibidas para campaña $campaignId '
            'y punto (deducido por la sesión del recolector): '
            '${classifications.map((item) => '${item.id}: ${item.name} (${item.total})').join(', ')}',
          );
        } catch (error) {
          summaryError = error.toString().replaceFirst('Failure: ', '');
        }
      } else {
        summaryError = 'La donación no tiene un campanaId válido.';
      }
      if (!mounted) return;
      final products = await showClassifiedProductsDialog(
        context,
        donation,
        campaignId: campaignId,
        pointId: pointId,
        classifications: classifications,
        summaryError: summaryError,
      );
      if (!mounted || products == null) return;
      context.read<CollectorDonationsBloc>().add(
        CollectorActionRequested(
          donation: donation,
          action: CollectorAction.classify,
          classifiedProducts: products,
        ),
      );
      _classificationToRefresh = donation;
    } finally {
      _dialogOpen = false;
    }
  }

  Future<void> _returnToDonor(Donation donation) async {
    if (_dialogOpen) return;
    _dialogOpen = true;

    try {
      final reason = await showDialog<String>(
        context: context,
        builder: (_) => _ReturnReasonDialog(
          images: _evidenceDrafts[_returnStage] ?? const [],
          onImagesChanged: (images) => _onEvidenceChanged(_returnStage, images),
        ),
      );

      if (!mounted || reason == null) return;

      _run(
        donation,
        CollectorAction.returnToDonor,
        reason: reason,
        evidenceStage: _returnStage,
      );
    } finally {
      _dialogOpen = false;
    }
  }

  Future<void> _confirmReturn(Donation donation) async {
    if (_dialogOpen) return;
    _dialogOpen = true;

    try {
      final reason = await showDialog<String>(
        context: context,
        builder: (_) => _ReturnReasonDialog(
          confirmation: true,
          images: _evidenceDrafts[_returnStage] ?? const [],
          onImagesChanged: (images) => _onEvidenceChanged(_returnStage, images),
        ),
      );

      if (!mounted || reason == null) return;

      _run(
        donation,
        CollectorAction.confirmReturn,
        reason: reason,
        evidenceStage: _returnStage,
      );
    } finally {
      _dialogOpen = false;
    }
  }

  Future<void> _showResult({
    required String message,
    required String title,
    required bool success,
  }) async {
    if (!mounted) return;

    await (success
        ? AppDialog.success(context, message, title: title)
        : AppDialog.info(context, message, title: title));
  }

  Future<void> _refreshClassificationsAfterSave(Donation donation) async {
    final campaignId = donation.campanaId.trim();
    if (campaignId.isEmpty) return;
    try {
      await sl<GetCampaignClassificationsUseCase>()(campaignId: campaignId);
    } catch (error) {
      if (!mounted) return;
      AppDialog.message(
        context,
        'La clasificación se guardó, pero no se pudo actualizar la lista: '
        '${error.toString().replaceFirst('Failure: ', '')}',
      );
    }
  }

  String _campaignName(Donation donation) {
    final name = donation.campanaNombre.trim();
    if (name.isNotEmpty) return name;
    final id = donation.campanaId.trim();
    return id.isNotEmpty ? 'Campaña ($id)' : 'Sin campaña';
  }

  Future<void> _copyDonationId(String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    AppDialog.message(context, 'Identificador copiado');
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    bool outlined = false,
    bool busy = false,
  }) {
    final child = busy
        ? const SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          );

    return SizedBox(
      height: 48,
      child: outlined
          ? OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: CampaignColors.primary,
                side: const BorderSide(color: CampaignColors.border),
                backgroundColor: const Color(0xFFF2F4F7),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: onPressed,
              child: child,
            )
          : FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: CampaignColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: onPressed,
              child: child,
            ),
    );
  }

  Widget _evidencePicker(String stage, String label) {
    return CollectorEvidencePicker(
      images: _evidenceDrafts[stage] ?? const <XFile>[],
      stageLabel: label,
      requiredEvidence: stage == _receptionStage,
      maxImages: stage == _receptionStage ? 2 : null,
      enabled: true,
      onChanged: (images) => _onEvidenceChanged(stage, images),
    );
  }

  Widget _storedEvidences(Donation donation) {
    final evidence = donation.evidences.toList();
    if (donation.evidenciaEntregaUrl.isNotEmpty &&
        !evidence.any(
          (item) => item.imageUrl == donation.evidenciaEntregaUrl,
        )) {
      evidence.add(
        DonationEvidence(
          stage: 'entrega',
          imageUrl: donation.evidenciaEntregaUrl,
        ),
      );
    }
    if (evidence.isEmpty) return const SizedBox.shrink();
    final collectorNames = evidence
        .map((item) => item.collectorName.trim())
        .where((name) => name.isNotEmpty)
        .toSet();
    if (collectorNames.isEmpty && donation.recolectorNombre.trim().isNotEmpty) {
      collectorNames.add(donation.recolectorNombre.trim());
    }
    return _TraceSection(
      title: 'Evidencias de recolección',
      icon: Icons.photo_library_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            collectorNames.isEmpty
                ? 'Recolector no disponible'
                : 'Recolector: ${collectorNames.join(', ')}',
            style: const TextStyle(
              color: CampaignColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 130,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: evidence.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = evidence[index];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        item.imageUrl,
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox(
                          width: 84,
                          height: 84,
                          child: ColoredBox(
                            color: CampaignColors.surfaceContainer,
                            child: Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                    ),
                    Text(
                      _storedEvidenceStageLabel(item.stage),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CampaignColors.muted,
                        fontSize: 10,
                      ),
                    ),
                    if (item.registeredAt != null)
                      Text(
                        '${formatDonationDate(item.registeredAt!)} '
                        '${item.registeredAt!.hour.toString().padLeft(2, '0')}:'
                        '${item.registeredAt!.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          color: CampaignColors.muted,
                          fontSize: 10,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _storedEvidenceStageLabel(String stage) => switch (stage) {
    'recepcion' => 'Recepción',
    'finalizacion' => 'Finalización',
    'devolucion' => 'Devolución',
    'entrega' => 'Entrega',
    _ => 'Otra etapa',
  };

  Widget _classifiedProductsSection(Donation donation) => _TraceSection(
    title: 'Productos clasificados',
    icon: Icons.checklist_outlined,
    child: Column(
      children: [
        for (final product in donation.classifiedProducts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: CampaignColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.itemName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${product.category} · ${product.product}'
                    '${product.quantity == null ? '' : ' · ${product.quantity}'}',
                    style: const TextStyle(color: CampaignColors.muted),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CampaignColors.background,
      appBar: DonatyAppBar(
        title: widget.readOnly ? 'Detalle de donación' : 'Detalle de Donación',
        subtitle: widget.readOnly
            ? 'Consulta de solo lectura'
            : 'Seguimiento y ruta de recolección',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: CampaignColors.primary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<CollectorDonationsBloc, CollectorDonationsState>(
          listener: (context, state) {
            if (widget.readOnly) return;
            if (ModalRoute.of(context)?.isCurrent != true) return;

            if (state is CollectorActionSuccess) {
              final classifiedDonation = _classificationToRefresh;
              if (classifiedDonation != null) {
                _classificationToRefresh = null;
                unawaited(_refreshClassificationsAfterSave(classifiedDonation));
              }
              final stage = _pendingEvidenceStage;
              if (stage != null) {
                final images = _evidenceDrafts[stage] ?? const <XFile>[];
                setState(() {
                  _evidenceDrafts.remove(stage);
                  _evidenceKeys.remove(stage);
                  _pendingEvidenceStage = null;
                });
                for (final image in images) {
                  unawaited(SelectedDonationImage.deletePath(image.path));
                }
              }
              _showResult(
                message: state.message,
                title: 'Cambios guardados',
                success: true,
              );
            } else if (state is CollectorActionFailure) {
              _classificationToRefresh = null;
              _showResult(
                message: state.message,
                title: 'No se pudo completar la acción',
                success: false,
              );
            }
          },
          builder: (context, state) {
            if (_detailLoading) {
              return const Center(child: CircularProgressIndicator());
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
                        onPressed: _loadDonationDetail,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              );
            }
            Donation? donation;
            var mine = widget.readOnly || _lastIsMine;

            if (!widget.readOnly && state is CollectorDonationsLoaded) {
              donation = _find(state);

              if (donation != null) {
                mine = _isMine(state);
                _last = donation;
                _lastIsMine = mine;
              }
            }

            donation ??= _last;

            if (donation == null) {
              return const Center(
                child: Text(
                  'Donación no encontrada',
                  style: TextStyle(color: CampaignColors.muted),
                ),
              );
            }

            final current = donation;
            final status = current.collectorStatus;
            final campaignClosed = current.campanaCerrada || _campaignClosed;

            final busy =
                state is CollectorDonationsBusy && state.busyId == current.id;

            final canMarkPendingPickup =
                !widget.readOnly &&
                !campaignClosed &&
                _locationAllowed &&
                mine &&
                status == DonationStatus.assigned;

            final canCollect =
                !widget.readOnly &&
                !campaignClosed &&
                _locationAllowed &&
                mine &&
                status == DonationStatus.pendingPickup;

            final canClassify =
                !widget.readOnly &&
                !campaignClosed &&
                _locationAllowed &&
                mine &&
                status == DonationStatus.collected;

            final canReturn =
                !widget.readOnly &&
                !campaignClosed &&
                _locationAllowed &&
                mine &&
                status == DonationStatus.collected;

            final canConfirmReturn =
                !widget.readOnly &&
                !campaignClosed &&
                _locationAllowed &&
                mine &&
                status == DonationStatus.returning;

            final hasActions =
                canMarkPendingPickup ||
                canCollect ||
                canClassify ||
                canReturn ||
                canConfirmReturn;

            final externalName = current.nombreCompletoDonante.trim();

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!widget.readOnly && !_locationAllowed) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _checkingLocation
                                  ? 'Verificando GPS para las operaciones.'
                                  : 'Puedes consultar esta donación sin GPS. '
                                        'Para realizar operaciones debes estar '
                                        'dentro del área autorizada.',
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _checkingLocation
                                      ? null
                                      : _openLocationRegistration,
                                  icon: const Icon(Icons.gps_fixed),
                                  label: const Text('Registrar GPS'),
                                ),
                                TextButton.icon(
                                  onPressed: _checkingLocation
                                      ? null
                                      : () {
                                          _locationCheckStarted = false;
                                          _checkLocation();
                                        },
                                  icon: const Icon(Icons.location_searching),
                                  label: const Text('Verificar zona'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _TraceIdentityCard(
                    donationId: current.id,
                    status: status,
                    onCopy: () => _copyDonationId(current.id),
                  ),
                  DonationQrWidget(donationId: current.id),
                  if (!widget.readOnly &&
                      DonationReceiptPdf.canPrint(current)) ...[
                    const SizedBox(height: 10),
                    _actionButton(
                      label: 'Imprimir QR',
                      icon: Icons.print_outlined,
                      busy: _printingReceipt,
                      onPressed: _printingReceipt
                          ? null
                          : _printDonationReceipt,
                    ),
                  ],
                  const SizedBox(height: 14),
                  _TraceSection(
                    title: 'Bien donado',
                    icon: Icons.inventory_2_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DonationDefaultPhotoField(
                          title: 'Fotografía del bien donado',
                          readOnly: true,
                          imageHeight: 180,
                          image: current.imagenUrl.isEmpty
                              ? const ColoredBox(
                                  color: CampaignColors.surfaceContainer,
                                  child: Center(
                                    child: Icon(
                                      Icons.add_a_photo_outlined,
                                      color: CampaignColors.muted,
                                      size: 32,
                                    ),
                                  ),
                                )
                              : Image.network(
                                  current.imagenUrl,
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
                        const SizedBox(height: 12),
                        DonationDefaultTextField(
                          label: 'Nombre del bien donado',
                          icon: Icons.inventory_2_outlined,
                          value: current.nombreBien.isNotEmpty
                              ? current.nombreBien
                              : current.title,
                          placeholder: 'Sin nombre registrado',
                          readOnly: true,
                        ),
                        if (current.cantidad != null) ...[
                          const SizedBox(height: 12),
                          DonationDefaultTextField(
                            label: 'Cantidad de unidades',
                            icon: Icons.numbers_outlined,
                            value: current.cantidad.toString(),
                            readOnly: true,
                          ),
                        ],
                        if (current.descripcion.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          DonationDefaultTextField(
                            label: 'Descripción del bien donado',
                            icon: Icons.notes_outlined,
                            value: current.descripcion,
                            readOnly: true,
                            maxLines: 3,
                          ),
                        ],
                        if (current.categoria.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          DonationDefaultTextField(
                            label: 'Categoría',
                            icon: Icons.category_outlined,
                            value: current.categoria,
                            readOnly: true,
                          ),
                        ],
                        if (current.createdAt != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Registrada el ${formatDonationDate(current.createdAt!)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: CampaignColors.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (current.nombresReceptor.isNotEmpty ||
                      current.apellidosReceptor.isNotEmpty ||
                      current.telefonoReceptor.isNotEmpty ||
                      current.cargoReceptor.isNotEmpty ||
                      current.descripcionBienesEntregados.isNotEmpty ||
                      current.fechaEntrega != null ||
                      current.evidenciaEntregaUrl.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    DonationDeliverySection(donation: current),
                  ],
                  if (current.classifiedProducts.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _classifiedProductsSection(current),
                  ],
                  const SizedBox(height: 14),
                  DonationTrace(
                    status: collectorDisplayStatus(status),
                    collectorView: true,
                  ),
                  const SizedBox(height: 12),
                  if (canCollect) ...[
                    _evidencePicker(_receptionStage, 'recepción'),
                    const SizedBox(height: 12),
                  ],
                  if (canMarkPendingPickup) ...[
                    _actionButton(
                      label: 'Marcar pendiente de recolección',
                      icon: Icons.local_shipping_outlined,
                      busy: busy,
                      onPressed: busy
                          ? null
                          : () => _confirmTransition(
                              current,
                              action: CollectorAction.markPendingPickup,
                              title: 'Iniciar recolección',
                              message:
                                  '¿Confirmas que comenzarás la recolección '
                                  'de "${current.title}"?',
                              confirmLabel: 'Continuar',
                            ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (canCollect) ...[
                    _actionButton(
                      label: 'Marcar como Recolectada',
                      icon: Icons.check_circle_outline,
                      busy: busy,
                      onPressed: busy
                          ? null
                          : () => _confirmTransition(
                              current,
                              action: CollectorAction.collect,
                              title: 'Marcar como recolectada',
                              message:
                                  '¿Confirmas que "${current.title}" fue '
                                  'recolectada?',
                              confirmLabel: 'Recolectar',
                              evidenceStage: _receptionStage,
                            ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (canReturn) ...[
                    _actionButton(
                      label: 'Devolución',
                      icon: Icons.assignment_return_outlined,
                      outlined: true,
                      busy: busy,
                      onPressed: busy ? null : () => _returnToDonor(current),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (canClassify) ...[
                    _actionButton(
                      label: 'Marcar como Clasificada',
                      icon: Icons.inventory_2_outlined,
                      busy: busy,
                      onPressed: busy ? null : () => _classify(current),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (!widget.readOnly &&
                      !campaignClosed &&
                      status == DonationStatus.classified &&
                      mine) ...[
                    _actionButton(
                      label: 'Marcar como En entrega',
                      icon: Icons.local_shipping_outlined,
                      busy: busy,
                      onPressed: busy
                          ? null
                          : () => _confirmTransition(
                              current,
                              action: CollectorAction.startDelivery,
                              title: 'Iniciar entrega',
                              message:
                                  '¿Confirmas que "${current.title}" inicia '
                                  'el proceso de entrega?',
                              confirmLabel: 'Iniciar entrega',
                            ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (canConfirmReturn) ...[
                    _actionButton(
                      label: 'Confirmar devolución al donante',
                      icon: Icons.task_alt,
                      busy: busy,
                      onPressed: busy ? null : () => _confirmReturn(current),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Confirma cuando el bien ya fue entregado de vuelta '
                      'al donante. La donación pasará a estado Devuelto.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: CampaignColors.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (mine) _storedEvidences(current),
                  if (mine &&
                      !widget.readOnly &&
                      !current.donanteExterno &&
                      current.nombreCompletoDonante.isNotEmpty) ...[
                    _actionButton(
                      label: 'Chatear con donante',
                      icon: Icons.chat_outlined,
                      outlined: true,
                      busy: busy,
                      onPressed: busy
                          ? null
                          : () => openDonationChat(
                              context: context,
                              donationId: current.id,
                              contactName: current.nombreCompletoDonante,
                              contactRole: 'Donante',
                              campaignName: _campaignName(current),
                              donationReference: current.title,
                              donationStatus: current.estadoRaw,
                              currentUserId: '',
                              currentUserRole: 'recolector',
                            ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (externalName.isNotEmpty || current.hasCollector) ...[
                    _TraceSection(
                      title: 'Trazabilidad de custodia y actores',
                      icon: Icons.account_tree_outlined,
                      child: Column(
                        children: [
                          if (externalName.isNotEmpty)
                            _CustodyStep(
                              icon: Icons.volunteer_activism_outlined,
                              role: current.donanteExterno
                                  ? 'Donante externo'
                                  : 'Donante',
                              name: externalName,
                              detail: [
                                if (current.donanteTelefono.isNotEmpty)
                                  current.donanteTelefono,
                              ].join('\n'),
                              complete: true,
                            ),
                          if (current.hasCollector)
                            _CustodyStep(
                              icon: Icons.local_shipping_outlined,
                              role: 'Recolector asignado',
                              name: current.recolectorNombre,
                              detail: current.recolectorTelefono.isEmpty
                                  ? null
                                  : current.recolectorTelefono,
                              active:
                                  status == DonationStatus.assigned ||
                                  status == DonationStatus.pendingPickup ||
                                  status == DonationStatus.collected,
                              isLast: true,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (current.statusHistory.isNotEmpty ||
                      current.collectorHistory.isNotEmpty ||
                      current.evidences.isNotEmpty) ...[
                    _TraceSection(
                      title: 'Historial y evidencias',
                      icon: Icons.timeline,
                      child: _DonationTimeline(donation: current),
                    ),
                    const SizedBox(height: 14),
                  ],
                  _TraceSection(
                    title: 'Destino y ruta',
                    icon: Icons.alt_route,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DonationInfoRow(
                          icon: Icons.campaign_outlined,
                          label: 'Campaña',
                          value: _campaignName(current),
                        ),
                        DonationInfoRow(
                          icon: Icons.place_outlined,
                          label: 'Punto de recolección',
                          value: _pickupPointLabel(current).isEmpty
                              ? 'No informado'
                              : _pickupPointLabel(current),
                        ),
                        if (current.puntoRecoleccionDireccion.isNotEmpty ||
                            current.direccionEntrega.isNotEmpty)
                          DonationInfoRow(
                            icon: Icons.location_on_outlined,
                            label: 'Dirección completa',
                            value: current.puntoRecoleccionDireccion.isNotEmpty
                                ? current.puntoRecoleccionDireccion
                                : current.direccionEntrega,
                          ),
                        if (current.puntoRecoleccionReferencias.isNotEmpty)
                          DonationInfoRow(
                            icon: Icons.info_outline,
                            label: 'Referencias del punto',
                            value: current.puntoRecoleccionReferencias,
                          ),
                        if (current.puntoRecoleccionTelefono.isNotEmpty)
                          DonationInfoRow(
                            icon: Icons.phone_outlined,
                            label: 'Contacto del punto',
                            value: current.puntoRecoleccionTelefono,
                          ),
                        const SizedBox(height: 12),
                        DonationLocationMap(
                          address: current.puntoRecoleccionDireccion.isNotEmpty
                              ? current.puntoRecoleccionDireccion
                              : current.direccionEntrega,
                          buildingName:
                              current.puntoRecoleccionNombreEdificio.isNotEmpty
                              ? current.puntoRecoleccionNombreEdificio
                              : current.puntoRecoleccionEdificio.isNotEmpty
                              ? current.puntoRecoleccionEdificio
                              : _traceDonation?.nombreEdificio.isNotEmpty ==
                                    true
                              ? _traceDonation!.nombreEdificio
                              : current.puntoRecoleccionNombre,
                        ),
                        if (current.recolectorNombre.isNotEmpty)
                          DonationInfoRow(
                            icon: Icons.badge_outlined,
                            label: 'Recolector responsable',
                            value: current.recolectorNombre,
                          ),
                        if (current.recolectorNombre.isEmpty &&
                            current.recolectorId.isNotEmpty)
                          DonationInfoRow(
                            icon: Icons.badge_outlined,
                            label: 'Identificador del recolector',
                            value: current.recolectorId,
                          ),
                        if (current.telefonoContacto.isNotEmpty)
                          DonationInfoRow(
                            icon: Icons.phone_outlined,
                            label: 'Contacto',
                            value: current.telefonoContacto,
                          ),
                      ],
                    ),
                  ),
                  if (_traceDonation case final traceDonation?)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: _TraceSection(
                        title: 'Ubicación del recolector',
                        icon: Icons.map_outlined,
                        child: ScannedDonationLocationSection(
                          donation: traceDonation,
                          showCollectorLocationOutsideCampus: true,
                          pointLabel: [
                            traceDonation.puntoNombre,
                            traceDonation.edificio,
                            if (traceDonation.piso.isNotEmpty)
                              'Piso ${traceDonation.piso}',
                            if (traceDonation.aula.isNotEmpty)
                              'Aula ${traceDonation.aula}',
                          ].where((part) => part.trim().isNotEmpty).join(' • '),
                        ),
                      ),
                    ),
                  if (current.motivoDevolucion.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3E8FF),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: DonationInfoRow(
                        icon: Icons.assignment_return_outlined,
                        label: 'Motivo de la devolución',
                        value: current.motivoDevolucion,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (!hasActions && !widget.readOnly) ...[
                    const Text(
                      'No hay acciones disponibles para esta donación '
                      'en su estado actual.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: CampaignColors.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DonationTimeline extends StatelessWidget {
  final Donation donation;

  const _DonationTimeline({required this.donation});

  @override
  Widget build(BuildContext context) {
    final entries =
        <_DonationTimelineEntry>[
          for (final event in donation.statusHistory)
            _DonationTimelineEntry(
              date: event.date,
              title:
                  donationStatusFromString(event.status).label ==
                      'Estado desconocido'
                  ? event.status
                  : donationStatusFromString(event.status).label,
              detail: [
                if (event.responsibleName.isNotEmpty)
                  'Responsable: ${event.responsibleName}',
                if (event.responsibleRole.isNotEmpty)
                  'Rol: ${event.responsibleRole}',
                if (event.observations.isNotEmpty) event.observations,
              ].join('\n'),
              icon: Icons.sync_alt,
            ),
          for (final change in donation.collectorHistory)
            _DonationTimelineEntry(
              date: change.date,
              title: 'Responsable reasignado',
              detail: [
                if (change.previousCollectorName.isNotEmpty ||
                    change.newCollectorName.isNotEmpty)
                  '${change.previousCollectorName.isEmpty ? 'Sin responsable' : change.previousCollectorName}'
                      ' → '
                      '${change.newCollectorName.isEmpty ? 'Sin responsable' : change.newCollectorName}',
                if (change.previousPointId.isNotEmpty)
                  'Punto anterior: ${change.previousPointId}',
                if (change.newPointId.isNotEmpty)
                  'Punto nuevo: ${change.newPointId}',
                if (change.status.isNotEmpty)
                  'Estado: ${donationStatusFromString(change.status).label == 'Estado desconocido' ? change.status : donationStatusFromString(change.status).label}',
                if (change.administratorName.isNotEmpty)
                  'Administrador: ${change.administratorName}'
                else if (change.administratorId.isNotEmpty)
                  'Administrador: ${change.administratorId}',
                if (change.reason.isNotEmpty) change.reason,
              ].join('\n'),
              icon: Icons.people_alt_outlined,
            ),
          for (final evidence in donation.evidences)
            _DonationTimelineEntry(
              date: evidence.registeredAt,
              title: 'Evidencia de ${_stageLabel(evidence.stage)}',
              detail: [
                if (evidence.collectorName.isNotEmpty)
                  'Recolector: ${evidence.collectorName}'
                else if (evidence.collectorId.isNotEmpty)
                  'Recolector: ${evidence.collectorId}',
                'Fotografía adjunta disponible en evidencias de etapa.',
              ].join('\n'),
              icon: Icons.photo_camera_outlined,
            ),
        ]..sort((a, b) {
          if (a.date == null) return b.date == null ? 0 : -1;
          if (b.date == null) return 1;
          return a.date!.compareTo(b.date!);
        });

    return Column(
      children: [
        for (var index = 0; index < entries.length; index++)
          _CustodyStep(
            icon: entries[index].icon,
            role: entries[index].title,
            name: _formatDateTime(entries[index].date),
            detail: entries[index].detail.isEmpty
                ? null
                : entries[index].detail,
            complete: true,
            isLast: index == entries.length - 1,
          ),
      ],
    );
  }

  String _stageLabel(String stage) => switch (stage) {
    'recepcion' => 'recepción',
    'finalizacion' => 'finalización',
    'devolucion' => 'devolución',
    _ => stage.isEmpty ? 'donación' : stage,
  };

  String _formatDateTime(DateTime? date) {
    if (date == null) return 'Fecha no informada por el servidor';
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }
}

class _DonationTimelineEntry {
  final DateTime? date;
  final String title;
  final String detail;
  final IconData icon;

  const _DonationTimelineEntry({
    required this.date,
    required this.title,
    required this.detail,
    required this.icon,
  });
}

class _CustodyStep extends StatelessWidget {
  final IconData icon;
  final String role;
  final String name;
  final String? detail;
  final bool complete;
  final bool active;
  final bool isLast;

  const _CustodyStep({
    required this.icon,
    required this.role,
    required this.name,
    this.detail,
    this.complete = false,
    this.active = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = active || complete
        ? CampaignColors.primaryContainer
        : CampaignColors.muted;
    final background = active
        ? CampaignColors.surfaceContainerHigh
        : CampaignColors.surfaceContainerLow;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: active
                        ? CampaignColors.primaryContainer
                        : background,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    complete ? Icons.check : icon,
                    size: 17,
                    color: active ? Colors.white : foreground,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: complete
                          ? CampaignColors.tertiaryFixed
                          : CampaignColors.surfaceContainerHigh,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: isLast ? 0 : 10),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role.toUpperCase(),
                    style: TextStyle(
                      color: active
                          ? CampaignColors.primaryContainer
                          : CampaignColors.secondary,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    name,
                    style: const TextStyle(
                      color: CampaignColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (detail != null && detail!.trim().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      detail!,
                      style: const TextStyle(
                        color: CampaignColors.muted,
                        fontSize: 11,
                        height: 1.3,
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
}

class _TraceIdentityCard extends StatelessWidget {
  final String donationId;
  final DonationStatus status;
  final VoidCallback onCopy;

  const _TraceIdentityCard({
    required this.donationId,
    required this.status,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: CampaignColors.primary.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'IDENTIFICADOR DE DONACIÓN',
                  style: TextStyle(
                    color: CampaignColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              DonationStatusChip(status: status, collectorView: true),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  '#${donationId.toUpperCase()}',
                  style: const TextStyle(
                    color: CampaignColors.primary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onCopy,
                icon: const Icon(Icons.content_copy, size: 16),
                label: const Text('Copiar'),
                style: TextButton.styleFrom(
                  foregroundColor: CampaignColors.muted,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TraceSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _TraceSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: CampaignColors.primary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: CampaignColors.primaryContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: CampaignColors.primaryContainer,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ReturnReasonDialog extends StatefulWidget {
  final bool confirmation;
  final List<XFile> images;
  final ValueChanged<List<XFile>> onImagesChanged;

  const _ReturnReasonDialog({
    this.confirmation = false,
    required this.images,
    required this.onImagesChanged,
  });

  @override
  State<_ReturnReasonDialog> createState() => _ReturnReasonDialogState();
}

class _ReturnReasonDialogState extends State<_ReturnReasonDialog> {
  final TextEditingController _controller = TextEditingController();
  late List<XFile> _images;

  @override
  void initState() {
    super.initState();
    _images = List.of(widget.images);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onImagesChanged(List<XFile> images) {
    setState(() => _images = images);
    widget.onImagesChanged(images);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFF2F4F7),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.confirmation
            ? 'Confirmar devolución al donante'
            : 'Devolver al donante',
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.confirmation
                    ? 'Adjunta fotos para confirmar que el bien fue devuelto.'
                    : 'La donación pasará a estado Devolución. '
                          'Puedes indicar el motivo (opcional).',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: CampaignColors.muted,
                ),
              ),
              if (!widget.confirmation) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _controller,
                  maxLength: 300,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Motivo de la devolución',
                    hintStyle: const TextStyle(color: CampaignColors.muted),
                    filled: true,
                    fillColor: CampaignColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: CampaignColors.border,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: CampaignColors.border,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: CampaignColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              CollectorEvidencePicker(
                images: _images,
                stageLabel: 'devolución',
                requiredEvidence: true,
                maxImages: 2,
                onChanged: _onImagesChanged,
              ),
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Cancelar',
            style: TextStyle(color: CampaignColors.muted),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: CampaignColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () {
            if (_images.isEmpty || _images.length > 2) {
              AppDialog.message(
                context,
                'Adjunta una o dos fotografías antes de continuar.',
              );
              return;
            }
            Navigator.of(context).pop(_controller.text.trim());
          },
          child: Text(
            widget.confirmation ? 'Confirmar devolución' : 'Devolver',
          ),
        ),
      ],
    );
  }
}
