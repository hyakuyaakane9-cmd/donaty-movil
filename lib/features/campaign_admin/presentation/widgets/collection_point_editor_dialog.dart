import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:donaty_movil/core/utils/form_validation.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/epn_campus_map.dart';
import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';

class CollectionPointDraft {
  final int edificioId;
  final String nombreEdificio;
  final String edificio;
  final String piso;
  final String aula;
  final List<CollectionPointSchedule> horariosAtencion;
  final int? requiredCollectorCount;
  final String principalCollectorId;
  final List<String> secondaryCollectorIds;

  const CollectionPointDraft({
    required this.edificioId,
    required this.nombreEdificio,
    required this.edificio,
    required this.piso,
    required this.aula,
    this.horariosAtencion = const [],
    this.requiredCollectorCount,
    required this.principalCollectorId,
    this.secondaryCollectorIds = const [],
  });
}

bool isDuplicateCollectionPoint(
  Iterable<CampaignCollectionPoint> points,
  CollectionPointDraft draft, {
  String? excludingPointId,
}) => points.any(
  (point) =>
      point.id != excludingPointId &&
      (point.edificio == draft.edificio ||
          point.edificio == draft.nombreEdificio ||
          point.edificio.startsWith('${draft.edificioId} -')) &&
      point.piso.trim().toLowerCase() == draft.piso.trim().toLowerCase() &&
      point.aula.trim().toLowerCase() == draft.aula.trim().toLowerCase() &&
      point.estado.toLowerCase() != 'eliminado',
);

Map<String, Object> collectionPointPayload(
  CollectionPointDraft draft, {
  bool creating = true,
}) {
  final payload = <String, Object>{
    'edificioId': draft.edificioId,
    'nombreEdificio': draft.nombreEdificio,
    'edificio': draft.edificio,
    'piso': draft.piso,
    'aula': draft.aula,
    'horariosAtencion': draft.horariosAtencion
        .map(
          (schedule) => {
            'diaSemana': schedule.dayOfWeek,
            'horaInicio': schedule.startTime,
            'horaFin': schedule.endTime,
          },
        )
        .toList(),
    if (draft.requiredCollectorCount != null)
      'recolectoresRequeridos': draft.requiredCollectorCount!,
  };
  if (creating) {
    payload
      ..['estado'] = 'activo'
      ..['responsableRecolector'] = draft.principalCollectorId
      ..['recolectoresSecundarios'] = draft.secondaryCollectorIds
          .where((id) => id.isNotEmpty && id != draft.principalCollectorId)
          .toSet()
          .toList();
  }
  return payload;
}

int missingCampaignCollectorCount({
  required int requiredCollectors,
  required int alreadyAssigned,
  required Iterable<CollectionPointDraft> pendingPoints,
}) {
  final pendingCollectorCount = _pendingCollectorIds(pendingPoints).length;
  return (requiredCollectors - alreadyAssigned - pendingCollectorCount)
      .clamp(0, requiredCollectors)
      .toInt();
}

int maxSecondaryCollectorsForPoint({
  required int requiredCollectors,
  required int alreadyAssigned,
  required Iterable<CollectionPointDraft> otherPendingPoints,
}) {
  final pendingCollectorCount = _pendingCollectorIds(otherPendingPoints).length;
  return (requiredCollectors - alreadyAssigned - pendingCollectorCount - 1)
      .clamp(0, requiredCollectors)
      .toInt();
}

Set<String> _pendingCollectorIds(Iterable<CollectionPointDraft> points) =>
    points
        .expand(
          (point) => [
            point.principalCollectorId,
            ...point.secondaryCollectorIds,
          ],
        )
        .where((id) => id.isNotEmpty)
        .toSet();

class CollectionPointEditorDialog extends StatefulWidget {
  final CampaignCollectionPoint? point;
  final List<CampaignCollectionPoint> existingPoints;
  final List<AssignableCollector> eligibleCollectors;
  final List<CollectionPointSchedule> inheritedSchedule;
  final String initialPrincipalCollectorId;
  final List<String> initialSecondaryCollectorIds;
  final int? maxSecondaryCollectors;
  final bool allowCollectorAssignment;

  const CollectionPointEditorDialog({
    super.key,
    this.point,
    required this.existingPoints,
    this.eligibleCollectors = const [],
    this.inheritedSchedule = const [],
    this.initialPrincipalCollectorId = '',
    this.initialSecondaryCollectorIds = const [],
    this.maxSecondaryCollectors,
    this.allowCollectorAssignment = true,
  });

