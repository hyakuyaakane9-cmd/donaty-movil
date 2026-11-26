// PANTALLA: Ver y reasignar recolectores de una campaña.
// FUNCIÓN: Consultar las asignaciones actuales, su capacidad y el historial.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'package:donaty_movil/core/constants/admin_endpoints.dart';
import 'package:donaty_movil/core/constants/campaign_admin_endpoints.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_admin_models.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_assignment_models.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_collection_point_detail_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/labeled_detail_text.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/utils/campaign_mutation_guard.dart';

class CampaignAssignmentsPage extends StatefulWidget {
  final String campaignId;
  final String campaignName;
  final bool campaignFinalized;
  final List<CollectionPointSchedule> campaignSchedule;

  const CampaignAssignmentsPage({
    super.key,
    required this.campaignId,
    required this.campaignName,
    this.campaignFinalized = false,
    this.campaignSchedule = const [],
  });

  @override
  State<CampaignAssignmentsPage> createState() =>
      _CampaignAssignmentsPageState();
}

class _CampaignAssignmentsPageState extends State<CampaignAssignmentsPage> {
  final DioClient _dioClient = sl<DioClient>();
  List<CampaignCollectionPoint> _points = const [];
  CampaignAssignmentSnapshot _snapshot = const CampaignAssignmentSnapshot(
    points: [],
    history: [],
  );
  Map<String, AssignedCollector> _collectorDirectory = const {};
  bool _loading = true;
  bool _mutationInProgress = false;
  bool _loadingCollectorOptions = false;
  String? _collectorDirectoryError;
  String? _pointsLoadError;
  String? _distributionLoadError;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<List<AssignedCollector>> _loadCollectorDirectory() async {
    const limit = 100;
    final collectors = <AssignedCollector>[];
    var page = 1;
    var totalPages = 1;
    do {
      final response = await _dioClient.dio.get(
        AdminEndpoints.recolectores,
        queryParameters: {'page': page, 'limit': limit},
      );
      final body = response.data;
      final items = body is Map ? body['items'] : null;
      if (body is! Map || items is! List) {
        throw const FormatException(
          'El servidor no devolvió la lista de recolectores.',
        );
      }
      final total = body['total'] is num
          ? (body['total'] as num).toInt()
          : int.tryParse(body['total']?.toString() ?? '') ?? items.length;
      totalPages = (total / limit).ceil();
      collectors.addAll(
        items
            .whereType<Map>()
            .map(AssignedCollector.fromJson)
            .where((collector) => collector.id.isNotEmpty),
      );
      page++;
    } while (page <= totalPages);
    return collectors;
  }

  Future<List<AssignedCollector>> _availableCollectorOptions({
    bool includeEligibleUnlisted = false,
  }) async {
    if (_loadingCollectorOptions || _mutationInProgress) return const [];
    setState(() => _loadingCollectorOptions = true);
    try {
      final collectors = await _loadCollectorDirectory();
      final availableIds = _snapshot.availableCollectorIds.toSet();
      final assignedIds = _snapshot.points
          .expand((point) => point.collectors)
          .map((collector) => collector.id)
          .toSet();
      final directory = {
        for (final collector in collectors) collector.id: collector,
      };
      if (mounted) setState(() => _collectorDirectory = directory);
      return collectors
          .where(
            (collector) =>
                availableIds.contains(collector.id) ||
                (includeEligibleUnlisted &&
                    availableIds.isEmpty &&
                    !assignedIds.contains(collector.id) &&
                    collector.activo != false &&
                    collector.aprobado != false &&
                    collector.correoConfirmado == true),
          )
          .toList()
        ..sort((left, right) => left.fullName.compareTo(right.fullName));
    } on DioException catch (error) {
      if (mounted) {
        AppDialog.message(
          context,
          _serverError(
            error,
            'No se pudieron consultar los recolectores disponibles.',
          ),
        );
      }
      return const [];
    } on FormatException catch (error) {
      if (mounted) AppDialog.message(context, error.message);
      return const [];
    } finally {
      if (mounted) setState(() => _loadingCollectorOptions = false);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
      _pointsLoadError = null;
      _distributionLoadError = null;
    });

