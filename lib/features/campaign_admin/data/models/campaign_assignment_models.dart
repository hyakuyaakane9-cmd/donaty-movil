class AssignedCollector {
  final String id;
  final String nombre;
  final String apellido;
  final String email;
  final String telefono;
  final String pointRole;
  final String direccion;
  final bool? activo;
  final bool? aprobado;
  final bool? correoConfirmado;

  const AssignedCollector({
    required this.id,
    required this.nombre,
    required this.apellido,
    this.email = '',
    this.telefono = '',
    this.pointRole = '',
    this.direccion = '',
    this.activo,
    this.aprobado,
    this.correoConfirmado,
  });

  String get fullName => '$nombre $apellido'.trim();

  factory AssignedCollector.fromJson(Map<dynamic, dynamic> json) {
    final nestedCollector =
        json['recolector'] ?? json['usuario'] ?? json['user'];
    final collector = nestedCollector is Map ? nestedCollector : json;
    return AssignedCollector(
      id:
          (collector['_id'] ??
                  collector['id'] ??
                  json['_id'] ??
                  json['id'] ??
                  json['recolectorId'] ??
                  (nestedCollector is String ? nestedCollector : null) ??
                  '')
              .toString(),
      nombre:
          (collector['nombre'] ??
                  collector['nombres'] ??
                  collector['name'] ??
                  '')
              .toString(),
      apellido:
          (collector['apellido'] ??
                  collector['apellidos'] ??
                  collector['lastName'] ??
                  '')
              .toString(),
      email: (collector['email'] ?? '').toString(),
      telefono: (collector['telefono'] ?? '').toString(),
      pointRole: (json['rolPunto'] ?? json['rol'] ?? json['role'] ?? '')
          .toString()
          .trim()
          .toLowerCase(),
      direccion: (collector['direccion'] ?? '').toString(),
      activo: collector['status'] is bool
          ? collector['status'] as bool
          : collector['activo'] is bool
          ? collector['activo'] as bool
          : null,
      aprobado: collector['aprobado'] is bool
          ? collector['aprobado'] as bool
          : null,
      correoConfirmado: collector['confirmEmail'] is bool
          ? collector['confirmEmail'] as bool
          : null,
    );
  }
}

class CampaignPointAssignment {
  final String pointId;
  final String pointName;
  final List<AssignedCollector> collectors;
  final String principalCollectorId;

  const CampaignPointAssignment({
    required this.pointId,
    this.pointName = '',
    required this.collectors,
    this.principalCollectorId = '',
  });

  String get resolvedPrincipalCollectorId {
    if (principalCollectorId.isNotEmpty) return principalCollectorId;
    for (final collector in collectors) {
      if (collector.pointRole == 'principal') return collector.id;
    }
    return '';
  }

  List<AssignedCollector> get secondaryCollectors => collectors
      .where((collector) => collector.id != resolvedPrincipalCollectorId)
      .toList();

  AssignedCollector? get principalCollector {
    final principalId = resolvedPrincipalCollectorId;
    for (final collector in collectors) {
      if (collector.id == principalId) return collector;
    }
    return null;
  }

