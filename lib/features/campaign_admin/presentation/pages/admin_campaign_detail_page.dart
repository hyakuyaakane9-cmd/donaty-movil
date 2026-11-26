// PANTALLA: Detalle administrativo de campaña.
// FUNCIÓN: Consultar campaña, administrar categorías y gestionar su estado.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/campaign_admin_endpoints.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/features/donations/presentation/pages/donation_category_admin_section.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_admin_models.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/bloc/campaign_admin_bloc.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_collection_points_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_form_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/admin_campaign_widgets.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/utils/campaign_mutation_guard.dart';
import 'package:donaty_movil/features/campaigns/domain/usecases/campaign_usecases.dart';

class AdminCampaignDetailPage extends StatefulWidget {
  final String campaignId;
  final AdminCampaign? campaign;

  const AdminCampaignDetailPage({
    super.key,
    required this.campaignId,
    this.campaign,
  });

  @override
  State<AdminCampaignDetailPage> createState() =>
      _AdminCampaignDetailPageState();
}

class _AdminCampaignDetailPageState extends State<AdminCampaignDetailPage> {
  /// Última versión conocida: evita que la pantalla quede vacía justo
  /// después de eliminar, mientras se muestra el mensaje de éxito.
  AdminCampaign? _last;
  bool? _deliveryRegistered;
  int? _collectionPointCount;
  bool _collectionPointCountLoading = true;
  String? _collectionPointCountError;