    final pointsFuture = _loadResource<List<CampaignCollectionPoint>>(
      resource: 'los puntos de recolección',
      endpoint: CampaignAdminEndpoints.collectionPoints(widget.campaignId),
      load: () async {
        final response = await _dioClient.dio.get(
          CampaignAdminEndpoints.collectionPoints(widget.campaignId),
        );
        return parseCampaignCollectionPointsResponse(
          response.data,
          campaignId: widget.campaignId,
        );
      },
    );
    final distributionFuture = _loadResource<CampaignAssignmentSnapshot>(
      resource: 'la distribución de recolectores',
      endpoint: CampaignAdminEndpoints.collectorDistribution(
        widget.campaignId,
      ),
      load: () async {
        final response = await _dioClient.dio.get(
          CampaignAdminEndpoints.collectorDistribution(widget.campaignId),
        );
        return CampaignAssignmentSnapshot.fromJson(response.data);
      },
    );
    await Future.wait([pointsFuture, distributionFuture]);
    final pointsResult = await pointsFuture;
    final distributionResult = await distributionFuture;

    Map<String, AssignedCollector> collectorDirectory = _collectorDirectory;
    String? collectorDirectoryError;
    if (distributionResult.data != null) {
      try {
        collectorDirectory = {
          for (final collector in await _loadCollectorDirectory())
            collector.id: collector,
        };
      } on DioException catch (error) {
        collectorDirectoryError = _serverError(
          error,
          'No se pudieron consultar los nombres del historial.',
        );
      } on FormatException catch (error) {
        collectorDirectoryError = error.message;
      }
    }