  factory CampaignPointAssignment.fromJson(Map<dynamic, dynamic> json) {
    final rawCollectors = [
      if (json['recolectores'] is List) ...(json['recolectores'] as List),
      if (json['recolectoresSecundarios'] is List)
        ...(json['recolectoresSecundarios'] as List),
    ];
    final rawPrincipal = json['responsableRecolector'];
    final parsedPrincipal = rawPrincipal is Map
        ? AssignedCollector.fromJson(rawPrincipal)
        : null;
    final explicitPrincipalId =
        parsedPrincipal?.id ?? rawPrincipal?.toString() ?? '';
    final parsedCollectors = rawCollectors.map((raw) {
      if (raw is Map) return AssignedCollector.fromJson(raw);
      if (raw != null) {
        return AssignedCollector(id: raw.toString(), nombre: '', apellido: '');
      }
      return null;
    }).whereType<AssignedCollector>();
    final collectorsById = <String, AssignedCollector>{};
    for (final collector in parsedCollectors) {
      if (collector.id.isEmpty) continue;
      final existing = collectorsById[collector.id];
      collectorsById[collector.id] = existing == null
          ? collector
          : AssignedCollector(
              id: collector.id,
              nombre: collector.nombre.isNotEmpty
                  ? collector.nombre
                  : existing.nombre,
              apellido: collector.apellido.isNotEmpty
                  ? collector.apellido
                  : existing.apellido,
              email: collector.email.isNotEmpty
                  ? collector.email
                  : existing.email,
              telefono: collector.telefono.isNotEmpty
                  ? collector.telefono
                  : existing.telefono,
              pointRole: collector.pointRole.isNotEmpty
                  ? collector.pointRole
                  : existing.pointRole,
            );
    }
    final collectors = collectorsById.values.toList();
    final rolePrincipalId = collectors
        .where((collector) => collector.pointRole == 'principal')
        .map((collector) => collector.id)
        .firstWhere((id) => id.isNotEmpty, orElse: () => '');
    final principalId = explicitPrincipalId.isNotEmpty
        ? explicitPrincipalId
        : rolePrincipalId;
    if (principalId.isNotEmpty &&
        !collectors.any((collector) => collector.id == principalId)) {
      collectors.insert(
        0,
        parsedPrincipal ??
            AssignedCollector(id: principalId, nombre: '', apellido: ''),
      );
    }
    return CampaignPointAssignment(
      pointId: (json['id'] ?? json['_id'] ?? '').toString(),
      pointName:
          [
                json['nombrePunto'] ?? json['nombre'],
                json['edificio'] ?? json['nombreEdificio'],
                json['piso'] == null ? null : 'Piso ${json['piso']}',
                json['aula'] == null ? null : 'Aula ${json['aula']}',
              ]
              .whereType<String>()
              .map((value) => value.trim())
              .where((value) => value.isNotEmpty)
              .toSet()
              .join(' / '),
      collectors: collectors,
      principalCollectorId: principalId,
    );
  }
}

class CampaignAssignmentHistory {
  final String collectorId;
  final String collectorName;
  final String previousPointId;
  final String newPointId;
  final String motive;
  final String administratorName;
  final String previousCollectorId;
  final String previousCollectorName;
  final String pointRole;
  final DateTime? date;
  final DateTime? dateEnd;
  final bool current;
  final bool hasCurrentStatus;

  const CampaignAssignmentHistory({
    required this.collectorId,
    required this.collectorName,
    required this.previousPointId,
    required this.newPointId,
    required this.motive,
    required this.administratorName,
    required this.previousCollectorId,
    required this.previousCollectorName,
    required this.pointRole,
    required this.date,
    required this.dateEnd,
    required this.current,
    required this.hasCurrentStatus,
  });

  factory CampaignAssignmentHistory.fromJson(Map<dynamic, dynamic> json) {
    final dateValue = DateTime.tryParse((json['fecha'] ?? '').toString());
    final endValue = DateTime.tryParse((json['fechaFin'] ?? '').toString());
    final currentCollector =
        json['recolectorNuevo'] ??
        json['nuevoRecolector'] ??
        json['recolector'];
    final previousCollector =
        json['recolectorAnterior'] ??
        json['anteriorRecolector'] ??
        json['previousCollector'];
    String idOf(dynamic value) {
      if (value is Map) return (value['_id'] ?? value['id'] ?? '').toString();
      return value?.toString() ?? '';
    }

    final currentCollectorId = idOf(currentCollector).isNotEmpty
        ? idOf(currentCollector)
        : (json['recolectorId'] ?? json['recolectorNuevoId'] ?? '').toString();
    final previousCollectorId = idOf(previousCollector).isNotEmpty
        ? idOf(previousCollector)
        : (json['recolectorAnteriorId'] ?? json['previousCollectorId'] ?? '')
              .toString();
    final currentCollectorName = _fullName(currentCollector).isNotEmpty
        ? _fullName(currentCollector)
        : (json['recolectorNombre'] ??
                  json['recolectorNuevoNombre'] ??
                  json['newCollectorName'] ??
                  '')
              .toString()
              .trim();
    final previousCollectorName = _fullName(previousCollector).isNotEmpty
        ? _fullName(previousCollector)
        : (json['recolectorAnteriorNombre'] ??
                  json['previousCollectorName'] ??
                  '')
              .toString()
              .trim();

    return CampaignAssignmentHistory(
      collectorId: currentCollectorId,
      collectorName: currentCollectorName,
      previousCollectorId: previousCollectorId,
      previousCollectorName: previousCollectorName,
      previousPointId: idOf(json['puntoAnterior']),
      newPointId: idOf(json['puntoNuevo']),
      motive: (json['motivo'] ?? '').toString(),
      administratorName: _fullName(json['administrador']),
      pointRole: (json['rolPunto'] ?? json['rol'] ?? json['role'] ?? '')
          .toString()
          .trim()
          .toLowerCase(),
      date: dateValue?.toLocal(),
      dateEnd: endValue?.toLocal(),
      current: json['vigente'] == true,
      hasCurrentStatus: json['vigente'] is bool,
    );
  }

