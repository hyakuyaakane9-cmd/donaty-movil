import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/campaign_admin_endpoints.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_assignment_models.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/domain/usecases/campaign_admin_usecases.dart';
import 'package:donaty_movil/features/donation_admin/presentation/bloc/admin_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_campaign_history_page.dart';

class CollectorCampaignsAdminPage extends StatefulWidget {
  const CollectorCampaignsAdminPage({super.key});

  @override
  State<CollectorCampaignsAdminPage> createState() =>
      _CollectorCampaignsAdminPageState();
}

class _CollectorCampaignsAdminPageState
    extends State<CollectorCampaignsAdminPage> {
  bool _loading = true;
  String _error = '';
  int _missingAssignmentDates = 0;
  int _incompleteAssignments = 0;
  List<_AssignmentRecord> _assignments = const [];
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
      _missingAssignmentDates = 0;
      _incompleteAssignments = 0;
    });
    try {
      final campaigns = await sl<GetAdminCampaignsUseCase>()();
      final dio = sl<DioClient>().dio;
      final responses = await Future.wait(
        campaigns
            .where((campaign) => campaign.id.isNotEmpty)
            .map(
              (campaign) => dio.get(
                CampaignAdminEndpoints.collectorDistribution(campaign.id),
              ),
            ),
      );
      final campaignsWithIds = campaigns
          .where((campaign) => campaign.id.isNotEmpty)
          .toList();
      final assignments = <_AssignmentRecord>[];
      var missingDates = 0;
      var incompleteAssignments = 0;
      for (var index = 0; index < responses.length; index++) {
        final responseData = responses[index].data;
        if (responseData is! Map) {
          throw const FormatException(
            'La ruta existente de distribución devolvió una respuesta inválida.',
          );
        }
        final snapshot = CampaignAssignmentSnapshot.fromJson(responseData);
        final collectorNames = <String, String>{
          for (final collector in snapshot.points.expand(
            (point) => point.collectors,
          ))
            if (collector.id.isNotEmpty && collector.fullName.isNotEmpty)
              collector.id: collector.fullName,
        };
        final currentAssignments = <String>{};
        for (final entry in snapshot.history) {
          if (entry.newPointId.isEmpty) continue;
          if (entry.collectorId.isEmpty) {
            incompleteAssignments++;
            continue;
          }
          final collectorName = entry.collectorName.isNotEmpty
              ? entry.collectorName
              : collectorNames[entry.collectorId] ?? '';
          if (collectorName.isEmpty) {
            incompleteAssignments++;
            continue;
          }
          final assignmentKey = '${entry.collectorId}:${entry.newPointId}';
          if (entry.current ||
              (!entry.hasCurrentStatus &&
                  snapshot.points.any(
                    (point) =>
                        point.pointId == entry.newPointId &&
                        point.collectors.any(
                          (collector) => collector.id == entry.collectorId,
                        ),
                  ))) {
            currentAssignments.add(assignmentKey);
          }
          if (entry.date == null) missingDates++;
          assignments.add(
            _AssignmentRecord(
              campaign: campaignsWithIds[index],
              collectorId: entry.collectorId,
              pointId: entry.newPointId,
              date: entry.date,
              collectorName: collectorName,
              pointName: _pointName(campaignsWithIds[index], entry.newPointId),
              role: entry.pointRole.isNotEmpty
                  ? entry.pointRole
                  : _currentAssignmentRole(
                      snapshot,
                      entry.collectorId,
                      entry.newPointId,
                    ),
            ),
          );
        }
        for (final point in snapshot.points) {
          for (final collector in point.collectors) {
            if (collector.id.isNotEmpty &&
                point.pointId.isNotEmpty &&
                currentAssignments.contains(
                  '${collector.id}:${point.pointId}',
                )) {
              continue;
            }
            final name = collector.fullName;
            if (collector.id.isEmpty || name.isEmpty || point.pointId.isEmpty) {
              incompleteAssignments++;
              continue;
            }
            missingDates++;
            assignments.add(
              _AssignmentRecord(
                campaign: campaignsWithIds[index],
                collectorId: collector.id,
                pointId: point.pointId,
                date: null,
                collectorName: name,
                pointName: _pointName(campaignsWithIds[index], point.pointId),
                role: collector.pointRole.isNotEmpty
                    ? collector.pointRole
                    : collector.id == point.principalCollectorId
                    ? 'principal'
                    : 'secundario',
              ),
            );
          }
        }
      }
      assignments.sort((left, right) {
        final leftDate = left.date;
        final rightDate = right.date;
        if (leftDate == null) return rightDate == null ? 0 : 1;
        if (rightDate == null) return -1;
        return rightDate.compareTo(leftDate);
      });
      if (!mounted) return;
      setState(() {
        _assignments = assignments;
        _missingAssignmentDates = missingDates;
        _incompleteAssignments = incompleteAssignments;
        _loading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _error =
            error.response?.data is Map &&
                (error.response!.data as Map)['msg'] is String
            ? (error.response!.data as Map)['msg'] as String
            : 'No se pudieron cargar las asignaciones. Revisa tu conexión e inténtalo otra vez.';
        _loading = false;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Failure: ', '');
        _loading = false;
      });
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

  String _pointName(AdminCampaign campaign, String pointId) {
    for (final point in campaign.puntosRecoleccion) {
      if (point.id == pointId && point.label.trim().isNotEmpty) {
        return point.label.trim();
      }
    }
    return pointId.isEmpty ? '' : 'ID $pointId';
  }

  String _currentAssignmentRole(
    CampaignAssignmentSnapshot snapshot,
    String collectorId,
    String pointId,
  ) {
    for (final point in snapshot.points) {
      if (point.pointId != pointId) continue;
      for (final collector in point.collectors) {
        if (collector.id == collectorId && collector.pointRole.isNotEmpty) {
          return collector.pointRole;
        }
      }
      if (point.principalCollectorId == collectorId) return 'principal';
      return 'secundario';
    }
    return '';
  }

  Future<void> _openAssignment(_AssignmentRecord assignment) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CollectorCampaignHistoryPage(
          campaignId: assignment.campaign.id,
          campaignName: assignment.campaign.nombre,
          campaignPeriod: assignment.campaign.periodoAcademico,
          collectorId: assignment.collectorId,
          collectorName: assignment.collectorName,
          assignmentPointId: assignment.pointId,
          assignmentPointName: assignment.pointName,
          assignmentRole: assignment.role,
          assignmentDate: assignment.date,
          adminDonationsBloc: context.read<AdminDonationsBloc>(),
          administrator: true,
        ),
      ),
    );
  }

  List<_AssignmentRecord> _filteredAssignments() {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _assignments;
    return _assignments.where((assignment) {
      return assignment.collectorName.toLowerCase().contains(query) ||
          assignment.campaign.nombre.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visibleAssignments = _filteredAssignments();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              labelText: 'Buscar recolector o campaña',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpiar búsqueda',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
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
          const SizedBox(height: 12),
          if (_missingAssignmentDates > 0)
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '$_missingAssignmentDates asignación(es) no tienen fecha '
                  'real registrada; se muestran como “No registrada”.',
                ),
              ),
            ),
          if (_incompleteAssignments > 0)
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'No se mostraron $_incompleteAssignments asignación(es) '
                  'porque la respuesta no incluye el recolector o punto '
                  'necesario para identificarlas.',
                ),
              ),
            ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error.isNotEmpty)
            Card(
              color: Colors.white,
              child: ListTile(
                leading: const Icon(Icons.error_outline),
                title: Text(_error),
                trailing: IconButton(
                  tooltip: 'Reintentar',
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                ),
              ),
            ),
          if (!_loading && _error.isEmpty && _assignments.isEmpty)
            const Card(
              color: Colors.white,
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'No hay asignaciones registradas.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          if (_assignments.isNotEmpty && visibleAssignments.isEmpty)
            const Card(
              color: Colors.white,
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'No hay asignaciones que coincidan con la búsqueda.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          Card(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                border: const TableBorder(
                  top: BorderSide(color: Color(0xFFCBD5E1)),
                  bottom: BorderSide(color: Color(0xFFCBD5E1)),
                  left: BorderSide(color: Color(0xFFCBD5E1)),
                  right: BorderSide(color: Color(0xFFCBD5E1)),
                  horizontalInside: BorderSide(color: Color(0xFFCBD5E1)),
                  verticalInside: BorderSide(color: Color(0xFFCBD5E1)),
                ),
                headingRowColor: const WidgetStatePropertyAll(
                  Color(0xFF2F5D8A),
                ),
                headingTextStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                headingRowHeight: 76,
                dataRowMinHeight: 64,
                dataRowMaxHeight: 120,
                horizontalMargin: 16,
                columnSpacing: 20,
                columns: const [
                  DataColumn(
                    columnWidth: IntrinsicColumnWidth(),
                    label: Text('Nombre del recolector', softWrap: false),
                  ),
                  DataColumn(
                    columnWidth: IntrinsicColumnWidth(),
                    label: Text('Campaña', softWrap: false),
                  ),
                  DataColumn(
                    columnWidth: IntrinsicColumnWidth(),
                    label: Text('Fecha y hora de asignación', softWrap: false),
                  ),
                  DataColumn(
                    columnWidth: IntrinsicColumnWidth(),
                    label: Text('Acción', softWrap: false),
                  ),
                ],
                rows: visibleAssignments
                    .map(
                      (assignment) => DataRow(
                        color: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? null
                              : const Color(0xFFFFFFFF),
                        ),
                        cells: [
                          DataCell(
                            Text(
                              assignment.collectorName.isEmpty
                                  ? 'Nombre no disponible'
                                  : assignment.collectorName,
                              softWrap: false,
                            ),
                          ),
                          DataCell(
                            Text(assignment.campaign.nombre, softWrap: false),
                          ),
                          DataCell(
                            Text(
                              assignment.date == null
                                  ? 'No registrada'
                                  : _formatDateTime(assignment.date!),
                              softWrap: false,
                            ),
                          ),
                          DataCell(
                            TextButton(
                              onPressed: () => _openAssignment(assignment),
                              child: const Text(
                                'Ver detalles',
                                softWrap: false,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssignmentRecord {
  final AdminCampaign campaign;
  final String collectorId;
  final String pointId;
  final DateTime? date;
  final String collectorName;
  final String pointName;
  final String role;

  const _AssignmentRecord({
    required this.campaign,
    required this.collectorId,
    required this.pointId,
    required this.date,
    required this.collectorName,
    required this.pointName,
    required this.role,
  });
}
