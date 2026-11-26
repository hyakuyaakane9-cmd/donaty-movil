// PANTALLA: Detalle del punto de recolección.
// FUNCIÓN: Consultar los datos del punto, sus recolectores y el geofence real de la EPN.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'package:donaty_movil/core/constants/campaign_admin_endpoints.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_assignment_models.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_assignments_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/collector_profile_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/epn_campus_map.dart';

class CampaignCollectionPointDetailPage extends StatefulWidget {
  final String campaignId;
  final String campaignName;
  final CampaignCollectionPoint point;
  final bool campaignFinalized;
  final List<CollectionPointSchedule> campaignSchedule;

  const CampaignCollectionPointDetailPage({
    super.key,
    required this.campaignId,
    this.campaignName = 'Campaña',
    required this.point,
    this.campaignFinalized = false,
    this.campaignSchedule = const [],
  });

  @override
  State<CampaignCollectionPointDetailPage> createState() =>
      _CampaignCollectionPointDetailPageState();
}

class _CampaignCollectionPointDetailPageState
    extends State<CampaignCollectionPointDetailPage> {
  final DioClient _dioClient = sl<DioClient>();
  List<AssignedCollector> _collectors = const [];
  String _principalCollectorId = '';
  bool _loading = true;
  String _error = '';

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
        CampaignAdminEndpoints.collectorDistribution(widget.campaignId),
      );
      final snapshot = CampaignAssignmentSnapshot.fromJson(response.data);
      final assignment = snapshot.points
          .where((item) => item.pointId == widget.point.id)
          .firstOrNull;
      if (mounted) {
        setState(() {
          _collectors = assignment?.collectors ?? const [];
          _principalCollectorId = assignment?.principalCollectorId ?? '';
          _loading = false;
        });
      }
    } on DioException {
      if (mounted) {
        setState(() {
          _error = 'No se pudieron consultar los recolectores asignados.';
          _loading = false;
        });
      }
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _openCollectorProfile(AssignedCollector collector) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CollectorProfilePage(
          collector: collector,
          campaignId: widget.campaignId,
          campaignName: widget.campaignName,
          point: widget.point,
          campaignFinalized: widget.campaignFinalized,
          campaignSchedule: widget.campaignSchedule,
        ),
      ),
    );
  }

  Future<void> _openReassignment() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CampaignAssignmentsPage(
          campaignId: widget.campaignId,
          campaignName: widget.campaignName,
          campaignFinalized: widget.campaignFinalized,
          campaignSchedule: widget.campaignSchedule,
        ),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _showCampusPlan(EpnCampusBuilding? selectedBuilding) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Plano de la EPN',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              EpnCampusMap(
                selectedBuilding: selectedBuilding,
                points: const [],
                onFacilityTapped: (_) {},
                readOnly: true,
                highlightOnlySelected: true,
                height: MediaQuery.sizeOf(dialogContext).height * .78,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final point = widget.point;
    final selectedBuilding = epnBuildingForLabel(point.edificio);

    return Scaffold(
      appBar: const DonatyAppBar(
        title: 'Detalle del punto',
        subtitle: 'Punto de recolección de la campaña',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.campaignFinalized)
            const Card(
              color: Color(0xFFFFF3E0),
              child: ListTile(
                leading: Icon(Icons.lock_outline),
                title: Text('Campaña finalizada'),
                subtitle: Text(
                  'Este punto y sus asignaciones son de solo consulta.',
                ),
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    point.label.isEmpty ? 'Punto ${point.id}' : point.label,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _DetailLine(label: 'Identificador', value: point.id),
                  _DetailLine(label: 'Edificio', value: _value(point.edificio)),
                  _DetailLine(label: 'Piso', value: _value(point.piso)),
                  _DetailLine(label: 'Aula', value: _value(point.aula)),
                  _DetailLine(label: 'Estado', value: point.estado),
                  if (point.horariosAtencion.isNotEmpty)
                    _DetailLine(
                      label: 'Horarios de atención',
                      value: point.horariosAtencion
                          .map((schedule) => schedule.displayLabel)
                          .join('\n'),
                    ),
                  if (point.direccion.isNotEmpty)
                    _DetailLine(label: 'Dirección', value: point.direccion),
                  if (point.referenciasLugar.isNotEmpty)
                    _DetailLine(
                      label: 'Referencias',
                      value: point.referenciasLugar,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Campus EPN',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          EpnCampusMap(
            selectedBuilding: selectedBuilding,
            points: const [],
            onFacilityTapped: (_) {},
            readOnly: true,
            highlightOnlySelected: true,
            height: 330,
          ),
          if (selectedBuilding == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'No se pudo relacionar el nombre del edificio con una geometría existente del plano.',
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _showCampusPlan(selectedBuilding),
              icon: const Icon(Icons.open_in_full),
              label: const Text('Ampliar plano'),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Recolectores asignados',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          if (widget.point.recolectoresRequeridos > 0) ...[
            const SizedBox(height: 4),
            Text(
              '${widget.point.recolectoresAsignados} de '
              '${widget.point.recolectoresRequeridos} recolectores asignados',
            ),
          ],
          const SizedBox(height: 8),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_error.isNotEmpty)
            Card(
              child: ListTile(
                title: Text(_error),
                trailing: IconButton(
                  tooltip: 'Reintentar',
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                ),
              ),
            )
          else if (_collectors.isEmpty)
            const Card(
              child: ListTile(
                title: Text('Este punto no tiene recolectores asignados.'),
              ),
            )
          else
            ..._collectors.map(
              (collector) => Card(
                child: ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(collector.fullName),
                  subtitle: Text(
                    [
                      collector.id == _principalCollectorId
                          ? 'Recolector principal'
                          : 'Recolector secundario',
                      if (collector.activo != null)
                        collector.activo! ? 'Activo' : 'Inactivo',
                      if (collector.aprobado != null)
                        collector.aprobado! ? 'Aprobado' : 'No aprobado',
                      if (collector.email.isNotEmpty) collector.email,
                      'Abrir perfil y ubicación',
                    ].join('\n'),
                  ),
                  isThreeLine: true,
                  onTap: () => _openCollectorProfile(collector),
                  trailing: widget.campaignFinalized
                      ? null
                      : IconButton(
                          tooltip: 'Reasignar recolector',
                          onPressed: _openReassignment,
                          icon: const Icon(Icons.swap_horiz),
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _value(String value) => value.trim().isEmpty ? 'No registrado' : value;
}

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;

  const _DetailLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