  @override
  State<CollectionPointEditorDialog> createState() =>
      _CollectionPointEditorDialogState();
}

class _CollectionPointEditorDialogState
    extends State<CollectionPointEditorDialog> {
  static const _floorOptions = [
    'Planta baja',
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '10',
    'Otro',
  ];

  final _formKey = GlobalKey<FormState>();
  final _mapSectionKey = GlobalKey();
  late final TextEditingController _floorController;
  late final TextEditingController _classroomController;
  late final TextEditingController _requiredCollectorCountController;
  EpnCampusBuilding? _selectedBuilding;
  String? _selectedFloor;
  String? _selectionMessage;
  String? _collectorMessage;
  String? _principalCollectorId;
  late Set<String> _secondaryCollectorIds;
  bool _confirming = false;

  @override
  void initState() {
    super.initState();
    final point = widget.point;
    _principalCollectorId = widget.initialPrincipalCollectorId.isEmpty
        ? null
        : widget.initialPrincipalCollectorId;
    _secondaryCollectorIds = widget.initialSecondaryCollectorIds.toSet()
      ..remove(_principalCollectorId);
    final savedFloor = point?.piso.trim() ?? '';
    _floorController = TextEditingController();
    _classroomController = TextEditingController(text: point?.aula ?? '');
    _requiredCollectorCountController = TextEditingController(
      text: (point?.recolectoresRequeridos ?? 1).clamp(1, 999).toString(),
    );
    if (savedFloor.isNotEmpty) {
      if (_floorOptions.contains(savedFloor)) {
        _selectedFloor = savedFloor;
      } else {
        _selectedFloor = 'Otro';
        _floorController.text = savedFloor;
      }
    }

    if (point != null) {
      for (final building in epnCampusBuildings) {
        if (point.edificio == building.label ||
            point.edificio.startsWith('${building.number} -')) {
          if (building.configuredForCollection) {
            _selectedBuilding = building;
          } else {
            _selectionMessage =
                'Este edificio no tiene una zona de selección configurada.';
          }
          break;
        }
      }
    }
  }

  @override
  void dispose() {
    _floorController.dispose();
    _classroomController.dispose();
    _requiredCollectorCountController.dispose();
    super.dispose();
  }

  String get _floorValue => _selectedFloor == 'Otro'
      ? _floorController.text.trim()
      : (_selectedFloor ?? '').trim();

  bool get _hasPointDetails =>
      _floorValue.isNotEmpty || _classroomController.text.trim().isNotEmpty;

  int get _requiredCollectorCount =>
      int.tryParse(_requiredCollectorCountController.text.trim()) ?? 1;

  bool get _hasSavedRequiredCollectorCount =>
      (widget.point?.recolectoresRequeridos ?? 0) > 0;

  int get _assignedCollectorCount =>
      (_principalCollectorId?.isNotEmpty == true ? 1 : 0) +
      _secondaryCollectorIds.length;

  int get _maxCollectorsForPoint => widget.maxSecondaryCollectors == null
      ? widget.eligibleCollectors.length
      : widget.maxSecondaryCollectors! + 1;

  String? _requiredCollectorCountValidator(String? value) {
    final required = int.tryParse(value?.trim() ?? '');
    if (required == null || required < 1) {
      return 'Indica al menos 1 recolector requerido.';
    }
    if (required > _maxCollectorsForPoint) {
      return 'El máximo disponible para este punto es $_maxCollectorsForPoint.';
    }
    if (required < _assignedCollectorCount) {
      return 'No puede ser menor que los recolectores ya asignados '
          '($_assignedCollectorCount).';
    }
    return null;
  }

  Future<bool> _confirmDiscardDetails() async {
    if (!_hasPointDetails) return true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar piso y aula'),
        content: const Text(
          'El piso y el aula corresponden al edificio actual. '
          '¿Deseas descartarlos antes de continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Conservar datos'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Descartar y continuar'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _handleFacilityTapped(EpnCampusBuilding? facility) async {
    if (facility == null) {
      setState(() {
        _selectionMessage =
            'Toca un edificio delimitado en el plano para seleccionarlo.';
      });
      return;
    }
    if (!facility.configuredForCollection) {
      setState(() {
        _selectionMessage =
            '${facility.label} no está habilitado para crear puntos de recolección.';
      });
      return;
    }
    if (facility.number == _selectedBuilding?.number) {
      setState(() => _selectionMessage = null);
      return;
    }

    if (!await _confirmDiscardDetails() || !mounted) return;
    setState(() {
      _selectedBuilding = facility;
      _selectedFloor = null;
      _floorController.clear();
      _classroomController.clear();
      _selectionMessage = null;
    });
  }

  Future<void> _clearSelection() async {
    if (!await _confirmDiscardDetails() || !mounted) return;
    setState(() {
      _selectedBuilding = null;
      _selectedFloor = null;
      _floorController.clear();
      _classroomController.clear();
      _selectionMessage = null;
      _confirming = false;
    });
  }

  Future<void> _showMap() async {
    final mapContext = _mapSectionKey.currentContext;
    if (mapContext == null) return;
    await Scrollable.ensureVisible(
      mapContext,
      duration: const Duration(milliseconds: 250),
      alignment: .1,
    );
  }

  Future<void> _continueToConfirmation() async {
    if (_selectedBuilding == null) {
      await AppDialog.info(
        context,
        'Selecciona un edificio para continuar.',
        title: 'Edificio requerido',
      );
      return;
    }
    if (!await validateFormWithInfo(context, _formKey)) return;
    if (!mounted) return;
    if (widget.allowCollectorAssignment) {
      final principalId = _principalCollectorId;
      if (principalId == null ||
          !widget.eligibleCollectors.any(
            (collector) => collector.id == principalId,
          )) {
        await AppDialog.info(
          context,
          'Selecciona un recolector principal habilitado para este punto.',
          title: 'Recolector principal requerido',
        );
        return;
      }
      if (_secondaryCollectorIds.contains(principalId)) {
        await AppDialog.info(
          context,
          'El recolector principal no puede repetirse como apoyo.',
          title: 'Revisa la asignación',
        );
        return;
      }
      final requiredCollectorCount = _requiredCollectorCount;
      if (requiredCollectorCount != _assignedCollectorCount) {
        final missing = requiredCollectorCount - _assignedCollectorCount;
        await AppDialog.info(
          context,
          missing > 0
              ? 'Faltan $missing recolector(es) por asignar para completar los '
                    '$requiredCollectorCount requeridos en este punto.'
              : 'Hay ${missing.abs()} recolector(es) asignados por encima de los '
                    '$requiredCollectorCount requeridos. Quita las asignaciones excedentes.',
          title: 'Revisa la cantidad de recolectores',
        );
        return;
      }
      final maxSecondaryCollectors = widget.maxSecondaryCollectors;
      if (maxSecondaryCollectors != null &&
          _secondaryCollectorIds.length > maxSecondaryCollectors) {
        await AppDialog.info(
          context,
          'La campaña permite hasta $maxSecondaryCollectors recolector'
          '${maxSecondaryCollectors == 1 ? ' secundario' : 'es secundarios'} '
          'en este punto. Quita los apoyos excedentes para continuar.',
          title: 'Máximo de recolectores excedido',
        );
        return;
      }
    }
    if (!mounted) return;
    setState(() => _confirming = true);
  }

  String get _scheduleLabel => widget.inheritedSchedule.isEmpty
      ? 'Configura los días y horas en la campaña; el punto heredará ese horario.'
      : widget.inheritedSchedule
            .map((schedule) => schedule.displayLabel)
            .join('\n');

  @override
  Widget build(BuildContext context) {
    final point = widget.point;
    final selected = _selectedBuilding;
    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: MediaQuery.sizeOf(context).height * .94,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.volunteer_activism,
                    color: Color(0xFF2F5D8A),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DONATY-EC',
                          style: TextStyle(
                            color: Color(0xFF2F5D8A),
                            fontWeight: FontWeight.w700,
                            letterSpacing: .5,
                          ),
                        ),
                        Text(
                          _confirming
                              ? 'Confirmar punto de recolección'
                              : point == null
                              ? 'Agregar punto de recolección'
                              : 'Editar punto de recolección',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                  DonatyBackButton(
                    tooltip: 'Regresar',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: _confirming
                    ? _confirmation(selected!)
                    : Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Selecciona un edificio en el mapa para registrar el punto',
                              style: TextStyle(
                                color: Color(0xFF566575),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              key: _mapSectionKey,
                              borderRadius: BorderRadius.circular(12),
                              child: DecoratedBox(
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF2F4F7),
                                ),
                                child: EpnCampusMap(
                                  selectedBuilding: selected,
                                  points: widget.existingPoints,
                                  onFacilityTapped: _handleFacilityTapped,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (_selectionMessage != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  _selectionMessage!,
                                  style: const TextStyle(
                                    color: Color(0xFF9A5B00),
                                  ),
                                ),
                              ),
                            if (selected == null)
                              const Text(
                                'Los edificios sin contorno configurado y las áreas deportivas no se pueden seleccionar.',
                                style: TextStyle(color: Color(0xFF566575)),
                              )
                            else ...[
                              Card(
                                child: Column(
                                  children: [
                                    ListTile(
                                      leading: const Icon(
                                        Icons.location_on,
                                        color: Color(0xFF2F5D8A),
                                      ),
                                      title: const Text(
                                        'Edificio seleccionado',
                                      ),
                                      subtitle: Text(
                                        '${selected.name}\nN.º ${selected.number}',
                                      ),
                                      isThreeLine: true,
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        0,
                                        12,
                                        12,
                                      ),
                                      child: Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: _showMap,
                                            icon: const Icon(Icons.swap_horiz),
                                            label: const Text(
                                              'Cambiar edificio',
                                            ),
                                          ),
                                          TextButton.icon(
                                            onPressed: _clearSelection,
                                            icon: const Icon(Icons.clear),
                                            label: const Text(
                                              'Limpiar selección',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                initialValue: _selectedFloor,
                                decoration: const InputDecoration(
                                  labelText: 'Piso',
                                  prefixIcon: Icon(Icons.stairs_outlined),
                                ),
                                items: _floorOptions
                                    .map(
                                      (floor) => DropdownMenuItem(
                                        value: floor,
                                        child: Text(
                                          floor == 'Otro'
                                              ? floor
                                              : 'Piso $floor',
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) => setState(() {
                                  _selectedFloor = value;
                                  if (value != 'Otro') _floorController.clear();
                                }),
                                validator: (value) =>
                                    value == null || value.trim().isEmpty
                                    ? 'Selecciona el piso'
                                    : null,
                              ),
                              if (_selectedFloor == 'Otro') ...[
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _floorController,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    labelText: 'Especifica el piso',
                                    hintText: 'Ej.: subsuelo, mezzanine',
                                  ),
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                      ? 'Indica el piso'
                                      : null,
                                ),
                              ],
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _classroomController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Aula',
                                  hintText: 'Ej.: 203',
                                  prefixIcon: Icon(Icons.meeting_room_outlined),
                                ),
                                validator: (value) {
                                  final aula = value?.trim() ?? '';
                                  if (aula.isEmpty) return 'Indica el aula';
                                  if (!RegExp(r'^\d+$').hasMatch(aula)) {
                                    return 'Ingresa solo números en el aula';
                                  }
                                  return null;
                                },
                              ),
                              if (widget.allowCollectorAssignment) ...[
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _requiredCollectorCountController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Recolectores requeridos',
                                    helperText:
                                        'El recolector principal cuenta dentro de esta cantidad.',
                                    prefixIcon: Icon(Icons.groups_outlined),
                                  ),
                                  validator: _requiredCollectorCountValidator,
                                  onChanged: (_) => setState(() {
                                    if (_secondaryCollectorIds.length >
                                        _requiredCollectorCount - 1) {
                                      _collectorMessage =
                                          'Quita recolectores secundarios para '
                                          'no superar la cantidad requerida.';
                                    } else {
                                      _collectorMessage = null;
                                    }
                                  }),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Asignación de recolectores',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'El principal es obligatorio. Puedes agregar recolectores secundarios o dejar el apoyo vacío.',
                                  style: TextStyle(color: Color(0xFF566575)),
                                ),
                                if (widget.maxSecondaryCollectors == 0)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 6),
                                    child: Text(
                                      'El máximo de la campaña ya queda cubierto con el recolector principal.',
                                      style: TextStyle(
                                        color: Color(0xFF566575),
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  initialValue: _principalCollectorId,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Recolector principal',
                                    prefixIcon: Icon(Icons.star_outline),
                                  ),
                                  items: widget.eligibleCollectors
                                      .map(
                                        (collector) => DropdownMenuItem(
                                          value: collector.id,
                                          child: Text(
                                            collector.fullName,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) => setState(() {
                                    _principalCollectorId = value;
                                    if (value != null) {
                                      _secondaryCollectorIds.remove(value);
                                    }
                                    _collectorMessage = null;
                                  }),
                                ),
                                if (widget.eligibleCollectors.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 8),
                                    child: Text(
                                      'No hay recolectores habilitados disponibles para asignar.',
                                      style: TextStyle(
                                        color: Color(0xFFBA1A1A),
                                      ),
                                    ),
                                  ),
                                if (_collectorMessage != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      _collectorMessage!,
                                      style: const TextStyle(
                                        color: Color(0xFFBA1A1A),
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 8),
                                for (final collector
                                    in widget.eligibleCollectors)
                                  if (collector.id != _principalCollectorId)
                                    CheckboxListTile(
                                      contentPadding: EdgeInsets.zero,
                                      value: _secondaryCollectorIds.contains(
                                        collector.id,
                                      ),
                                      title: Text(collector.fullName),
                                      subtitle: const Text(
                                        'Recolector secundario',
                                      ),
                                      onChanged:
                                          _secondaryCollectorIds.contains(
                                                collector.id,
                                              ) ||
                                              _assignedCollectorCount <
                                                  _requiredCollectorCount
                                          ? (selected) => setState(() {
                                              if (selected == true) {
                                                final maxSecondaryCollectors =
                                                    widget
                                                        .maxSecondaryCollectors;
                                                if (maxSecondaryCollectors !=
                                                        null &&
                                                    _secondaryCollectorIds
                                                            .length >=
                                                        maxSecondaryCollectors) {
                                                  _collectorMessage =
                                                      'El máximo de recolectores de la campaña ya está cubierto.';
                                                  return;
                                                }
                                                _secondaryCollectorIds.add(
                                                  collector.id,
                                                );
                                              } else {
                                                _secondaryCollectorIds.remove(
                                                  collector.id,
                                                );
                                              }
                                              _collectorMessage = null;
                                            })
                                          : null,
                                      controlAffinity:
                                          ListTileControlAffinity.leading,
                                    ),
                              ],
                              const SizedBox(height: 16),
                              Card(
                                color: const Color(0xFFF2F4F7),
                                child: ListTile(
                                  leading: const Icon(Icons.schedule_outlined),
                                  title: const Text(
                                    'Horario de la campaña',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(_scheduleLabel),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _confirming
                        ? () => setState(() => _confirming = false)
                        : () => Navigator.of(context).pop(),
                    child: Text(_confirming ? 'Editar datos' : 'Cancelar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: _confirming
                        ? () => Navigator.of(context).pop(
                            CollectionPointDraft(
                              edificioId: selected!.number,
                              nombreEdificio: selected.name,
                              edificio: selected.label,
                              piso: _floorValue,
                              aula: _classroomController.text.trim(),
                              horariosAtencion: List.unmodifiable(
                                widget.inheritedSchedule,
                              ),
                              requiredCollectorCount:
                                  widget.allowCollectorAssignment ||
                                      _hasSavedRequiredCollectorCount
                                  ? _requiredCollectorCount
                                  : null,
                              principalCollectorId: _principalCollectorId ?? '',
                              secondaryCollectorIds: List<String>.unmodifiable(
                                _secondaryCollectorIds,
                              ),
                            ),
                          )
                        : selected == null
                        ? null
                        : _continueToConfirmation,
                    child: Text(_confirming ? 'Confirmar' : 'Continuar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _confirmation(EpnCampusBuilding building) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Verifica los datos antes de guardar el punto en esta campaña.',
          style: TextStyle(color: Color(0xFF566575)),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.apartment_outlined),
                title: Text(building.name),
                subtitle: Text('Edificio N.º ${building.number}'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.stairs_outlined),
                title: const Text('Piso'),
                subtitle: Text(_floorValue),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.meeting_room_outlined),
                title: const Text('Aula'),
                subtitle: Text(_classroomController.text.trim()),
              ),
              const Divider(height: 1),
              if (widget.allowCollectorAssignment) ...[
                ListTile(
                  leading: const Icon(Icons.groups_outlined),
                  title: const Text('Recolectores requeridos'),
                  subtitle: Text(
                    '$_requiredCollectorCount '
                    '($_assignedCollectorCount asignados)',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.star_outline),
                  title: const Text('Recolector principal'),
                  subtitle: Text(_collectorName(_principalCollectorId)),
                ),
                ListTile(
                  leading: const Icon(Icons.people_outline),
                  title: const Text('Recolectores secundarios'),
                  subtitle: Text(
                    _secondaryCollectorIds.isEmpty
                        ? 'Sin secundarios'
                        : _secondaryCollectorIds.map(_collectorName).join(', '),
                  ),
                ),
              ],
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.schedule_outlined),
                title: const Text('Horario de la campaña'),
                subtitle: Text(_scheduleLabel),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _collectorName(String? id) {
    if (id == null || id.isEmpty) return 'Sin seleccionar';
    for (final collector in widget.eligibleCollectors) {
      if (collector.id == id) return collector.fullName;
    }
    return 'Recolector no disponible';
  }
}
