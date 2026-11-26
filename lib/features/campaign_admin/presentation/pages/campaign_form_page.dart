// PANTALLA: Formulario administrativo de campaña.
// FUNCIÓN: Crear o editar nombre, descripción, fechas y estado de una campaña.
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:image_picker/image_picker.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/constants/campaign_admin_endpoints.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/utils/form_validation.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/widgets/local_image_picker_field.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_admin_models.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/bloc/campaign_admin_bloc.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/collection_point_editor_dialog.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/utils/campaign_mutation_guard.dart';
import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';
import 'package:donaty_movil/features/donation_admin/domain/usecases/donation_admin_usecases.dart';

class CampaignFormPage extends StatefulWidget {
  /// null = crear campaña nueva.
  final AdminCampaign? campaign;

  const CampaignFormPage({super.key, this.campaign});

  @override
  State<CampaignFormPage> createState() => _CampaignFormPageState();
}

class _CampaignFormPageState extends State<CampaignFormPage> {
  static const _weekDays = {
    1: 'Lunes',
    2: 'Martes',
    3: 'Miércoles',
    4: 'Jueves',
    5: 'Viernes',
  };
  static const _allWeekDays = [1, 2, 3, 4, 5];
  final _formKey = GlobalKey<FormState>();
  final DioClient _dioClient = GetIt.instance<DioClient>();
  final List<CollectionPointDraft> _pendingPoints = [];
  List<CampaignCollectionPoint> _existingPoints = const [];
  List<AssignableCollector> _eligibleCollectors = const [];
  bool _loadingCollectors = false;
  bool _loadingCollectionPoints = false;
  String? _collectorLoadError;
  String? _collectionPointLoadError;
  late final TextEditingController _nombre;
  late final TextEditingController _descripcion;
  late final TextEditingController _ubicacion;
  late final TextEditingController _numeroRecolectores;
  late final TextEditingController _metaDonaciones;
  late final TextEditingController _periodoAcademico;
  final Set<int> _selectedAttentionDays = {};
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  String _horaInicio = '';
  String _horaFin = '';
  String? _imagePath;
  bool _activa = false;
  String? _dateError;
  String? _timeError;
  String? _pointSaveError;
  String? _savedCampaignId;
  bool _savingPoints = false;
  bool _handlingSaveSuccess = false;

  bool get _isEdit => widget.campaign != null;

