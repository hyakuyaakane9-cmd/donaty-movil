import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/constants/campaign_admin_endpoints.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_readiness.dart';
import 'package:donaty_movil/features/campaigns/domain/usecases/campaign_usecases.dart';
import 'package:donaty_movil/features/campaigns/presentation/services/campaign_delivery_pdf.dart';
import 'package:donaty_movil/features/campaigns/presentation/bloc/campaigns_bloc.dart';
import 'package:donaty_movil/features/campaigns/presentation/pages/campaign_detail_page.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_assignment_models.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/admin_campaign_widgets.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/collector_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_campaign_delivery_page.dart';

class CollectorAssignedCampaignsPage extends StatefulWidget {
  final String collectorId;

  const CollectorAssignedCampaignsPage({super.key, required this.collectorId});

  @override
  State<CollectorAssignedCampaignsPage> createState() =>
      _CollectorAssignedCampaignsPageState();
}

class _CollectorAssignedCampaignsPageState
    extends State<CollectorAssignedCampaignsPage>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _query = '';
  String? _selectedPeriod;
  int _readinessRefreshToken = 0;
  final Set<String> _knownPeriods = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _requestCampaigns();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() => _readinessRefreshToken++);
      _requestCampaigns(silent: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _requestCampaigns({bool silent = false, Completer<void>? completer}) {
    context.read<CampaignsBloc>().add(
      CampaignsRequested(
        silent: silent,
        completer: completer,
        query: _query,
        periodoAcademico: _selectedPeriod ?? '',
        includeCollectorHistory: true,
      ),
    );
  }

  void _onSearchChanged(String value) {
    _query = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 350),
      () => _requestCampaigns(silent: true),
    );
  }

  Future<void> _refresh() {
    final completer = Completer<void>();
    _requestCampaigns(silent: true, completer: completer);
    return completer.future;
  }

  Future<void> _openCampaign(Campaign campaign) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CampaignDetailPage(
          campaign: campaign,
          role: AppRoles.recolector,
          userId: widget.collectorId,
        ),
      ),
    );
    if (mounted) setState(() => _readinessRefreshToken++);
    if (mounted) _requestCampaigns(silent: true);
  }

  AdminCampaign _asAdminCampaign(Campaign campaign) {
    final rawStatus = campaign.estadoTexto.trim().toLowerCase();
    final status = rawStatus.contains('final')
        ? 'finalizada'
        : rawStatus.contains('borr') || rawStatus == 'draft'
        ? 'borrador'
        : rawStatus.contains('inactiv') || rawStatus.contains('desactiv')
        ? 'desactivada'
        : rawStatus.contains('activ') ||
              rawStatus.contains('curso') ||
              rawStatus.contains('active')
        ? 'activa'
        : campaign.status == CampaignStatus.finished
        ? 'finalizada'
        : campaign.status == CampaignStatus.upcoming
        ? 'proxima'
        : 'activa';
    return AdminCampaign(
      id: campaign.id,
      nombre: campaign.titulo,
      descripcion: campaign.descripcion,
      imagenUrl: campaign.imagenUrl,
      ubicacion: campaign.ubicacion,
      fechaInicio: campaign.fechaInicio,
      fechaFin: campaign.fechaFin,
      periodoAcademico: campaign.periodoAcademico,
      diasAtencion: campaign.diasAtencion,
      horaInicio: campaign.horaInicio,
      horaFin: campaign.horaFin,
      estado: status,
      activa: campaign.activaFlag ?? campaign.status == CampaignStatus.active,
      numeroRecolectores: campaign.numeroRecolectores ?? 0,
      categoriasPermitidas: campaign.categoriasPermitidasNombres,
      totalDonaciones: campaign.donacionesAsignadas ?? 0,
      totalPuntos: campaign.totalPuntosRecoleccion,
      meta: campaign.meta,
      recaudado: campaign.recaudado,
      createdAt: campaign.createdAt,
      puedeEntregar: campaign.puedeEntregar,
      deliveryRegistered: campaign.cerrada,
      cerrada: campaign.cerrada,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CollectorDonationsBloc, CollectorDonationsState>(
      listener: (context, state) {
        if (state is CollectorActionSuccess) {
          setState(() => _readinessRefreshToken++);
          _requestCampaigns(silent: true);
        }
      },
      child: BlocConsumer<CampaignsBloc, CampaignsState>(
        listener: (context, state) {
          if (state is! CampaignsLoaded) return;
          final previousCount = _knownPeriods.length;
          _knownPeriods.addAll(
            state.campaigns
                .where(
                  (campaign) => _asAdminCampaign(campaign).estado != 'borrador',
                )
                .map((campaign) => campaign.periodoAcademico.trim())
                .where((period) => period.isNotEmpty),
          );
          if (_knownPeriods.length != previousCount) setState(() {});
        },
        builder: (context, state) {
          final campaigns = state is CampaignsLoaded
              ? state.campaigns
                    .where(
                      (campaign) =>
                          _asAdminCampaign(campaign).estado != 'borrador',
                    )
                    .toList()
              : const <Campaign>[];
          final periods = _knownPeriods.toList()..sort();
          final selectedPeriod = periods.contains(_selectedPeriod)
              ? _selectedPeriod
              : null;

          if (state is CampaignsInitial || state is CampaignsLoading) {
            return const Center(
              child: CircularProgressIndicator(
                color: CampaignColors.primaryDark,
              ),
            );
          }
          if (state is CampaignsFailure) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(state.message, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _requestCampaigns,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'MIS CAMPAÑAS',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: CampaignColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    labelText: 'Buscar campaña',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Limpiar búsqueda',
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                            icon: const Icon(Icons.close),
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedPeriod ?? '',
                  decoration: InputDecoration(
                    labelText: 'Período académico',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: '',
                      child: Text('Todos los períodos'),
                    ),
                    for (final period in periods)
                      DropdownMenuItem(value: period, child: Text(period)),
                  ],
                  onChanged: (period) {
                    setState(
                      () => _selectedPeriod = period?.isEmpty == true
                          ? null
                          : period,
                    );
                    _requestCampaigns(silent: true);
                  },
                ),
                const SizedBox(height: 14),
                if (state is CampaignsRefreshFailure)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      state.message,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (campaigns.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Text(
                      'No tienes campañas asignadas con estos filtros.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: CampaignColors.muted),
                    ),
                  )
                else
                  for (final campaign in campaigns)
                    _CollectorAssignedCampaignCard(
                      key: ValueKey('collector-campaign-${campaign.id}'),
                      campaign: campaign,
                      adminCampaign: _asAdminCampaign(campaign),
                      collectorId: widget.collectorId,
                      refreshToken: _readinessRefreshToken,
                      onTap: () => _openCampaign(campaign),
                      onDeliverySaved: () {
                        setState(() => _readinessRefreshToken++);
                        _requestCampaigns(silent: true);
                      },
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CollectorAssignedCampaignCard extends StatefulWidget {
  final Campaign campaign;
  final AdminCampaign adminCampaign;
  final String collectorId;
  final int refreshToken;
  final VoidCallback onTap;
  final VoidCallback onDeliverySaved;

  const _CollectorAssignedCampaignCard({
    super.key,
    required this.campaign,
    required this.adminCampaign,
    required this.collectorId,
    required this.refreshToken,
    required this.onTap,
    required this.onDeliverySaved,
  });

  @override
  State<_CollectorAssignedCampaignCard> createState() =>
      _CollectorAssignedCampaignCardState();
}

class _CollectorAssignedCampaignCardState
    extends State<_CollectorAssignedCampaignCard> {
  CampaignAssignmentSnapshot? _assignments;
  CampaignDeliveryReadiness? _readiness;
  CampaignDelivery? _delivery;
  String? _readinessError;
  String? _deliveryError;
  bool _checking = false;
  bool _loadingAssignments = false;
  bool _loadingReadiness = false;
  bool _loadingDelivery = false;
  bool _openingForm = false;

  bool get _deliveryRegistered =>
      _readiness?.deliveryRegistered ?? widget.campaign.cerrada;

  bool get _canRegisterDelivery {
    if (_deliveryRegistered) return false;
    final readiness = _readiness;
    if (readiness == null) return widget.campaign.puedeEntregar;
    final assignedAsOnlyCollector =
        _assignments?.hasOnlyAssignedCollector(widget.collectorId) ?? false;
    return readiness.eligible ||
        (assignedAsOnlyCollector &&
            readiness.campaignFinished &&
            readiness.allDonationsInDelivery &&
            readiness.totalDonations > 0 &&
            readiness.pendingDonations == 0 &&
            !readiness.deliveryRegistered);
  }

  @override
  void initState() {
    super.initState();
    _loadCampaignData();
  }

  @override
  void didUpdateWidget(covariant _CollectorAssignedCampaignCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken ||
        oldWidget.campaign.id != widget.campaign.id) {
      _loadCampaignData();
    }
  }

  Future<void> _loadCampaignData() async {
    if (_checking) return;
    setState(() {
      _checking = true;
    });
    try {
      await Future.wait([_loadAssignments(), _loadReadiness()]);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _loadReadiness() async {
    if (mounted) setState(() => _loadingReadiness = true);
    try {
      final readiness = await sl<GetCampaignDeliveryReadinessUseCase>()(
        widget.campaign.id,
      );
      if (!mounted) return;
      setState(() {
        _readiness = readiness;
        _readinessError = null;
        if (!readiness.deliveryRegistered) {
          _delivery = null;
          _deliveryError = null;
        }
      });
      if (readiness.deliveryRegistered) await _loadStoredDeliveryRecord();
      debugPrint(
        'Entrega campaña ${widget.campaign.id}: '
        'puedeEntregar=${widget.campaign.puedeEntregar}, '
        'elegible=${readiness.eligible}, principal=${readiness.isPrincipal}, '
        'finalizada=${readiness.campaignFinished}, '
        'todasEnEntrega=${readiness.allDonationsInDelivery}, '
        'registrada=${readiness.deliveryRegistered}, '
        'motivos=${readiness.reasons}',
      );
    } catch (error) {
      debugPrint(
        'No se pudo consultar la disponibilidad de entrega de '
        '${widget.campaign.id}: $error',
      );
      if (!mounted) return;
      setState(() {
        _readiness = null;
        _readinessError = error.toString().replaceFirst('Failure: ', '');
      });
    } finally {
      if (mounted) setState(() => _loadingReadiness = false);
    }
  }

  Future<void> _loadStoredDeliveryRecord() async {
    if (mounted) {
      setState(() {
        _loadingDelivery = true;
        _deliveryError = null;
      });
    }
    try {
      final delivery = await sl<GetCampaignDeliveryUseCase>()(
        widget.campaign.id,
      );
      if (delivery == null || !delivery.registered) {
        throw StateError('El servidor no devolvió el registro de entrega.');
      }
      if (!mounted) return;
      setState(() {
        _delivery = delivery;
        _deliveryError = null;
      });
    } catch (error) {
      debugPrint(
        'No se pudo consultar el registro de entrega de '
        '${widget.campaign.id}: $error',
      );
      if (!mounted) return;
      setState(() {
        _delivery = null;
        _deliveryError = error.toString().replaceFirst('Failure: ', '');
      });
    } finally {
      if (mounted) setState(() => _loadingDelivery = false);
    }
  }

  Future<void> _loadAssignments() async {
    if (mounted) {
      setState(() {
        _loadingAssignments = true;
      });
    }
    try {
      final response = await sl<DioClient>().dio.get(
        CampaignAdminEndpoints.collectorDistribution(widget.campaign.id),
      );
      final assignments = CampaignAssignmentSnapshot.fromJson(response.data);
      if (assignments.campaignId.isNotEmpty &&
          assignments.campaignId != widget.campaign.id) {
        throw const FormatException(
          'La respuesta de responsables corresponde a otra campaña.',
        );
      }
      if (!mounted) return;
      setState(() {
        _assignments = assignments;
      });
    } catch (error) {
      debugPrint(
        'No se pudo consultar la asignación de recolectores de '
        '${widget.campaign.id}: $error',
      );
      if (!mounted) return;
      setState(() {
        _assignments = null;
      });
    } finally {
      if (mounted) setState(() => _loadingAssignments = false);
    }
  }

  Future<void> _openForm() async {
    if (_openingForm || _checking) return;
    setState(() => _openingForm = true);
    try {
      await _loadCampaignData();
      if (!mounted) return;
      if (_deliveryRegistered) {
        await _openStoredDeliveryPdf(alreadyBusy: true);
        return;
      }
      if (!_canRegisterDelivery) {
        final reason = _readiness?.reasons.join('\n');
        AppDialog.message(
          context,
          reason?.isNotEmpty == true
              ? reason!
              : _readinessError ??
                    'La campaña todavía no está lista para registrar la entrega.',
        );
        return;
      }
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => CollectorCampaignDeliveryPage(
            campaignId: widget.campaign.id,
            campaignName: widget.campaign.titulo,
          ),
        ),
      );
      if (saved == true) widget.onDeliverySaved();
    } finally {
      if (mounted) setState(() => _openingForm = false);
    }
  }

  Future<void> _openStoredDeliveryPdf({bool alreadyBusy = false}) async {
    if (_openingForm && !alreadyBusy) return;
    if (!alreadyBusy) setState(() => _openingForm = true);
    try {
      final delivery = await sl<GetCampaignDeliveryUseCase>()(
        widget.campaign.id,
      );
      if (!mounted) return;
      if (delivery == null || !delivery.registered) {
        AppDialog.message(context, 'No se recibió el registro de entrega.');
        return;
      }
      if (mounted) setState(() => _delivery = delivery);
      final bytes = await CampaignDeliveryPdf.generate(
        delivery,
        campaignName: widget.campaign.titulo,
      );
      await Printing.layoutPdf(
        name: 'entrega-general-${widget.campaign.id}.pdf',
        format: PdfPageFormat.a4,
        onLayout: (_) async => bytes,
      );
    } catch (error) {
      if (!mounted) return;
      AppDialog.message(
        context,
        'No se pudo abrir el PDF de la entrega: '
        '${error.toString().replaceFirst('Failure: ', '')}',
      );
    } finally {
      if (mounted && !alreadyBusy) setState(() => _openingForm = false);
    }
  }

  Widget? _deliveryAction() {
    if (_loadingReadiness || _checking) {
      return OutlinedButton.icon(
        onPressed: null,
        icon: const SizedBox.square(
          dimension: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        label: const Text('Verificando entrega…'),
      );
    }
    if (_deliveryRegistered) {
      return OutlinedButton.icon(
        onPressed: _openingForm ? null : _openStoredDeliveryPdf,
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: const Text('Ver PDF'),
      );
    }
    if (!_canRegisterDelivery) {
      return null;
    }
    return FilledButton.icon(
      onPressed: _openingForm || _checking ? null : _openForm,
      icon: const Icon(Icons.assignment_turned_in_outlined),
      label: const Text('Entregar donaciones'),
      style: FilledButton.styleFrom(
        backgroundColor: CampaignColors.primaryDark,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _responsibles() {
    final assignments = _assignments;
    if (assignments == null) {
      if (_loadingAssignments) {
        return const Text(
          'Cargando responsables…',
          style: TextStyle(fontSize: 12, color: CampaignColors.muted),
        );
      }
      return Row(
        children: [
          const Expanded(
            child: Text(
              'No se pudo cargar la asignación del punto. Inténtalo de nuevo.',
              style: TextStyle(fontSize: 12, color: CampaignColors.muted),
            ),
          ),
          TextButton(
            onPressed: _loadingAssignments ? null : _loadAssignments,
            child: const Text('Reintentar'),
          ),
        ],
      );
    }

    final points = assignments.points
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
        'El servidor no devolvió un punto asignado a esta cuenta; no se puede identificar a sus responsables.',
        style: TextStyle(fontSize: 12, color: CampaignColors.muted),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final point in points) ...[
          Text(
            'Responsables del punto '
            '${point.pointName.isNotEmpty ? point.pointName : point.pointId}:',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
          Text(
            point.principalCollectorId == widget.collectorId
                ? 'Tu rol: Recolector principal'
                : 'Tu rol: Recolector secundario',
            style: const TextStyle(fontSize: 12),
          ),
          if (point.principalCollector == null ||
              point.principalCollector!.fullName.isEmpty)
            const Text(
              'Falta el nombre del recolector principal en la respuesta del servidor.',
              style: TextStyle(fontSize: 12, color: CampaignColors.muted),
            )
          else
            Text(
              'Principal: ${point.principalCollector!.fullName}',
              style: const TextStyle(fontSize: 12),
            ),
          if (point.secondaryCollectors.any(
            (collector) => collector.fullName.isEmpty,
          ))
            const Text(
              'Falta el nombre de uno o más recolectores secundarios en la respuesta del servidor.',
              style: TextStyle(fontSize: 12, color: CampaignColors.muted),
            ),
          if (point.secondaryCollectors.isEmpty)
            const Text('Secundarios: Ninguno', style: TextStyle(fontSize: 12))
          else if (point.secondaryCollectors
              .where((collector) => collector.fullName.isNotEmpty)
              .isNotEmpty)
            Text(
              'Secundarios: ${point.secondaryCollectors.where((collector) => collector.fullName.isNotEmpty).map((collector) => collector.fullName).join(', ')}',
              style: const TextStyle(fontSize: 12),
            ),
        ],
      ],
    );
  }

  Widget _deliveryStatus() {
    if (_deliveryRegistered) {
      if (_loadingDelivery) {
        return const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Cargando registro de entrega…',
            style: TextStyle(fontSize: 12, color: CampaignColors.muted),
          ),
        );
      }
      if (_deliveryError != null) {
        return Row(
          children: [
            Expanded(
              child: Text(
                'No se pudo cargar el registro: $_deliveryError',
                style: const TextStyle(
                  fontSize: 12,
                  color: CampaignColors.muted,
                ),
              ),
            ),
            TextButton(
              onPressed: _loadStoredDeliveryRecord,
              child: const Text('Reintentar'),
            ),
          ],
        );
      }
      final delivery = _delivery;
      if (delivery == null) return const SizedBox.shrink();
      return Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Registro de entrega',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              if (delivery.receiver.isNotEmpty)
                Text('Recibe: ${delivery.receiver}'),
              if (delivery.recipientIdentification.isNotEmpty)
                Text('Identificación: ${delivery.recipientIdentification}'),
              if (delivery.institution.isNotEmpty)
                Text('Institución: ${delivery.institution}'),
              if (delivery.date != null)
                Text(
                  'Fecha: ${delivery.date!.day.toString().padLeft(2, '0')}/'
                  '${delivery.date!.month.toString().padLeft(2, '0')}/'
                  '${delivery.date!.year}',
                ),
              if (delivery.observation.isNotEmpty)
                Text('Descripción: ${delivery.observation}'),
              for (final table in delivery.tables)
                Text(
                  '${table.classification}: total ${table.total ?? table.rows.length}',
                ),
            ],
          ),
        ),
      );
    }

    if (_readinessError != null && !_loadingReadiness) {
      return Row(
        children: [
          Expanded(
            child: Text(
              'No se pudo verificar la entrega: $_readinessError',
              style: const TextStyle(fontSize: 12, color: CampaignColors.muted),
            ),
          ),
          TextButton(
            onPressed: _loadReadiness,
            child: const Text('Reintentar'),
          ),
        ],
      );
    }

    final readiness = _readiness;
    if (readiness == null ||
        _deliveryRegistered ||
        _canRegisterDelivery ||
        readiness.reasons.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        readiness.reasons.join('\n'),
        style: const TextStyle(fontSize: 12, color: CampaignColors.muted),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminCampaignCard(
      campaign: widget.adminCampaign,
      busy: false,
      showAdminActions: false,
      showDailySchedule: true,
      donationCountLabel: 'donaciones asignadas',
      singularDonationCountLabel: 'donación asignada',
      detailsLabel: 'Detalles',
      deliveryAction: _deliveryAction(),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_deliveryStatus(), _responsibles()],
      ),
      onTap: widget.onTap,
      onEdit: () {},
      onToggle: (_) {},
    );
  }
}
