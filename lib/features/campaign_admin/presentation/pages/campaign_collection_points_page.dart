import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import 'package:donaty_movil/core/constants/campaign_admin_endpoints.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_admin_models.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_assignments_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_collection_point_detail_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/collection_point_editor_dialog.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/labeled_detail_text.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/utils/campaign_mutation_guard.dart';
import 'package:donaty_movil/features/campaigns/domain/usecases/campaign_usecases.dart';
import 'package:donaty_movil/features/campaigns/presentation/services/campaign_delivery_pdf.dart';

class CampaignCollectionPointsPage extends StatefulWidget {
  final String campaignId;
  final AdminCampaign? campaign;

  const CampaignCollectionPointsPage({
    super.key,
    required this.campaignId,
    this.campaign,
  });

  @override
  State<CampaignCollectionPointsPage> createState() =>
      _CampaignCollectionPointsPageState();
}

class _CampaignCollectionPointsPageState
    extends State<CampaignCollectionPointsPage> {
  final DioClient _dioClient = GetIt.instance<DioClient>();
  final List<CampaignCollectionPoint> _points = [];
  bool _loading = true;
  String _error = '';

  bool get _campaignFinalized => widget.campaign?.isClosed == true;

  Future<bool> _checkCampaignEditable() async {
    final result = await checkCampaignIsEditable(
      campaignId: widget.campaignId,
      knownFinalized: _campaignFinalized,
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final response = await _dioClient.dio.get(
        CampaignAdminEndpoints.collectionPoints(widget.campaignId),
      );
      final points = parseCampaignCollectionPointsResponse(
        response.data,
        campaignId: widget.campaignId,
      );
      _points
        ..clear()
        ..addAll(points);
    } catch (error) {
      _error = switch (error) {
        DioException() =>
          'No se pudieron cargar los puntos de recolección. '
              'Revisa tu conexión e inténtalo otra vez.',
        FormatException(:final message) =>
          'Respuesta inválida al cargar los puntos: $message',
        _ => 'No se pudieron cargar los puntos de recolección.',
      };
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save(CampaignCollectionPoint point) async {
    if (!await _checkCampaignEditable()) return;
    if (!mounted) return;
    final draft = await showDialog<CollectionPointDraft>(
      context: context,
      builder: (_) => CollectionPointEditorDialog(
        point: point,
        existingPoints: _points,
        eligibleCollectors: const [],
        inheritedSchedule: widget.campaign == null
            ? point.horariosAtencion
            : collectionPointScheduleForCampaign(widget.campaign),
        allowCollectorAssignment: false,
      ),
    );
    if (draft == null || !mounted) return;
    if (!await _checkCampaignEditable()) return;
    if (!mounted) return;

    if (isDuplicateCollectionPoint(
      _points,
      draft,
      excludingPointId: point.id,
    )) {
      AppDialog.message(
        context,
        'Ya existe un punto con ese edificio, piso y aula.',
      );
      return;
    }

    try {
      await _dioClient.dio.patch(
        CampaignAdminEndpoints.collectionPoint(widget.campaignId, point.id),
        data: collectionPointPayload(draft, creating: false),
      );
      await _load();
      if (mounted) {
        AppDialog.message(context, 'Punto de recolección actualizado.');
      }
    } on DioException catch (error) {
      if (mounted) {
        AppDialog.message(
          context,
          _errorMessage(error, 'No se pudo actualizar el punto.'),
        );
      }
    }
  }

  String _errorMessage(DioException error, String fallback) {
    final data = error.response?.data;
    if (data is Map && data['msg'] is String) {
      final message = (data['msg'] as String).trim();
      if (message.isNotEmpty) return message;
    }
    return fallback;
  }

  Future<void> _openDeliveryPdf() async {
    try {
      final delivery = await sl<GetCampaignDeliveryUseCase>()(
        widget.campaignId,
      );
      if (!mounted) return;
      if (delivery == null || !delivery.registered) {
        AppDialog.message(
          context,
          'No existe un registro de entrega para generar el PDF.',
        );
        return;
      }
      final bytes = await CampaignDeliveryPdf.generate(
        delivery,
        campaignName: widget.campaign?.nombre ?? 'Campaña',
      );
      await Printing.layoutPdf(
        name: 'entrega-general-${widget.campaignId}.pdf',
        format: PdfPageFormat.a4,
        onLayout: (_) async => bytes,
      );
    } catch (error) {
      if (!mounted) return;
      AppDialog.message(
        context,
        'No se pudo abrir el PDF: '
        '${error.toString().replaceFirst('Failure: ', '')}',
      );
    }
  }

  Future<void> _delete(CampaignCollectionPoint point) async {
    if (!await _checkCampaignEditable()) return;
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar punto'),
        content: Text(
          '¿Deseas eliminar el punto ${point.edificio} / ${point.piso} / ${point.aula}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (!await _checkCampaignEditable()) return;
    if (!mounted) return;

    try {
      await _dioClient.dio.delete(
        CampaignAdminEndpoints.collectionPoint(widget.campaignId, point.id),
      );
      await _load();
    } on DioException catch (error) {
      if (mounted) {
        AppDialog.message(
          context,
          _errorMessage(error, 'No se pudo eliminar el punto de recolección.'),
        );
      }
    }
  }

  Future<void> _showPointDetail(CampaignCollectionPoint point) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CampaignCollectionPointDetailPage(
          campaignId: widget.campaignId,
          campaignName: widget.campaign?.nombre ?? 'Campaña',
          point: point,
          campaignFinalized: _campaignFinalized,
          campaignSchedule: collectionPointScheduleForCampaign(
            widget.campaign,
          ),
        ),
      ),
    );
  }

  Future<void> _openAssignments() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CampaignAssignmentsPage(
          campaignId: widget.campaignId,
          campaignName: widget.campaign?.nombre ?? 'Campaña',
          campaignFinalized: _campaignFinalized,
          campaignSchedule: collectionPointScheduleForCampaign(
            widget.campaign,
          ),
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _showAddPointInfo() => AppDialog.info(
    context,
    'Para agregar un punto de recolección, abre la campaña y selecciona '
    '“Editar campaña”. Añádelo en la sección “Puntos de recolección” del formulario.',
    title: 'Agregar punto de recolección',
  );

  Widget _buildPoints() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (_points.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _campaignFinalized
                    ? 'Esta campaña finalizó y no tiene puntos de recolección.'
                    : 'Aún no existen puntos de recolección para esta campaña.',
                textAlign: TextAlign.center,
              ),
              if (!_campaignFinalized) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _showAddPointInfo,
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: const Text('Agregar punto'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_campaignFinalized)
          const Card(
            color: Color(0xFFFFF3E0),
            child: ListTile(
              leading: Icon(Icons.lock_outline),
              title: Text('Campaña finalizada'),
              subtitle: Text(
                'Los puntos y las asignaciones están disponibles solo para consulta.',
              ),
            ),
          ),
        if (!_campaignFinalized)
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _showAddPointInfo,
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Agregar punto'),
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton.icon(
            onPressed: _openAssignments,
            icon: const Icon(Icons.people_outline),
            label: const Text('Ver asignaciones'),
          ),
        ),
        const SizedBox(height: 8),
        ..._points.map(
          (point) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    point.label.isEmpty ? 'Punto ${point.id}' : point.label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  LabeledDetailText(label: 'Identificador', value: point.id),
                  LabeledDetailText(label: 'Edificio', value: point.edificio),
                  LabeledDetailText(label: 'Piso', value: point.piso),
                  LabeledDetailText(label: 'Aula', value: point.aula),
                  LabeledDetailText(label: 'Estado', value: point.estado),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _showPointDetail(point),
                        icon: const Icon(Icons.visibility_outlined),
                        label: const Text('Ver detalle'),
                      ),
                      if (_campaignFinalized)
                        OutlinedButton.icon(
                          onPressed: _openDeliveryPdf,
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('Ver PDF'),
                        )
                      else ...[
                        OutlinedButton.icon(
                          onPressed: () => _save(point),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Editar'),
                        ),
                        IconButton(
                          tooltip: 'Eliminar punto',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(point),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const DonatyAppBar(
        title: 'Puntos de recolección',
        subtitle: 'Campaña y ubicaciones de recolección',
      ),
      body: _buildPoints(),
    );
  }
}