  AdminCampaign? _find(CampaignAdminState state) {
    if (state is! CampaignAdminLoaded) return null;
    for (final campaign in state.campaigns) {
      if (campaign.id == widget.campaignId) return campaign;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _last = widget.campaign;
    unawaited(_loadDeliveryStatus());
    unawaited(_loadCollectionPointCount());
  }

  Future<void> _loadCollectionPointCount() async {
    if (mounted) {
      setState(() {
        _collectionPointCountLoading = true;
        _collectionPointCountError = null;
      });
    }
    try {
      final response = await sl<DioClient>().dio.get(
        CampaignAdminEndpoints.collectionPoints(widget.campaignId),
      );
      final points = parseCampaignCollectionPointsResponse(
        response.data,
        campaignId: widget.campaignId,
      );
      if (!mounted) return;
      setState(() {
        _collectionPointCount = points.length;
        _collectionPointCountLoading = false;
        _collectionPointCountError = null;
      });
    } catch (error) {
      debugPrint(
        'No se pudo actualizar el conteo de puntos de '
        '${widget.campaignId}: $error',
      );
      if (!mounted) return;
      setState(() {
        _collectionPointCountLoading = false;
        _collectionPointCountError =
            'No se pudo consultar el número actualizado de puntos.';
      });
    }
  }

  Future<void> _refreshCampaignList(CampaignAdminBloc bloc) async {
    final completer = Completer<void>();
    bloc.add(CampaignAdminRequested(silent: true, completer: completer));
    await completer.future;
  }

  Future<void> _loadDeliveryStatus() async {
    try {
      final delivery = await sl<GetCampaignDeliveryUseCase>()(
        widget.campaignId,
      );
      if (!mounted) return;
      setState(() => _deliveryRegistered = delivery?.registered == true);
    } catch (error, stackTrace) {
      debugPrint('No se pudo consultar la entrega de campaña: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      AppDialog.message(
        context,
        'No se pudo verificar el cierre de la campaña: '
        '${error.toString().replaceFirst('Failure: ', '')}',
      );
    }
  }

  void _push(Widget page) {
    final bloc = context.read<CampaignAdminBloc>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(value: bloc, child: page),
      ),
    );
  }

  Future<void> _openCollectionPoints(AdminCampaign campaign) async {
    final bloc = context.read<CampaignAdminBloc>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: CampaignCollectionPointsPage(
            campaignId: campaign.id,
            campaign: campaign,
          ),
        ),
      ),
    );
    if (!mounted) return;
    await Future.wait([
      _loadCollectionPointCount(),
      _refreshCampaignList(bloc),
    ]);
  }

  Future<bool> _checkCampaignEditable(AdminCampaign campaign) async {
    final result = await checkCampaignIsEditable(
      campaignId: campaign.id,
      knownFinalized: campaign.isClosed,
    );
    if (!mounted) return false;
    if (!result.allowed) {
      await AppDialog.info(
        context,
        result.message ?? 'La campaña ya finalizó y no admite modificaciones.',
        title: result.title,
      );
      return false;
    }
    return true;
  }

  Future<void> _toggle(AdminCampaign campaign) async {
    if (!await _checkCampaignEditable(campaign)) return;
    if (!mounted) return;
    final activate = !campaign.activa;
    final ok = await showCampaignConfirm(
      context,
      title: activate ? 'Activar campaña' : 'Desactivar campaña',
      message: activate
          ? '¿Activar "${campaign.nombre}"? Los donantes volverán a verla.'
          : '¿Desactivar "${campaign.nombre}"? Los donantes dejarán de verla.',
      confirmLabel: activate ? 'Activar' : 'Desactivar',
      destructive: !activate,
    );
    if (!ok || !mounted) return;
    if (!await _checkCampaignEditable(campaign)) return;
    if (!mounted) return;
    context.read<CampaignAdminBloc>().add(
      CampaignActiveChangeRequested(campaign: campaign, active: activate),
    );
  }

  Future<void> _finalize(AdminCampaign campaign) async {
    if (!await _checkCampaignEditable(campaign)) return;
    if (!mounted) return;
    final ok = await showCampaignConfirm(
      context,
      title: 'Finalizar campaña',
      message:
          '¿Finalizar "${campaign.nombre}"? Dejará de estar disponible y no se podrá reactivar.',
      confirmLabel: 'Finalizar',
      destructive: true,
    );
    if (!ok || !mounted) return;
    if (!await _checkCampaignEditable(campaign)) return;
    if (!mounted) return;
    context.read<CampaignAdminBloc>().add(
      CampaignStatusChangeRequested(campaign: campaign, status: 'finalizada'),
    );
  }

  Future<void> _delete(AdminCampaign campaign) async {
    if (!await _checkCampaignEditable(campaign)) return;
    if (!mounted) return;
    final ok = await showCampaignConfirm(
      context,
      title: 'Eliminar campaña',
      message:
          '¿Eliminar "${campaign.nombre}"? Esta acción no se puede deshacer.',
      confirmLabel: 'Eliminar',
      destructive: true,
    );
    if (!ok || !mounted) return;
    if (!await _checkCampaignEditable(campaign)) return;
    if (!mounted) return;
    context.read<CampaignAdminBloc>().add(CampaignDeleteRequested(campaign));
  }

  Future<void> _onDeleted(BuildContext context, String message) async {
    await AppDialog.success(context, message, title: 'Campaña eliminada');
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD1D7DE), // Fondo suave general
      appBar: DonatyAppBar(
        title: 'Detalle de Campaña',
        subtitle: 'Administración y seguimiento de la campaña',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<CampaignAdminBloc, CampaignAdminState>(
          listener: (context, state) {
            // Solo esta pantalla (la que está al frente) muestra los avisos.
            if (ModalRoute.of(context)?.isCurrent != true) return;

            if (state is CampaignAdminActionSuccess) {
              if (state.deletedId == widget.campaignId) {
                _onDeleted(context, state.message);
              } else {
                AppDialog.success(
                  context,
                  state.message,
                  title: 'Cambios guardados',
                );
              }
            } else if (state is CampaignAdminActionFailure) {
              AppDialog.info(
                context,
                state.message,
                title: 'No se pudo completar la acción',
              );
            }
          },
          builder: (context, state) {
            final found = _find(state);
            if (found != null) _last = found;
            final source = found ?? _last;
            final campaign = source?.copyWith(
              deliveryRegistered:
                  source.deliveryRegistered ||
                  source.cerrada ||
                  widget.campaign?.deliveryRegistered == true ||
                  widget.campaign?.cerrada == true ||
                  _deliveryRegistered == true,
            );

            if (campaign == null) {
              return const Center(
                child: Text(
                  'Campaña no encontrada',
                  style: TextStyle(color: Color(0xFF566575)),
                ),
              );
            }

            final busy =
                state is CampaignAdminBusy && state.busyId == campaign.id;
            final start = campaign.fechaInicio;
            final end = campaign.fechaFin;
            final created = campaign.createdAt;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CampaignActiveChip(
                        active: campaign.activa,
                        status: campaign.estado,
                      ),
                    ],
                  ),
                  if (campaign.isClosed) ...[
                    const SizedBox(height: 10),
                    const Chip(
                      label: Text('Campaña cerrada'),
                      avatar: Icon(Icons.lock_outline),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'Nombre de campaña:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF566575),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    campaign.nombre.isEmpty
                        ? 'Campaña sin nombre'
                        : campaign.nombre,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2B3440),
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Descripción:',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2B3440),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    campaign.descripcion.isEmpty
                        ? 'Sin descripción.'
                        : campaign.descripcion,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: Color(0xFF566575),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Contenedor de Fechas e Información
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
                        _InfoRow(
                          icon: Icons.play_circle_outline,
                          label: 'Fecha de inicio:',
                          value: start == null
                              ? 'Sin fecha'
                              : formatAdminDate(start),
                        ),
                        const Divider(height: 24, color: Color(0xFF9AA6B2)),
                        _InfoRow(
                          icon: Icons.flag_outlined,
                          label: 'Fecha de finalización:',
                          value: end == null
                              ? 'Sin fecha'
                              : formatAdminDate(end),
                        ),
                        if (campaign.periodoAcademico.isNotEmpty) ...[
                          const Divider(height: 24, color: Color(0xFF9AA6B2)),
                          _InfoRow(
                            icon: Icons.school_outlined,
                            label: 'Período académico:',
                            value: campaign.periodoAcademico,
                          ),
                        ],
                        if (campaign.diasAtencion.any(
                          (day) => day >= 1 && day <= 5,
                        )) ...[
                          const Divider(height: 24, color: Color(0xFF9AA6B2)),
                          _InfoRow(
                            icon: Icons.event_available_outlined,
                            label: 'Días de atención:',
                            value: formatCampaignAttentionDays(
                              campaign.diasAtencion
                                  .where((day) => day >= 1 && day <= 5)
                                  .toList(),
                            ),
                          ),
                        ],
                        if (campaign.ubicacion.isNotEmpty) ...[
                          const Divider(height: 24, color: Color(0xFF9AA6B2)),
                          _InfoRow(
                            icon: Icons.location_on_outlined,
                            label: 'Ubicación:',
                            value: campaign.ubicacion,
                          ),
                        ],
                        const Divider(height: 24, color: Color(0xFF9AA6B2)),
                        _InfoRow(
                          icon: Icons.groups_outlined,
                          label: 'Máximo de recolectores:',
                          value: campaign.numeroRecolectores.toString(),
                        ),
                        const Divider(height: 24, color: Color(0xFF9AA6B2)),
                        _InfoRow(
                          icon: Icons.location_on_outlined,
                          label: 'Puntos de recolección',
                          value: _collectionPointCountLoading
                              ? 'Actualizando…'
                              : (_collectionPointCount ??
                                            (campaign.totalPuntos > 0
                                                ? campaign.totalPuntos
                                                : null))
                                        ?.toString() ??
                                    'No disponible',
                        ),
                        if (_collectionPointCountError != null)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: _collectionPointCountLoading
                                  ? null
                                  : _loadCollectionPointCount,
                              icon: const Icon(Icons.refresh, size: 16),
                              label: const Text('Actualizar puntos'),
                            ),
                          ),
                        if (campaign.metaDonaciones != null) ...[
                          const Divider(height: 24, color: Color(0xFF9AA6B2)),
                          _InfoRow(
                            icon: Icons.flag_outlined,
                            label: 'Meta de donaciones:',
                            value: '${campaign.metaDonaciones}',
                          ),
                        ],
                        if (created != null) ...[
                          const Divider(height: 24, color: Color(0xFF9AA6B2)),
                          _InfoRow(
                            icon: Icons.event_available_outlined,
                            label: 'Creada el',
                            value: formatAdminDate(created),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (campaign.isClosed) ...[
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: () => _openCollectionPoints(campaign),
                        icon: const Icon(Icons.location_on_outlined),
                        label: const Text('Puntos de recolección'),
                      ),
                    ),
                  ] else ...[
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2F5D8A),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => _openCollectionPoints(campaign),
                        icon: const Icon(Icons.location_on_outlined, size: 20),
                        label: const Text('Puntos de recolección'),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Sección de Categorías
                    Container(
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
                      padding: const EdgeInsets.all(16),
                      child: DonationCategoryAdminSection(
                        campaignId: campaign.id,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Botón Editar Campaña
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2B3440),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        onPressed: busy
                            ? null
                            : () => _push(CampaignFormPage(campaign: campaign)),
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        label: const Text('Editar campaña'),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Botón Activar / Desactivar Campaña
                    SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: campaign.activa
                              ? const Color(0xFFBA1A1A)
                              : const Color(0xFF009F6E),
                          backgroundColor: const Color(0xFFF2F4F7),
                          side: BorderSide(
                            color:
                                (campaign.activa
                                        ? const Color(0xFFBA1A1A)
                                        : const Color(0xFF009F6E))
                                    .withOpacity(0.5),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        onPressed:
                            busy ||
                                (campaign.estado == 'finalizada' &&
                                    !campaign.activa)
                            ? null
                            : () => _toggle(campaign),
                        icon: busy
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                campaign.activa
                                    ? Icons.block
                                    : Icons.check_circle_outline,
                                size: 20,
                              ),
                        label: Text(
                          campaign.estado == 'finalizada' && !campaign.activa
                              ? 'Campaña finalizada'
                              : campaign.activa
                              ? 'Desactivar campaña'
                              : 'Activar campaña',
                        ),
                      ),
                    ),
                    if (campaign.estado == 'activa' ||
                        campaign.estado == 'desactivada') ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: busy ? null : () => _finalize(campaign),
                          icon: const Icon(Icons.task_alt, size: 20),
                          label: const Text('Finalizar campaña'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),

                    // Botón Eliminar Campaña
                    SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFBA1A1A),
                          backgroundColor: const Color(0xFFF2F4F7),
                          disabledForegroundColor: const Color(0xFF566575),
                          side: BorderSide(
                            color: campaign.hasDonations
                                ? const Color(0xFF9AA6B2)
                                : const Color(0xFFBA1A1A).withOpacity(0.5),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        onPressed: (busy || campaign.hasDonations)
                            ? null
                            : () => _delete(campaign),
                        icon: const Icon(Icons.delete_outline, size: 20),
                        label: const Text('Eliminar campaña'),
                      ),
                    ),

                    if (campaign.hasDonations) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F4F7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF2F4F7)),
                        ),
                        child: const Text(
                          'No se puede eliminar porque tiene donaciones asociadas. '
                          'Puedes desactivarla para que deje de recibir donaciones.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF566575),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 32),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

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
          child: Icon(icon, size: 20, color: const Color(0xFF2B3440)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF566575),
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2B3440),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
