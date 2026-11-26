import 'dart:convert';

import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/qr_scan/domain/entities/scanned_donation.dart';

class ScannedDonationModel extends ScannedDonation {
  const ScannedDonationModel({
    required super.id,
    super.tipo,
    super.categoria,
    super.descripcion,
    super.nombreBien,
    super.imagenUrl,
    super.cantidad,
    super.monto,
    super.moneda,
    super.metodoPago,
    super.direccionEntrega,
    super.telefonoContacto,
    super.estadoRaw,
    super.campanaId,
    super.campanaNombre,
    super.donanteNombre,
    super.donanteEmail,
    super.donanteTelefono,
    super.recolectorNombre,
    super.recolectorTelefono,
    super.recolectoresRelacionados,
    super.evidencias,
    super.motivoDevolucion,
    super.receptorNombre,
    super.receptorIdentificacion,
    super.receptorInstitucion,
    super.receptorTelefono,
    super.receptorCargo,
    super.descripcionEntrega,
    super.fechaEntrega,
    super.puntoId,
    super.puntoNombre,
    super.edificioId,
    super.nombreEdificio,
    super.edificio,
    super.piso,
    super.aula,
    super.hasPickupPoint,
    super.latitudPunto,
    super.longitudPunto,
    super.campos,
    super.historial,
    super.latitudRecolector,
    super.longitudRecolector,
    super.gpsActivo,
    super.gpsActualizadoEn,
    super.createdAt,
    super.updatedAt,
  });