    if (!mounted) return;
    setState(() {
      if (pointsResult.data != null) _points = pointsResult.data!;
      if (distributionResult.data != null) {
        _snapshot = distributionResult.data!;
      }
      _pointsLoadError = pointsResult.error;
      _distributionLoadError = distributionResult.error;
      _error = [
        pointsResult.error,
        distributionResult.error,
      ].whereType<String>().join('\n');
      _collectorDirectory = collectorDirectory;
      _collectorDirectoryError = collectorDirectoryError;
      _loading = false;
    });
  }

  Future<_AssignmentLoadResult<T>> _loadResource<T>({
    required String resource,
    required String endpoint,
    required Future<T> Function() load,
  }) async {
    try {
      return _AssignmentLoadResult.success(await load());
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;
      final detail = _serverError(
        error,
        error.message ?? 'Error de conexión con el servidor.',
      );
      return _AssignmentLoadResult.failure(
        'No se pudieron cargar $resource desde $endpoint'
        '${statusCode == null ? '' : ' (HTTP $statusCode)'}: $detail',
      );
    } on FormatException catch (error) {
      return _AssignmentLoadResult.failure(
        'La respuesta de $endpoint no es válida: ${error.message}',
      );
    } catch (error, stackTrace) {
      debugPrint('Error inesperado cargando $resource desde $endpoint: $error');
      debugPrintStack(stackTrace: stackTrace);
      return _AssignmentLoadResult.failure(
        'Ocurrió un error inesperado al cargar $resource desde $endpoint.',
      );
    }
  }

  List<CampaignPointAssignment> get _distributionOnlyPoints =>
      _pointsLoadError != null && _points.isEmpty ? _snapshot.points : const [];

  CampaignPointAssignment _assignmentFor(String pointId) {
    return _snapshot.points.firstWhere(
      (item) => item.pointId == pointId,
      orElse: () =>
          CampaignPointAssignment(pointId: pointId, collectors: const []),
    );
  }

  String _serverError(DioException error, String fallback) {
    final response = error.response?.data;
    if (response is Map) {
      for (final key in ['msg', 'message', 'error']) {
        final message = response[key]?.toString().trim() ?? '';
        if (message.isNotEmpty) return message;
      }
    }
    return fallback;
  }

  Future<bool> _checkCampaignEditable() async {
    final result = await checkCampaignIsEditable(
      campaignId: widget.campaignId,
      knownFinalized: widget.campaignFinalized,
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

  List<CampaignAssignmentHistory> _historyForPoint(String pointId) =>
      _snapshot.history
          .where(
            (entry) =>
                entry.newPointId == pointId || entry.previousPointId == pointId,
          )
          .toList()
        ..sort((left, right) {
          final leftDate = left.date;
          final rightDate = right.date;
          if (leftDate == null) return 1;
          if (rightDate == null) return -1;
          return rightDate.compareTo(leftDate);
        });

  String _collectorDisplayName(String id, String name) {
    if (name.trim().isNotEmpty) return name.trim();
    final directoryName = _collectorDirectory[id]?.fullName.trim() ?? '';
    return directoryName.isNotEmpty
        ? directoryName
        : 'Nombre del recolector no disponible';
  }

  String _formatDateTime(DateTime value) {
    final date = value.toLocal();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} $hour:$minute';
  }

  String _assignmentPeriod(CampaignAssignmentHistory entry) {
    final start = entry.date;
    if (start == null) return 'Horario no disponible';
    final from = _formatDateTime(start);
    if (entry.dateEnd != null) {
      return 'De $from a ${_formatDateTime(entry.dateEnd!)}';
    }
    return entry.current
        ? 'Desde $from · En curso'
        : 'Desde $from · Hora de cierre no registrada';
  }

  Future<void> _reassign(
    CampaignCollectionPoint source,
    AssignedCollector collector,
  ) async {
    if (!await _checkCampaignEditable()) return;
    if (!mounted) return;
    if (_mutationInProgress || _loadingCollectorOptions) return;
    final sourceAssignment = _assignmentFor(source.id);
    final isPrincipal =
        collector.id == sourceAssignment.resolvedPrincipalCollectorId;
    final available = await _availableCollectorOptions(
      includeEligibleUnlisted: true,
    );
    if (!mounted || _error.isNotEmpty) return;
    if (available.isEmpty) {
      AppDialog.message(
        context,
        'No hay recolectores disponibles para sustituir a ${collector.fullName}.',
      );
      return;
    }

    AssignedCollector? replacement = available.first;
    final role = isPrincipal ? 'principal' : 'apoyo';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Confirmar reasignación'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Se sustituirá a ${collector.fullName} en ${source.label}. '
                'El nuevo recolector tomará las donaciones y el historial '
                'anterior se conservará.',
              ),
              if (available.any(
                (candidate) =>
                    !_snapshot.availableCollectorIds.contains(candidate.id),
              )) ...[
                const SizedBox(height: 8),
                const Text(
                  'La disponibilidad final se comprobará al confirmar. '
                  'Si el recolector no cumple los requisitos, no se cambiará '
                  'la asignación actual.',
                ),
              ],
              const SizedBox(height: 16),
              DropdownButtonFormField<AssignedCollector>(
                initialValue: replacement,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Nuevo recolector disponible',
                  border: OutlineInputBorder(),
                ),
                items: available
                    .map(
                      (candidate) => DropdownMenuItem(
                        value: candidate,
                        child: Text(candidate.fullName),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setDialogState(() => replacement = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: replacement == null
                  ? null
                  : () => Navigator.of(dialogContext).pop(true),
              child: const Text('Confirmar sustitución'),
            ),
          ],
        ),
      ),
    );
    final replacementCollector = replacement;
    if (confirmed != true || replacementCollector == null || !mounted) {
      return;
    }
    if (!await _checkCampaignEditable()) return;
    if (!mounted) return;

    setState(() => _mutationInProgress = true);
    try {
      await _dioClient.dio.put(
        CampaignAdminEndpoints.reassignCollector(widget.campaignId, source.id),
        data: {
          'recolectorId': replacementCollector.id,
          'recolectorAnteriorId': collector.id,
          'rol': role,
        },
      );
      await _load();
      if (mounted && _error.isEmpty) {
        AppDialog.message(
          context,
          'La reasignación fue confirmada y las asignaciones se actualizaron.',
        );
      } else if (mounted) {
        AppDialog.message(
          context,
          'El servidor confirmó la reasignación, pero no se pudo actualizar '
          'la vista. Vuelve a cargar las asignaciones antes de continuar.',
        );
      }
    } on DioException catch (error) {
      await _load();
      if (mounted) {
        final message = _serverError(
          error,
          'No se pudo confirmar la reasignación.',
        );
        final uncertain =
            error.response == null &&
            (error.type == DioExceptionType.connectionError ||
                error.type == DioExceptionType.connectionTimeout ||
                error.type == DioExceptionType.receiveTimeout ||
                error.type == DioExceptionType.sendTimeout);
        AppDialog.message(
          context,
          uncertain
              ? '$message Se volvió a consultar el estado de las asignaciones '
                    'antes de permitir otro intento.'
              : message,
        );
      }
    } finally {
      if (mounted) setState(() => _mutationInProgress = false);
    }
  }

  Future<void> _addCollector(CampaignCollectionPoint point) async {
    if (!await _checkCampaignEditable()) return;
    if (!mounted) return;
    if (_mutationInProgress || _loadingCollectorOptions) return;
    if (_snapshot.assignedCollectors >= _snapshot.maxCollectors) {
      AppDialog.message(
        context,
        'Se ha alcanzado el máximo de recolectores permitidos para esta campaña. '
        'Los recolectores no pueden eliminarse directamente; para sustituir uno, '
        'debes realizar una reasignación.',
      );
      return;
    }
    final assignment = _assignmentFor(point.id);
    if (assignment.collectors.length >= point.capacidad) {
      AppDialog.message(
        context,
        'Este punto ya alcanzó su máximo de ${point.capacidad} recolectores.',
      );
      return;
    }
    if (point.estado.toLowerCase() == 'inactivo') {
      AppDialog.message(
        context,
        'No se pueden agregar recolectores a un punto inactivo.',
      );
      return;
    }
    final available = await _availableCollectorOptions();
    if (!mounted || _error.isNotEmpty) return;
    if (available.isEmpty) {
      AppDialog.message(
        context,
        'No hay recolectores disponibles para agregar.',
      );
      return;
    }
    AssignedCollector? selected = available.first;
    final role = assignment.resolvedPrincipalCollectorId.isEmpty
        ? 'principal'
        : 'apoyo';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(
            role == 'principal'
                ? 'Agregar recolector principal'
                : 'Agregar recolector secundario',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Punto: ${point.label}. Selecciona un recolector disponible.',
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<AssignedCollector>(
                initialValue: selected,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Recolector disponible',
                  border: OutlineInputBorder(),
                ),
                items: available
                    .map(
                      (candidate) => DropdownMenuItem(
                        value: candidate,
                        child: Text(candidate.fullName),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setDialogState(() => selected = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: selected == null
                  ? null
                  : () => Navigator.of(dialogContext).pop(true),
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
    final selectedCollector = selected;
    if (confirmed != true || selectedCollector == null || !mounted) return;
    if (!await _checkCampaignEditable()) return;
    if (!mounted) return;
    setState(() => _mutationInProgress = true);
    try {
      await _dioClient.dio.put(
        CampaignAdminEndpoints.reassignCollector(widget.campaignId, point.id),
        data: {'recolectorId': selectedCollector.id, 'rol': role},
      );
      await _load();
      if (mounted && _error.isEmpty) {
        AppDialog.message(context, 'El recolector se agregó al punto.');
      } else if (mounted) {
        AppDialog.message(
          context,
          'El servidor confirmó la asignación, pero no se pudo actualizar '
          'la vista. Vuelve a cargar las asignaciones antes de continuar.',
        );
      }
    } on DioException catch (error) {
      await _load();
      if (mounted) {
        AppDialog.message(
          context,
          _serverError(error, 'No se pudo agregar el recolector.'),
        );
      }
    } finally {
      if (mounted) setState(() => _mutationInProgress = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const DonatyAppBar(
        title: 'Ver asignaciones',
        subtitle: 'Recolectores por punto de la campaña',
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    widget.campaignName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (widget.campaignFinalized) ...[
                    const SizedBox(height: 8),
                    const Card(
                      color: Color(0xFFFFF3E0),
                      child: ListTile(
                        leading: Icon(Icons.lock_outline),
                        title: Text('Campaña finalizada'),
                        subtitle: Text(
                          'Las asignaciones se muestran en modo de consulta y no pueden modificarse.',
                        ),
                      ),
                    ),
                  ],
                  if (_pointsLoadError != null) ...[
                    const SizedBox(height: 8),
                    _EndpointLoadError(
                      message: _pointsLoadError!,
                      onRetry: _loading ? null : _load,
                    ),
                  ],
                  if (_distributionLoadError != null) ...[
                    const SizedBox(height: 8),
                    _EndpointLoadError(
                      message: _distributionLoadError!,
                      onRetry: _loading ? null : _load,
                    ),
                  ],
                  const SizedBox(height: 4),
                  if (_distributionLoadError == null)
                    Text(
                      'Recolectores activos: ${_snapshot.activeCollectors} · '
                      'disponibles: ${_snapshot.availableCollectors} · '
                      'requeridos: ${_snapshot.requiredCollectors} · '
                      'asignados: ${_snapshot.assignedCollectors}.',
                    ),
                  if (_mutationInProgress || _loadingCollectorOptions) ...[
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(),
                  ],
                  if (_collectorDirectoryError != null) ...[
                    const SizedBox(height: 8),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: Text(_collectorDirectoryError!),
                        trailing: IconButton(
                          tooltip: 'Actualizar lista de recolectores',
                          onPressed: _mutationInProgress ? null : _load,
                          icon: const Icon(Icons.refresh),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (_points.isEmpty &&
                      _pointsLoadError == null &&
                      _distributionOnlyPoints.isEmpty)
                    const Card(
                      child: ListTile(
                        title: Text('Esta campaña aún no tiene puntos.'),
                      ),
                    )
                  else ...[
                    ..._points.map((point) {
                      final assignment = _assignmentFor(point.id);
                      final pointHistory = _historyForPoint(point.id);
                      final pointSchedule = point.horariosAtencion.isNotEmpty
                          ? point.horariosAtencion
                          : widget.campaignSchedule;
                      final pointName = point.label.isEmpty
                          ? 'Punto ${point.id}'
                          : point.label;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                pointName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              LabeledDetailText(
                                label: 'Edificio',
                                value: point.edificio,
                              ),
                              LabeledDetailText(
                                label: 'Piso',
                                value: point.piso,
                              ),
                              LabeledDetailText(
                                label: 'Aula',
                                value: point.aula,
                              ),
                              LabeledDetailText(
                                label: 'Horarios',
                                value: pointSchedule.isEmpty
                                    ? 'Horario no disponible'
                                    : pointSchedule
                                          .map(
                                            (schedule) => schedule.displayLabel,
                                          )
                                          .join('; '),
                              ),
                              if (_distributionLoadError != null)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: Text(
                                    'No se pudo consultar la asignación de recolectores de este punto.',
                                  ),
                                )
                              else if (assignment.collectors.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: Text('Sin recolectores asignados.'),
                                )
                              else
                                ...assignment.collectors.map(
                                  (collector) => ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.person_outline),
                                    title: Text(collector.fullName),
                                    subtitle: Text(
                                      [
                                        collector.id ==
                                                assignment.principalCollectorId
                                            ? 'Recolector principal'
                                            : 'Recolector secundario',
                                        'Punto de recolección: $pointName',
                                        if (collector.email.isNotEmpty)
                                          collector.email,
                                      ].join('\n'),
                                    ),
                                    trailing: widget.campaignFinalized
                                        ? null
                                        : Wrap(
                                            spacing: 4,
                                            children: [
                                              TextButton(
                                                onPressed:
                                                    _mutationInProgress ||
                                                        _loadingCollectorOptions
                                                    ? null
                                                    : () => _reassign(
                                                        point,
                                                        collector,
                                                      ),
                                                child: const Text('Reasignar'),
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                              if (_distributionLoadError == null &&
                                  pointHistory.isNotEmpty) ...[
                                const Divider(height: 24),
                                const Text(
                                  'Historial de asignaciones en este punto',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                for (final entry in pointHistory)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.history),
                                    title: Text(
                                      entry.previousCollectorId.isNotEmpty
                                          ? 'Reasignación de recolector'
                                          : _collectorDisplayName(
                                              entry.collectorId,
                                              entry.collectorName,
                                            ),
                                    ),
                                    subtitle: Text(
                                      [
                                        entry.actionLabel,
                                        if (entry.previousCollectorId.isNotEmpty)
                                          'Anterior: ${_collectorDisplayName(entry.previousCollectorId, entry.previousCollectorName)}',
                                        if (entry.previousCollectorId.isNotEmpty &&
                                            entry.collectorId.isNotEmpty)
                                          'Nuevo: ${_collectorDisplayName(entry.collectorId, entry.collectorName)}',
                                        _assignmentPeriod(entry),
                                        if (entry.administratorName.isNotEmpty)
                                          'Administrador: ${entry.administratorName}',
                                        if (entry.motive.isNotEmpty)
                                          'Motivo: ${entry.motive}',
                                      ].join('\n'),
                                    ),
                                  ),
                              ],
                              const SizedBox(height: 8),
                              if (!widget.campaignFinalized)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: OutlinedButton.icon(
                                    onPressed:
                                        _mutationInProgress ||
                                            _loadingCollectorOptions
                                        ? null
                                        : () => _addCollector(point),
                                    icon: const Icon(Icons.person_add_alt_1),
                                    label: const Text('Agregar recolector'),
                                  ),
                                ),
                              Row(
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            CampaignCollectionPointDetailPage(
                                              campaignId: widget.campaignId,
                                              campaignName: widget.campaignName,
                                              point: point,
                                              campaignFinalized:
                                                  widget.campaignFinalized,
                                              campaignSchedule:
                                                  widget.campaignSchedule,
                                            ),
                                      ),
                                    ),
                                    icon: const Icon(Icons.map_outlined),
                                    label: const Text('Ver punto'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    ..._distributionOnlyPoints.map(
                      (assignment) => _distributionOnlyPointCard(assignment),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _distributionOnlyPointCard(CampaignPointAssignment assignment) {
    final pointName = assignment.pointName.isEmpty
        ? 'Punto ${assignment.pointId}'
        : assignment.pointName;
    final history = _historyForPoint(assignment.pointId);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(pointName, style: const TextStyle(fontWeight: FontWeight.w700)),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Se muestran los datos disponibles de la distribución; no se pudieron cargar los detalles del punto.',
              ),
            ),
            if (assignment.collectors.isEmpty)
              const Text('Sin recolectores asignados.')
            else
              ...assignment.collectors.map(
                (collector) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline),
                  title: Text(collector.fullName),
                  subtitle: Text(
                    collector.id == assignment.resolvedPrincipalCollectorId
                        ? 'Recolector principal'
                        : 'Recolector secundario',
                  ),
                ),
              ),
            if (history.isNotEmpty) ...[
              const Divider(height: 24),
              const Text(
                'Historial de asignaciones en este punto',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final entry in history)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history),
                  title: Text(
                    entry.previousCollectorId.isNotEmpty
                        ? 'Reasignación de recolector'
                        : _collectorDisplayName(
                            entry.collectorId,
                            entry.collectorName,
                          ),
                  ),
                  subtitle: Text(
                    [
                      entry.actionLabel,
                      _assignmentPeriod(entry),
                      if (entry.motive.isNotEmpty) 'Motivo: ${entry.motive}',
                    ].join('\n'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AssignmentLoadResult<T> {
  final T? data;
  final String? error;

  const _AssignmentLoadResult.success(T value) : data = value, error = null;
  const _AssignmentLoadResult.failure(this.error) : data = null;
}

class _EndpointLoadError extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _EndpointLoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        leading: Icon(
          Icons.error_outline,
          color: Theme.of(context).colorScheme.onErrorContainer,
        ),
        title: Text(message),
        trailing: IconButton(
          tooltip: 'Reintentar carga',
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
        ),
      ),
    ),
  );
}