  static String _fullName(dynamic user) {
    if (user is! Map) return '';
    final first = user['nombre'] ?? user['nombres'] ?? user['name'] ?? '';
    final last =
        user['apellido'] ?? user['apellidos'] ?? user['lastName'] ?? '';
    final fullName = '$first $last'.trim();
    if (fullName.isNotEmpty) return fullName;
    return (user['fullName'] ?? user['nombreCompleto'] ?? '').toString().trim();
  }

  String get actionLabel {
    if (previousCollectorId.isNotEmpty) return 'Sustitución';
    if (newPointId.isEmpty) return 'Retiro de asignación';
    if (previousPointId.isEmpty) return 'Asignación';
    if (previousPointId != newPointId) return 'Reasignación';
    return 'Actualización de asignación';
  }
}

class CampaignAssignmentSnapshot {
  final String campaignId;
  final List<CampaignPointAssignment> points;
  final List<CampaignAssignmentHistory> history;
  final int maxCollectors;
  final int activeCollectors;
  final int availableCollectors;
  final int requiredCollectors;
  final int assignedCollectors;
  final List<String> availableCollectorIds;

  const CampaignAssignmentSnapshot({
    this.campaignId = '',
    required this.points,
    required this.history,
    this.maxCollectors = 0,
    this.activeCollectors = 0,
    this.availableCollectors = 0,
    this.requiredCollectors = 0,
    this.assignedCollectors = 0,
    this.availableCollectorIds = const [],
  });

  bool hasOnlyAssignedCollector(String collectorId) {
    if (collectorId.isEmpty) return false;
    final assignedIds = points
        .expand((point) => point.collectors)
        .map((collector) => collector.id)
        .where((id) => id.isNotEmpty)
        .toSet();
    return assignedIds.length == 1 && assignedIds.contains(collectorId);
  }

  factory CampaignAssignmentSnapshot.fromJson(dynamic response) {
    if (response is! Map) {
      throw const FormatException('Respuesta inválida de asignaciones.');
    }
    final rawPoints = response['puntos'];
    final rawHistory = response['historialAsignaciones'];
    if (rawPoints is! List) {
      throw const FormatException('La respuesta no contiene los puntos.');
    }
    int count(dynamic value) => value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '') ?? 0;
    final rawAvailableIds = response['recolectoresDisponiblesIds'];
    final rawCampaign = response['campanaId'] ?? response['campaignId'];
    return CampaignAssignmentSnapshot(
      campaignId: rawCampaign is Map
          ? (rawCampaign['_id'] ?? rawCampaign['id'] ?? '').toString()
          : rawCampaign?.toString() ?? '',
      maxCollectors: count(response['numeroRecolectores']),
      activeCollectors: count(response['recolectoresActivos']),
      availableCollectors: count(response['recolectoresDisponibles']),
      requiredCollectors: count(response['recolectoresRequeridos']),
      assignedCollectors: count(response['recolectoresAsignados']),
      availableCollectorIds: rawAvailableIds is List
          ? rawAvailableIds.map((id) => id.toString()).toList()
          : const [],
      points: rawPoints
          .whereType<Map>()
          .map(CampaignPointAssignment.fromJson)
          .toList(),
      history: rawHistory is List
          ? rawHistory
                .whereType<Map>()
                .map(CampaignAssignmentHistory.fromJson)
                .toList()
          : const [],
    );
  }
}