  Future<bool> _checkCampaignEditable(String campaignId) async {
    final result = await checkCampaignIsEditable(
      campaignId: campaignId,
      knownFinalized: widget.campaign?.isClosed == true,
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
    final c = widget.campaign;
    _existingPoints = c?.puntosRecoleccion ?? const [];
    _nombre = TextEditingController(text: c?.nombre ?? '');
    _descripcion = TextEditingController(text: c?.descripcion ?? '');
    _ubicacion = TextEditingController(text: c?.ubicacion ?? '');
    _numeroRecolectores = TextEditingController(
      text: (c?.numeroRecolectores ?? 0).toString(),
    );
    _metaDonaciones = TextEditingController(
      text: c?.metaDonaciones?.toString() ?? '',
    );
    _periodoAcademico = TextEditingController(text: c?.periodoAcademico ?? '');
    _selectedAttentionDays.addAll(
      c?.diasAtencion.where(_allWeekDays.contains) ?? const [],
    );
    _fechaInicio = c?.fechaInicio;
    _fechaFin = c?.fechaFin;
    _horaInicio = c?.horaInicio ?? '';
    _horaFin = c?.horaFin ?? '';
    _activa = c?.activa ?? false;
    unawaited(_loadEligibleCollectors());
    if (c != null) unawaited(_loadCollectionPoints(c.id));
  }

  Future<void> _loadCollectionPoints(String campaignId) async {
    setState(() {
      _loadingCollectionPoints = true;
      _collectionPointLoadError = null;
    });
    try {
      final response = await _dioClient.dio.get(
        CampaignAdminEndpoints.collectionPoints(campaignId),
      );
      final points = parseCampaignCollectionPointsResponse(
        response.data,
        campaignId: campaignId,
      );
      if (!mounted) return;
      setState(() {
        _existingPoints = points;
        _collectionPointLoadError = null;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      final data = error.response?.data;
      final serverMessage = data is Map ? data['msg']?.toString().trim() : null;
      setState(() {
        _collectionPointLoadError =
            serverMessage != null && serverMessage.isNotEmpty
            ? serverMessage
            : 'No se pudieron cargar los puntos de recolección.';
      });
    } catch (error, stackTrace) {
      debugPrint('Error cargando puntos de la campaña: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _collectionPointLoadError =
            'No se pudieron cargar los puntos de recolección: $error';
      });
    } finally {
      if (mounted) setState(() => _loadingCollectionPoints = false);
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _descripcion.dispose();
    _ubicacion.dispose();
    _numeroRecolectores.dispose();
    _metaDonaciones.dispose();
    _periodoAcademico.dispose();
    super.dispose();
  }

  Future<String?> _validateImage(XFile image) async {
    final extension = image.path.split('.').last.toLowerCase();
    if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
      return 'Usa una imagen JPG, PNG o WebP.';
    }
    final size = await File(image.path).length();
    if (size > 5 * 1024 * 1024) return 'La imagen no debe superar 5 MB.';
    return null;
  }

  Future<void> _pickDate({required bool isStart}) async {
    final current = isStart ? _fechaInicio : _fechaFin;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _fechaInicio = picked;
      } else {
        _fechaFin = picked;
      }
      _dateError = null;
    });
  }

  void _clearDate({required bool isStart}) {
    setState(() {
      if (isStart) {
        _fechaInicio = null;
      } else {
        _fechaFin = null;
      }
      _dateError = null;
    });
  }

  Future<void> _pickCampaignTime({required bool isStart}) async {
    final current = isStart ? _horaInicio : _horaFin;
    final parts = current.split(':');
    final initialTime = parts.length == 2
        ? TimeOfDay(
            hour: int.tryParse(parts[0]) ?? (isStart ? 9 : 17),
            minute: int.tryParse(parts[1]) ?? 0,
          )
        : TimeOfDay(hour: isStart ? 9 : 17, minute: 0);
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    final value =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (isStart) {
        _horaInicio = value;
      } else {
        _horaFin = value;
      }
      _timeError = null;
    });
  }

  Future<void> _submit() async {
    if (_isEdit && !await _checkCampaignEditable(widget.campaign!.id)) return;
    if (!mounted) return;
    final savedCampaignId = _savedCampaignId;
    if (savedCampaignId != null) {
      if (await _savePendingPoints(savedCampaignId) && mounted) {
        await _onSaved(
          context,
          _isEdit
              ? 'Cambios guardados correctamente'
              : 'Campaña creada correctamente',
        );
      }
      return;
    }

    FocusScope.of(context).unfocus();
    if (!await validateFormWithInfo(context, _formKey)) return;
    if (!mounted) return;
    if (_selectedAttentionDays.isEmpty) {
      await AppDialog.info(
        context,
        'Selecciona al menos un día de atención.',
        title: 'Días de atención requeridos',
      );
      return;
    }
    if (!_isEdit && _pointModels.isEmpty) {
      await AppDialog.info(
        context,
        'Agrega al menos un punto de recolección antes de guardar la campaña.',
        title: 'Punto requerido',
      );
      return;
    }
    if (!_isEdit || _pendingPoints.isNotEmpty) {
      final requiredCollectors =
          int.tryParse(_numeroRecolectores.text.trim()) ?? 0;
      final existingCollectors = _existingPoints.fold<int>(
        0,
        (total, point) => total + point.recolectoresAsignados,
      );
      final assignedCollectors =
          existingCollectors +
          _pendingPoints
              .expand(
                (point) => [
                  point.principalCollectorId,
                  ...point.secondaryCollectorIds,
                ],
              )
              .where((id) => id.isNotEmpty)
              .toSet()
              .length;
      if (assignedCollectors > requiredCollectors) {
        await AppDialog.info(
          context,
          'Hay $assignedCollectors recolectores asignados, pero el máximo '
          'de la campaña es $requiredCollectors. Quita los apoyos excedentes '
          'o aumenta el máximo antes de guardar.',
          title: 'Máximo de recolectores excedido',
        );
        return;
      }
      final missing = missingCampaignCollectorCount(
        requiredCollectors: requiredCollectors,
        alreadyAssigned: existingCollectors,
        pendingPoints: _pendingPoints,
      );
      if (missing > 0) {
        await AppDialog.info(
          context,
          'Falta${missing == 1 ? '' : 'n'} $missing recolector${missing == 1 ? '' : 'es'} '
          'por asignar. El recolector principal cuenta dentro del total requerido.',
          title: 'Asignación incompleta',
        );
        return;
      }
    }
    final hasCurrentImage =
        widget.campaign?.imagenUrl.trim().isNotEmpty ?? false;
    if (_imagePath == null && !hasCurrentImage) {
      AppDialog.info(
        context,
        'Selecciona una imagen de portada para la campaña.',
      );
      return;
    }
    String? dateError;
    final start = _fechaInicio;
    final end = _fechaFin;
    if (start == null || end == null) {
      dateError = 'Selecciona las fechas de inicio y finalización';
    } else if (!end.isAfter(start)) {
      dateError = 'La fecha de fin debe ser posterior a la de inicio';
    }
    setState(() => _dateError = dateError);
    if (dateError != null) {
      await AppDialog.info(context, dateError, title: 'Fechas no válidas');
      return;
    }
    final startMinutes = _minutesOfDay(_horaInicio);
    final endMinutes = _minutesOfDay(_horaFin);
    final timeError = startMinutes == null || endMinutes == null
        ? 'Selecciona la hora de inicio y la hora de finalización.'
        : endMinutes <= startMinutes
        ? 'La hora de finalización debe ser posterior a la hora de inicio.'
        : null;
    setState(() => _timeError = timeError);
    if (timeError != null) {
      await AppDialog.info(context, timeError, title: 'Horario no válido');
      return;
    }

    context.read<CampaignAdminBloc>().add(
      CampaignSaveRequested(
        id: widget.campaign?.id,
        input: CampaignInput(
          nombre: _nombre.text.trim(),
          descripcion: _descripcion.text.trim(),
          imagePath: _imagePath,
          ubicacion: _ubicacion.text.trim(),
          numeroRecolectores: int.parse(_numeroRecolectores.text.trim()),
          metaDonaciones: int.tryParse(_metaDonaciones.text.trim()),
          fechaInicio: _fechaInicio,
          fechaFin: _fechaFin,
          periodoAcademico: _periodoAcademico.text.trim().toUpperCase(),
          diasAtencion: _selectedAttentionDays.toList()..sort(),
          horaInicio: _horaInicio,
          horaFin: _horaFin,
          activa: _activa,
        ),
      ),
    );
  }

  int? _minutesOfDay(String value) {
    final match = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch(value);
    if (match == null) return null;
    return int.parse(match[1]!) * 60 + int.parse(match[2]!);
  }

  List<CollectionPointSchedule> get _campaignSchedule {
    final days = _selectedAttentionDays.toList()..sort();
    return days
        .map(
          (day) => CollectionPointSchedule(
            dayOfWeek: day,
            startTime: _horaInicio,
            endTime: _horaFin,
          ),
        )
        .toList();
  }

  List<CampaignCollectionPoint> get _pointModels => [
    ..._existingPoints,
    for (var index = 0; index < _pendingPoints.length; index++)
      _draftAsPoint(_pendingPoints[index], index),
  ];

  CampaignCollectionPoint _draftAsPoint(
    CollectionPointDraft draft,
    int index,
  ) => CampaignCollectionPoint(
    id: 'draft-$index',
    campaignId: widget.campaign?.id ?? '',
    edificio: draft.edificio,
    piso: draft.piso,
    aula: draft.aula,
    recolectoresRequeridos: draft.requiredCollectorCount ?? 1,
    recolectoresAsignados:
        (draft.principalCollectorId.isNotEmpty ? 1 : 0) +
        draft.secondaryCollectorIds.toSet().length,
    horariosAtencion: _campaignSchedule,
    nombre: draft.nombreEdificio,
  );

  Future<void> _editPendingPoint({int? index}) async {
    if (_isEdit && !await _checkCampaignEditable(widget.campaign!.id)) return;
    if (!mounted) return;
    if (_eligibleCollectors.isEmpty) await _loadEligibleCollectors();
    if (!mounted) return;
    if (_eligibleCollectors.isEmpty) {
      await AppDialog.info(
        context,
        _collectorLoadError ??
            'No hay recolectores habilitados disponibles para asignar.',
        title: 'Recolector principal requerido',
      );
      return;
    }

    final existing = _pointModels;
    if (index == null) {
      final maximum = int.tryParse(_numeroRecolectores.text.trim()) ?? 0;
      final activePoints = existing
          .where((point) => point.estado.toLowerCase() != 'inactivo')
          .length;
      if (activePoints >= maximum) {
        await AppDialog.info(
          context,
          'El máximo de recolectores de la campaña es $maximum y ya existen '
          '$activePoints puntos activos. Aumenta la capacidad antes de agregar otro punto.',
          title: 'Capacidad de campaña alcanzada',
        );
        return;
      }
    }
    final point = index == null
        ? null
        : _draftAsPoint(_pendingPoints[index], index);
    final usedByOtherPoints = _pendingPoints
        .asMap()
        .entries
        .where((entry) => entry.key != index)
        .expand(
          (entry) => [
            entry.value.principalCollectorId,
            ...entry.value.secondaryCollectorIds,
          ],
        )
        .toSet();
    final availableToPoint = _eligibleCollectors
        .where((collector) => !usedByOtherPoints.contains(collector.id))
        .toList();
    final currentDraft = index == null ? null : _pendingPoints[index];
    final requiredCollectors =
        int.tryParse(_numeroRecolectores.text.trim()) ?? 0;
    final otherPendingPoints = _pendingPoints
        .asMap()
        .entries
        .where((entry) => entry.key != index)
        .map((entry) => entry.value);
    final existingAssignedCollectors = _existingPoints.fold<int>(
      0,
      (total, point) => total + point.recolectoresAsignados,
    );
    final maxSecondaryCollectors = maxSecondaryCollectorsForPoint(
      requiredCollectors: requiredCollectors,
      alreadyAssigned: existingAssignedCollectors,
      otherPendingPoints: otherPendingPoints,
    );
    final draft = await showDialog<CollectionPointDraft>(
      context: context,
      builder: (_) => CollectionPointEditorDialog(
        point: point,
        existingPoints: existing,
        eligibleCollectors: availableToPoint,
        inheritedSchedule: _campaignSchedule,
        maxSecondaryCollectors: maxSecondaryCollectors,
        initialPrincipalCollectorId: currentDraft?.principalCollectorId ?? '',
        initialSecondaryCollectorIds:
            currentDraft?.secondaryCollectorIds ?? const [],
      ),
    );
    if (draft == null || !mounted) return;
    if (isDuplicateCollectionPoint(
      existing,
      draft,
      excludingPointId: point?.id,
    )) {
      await AppDialog.info(
        context,
        'Ya existe un punto con ese edificio, piso y aula.',
        title: 'Punto duplicado',
      );
      return;
    }

    setState(() {
      if (index == null) {
        _pendingPoints.add(draft);
      } else {
        _pendingPoints[index] = draft;
      }
      _pointSaveError = null;
    });
  }

  Future<void> _loadEligibleCollectors() async {
    if (_loadingCollectors) return;
    _loadingCollectors = true;
    try {
      final collectors = await sl<GetAssignableCollectorsUseCase>()();
      if (!mounted) return;
      setState(() {
        _eligibleCollectors = collectors
            .where((collector) => collector.id.isNotEmpty)
            .toList();
        _collectorLoadError = _eligibleCollectors.isEmpty
            ? 'El servidor no devolvió recolectores habilitados.'
            : null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _eligibleCollectors = const [];
        _collectorLoadError =
            'No se pudieron cargar los recolectores disponibles: $error';
      });
    } finally {
      _loadingCollectors = false;
    }
  }

  Future<bool> _savePendingPoints(String campaignId) async {
    if (_pendingPoints.isEmpty) return true;
    if (_isEdit && !await _checkCampaignEditable(campaignId)) return false;
    if (!mounted) return false;
    setState(() {
      _savingPoints = true;
      _pointSaveError = null;
    });
    try {
      while (_pendingPoints.isNotEmpty) {
        final draft = _pendingPoints.first;
        final payloadDraft = CollectionPointDraft(
          edificioId: draft.edificioId,
          nombreEdificio: draft.nombreEdificio,
          edificio: draft.edificio,
          piso: draft.piso,
          aula: draft.aula,
          horariosAtencion: _campaignSchedule,
          requiredCollectorCount: draft.requiredCollectorCount,
          principalCollectorId: draft.principalCollectorId,
          secondaryCollectorIds: draft.secondaryCollectorIds,
        );
        await _dioClient.dio.post(
          CampaignAdminEndpoints.collectionPoints(campaignId),
          data: collectionPointPayload(payloadDraft),
        );
        if (!mounted) return false;
        setState(() => _pendingPoints.removeAt(0));
      }
      return true;
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map && data['msg'] is String
          ? (data['msg'] as String).trim()
          : '';
      if (mounted) {
        setState(() {
          _pointSaveError = message.isNotEmpty
              ? message
              : 'No se pudieron guardar los puntos pendientes. Inténtalo otra vez.';
        });
      }
      return false;
    } catch (error) {
      debugPrint('Error guardando puntos de la campaña: $error');
      if (mounted) {
        setState(() {
          _pointSaveError =
              'No se pudieron guardar los puntos pendientes. Inténtalo otra vez.';
        });
      }
      return false;
    } finally {
      if (mounted) setState(() => _savingPoints = false);
    }
  }

  Future<void> _handleCampaignSaved(String campaignId, String message) async {
    setState(() {
      _handlingSaveSuccess = true;
      _savedCampaignId = campaignId;
    });
    final saved = await _savePendingPoints(campaignId);
    if (!mounted) return;
    setState(() => _handlingSaveSuccess = false);
    if (!saved) {
      await AppDialog.info(
        context,
        _pointSaveError ??
            'La campaña se guardó, pero quedaron puntos pendientes.',
        title: 'Puntos pendientes',
      );
      return;
    }
    await _onSaved(context, message);
  }

  Future<void> _onSaved(BuildContext context, String message) async {
    final bloc = context.read<CampaignAdminBloc>();
    final refreshCompleter = Completer<void>();
    bloc.add(CampaignAdminRequested(silent: true, completer: refreshCompleter));
    await refreshCompleter.future;
    if (!context.mounted) return;
    final refreshedState = bloc.state;
    if (refreshedState is CampaignAdminRefreshFailure) {
      await AppDialog.info(
        context,
        'La campaña se guardó, pero no se pudo actualizar el listado: '
        '${refreshedState.message}',
        title: 'No se pudo actualizar',
      );
      if (!context.mounted) return;
      Navigator.of(context).pop();
      return;
    }
    await AppDialog.success(
      context,
      message,
      title: _isEdit ? 'Cambios guardados' : '¡Campaña creada!',
    );
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }

  Widget _buildCollectionPointsSection({
    required bool saving,
    required bool campaignLocked,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CampaignColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CampaignColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                color: CampaignColors.primaryContainer,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Puntos de recolección',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: CampaignColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Agrega los edificios, pisos y aulas para esta campaña. '
            'Cada punto se guardará junto con la campaña.',
            style: TextStyle(fontSize: 12, color: CampaignColors.muted),
          ),
          const SizedBox(height: 10),
          if (_loadingCollectionPoints)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_collectionPointLoadError != null) ...[
            Text(
              _collectionPointLoadError!,
              style: const TextStyle(color: Color(0xFFBA1A1A)),
            ),
            if (_isEdit)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _loadingCollectionPoints
                      ? null
                      : () => _loadCollectionPoints(widget.campaign!.id),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Volver a cargar puntos'),
                ),
              ),
          ],
          ..._existingPoints.map(
            (point) => Card(
              key: ValueKey('saved-collection-point-${point.id}'),
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      point.label.isEmpty
                          ? 'Punto de recolección'
                          : point.label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Recolectores asignados: ${point.recolectoresAsignados}',
                    ),
                    if (point.recolectoresRequeridos > 0)
                      Text(
                        'Recolectores requeridos: ${point.recolectoresRequeridos}',
                      ),
                    Text('Estado: ${point.estado}'),
                  ],
                ),
              ),
            ),
          ),
          if (_pendingPoints.isEmpty &&
              _existingPoints.isEmpty &&
              !_loadingCollectionPoints &&
              _collectionPointLoadError == null)
            const Text('Aún no hay puntos en esta campaña.'),
          ...List.generate(_pendingPoints.length, (index) {
            final draft = _pendingPoints[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      draft.edificio,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text('Piso ${draft.piso}'),
                    Text('Aula ${draft.aula}'),
                    Text(
                      'Recolectores requeridos: '
                      '${draft.requiredCollectorCount ?? 1}',
                    ),
                    Text(
                      'Principal: ${_collectorName(draft.principalCollectorId)}',
                    ),
                    Text(
                      'Secundarios: ${draft.secondaryCollectorIds.isEmpty ? 'Ninguno' : draft.secondaryCollectorIds.map(_collectorName).join(', ')}',
                    ),
                    if (!campaignLocked)
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton.icon(
                            onPressed: saving
                                ? null
                                : () => _editPendingPoint(index: index),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Editar'),
                          ),
                          TextButton.icon(
                            onPressed: saving
                                ? null
                                : () => setState(
                                    () => _pendingPoints.removeAt(index),
                                  ),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Eliminar'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          }),
          if (_pointSaveError != null) ...[
            const SizedBox(height: 4),
            Text(
              _pointSaveError!,
              style: const TextStyle(color: Color(0xFFBA1A1A)),
            ),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: saving || campaignLocked
                ? null
                : () => _editPendingPoint(),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Agregar punto'),
          ),
        ],
      ),
    );
  }

  String _collectorName(String id) {
    for (final collector in _eligibleCollectors) {
      if (collector.id == id) return collector.fullName;
    }
    return 'Recolector no disponible';
  }

  InputDecoration _decoration({
    required String label,
    required IconData icon,
    String? errorText,
    Widget? suffix,
    String? helperText,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: CampaignColors.primaryContainer,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      errorText: errorText,
      helperText: helperText,
      prefixIcon: Icon(icon, size: 20, color: CampaignColors.primaryContainer),
      suffixIcon: suffix,
      filled: true,
      fillColor: CampaignColors.surfaceContainerLow,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: CampaignColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: CampaignColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: CampaignColors.primaryContainer,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFBA1A1A)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFBA1A1A), width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CampaignColors.background,
      appBar: DonatyAppBar(
        title: _isEdit ? 'Editar Campaña' : 'Nueva Campaña',
        subtitle: 'Administración de campañas',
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
        child: BlocConsumer<CampaignAdminBloc, CampaignAdminState>(
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;

            if (state is CampaignAdminActionSuccess &&
                state.savedId != null &&
                !_handlingSaveSuccess) {
              _handleCampaignSaved(state.savedId!, state.message);
            } else if (state is CampaignAdminActionFailure) {
              // Los datos escritos se conservan en el formulario.
              AppDialog.info(
                context,
                state.message,
                title: 'No se pudo guardar',
              );
            }
          },
          builder: (context, state) {
            final saving =
                state is CampaignAdminBusy ||
                _savingPoints ||
                _handlingSaveSuccess;
            final finalized = widget.campaign?.isClosed == true;
            final campaignLocked = _savedCampaignId != null || finalized;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (finalized)
                      const Card(
                        color: Color(0xFFFFF3E0),
                        child: ListTile(
                          leading: Icon(Icons.lock_outline),
                          title: Text('Campaña finalizada'),
                          subtitle: Text(
                            'Los datos, puntos y asignaciones están disponibles solo para consulta.',
                          ),
                        ),
                      ),
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: CampaignColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 20,
                            color: CampaignColors.primaryContainer,
                          ),
                          SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'REGISTRO OFICIAL EPN',
                                  style: TextStyle(
                                    color: CampaignColors.primaryContainer,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Gestión de campaña institucional',
                                  style: TextStyle(
                                    color: CampaignColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.campaign_outlined,
                            color: CampaignColors.secondary,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: CampaignColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: CampaignColors.border),
                        boxShadow: [
                          BoxShadow(
                            color: CampaignColors.primary.withValues(
                              alpha: 0.05,
                            ),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Información general',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: CampaignColors.primary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _nombre,
                            enabled: !saving && !campaignLocked,
                            maxLength: 120,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.next,
                            decoration: _decoration(
                              label: 'Nombre de campaña: *',
                              icon: Icons.campaign_outlined,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'El nombre de la campaña es obligatorio';
                              }
                              if (v.trim().length < 3) {
                                return 'El nombre es muy corto';
                              }
                              if (v.trim().length > 120) {
                                return 'Máximo 120 caracteres';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _descripcion,
                            enabled: !saving && !campaignLocked,
                            maxLength: 2000,
                            minLines: 3,
                            maxLines: 6,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: _decoration(
                              label: 'Descripción: *',
                              icon: Icons.notes_outlined,
                              helperText:
                                  'Describe el propósito, los productos necesarios y cómo participar.',
                            ),
                            validator: (value) {
                              final description = value?.trim() ?? '';
                              if (description.length < 30) {
                                return 'Describe la campaña con al menos 30 caracteres';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _ubicacion,
                            enabled: !saving && !campaignLocked,
                            maxLength: 300,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: _decoration(
                              label: _isEdit
                                  ? 'Ubicación de campaña:'
                                  : 'Ubicación de campaña: *',
                              icon: Icons.location_on_outlined,
                              helperText:
                                  'Lugar donde se desarrolla la campaña; no es la ubicación GPS del recolector.',
                            ),
                            validator: (value) =>
                                !_isEdit &&
                                    (value == null || value.trim().isEmpty)
                                ? 'La ubicación de la campaña es obligatoria'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _metaDonaciones,
                            enabled: !saving && !campaignLocked,
                            keyboardType: TextInputType.number,
                            decoration: _decoration(
                              label: _isEdit
                                  ? 'Meta de donaciones:'
                                  : 'Meta de donaciones: *',
                              icon: Icons.flag_outlined,
                              helperText:
                                  'Objetivo de la campaña; alcanzar la meta no limita nuevas donaciones.',
                            ),
                            validator: (value) {
                              final raw = value?.trim() ?? '';
                              if (raw.isEmpty && !_isEdit) {
                                return 'La meta de donaciones es obligatoria';
                              }
                              if (raw.isEmpty) return null;
                              final target = int.tryParse(raw);
                              if (target == null || target < 1) {
                                return 'Ingresa un número entero mayor que cero.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          LocalImagePickerField(
                            title: _isEdit
                                ? 'Imagen de campaña'
                                : 'Imagen de campaña *',
                            initialImageUrl: widget.campaign?.imagenUrl ?? '',
                            enabled: !saving && !campaignLocked,
                            validateImage: _validateImage,
                            onChanged: (image) => _imagePath = image?.path,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _numeroRecolectores,
                            enabled: !saving && !campaignLocked,
                            keyboardType: TextInputType.number,
                            decoration: _decoration(
                              label: 'Número máximo de recolectores: *',
                              icon: Icons.groups_outlined,
                              helperText:
                                  'Límite total de recolectores que pueden asignarse a la campaña.',
                            ),
                            validator: (value) {
                              final number = int.tryParse(value?.trim() ?? '');
                              if (number == null || number < 0) {
                                return 'Ingresa un número entero mayor o igual a cero';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          _buildCollectionPointsSection(
                            saving: saving,
                            campaignLocked: campaignLocked,
                          ),
                          const SizedBox(height: 16),
                          _DateField(
                            label: 'Fecha de inicio: *',
                            value: _fechaInicio,
                            enabled: !saving && !campaignLocked,
                            decoration: _decoration(
                              label: 'Fecha de inicio: *',
                              icon: Icons.play_circle_outline,
                              suffix: _fechaInicio == null
                                  ? null
                                  : IconButton(
                                      icon: const Icon(
                                        Icons.close,
                                        size: 18,
                                        color: CampaignColors.muted,
                                      ),
                                      onPressed: saving
                                          ? null
                                          : () => _clearDate(isStart: true),
                                    ),
                            ),
                            onPick: () => _pickDate(isStart: true),
                          ),
                          const SizedBox(height: 14),
                          _DateField(
                            label: 'Fecha de finalización: *',
                            value: _fechaFin,
                            enabled: !saving && !campaignLocked,
                            decoration: _decoration(
                              label: 'Fecha de finalización: *',
                              icon: Icons.flag_outlined,
                              errorText: _dateError,
                              suffix: _fechaFin == null
                                  ? null
                                  : IconButton(
                                      icon: const Icon(
                                        Icons.close,
                                        size: 18,
                                        color: CampaignColors.muted,
                                      ),
                                      onPressed: saving
                                          ? null
                                          : () => _clearDate(isStart: false),
                                    ),
                            ),
                            onPick: () => _pickDate(isStart: false),
                          ),
                          const SizedBox(height: 14),
                          _TimeField(
                            label: 'Hora de inicio: *',
                            value: _horaInicio,
                            enabled: !saving && !campaignLocked,
                            onPick: () => _pickCampaignTime(isStart: true),
                          ),
                          const SizedBox(height: 14),
                          _TimeField(
                            label: 'Hora de finalización: *',
                            value: _horaFin,
                            enabled: !saving && !campaignLocked,
                            onPick: () => _pickCampaignTime(isStart: false),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _periodoAcademico,
                            enabled: !saving && !campaignLocked,
                            textCapitalization: TextCapitalization.characters,
                            decoration: _decoration(
                              label: 'Período académico: *',
                              icon: Icons.school_outlined,
                              helperText:
                                  'Formato institucional, por ejemplo 2026-A.',
                            ),
                            validator: (value) {
                              final period = value?.trim().toUpperCase() ?? '';
                              if (period.isEmpty) {
                                return 'Ingresa el período académico.';
                              }
                              if (!RegExp(r'^\d{4}-[AB]$').hasMatch(period)) {
                                return 'Usa el formato AAAA-A o AAAA-B.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: CampaignColors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: CampaignColors.surfaceContainerHigh,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Días de atención *',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: CampaignColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Selecciona los días de atención.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: CampaignColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                CheckboxListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  title: const Text('De lunes a viernes'),
                                  value: _allWeekDays.every(
                                    _selectedAttentionDays.contains,
                                  ),
                                  onChanged: saving || campaignLocked
                                      ? null
                                      : (selected) {
                                          setState(() {
                                            _selectedAttentionDays.clear();
                                            if (selected == true) {
                                              _selectedAttentionDays.addAll(
                                                _allWeekDays,
                                              );
                                            }
                                          });
                                        },
                                ),
                                ..._weekDays.entries.map(
                                  (day) => CheckboxListTile(
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    title: Text(day.value),
                                    value: _selectedAttentionDays.contains(
                                      day.key,
                                    ),
                                    onChanged: saving || campaignLocked
                                        ? null
                                        : (selected) {
                                            setState(() {
                                              if (selected == true) {
                                                _selectedAttentionDays.add(
                                                  day.key,
                                                );
                                              } else {
                                                _selectedAttentionDays.remove(
                                                  day.key,
                                                );
                                              }
                                            });
                                          },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_timeError != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              _timeError!,
                              style: const TextStyle(
                                color: Color(0xFFBA1A1A),
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: CampaignColors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: CampaignColors.surfaceContainerHigh,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                widget.campaign?.estado == 'activa'
                                    ? Icons.check_circle_outline
                                    : widget.campaign?.estado == 'finalizada'
                                    ? Icons.task_alt
                                    : widget.campaign?.estado == 'desactivada'
                                    ? Icons.pause_circle_outline
                                    : Icons.drafts_outlined,
                                color: CampaignColors.primaryContainer,
                              ),
                              title: Text(
                                'Estado: ${switch (widget.campaign?.estado ?? 'borrador') {
                                  'activa' => 'Activa',
                                  'finalizada' => 'Finalizada',
                                  'desactivada' => 'Desactivada',
                                  _ => 'Borrador',
                                }}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: CampaignColors.primary,
                                ),
                              ),
                              subtitle: Text(
                                widget.campaign == null ||
                                        widget.campaign!.estado == 'borrador'
                                    ? 'Después de guardar, activa la campaña expresamente desde su detalle.'
                                    : 'El estado se cambia con la acción de administración de campañas.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: CampaignColors.muted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: OutlinedButton.icon(
                              onPressed: saving
                                  ? null
                                  : () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.close),
                              label: const Text('Cancelar'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    CampaignColors.primaryContainer,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              onPressed: saving || finalized ? null : _submit,
                              icon: saving
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.save_outlined, size: 20),
                              label: Text(
                                saving
                                    ? 'Guardando...'
                                    : _savedCampaignId != null
                                    ? 'Reintentar puntos pendientes'
                                    : (_isEdit
                                          ? 'Guardar cambios'
                                          : 'Guardar campaña'),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final bool enabled;
  final InputDecoration decoration;
  final VoidCallback onPick;

  const _DateField({
    required this.label,
    required this.value,
    required this.enabled,
    required this.decoration,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: enabled ? onPick : null,
      child: InputDecorator(
        decoration: decoration,
        child: Text(
          value == null ? 'Seleccionar fecha' : formatAdminDate(value!),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: value == null
                ? const Color(0xFF566575)
                : const Color(0xFF2B3440),
          ),
        ),
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  final String label;
  final String value;
  final bool enabled;
  final VoidCallback onPick;

  const _TimeField({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: enabled ? onPick : null,
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(
          Icons.schedule_outlined,
          size: 20,
          color: CampaignColors.primaryContainer,
        ),
        filled: true,
        fillColor: CampaignColors.surfaceContainerLow,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        value.isEmpty ? 'Seleccionar hora' : value,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: value.isEmpty ? CampaignColors.muted : CampaignColors.primary,
        ),
      ),
    ),
  );
}