  factory ScannedDonationModel.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic> envelope = const {},
  }) {
    final campana = json['campana'];
    final campaignId = campana is Map
        ? _str(campana['_id'] ?? campana['id'])
        : _str(
            campana ??
                json['campanaId'] ??
                json['campaignId'] ??
                json['campania_id'],
          );
    final donante = json['donante'];
    final metadata = _jsonMap(json['metadata']);
    final punto = _tracePickupPoint(json, envelope);
    final pickupCoordinates = _coordinates(punto);
    final dynamicFields = _dynamicFields(
      json['camposSnapshot'],
      metadata['campos'],
    );
    final pointReference = json['puntoRecoleccionRef'];
    final hasPickupPoint = punto != null || _str(pointReference).isNotEmpty;
    final assignedCollectors =
        json['recolectoresAsignados'] ??
        json['recolectores'] ??
        punto?['recolectores'] ??
        envelope['recolectoresAsignadosAlPunto'] ??
        envelope['recolectoresAsignados'];
    final recolector = _firstCollector([
      json['recolectorResponsable'],
      json['responsable'],
      json['assignedCollector'],
      json['recolector'],
      envelope['recolectorResponsable'],
      envelope['responsableVigente'],
      envelope['responsable'],
      _responsibleFromList(assignedCollectors),
    ]);
    final location = _locationMap([
      json['ubicacionRecolector'],
      json['ubicacionGPS'],
      json['gps'],
      json['ubicacion'],
      recolector?['ubicacionGPS'],
      recolector?['ubicacionGps'],
      recolector?['ubicacion'],
      recolector?['location'],
      envelope['ubicacionRecolector'],
      envelope['ubicacionResponsable'],
      json['ubicacionResponsable'],
      envelope['ubicacionGPS'],
      envelope['gps'],
    ]);
    final collectors = _relatedCollectors(assignedCollectors, recolector);
    final delivery = _latestDelivery([
      json['entregas'],
      json['entrega'],
      json['registroEntrega'],
      envelope['entregas'],
      envelope['entrega'],
      envelope['registroEntrega'],
    ]);
    final recipient = _firstMap([
      delivery?['receptor'],
      delivery?['destinatario'],
      delivery?['beneficiario'],
    ]);
    final recipientName = [
      _str(
        delivery?['nombresReceptor'] ??
            delivery?['nombreReceptor'] ??
            delivery?['receptorNombre'] ??
            delivery?['recibeNombre'],
      ),
      _str(delivery?['apellidosReceptor'] ?? delivery?['apellidoReceptor']),
    ].where((part) => part.isNotEmpty).join(' ');
    final receiverValue = delivery?['receptor'];
    final recipientNameValue = recipientName.isNotEmpty
        ? recipientName
        : receiverValue is String && receiverValue.trim().isNotEmpty
        ? receiverValue.trim()
        : _person(recipient);
    final rawHistory =
        json['historial'] ??
        json['historialEstados'] ??
        json['historialCambios'] ??
        json['trazabilidad'] ??
        json['movimientos'] ??
        json['eventos'] ??
        envelope['historial'] ??
        envelope['historialEstados'] ??
        envelope['historialCambios'] ??
        envelope['trazabilidad'] ??
        envelope['movimientos'] ??
        envelope['eventos'];
    final evidences = _evidences(
      [
        (json['evidencias'], ''),
        (json['evidences'], ''),
        (json['evidenciasRecoleccion'], 'recepcion'),
        (json['evidenciasRecepcion'], 'recepcion'),
        (json['fotosRecoleccion'], 'recepcion'),
        (json['fotografiasRecolectadas'], 'recepcion'),
        (json['recepcion'], 'recepcion'),
        (envelope['evidencias'], ''),
        (envelope['evidences'], ''),
        (envelope['evidenciasRecoleccion'], 'recepcion'),
        (envelope['evidenciasRecepcion'], 'recepcion'),
        (envelope['fotosRecoleccion'], 'recepcion'),
        (envelope['fotografiasRecolectadas'], 'recepcion'),
      ],
      delivery: delivery,
      statusHistory: rawHistory,
    );
    final history = _history(
      rawHistory,
      collectorHistory:
          json['historialRecolectores'] ??
          json['collectorHistory'] ??
          json['historialAsignaciones'] ??
          envelope['historialRecolectores'] ??
          envelope['collectorHistory'] ??
          envelope['historialAsignaciones'],
      evidences: evidences,
      deliveredBy: _person(recolector),
      deliveredAt: _firstDate([
        delivery?['fechaEntrega'],
        delivery?['fecha'],
        delivery?['createdAt'],
      ]),
    );
    final gpsActive =
        _gpsActive(location) ??
        _gpsActive({'active': json['gpsActivo'] ?? envelope['gpsActivo']});
    final gpsCoordinates = _coordinates(location);

    return ScannedDonationModel(
      id: _str(json['_id'] ?? json['id']),
      tipo: _str(json['tipo']).toLowerCase(),
      categoria: _category(json['categoria']),
      descripcion: _str(json['descripcion']),
      nombreBien: _str(json['nombreBien'] ?? json['nombre']),
      imagenUrl: _image(json['imagenUrl'] ?? json['imagen']),
      cantidad: _cantidad(metadata),
      monto: _num(json['monto']),
      moneda: _str(json['moneda']).isEmpty
          ? 'usd'
          : _str(json['moneda']).toLowerCase(),
      metodoPago: _str(json['metodoPago']).toLowerCase(),
      direccionEntrega: _str(json['direccionEntrega']),
      telefonoContacto: _str(json['telefonoContacto']),
      estadoRaw: _str(json['estado']).toLowerCase(),
      campanaId: campaignId,
      campanaNombre: campana is Map
          ? _str(campana['nombre'] ?? campana['titulo'] ?? campana['title'])
          : '',
      donanteNombre: donante is Map
          ? _person(donante)
          : _person(json['donanteExterno']),
      donanteEmail: donante is Map ? _str(donante['email']) : '',
      donanteTelefono: donante is Map ? _str(donante['telefono']) : '',
      recolectorNombre: _person(recolector),
      recolectorTelefono: _str(recolector?['telefono']),
      recolectoresRelacionados: collectors,
      evidencias: evidences,
      motivoDevolucion: _str(json['motivoDevolucion']),
      receptorNombre: recipientNameValue,
      receptorIdentificacion: _str(
        delivery?['recibeIdentificacion'] ??
            delivery?['identificacionReceptor'] ??
            delivery?['cedulaReceptor'] ??
            delivery?['documentoReceptor'] ??
            recipient?['recibeIdentificacion'] ??
            recipient?['identificacion'] ??
            recipient?['cedula'] ??
            recipient?['documento'],
      ),
      receptorInstitucion: _str(
        delivery?['recibeInstitucion'] ??
            recipient?['recibeInstitucion'] ??
            recipient?['institucion'],
      ),
      receptorTelefono: _str(
        delivery?['telefonoReceptor'] ??
            delivery?['receptorTelefono'] ??
            recipient?['telefono'],
      ),
      receptorCargo: _str(
        delivery?['cargoReceptor'] ??
            delivery?['receptorCargo'] ??
            recipient?['cargo'],
      ),
      descripcionEntrega: _str(
        delivery?['descripcionBienes'] ??
            delivery?['descripcion'] ??
            delivery?['observaciones'],
      ),
      fechaEntrega: _date(
        delivery?['fecha'] ??
            delivery?['fechaEntrega'] ??
            delivery?['createdAt'],
      ),
      puntoId: _str(punto?['_id'] ?? punto?['id'] ?? pointReference),
      puntoNombre: _str(punto?['nombre'] ?? punto?['pointName']),
      edificioId: _str(punto?['edificioId'] ?? punto?['buildingId']),
      nombreEdificio: _str(punto?['nombreEdificio'] ?? punto?['buildingName']),
      edificio: _str(punto?['edificio'] ?? punto?['building']),
      piso: _str(punto?['piso'] ?? punto?['floor'] ?? punto?['numeroPiso']),
      aula: _str(punto?['aula'] ?? punto?['classroom'] ?? punto?['numeroAula']),
      hasPickupPoint: hasPickupPoint,
      latitudPunto: pickupCoordinates?.$1,
      longitudPunto: pickupCoordinates?.$2,
      campos: dynamicFields,
      historial: history,
      latitudRecolector: gpsCoordinates?.$1,
      longitudRecolector: gpsCoordinates?.$2,
      gpsActivo: gpsActive,
      gpsActualizadoEn: _date(
        location?['updatedAt'] ??
            location?['actualizadoEn'] ??
            location?['timestamp'] ??
            json['gpsActualizadoEn'] ??
            envelope['gpsActualizadoEn'],
      ),
      createdAt: _date(json['createdAt']),
      updatedAt: _date(json['updatedAt']),
    );
  }

  static Map<String, dynamic>? _firstMap(List<dynamic> values) {
    for (final value in values) {
      if (value is Map) return Map<String, dynamic>.from(value);
    }
    return null;
  }

  static Map<String, dynamic> _jsonMap(dynamic value) {
    if (value == null || value == '') return const {};
    if (value is String) {
      value = jsonDecode(value);
    }
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException(
      'Los datos dinámicos de la donación no son un objeto.',
    );
  }

  static Map<String, dynamic>? _tracePickupPoint(
    Map<String, dynamic> donation,
    Map<String, dynamic> envelope,
  ) {
    final point = _firstMap([
      envelope['puntoRecoleccion'],
      envelope['punto'],
      envelope['collectionPoint'],
      donation['punto'],
      donation['collectionPoint'],
    ]);
    if (point != null) return point;

    final legacyPoint = _firstMap([donation['puntoRecoleccion']]);
    if (legacyPoint != null &&
        const [
          'nombre',
          'pointName',
          'edificioId',
          'buildingId',
          'nombreEdificio',
          'buildingName',
          'edificio',
          'building',
          'piso',
          'floor',
          'aula',
          'classroom',
        ].any(legacyPoint.containsKey)) {
      return legacyPoint;
    }

    if (const [
      'edificio',
      'building',
      'edificioId',
      'nombreEdificio',
      'piso',
      'aula',
    ].any(donation.containsKey)) {
      return donation;
    }
    return null;
  }

  static List<ScannedDynamicField> _dynamicFields(
    dynamic snapshot,
    dynamic metadataFields,
  ) {
    final fields = <String, ScannedDynamicField>{};
    final legacyFields = _jsonMap(metadataFields);

    void addSnapshot(dynamic value) {
      if (value is! Map) return;
      final field = Map<String, dynamic>.from(value);
      final key = _str(
        field['key'] ?? field['clave'] ?? field['name'] ?? field['label'],
      );
      if (key.isEmpty) return;
      final label = _str(field['label'] ?? field['etiqueta']);
      fields[key] = ScannedDynamicField(
        key: key,
        label: label.isEmpty ? key : label,
        type: _str(field['type'] ?? field['tipo']),
        value: field['value'] ?? field['valor'] ?? legacyFields[key],
        options: _fieldOptions(field['options'] ?? field['opciones']),
      );
    }

    if (snapshot is List) {
      for (final item in snapshot) {
        addSnapshot(item);
      }
    } else {
      addSnapshot(snapshot);
    }

    for (final entry in legacyFields.entries) {
      fields.putIfAbsent(
        entry.key,
        () => ScannedDynamicField(
          key: entry.key,
          label: entry.key,
          type: '',
          value: entry.value,
        ),
      );
    }
    return fields.values.toList(growable: false);
  }

  static Map<String, String> _fieldOptions(dynamic value) {
    if (value is! List) return const {};
    final options = <String, String>{};
    for (final item in value) {
      if (item is! Map) continue;
      final option = Map<String, dynamic>.from(item);
      final optionValue = _str(option['value'] ?? option['clave']);
      final label = _str(option['label'] ?? option['etiqueta']);
      if (optionValue.isNotEmpty && label.isNotEmpty) {
        options[optionValue] = label;
      }
    }
    return options;
  }

  static Map<String, dynamic>? _firstCollector(List<dynamic> values) {
    for (final value in values) {
      if (value is Map) return Map<String, dynamic>.from(value);
      if (value is String && value.trim().isNotEmpty) {
        return {'id': value.trim()};
      }
    }
    return null;
  }

  static Map<String, dynamic>? _locationMap(List<dynamic> values) {
    final location = _firstMap(values);
    if (location == null) return null;
    final coordinates = _firstMap([
      location['coordinates'],
      location['coordenadas'],
    ]);
    if (coordinates == null) return location;
    return {...location, ...coordinates};
  }

  static Map<String, dynamic>? _responsibleFromList(dynamic value) {
    if (value is! List) return null;
    for (final item in value) {
      if (item is Map &&
          (item['responsable'] == true ||
              item['isResponsible'] == true ||
              item['principal'] == true)) {
        return Map<String, dynamic>.from(item);
      }
    }
    return null;
  }

  static String _str(dynamic v) => v == null ? '' : v.toString().trim();

  static String _category(dynamic value) {
    if (value is Map) return _str(value['nombre'] ?? value['name']);
    return _str(value);
  }

  static String _image(dynamic value) {
    if (value is Map) {
      return _str(
        value['secure_url'] ??
            value['url'] ??
            value['imagenUrl'] ??
            value['imageUrl'] ??
            value['path'] ??
            value['archivo'] ??
            value['location'],
      );
    }
    return _str(value);
  }

  static String _person(dynamic v) {
    if (v is! Map) return '';
    final first = _str(v['nombre'] ?? v['nombres'] ?? v['firstName']);
    final last = _str(v['apellido'] ?? v['apellidos'] ?? v['lastName']);
    final name = '$first $last'.trim();
    return name.isNotEmpty
        ? name
        : _str(v['nombreCompleto'] ?? v['fullName'] ?? v['name']);
  }

  static List<ScannedCollector> _relatedCollectors(
    dynamic value,
    Map<String, dynamic>? responsible,
  ) {
    final collectors = <ScannedCollector>[];
    if (value is List) {
      for (final item in value) {
        if (item is Map) {
          final collector = Map<String, dynamic>.from(item);
          collectors.add(
            ScannedCollector(
              id: _str(collector['_id'] ?? collector['id']),
              name: _person(collector),
              phone: _str(collector['telefono']),
            ),
          );
        } else if (item is String && item.trim().isNotEmpty) {
          collectors.add(ScannedCollector(id: item.trim()));
        }
      }
    }
    if (responsible != null) {
      final primary = ScannedCollector(
        id: _str(responsible['_id'] ?? responsible['id']),
        name: _person(responsible),
        phone: _str(responsible['telefono']),
      );
      if (!collectors.any((collector) => collector.id == primary.id)) {
        collectors.insert(0, primary);
      }
    }
    return collectors;
  }

  static List<ScannedTraceRecord> _history(
    dynamic value, {
    dynamic collectorHistory,
    required List<DonationEvidence> evidences,
    required String deliveredBy,
    required DateTime? deliveredAt,
  }) {
    final records = <ScannedTraceRecord>[];
    if (value is List) {
      for (final item in value) {
        if (item is! Map) continue;
        final entry = Map<String, dynamic>.from(item);
        final status = _str(
          entry['estado'] ??
              entry['status'] ??
              entry['estadoNuevo'] ??
              entry['nuevoEstado'] ??
              entry['accion'] ??
              entry['titulo'],
        );
        final actor = _firstMap([
          entry['responsableDetalle'],
          entry['responsable'],
          entry['usuario'],
          entry['actor'],
          entry['recolector'],
        ]);
        final statusIsDelivered =
            donationStatusFromString(status) == DonationStatus.delivered;
        final responsible = statusIsDelivered && deliveredBy.isNotEmpty
            ? deliveredBy
            : _person(actor).isNotEmpty
            ? _person(actor)
            : _str(
                entry['responsableNombre'] ??
                    entry['actorNombre'] ??
                    (statusIsDelivered ? deliveredBy : ''),
              );
        records.add(
          ScannedTraceRecord(
            status: status,
            changedAt: statusIsDelivered && deliveredAt != null
                ? deliveredAt
                : _firstDate([
                    entry['timestamp'],
                    entry['createdAt'],
                    entry['fechaHora'],
                    entry['fecha'],
                  ]),
            responsible: responsible,
            observation: _str(
              entry['observacion'] ??
                  entry['comentario'] ??
                  entry['detalle'] ??
                  entry['nota'],
            ),
          ),
        );
      }
    }

    if (collectorHistory is List) {
      for (final item in collectorHistory) {
        if (item is! Map) continue;
        final entry = Map<String, dynamic>.from(item);
        final previousCollector = _firstMap([
          entry['recolectorAnterior'],
          entry['previousCollector'],
          entry['responsableAnterior'],
          entry['fromCollector'],
        ]);
        final newCollector = _firstMap([
          entry['recolectorNuevo'],
          entry['nuevoRecolector'],
          entry['newCollector'],
          entry['responsableNuevo'],
          entry['toCollector'],
        ]);
        final previousName = _person(previousCollector).isNotEmpty
            ? _person(previousCollector)
            : _str(
                entry['recolectorAnteriorNombre'] ??
                    entry['previousCollectorName'],
              );
        final newName = _person(newCollector).isNotEmpty
            ? _person(newCollector)
            : _str(entry['recolectorNuevoNombre'] ?? entry['newCollectorName']);
        final administrator = _firstMap([
          entry['administrador'],
          entry['changedBy'],
        ]);
        final details = <String>[
          if (previousName.isNotEmpty || newName.isNotEmpty)
            '${previousName.isEmpty ? 'No informado' : previousName}'
                ' → '
                '${newName.isEmpty ? 'No informado' : newName}',
          if (_person(administrator).isNotEmpty)
            'Reasignado por: ${_person(administrator)}'
          else if (_str(entry['administradorNombre']).isNotEmpty)
            'Reasignado por: ${_str(entry['administradorNombre'])}',
          if (_str(entry['motivo'] ?? entry['reason']).isNotEmpty)
            _str(entry['motivo'] ?? entry['reason']),
        ];
        records.add(
          ScannedTraceRecord(
            kind: 'collector',
            status: 'Recolector reasignado',
            changedAt: _firstDate([
              entry['timestamp'],
              entry['createdAt'],
              entry['fechaHora'],
              entry['fecha'],
            ]),
            observation: details.join('\n'),
          ),
        );
      }
    }

    for (final evidence in evidences) {
      final status = 'Evidencia de ${evidence.stage}';
      final existingIndex = evidence.registeredAt == null
          ? -1
          : records.indexWhere(
              (record) =>
                  record.kind == 'evidence' &&
                  record.status.trim().toLowerCase() ==
                      status.trim().toLowerCase() &&
                  _sameEvidenceMinute(record.changedAt, evidence.registeredAt),
            );
      if (existingIndex < 0) {
        records.add(
          ScannedTraceRecord(
            kind: 'evidence',
            status: status,
            changedAt: evidence.registeredAt,
            responsible: evidence.collectorName,
            imageUrl: evidence.imageUrl,
            imageUrls: evidence.imageUrl.isEmpty
                ? const []
                : [evidence.imageUrl],
          ),
        );
        continue;
      }

      final existing = records[existingIndex];
      final imageUrls = {
        ...existing.imageUrls,
        if (existing.imageUrl.isNotEmpty) existing.imageUrl,
        if (evidence.imageUrl.isNotEmpty) evidence.imageUrl,
      }.toList(growable: false);
      records[existingIndex] = ScannedTraceRecord(
        kind: existing.kind,
        status: existing.status,
        changedAt: existing.changedAt,
        responsible: existing.responsible.isNotEmpty
            ? existing.responsible
            : evidence.collectorName,
        imageUrl: imageUrls.isEmpty ? '' : imageUrls.first,
        imageUrls: imageUrls,
      );
    }

    final allHaveDates = records.every((record) => record.changedAt != null);
    if (allHaveDates) {
      final indexedRecords = records.asMap().entries.toList();
      indexedRecords.sort((a, b) {
        final byDate = a.value.changedAt!.compareTo(b.value.changedAt!);
        if (byDate != 0) return byDate;
        final byStage = _historyTieOrder(
          a.value,
        ).compareTo(_historyTieOrder(b.value));
        if (byStage != 0) return byStage;
        return a.key.compareTo(b.key);
      });
      records
        ..clear()
        ..addAll(indexedRecords.map((record) => record.value));
    } else {
      final statuses =
          records.where((record) => record.kind == 'status').toList()..sort((
            a,
            b,
          ) {
            final byStatus = donationStatusFromString(a.status).chronologyOrder
                .compareTo(donationStatusFromString(b.status).chronologyOrder);
            if (byStatus != 0) return byStatus;
            final aDate = a.changedAt;
            final bDate = b.changedAt;
            if (aDate != null && bDate != null) {
              return aDate.compareTo(bDate);
            }
            return 0;
          });
      final otherEvents =
          records.where((record) => record.kind != 'status').toList()
            ..sort((a, b) {
              final aDate = a.changedAt;
              final bDate = b.changedAt;
              if (aDate != null && bDate != null) {
                return aDate.compareTo(bDate);
              }
              if (aDate != null) return -1;
              if (bDate != null) return 1;
              return 0;
            });
      final eventsByStatusIndex = <int, List<ScannedTraceRecord>>{};
      for (final event in otherEvents) {
        final eventDate = event.changedAt;
        final nextStatusIndex = eventDate == null
            ? -1
            : statuses.indexWhere(
                (status) =>
                    status.changedAt != null &&
                    !status.changedAt!.isBefore(eventDate),
              );
        final insertionIndex = nextStatusIndex < 0
            ? statuses.length
            : nextStatusIndex;
        eventsByStatusIndex.putIfAbsent(insertionIndex, () => []).add(event);
      }

      records.clear();
      for (var index = 0; index <= statuses.length; index++) {
        records.addAll(eventsByStatusIndex[index] ?? const []);
        if (index < statuses.length) records.add(statuses[index]);
      }
    }

    final collectionEvidence = records
        .where(
          (record) =>
              record.kind == 'evidence' && _isCollectionEvidence(record.status),
        )
        .toList();
    if (collectionEvidence.isNotEmpty) {
      records.removeWhere(
        (record) =>
            record.kind == 'evidence' && _isCollectionEvidence(record.status),
      );
      final collectedIndex = records.lastIndexWhere(
        (record) =>
            record.kind == 'status' &&
            donationStatusFromString(record.status) == DonationStatus.collected,
      );
      if (collectedIndex >= 0) {
        records.insertAll(collectedIndex + 1, collectionEvidence);
      } else {
        records.addAll(collectionEvidence);
      }
    }
    return records;
  }

  static bool _isCollectionEvidence(String status) {
    final stage = status
        .replaceFirst('Evidencia de ', '')
        .trim()
        .toLowerCase()
        .replaceAll('ó', 'o')
        .replaceAll('_', '')
        .replaceAll('-', '');
    return const {'recepcion', 'reception', 'recolectada'}.contains(stage);
  }

  static DateTime? _firstDate(Iterable<dynamic> values) {
    for (final value in values) {
      final date = _date(value);
      if (date != null) return date;
    }
    return null;
  }

  static int _historyTieOrder(ScannedTraceRecord record) {
    if (record.kind == 'status') {
      return donationStatusFromString(record.status).chronologyOrder * 10;
    }
    if (record.kind == 'collector') {
      return DonationStatus.delivered.chronologyOrder * 10 - 1;
    }
    return DonationStatus.unknown.chronologyOrder * 10;
  }

  static bool _sameEvidenceMinute(DateTime? first, DateTime? second) {
    if (first == null || second == null) return false;
    final firstLocal = first.toLocal();
    final secondLocal = second.toLocal();
    return firstLocal.year == secondLocal.year &&
        firstLocal.month == secondLocal.month &&
        firstLocal.day == secondLocal.day &&
        firstLocal.hour == secondLocal.hour &&
        firstLocal.minute == secondLocal.minute;
  }

  static Map<String, dynamic>? _latestDelivery(List<dynamic> sources) {
    for (final source in sources) {
      if (source is List) {
        for (final item in source.reversed) {
          if (item is Map) return Map<String, dynamic>.from(item);
        }
      }
      if (source is Map) {
        final nested =
            source['entrega'] ??
            source['registroEntrega'] ??
            source['delivery'];
        if (nested is Map) return Map<String, dynamic>.from(nested);
        if (source.isNotEmpty) return Map<String, dynamic>.from(source);
      }
    }
    return null;
  }

  static List<DonationEvidence> _evidences(
    List<(dynamic, String)> sources, {
    Map<String, dynamic>? delivery,
    dynamic statusHistory,
  }) {
    final rawItems = <(Map<String, dynamic>, String)>[];
    void addEvidenceSource(dynamic source, String stage) {
      if (source is List) {
        for (final item in source) {
          addEvidenceSource(item, stage);
        }
      } else if (source is Map) {
        final item = Map<String, dynamic>.from(source);
        final nestedEvidence =
            item['evidencias'] ??
            item['evidences'] ??
            item['fotos'] ??
            item['imagenes'] ??
            item['fotografias'] ??
            item['foto'] ??
            item['fotografia'];
        if (nestedEvidence != null &&
            !item.keys.any(
              (key) => const {
                'imagenUrl',
                'imagen',
                'imageUrl',
                'image',
                'url',
                'secure_url',
                'path',
              }.contains(key),
            )) {
          addEvidenceSource(nestedEvidence, stage);
          return;
        }
        rawItems.add((item, stage));
      } else if (source is String && source.trim().isNotEmpty) {
        rawItems.add(({'imagenUrl': source.trim()}, stage));
      }
    }

    for (final (source, stage) in sources) {
      addEvidenceSource(source, stage);
    }
    final deliveryItems = delivery?['evidencias'] ?? delivery?['evidences'];
    addEvidenceSource(deliveryItems, 'entrega');
    if (delivery != null &&
        [
          delivery['imagenUrl'],
          delivery['imagen'],
          delivery['imageUrl'],
          delivery['image'],
          delivery['url'],
          delivery['evidencia'],
        ].any((image) => image != null)) {
      addEvidenceSource(delivery, 'entrega');
    }
    if (statusHistory is List) {
      for (final rawEvent in statusHistory.whereType<Map>()) {
        final event = Map<String, dynamic>.from(rawEvent);
        final stage = _str(event['etapa'] ?? event['stage']).isNotEmpty
            ? _str(event['etapa'] ?? event['stage'])
            : _str(event['estado'] ?? event['status']);
        final eventEvidence =
            event['evidencias'] ??
            event['evidences'] ??
            event['fotos'] ??
            event['imagenes'] ??
            event['fotografias'] ??
            event['evidencia'] ??
            event['foto'] ??
            event['fotoUrl'] ??
            event['evidenciaUrl'] ??
            event['imagenUrl'] ??
            event['imageUrl'] ??
            event['url'];
        addEvidenceSource(eventEvidence, stage);
      }
    }
    final seen = <String>{};
    final evidences = <DonationEvidence>[];
    for (final (item, defaultStage) in rawItems) {
      final url = _image(
        item['imagenUrl'] ??
            item['imagen'] ??
            item['imageUrl'] ??
            item['image'] ??
            item['url'] ??
            item['secure_url'] ??
            item['path'] ??
            item['archivo'],
      );
      if (url.isEmpty || !seen.add(url)) continue;
      final collector = _firstMap([
        item['recolectorId'],
        item['recolector'],
        item['registradoPor'],
        item['collector'],
      ]);
      evidences.add(
        DonationEvidence(
          id: _str(item['_id'] ?? item['id']),
          collectorId: _str(
            collector?['_id'] ?? collector?['id'] ?? item['collectorId'],
          ),
          collectorName: _person(collector),
          stage: _str(
            item['etapa'] ?? item['stage'] ?? defaultStage,
          ).toLowerCase(),
          imageUrl: url,
          registeredAt: _date(
            item['createdAt'] ??
                item['registradoEn'] ??
                item['fecha'] ??
                item['uploadedAt'],
          ),
        ),
      );
    }
    return evidences;
  }

  static (double, double)? _coordinates(Map<String, dynamic>? value) {
    if (value == null) return null;
    final rawLatitude = value['latitude'] ?? value['latitud'] ?? value['lat'];
    final rawLongitude =
        value['longitude'] ?? value['longitud'] ?? value['lng'] ?? value['lon'];
    final latitude = _double(rawLatitude);
    final longitude = _double(rawLongitude);
    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return null;
    }
    return (latitude, longitude);
  }

  static double? _double(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  static bool? _gpsActive(Map<String, dynamic>? location) {
    if (location == null) return null;
    final active = location['activa'] ?? location['active'];
    if (active is bool) return active;
    final state = _str(location['estado'] ?? location['status']).toLowerCase();
    if (const {'activo', 'active', 'encendido'}.contains(state)) return true;
    if (const {
      'inactivo',
      'inactive',
      'apagado',
      'desactualizado',
      'stale',
    }.contains(state)) {
      return false;
    }
    return null;
  }

  static num? _num(dynamic v) {
    if (v is num) return v;
    if (v is String) return num.tryParse(v.trim());
    return null;
  }

  static int? _cantidad(dynamic metadata) {
    if (metadata is! Map) return null;
    final value = metadata['cantidad'];
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static DateTime? _date(dynamic v) {
    if (v is DateTime) return v.toLocal();
    if (v is! String || v.trim().isEmpty) return null;
    return DateTime.tryParse(v.trim())?.toLocal();
  }
}
