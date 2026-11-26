import 'dart:convert';

import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/entities/classified_product.dart';

class DonationModel extends Donation {
  const DonationModel({
    required super.id,
    super.tipo,
    super.categoria,
    super.categoriaId,
    super.subcategoria,
    super.descripcion,
    super.nombreBien,
    super.imagenUrl,
    super.cantidad,
    super.direccionEntrega,
    super.telefonoContacto,
    super.metodoEntrega,
    super.puntoRecoleccionId,
    super.puntoRecoleccionNombre,
    super.puntoRecoleccionEdificioId,
    super.puntoRecoleccionNombreEdificio,
    super.puntoRecoleccionEdificio,
    super.puntoRecoleccionPiso,
    super.puntoRecoleccionAula,
    super.puntoRecoleccionDireccion,
    super.puntoRecoleccionReferencias,
    super.puntoRecoleccionTelefono,
    super.latitudRecolector,
    super.longitudRecolector,
    super.gpsRecolectorActivo,
    super.gpsRecolectorActualizadoEn,
    super.referenciasEntrega,
    super.direccionAlternativa,
    super.estadoRaw,
    super.campanaId,
    super.campanaNombre,
    super.campanaActiva,
    super.campanaCerrada,
    super.donanteNombre,
    super.donanteApellido,
    super.donanteTelefono,
    super.donanteDireccion,
    super.donanteExterno,
    super.registradoPorRecolectorId,
    super.recolectorId,
    super.recolectorNombre,
    super.recolectorTelefono,
    super.motivoDevolucion,
    super.nombresReceptor,
    super.apellidosReceptor,
    super.identificacionReceptor,
    super.institucionReceptor,
    super.telefonoReceptor,
    super.cargoReceptor,
    super.descripcionBienesEntregados,
    super.fechaEntrega,
    super.evidenciaEntregaUrl,
    super.evidences,
    super.campaignDelivery,
    super.classifiedProducts,
    super.statusHistory,
    super.collectorHistory,
    super.metadata,
    super.createdAt,
    super.updatedAt,
  });

  factory DonationModel.fromJson(Map<String, dynamic> json) {
    final campana =
        json['campana'] ??
        json['campaign'] ??
        json['campanaId'] ??
        json['campaignId'] ??
        json['campania_id'];
    final donante = json['donante'];
    final donanteExterno = json['donanteExterno'];
    final punto = _firstMap([
      json['puntoRecoleccion'],
      json['puntoRecoleccionRef'],
      json['punto'],
      json['collectionPoint'],
    ]);
    final pickupLocation = _metadata(
      punto?['ubicacionRecoleccion'] ?? json['ubicacionRecoleccion'],
    );
    final asignados = json['recolectoresAsignados'] ?? json['recolectores'];
    final recolector = _assignedCollector([
      json['responsableVigente'],
      json['recolectorResponsable'],
      json['responsable'],
      json['assignedCollector'],
      json['recolectorAsignado'],
      json['recolector'],
      _responsibleFromList(asignados),
      punto?['recolectorResponsable'],
      _responsibleFromList(punto?['recolectores']),
    ]);
    final collectorLocation = _firstMap([
      json['ubicacionRecolector'],
      json['ubicacionResponsable'],
      recolector?['ubicacionGPS'],
      recolector?['ubicacionGps'],
      recolector?['location'],
    ]);
    final collectorCoordinates = _firstMap([
      collectorLocation?['coordenadas'],
      collectorLocation?['coordinates'],
      collectorLocation,
    ]);
    final collectorLatitude = _validCoordinate(
      collectorCoordinates?['latitud'] ?? collectorCoordinates?['latitude'],
      min: -90,
      max: 90,
    );
    final collectorLongitude = _validCoordinate(
      collectorCoordinates?['longitud'] ?? collectorCoordinates?['longitude'],
      min: -180,
      max: 180,
    );
    final registradoPorRecolector = json['registradoPorRecolector'];
    final delivery = _latestDelivery([
      json['entregas'],
      json['entrega'],
      json['registroEntrega'],
    ]);
    final deliveryRecipient = _firstMap([
      delivery?['receptor'],
      delivery?['destinatario'],
      delivery?['beneficiario'],
    ]);
    final evidences = _evidences(
      [
        (json['evidencias'], ''),
        (json['evidences'], ''),
        (json['evidenciasRecoleccion'], 'recepcion'),
        (json['evidenciasRecepcion'], 'recepcion'),
        (json['fotosRecoleccion'], 'recepcion'),
        (json['fotografiasRecolectadas'], 'recepcion'),
        (json['recepcion'], 'recepcion'),
      ],
      delivery: delivery,
      statusHistory: json['historialEstados'] ?? json['statusHistory'],
    );
    final rawClassifiedProducts = json['productosClasificados'];
    final statusHistory = _statusHistory(
      json['historialEstados'] ?? json['statusHistory'],
    );
    final collectorHistory = _collectorHistory(
      json['historialRecolectores'] ??
          json['collectorHistory'] ??
          json['historialAsignaciones'],
    );
    final rawCategory = json['categoria'];
    final rawCategoryRef = json['categoriaRef'];
    final campaignData = campana is Map ? campana : null;
    final rawCampaignDelivery =
        campaignData?['entregaGeneral'] ?? json['entregaGeneral'];
    final campaignDeliveryJson =
        json['entregaGeneralCampana'] ??
        (rawCampaignDelivery is Map
            ? {
                'entrega': rawCampaignDelivery,
                if (campaignData != null) 'campana': campaignData,
              }
            : null);
    final campaignHasDelivery =
        campaignData?['entregaGeneralRegistrada'] == true ||
        campaignData?['deliveryRegistered'] == true ||
        json['entregaGeneralRegistrada'] == true ||
        (rawCampaignDelivery is Map &&
            (rawCampaignDelivery['registrada'] == true ||
                rawCampaignDelivery['entregaRegistrada'] == true ||
                rawCampaignDelivery['_id'] != null ||
                rawCampaignDelivery['id'] != null));
    final campaignStatus = _str(
      campaignData?['estado'] ?? campaignData?['status'],
    ).toLowerCase();
    final campaignClosed =
        json['campanaCerrada'] == true ||
        json['cerrada'] == true ||
        campaignData?['cerrada'] == true ||
        campaignData?['closed'] == true ||
        (campaignStatus.contains('final') && campaignHasDelivery);

    // Prioriza los datos externos cuando la persona no tiene cuenta.
    final Map? datosDonante = donanteExterno is Map && donanteExterno.isNotEmpty
        ? donanteExterno
        : donante is Map
        ? donante
        : null;

    final cantidad = _cantidad(json);

    return DonationModel(
      id: _str(json['_id'] ?? json['id']),
      tipo: _str(json['tipo']),
      categoria: rawCategory is Map
          ? _str(rawCategory['nombre'] ?? rawCategory['name'])
          : _str(rawCategory),
      categoriaId: _id(rawCategoryRef).isNotEmpty
          ? _id(rawCategoryRef)
          : rawCategory is Map
          ? _id(rawCategory)
          : '',
      subcategoria: _str(json['subcategoria']),
      descripcion: _str(json['descripcion']),
      nombreBien: _str(json['nombreBien'] ?? json['nombre']),
      imagenUrl: _image(json['imagenUrl'] ?? json['imagen']),
      cantidad: cantidad,
      direccionEntrega: _str(json['direccionEntrega']),
      telefonoContacto: _str(json['telefonoContacto']),
      metodoEntrega: _str(json['metodoEntrega']),
      puntoRecoleccionId: _id(
        punto ??
            json['puntoRecoleccionRef'] ??
            json['puntoRecoleccionId'] ??
            json['puntoId'] ??
            json['punto_id'] ??
            json['collectionPointId'] ??
            json['pointId'],
      ),
      puntoRecoleccionNombre: _str(
        punto?['nombre'] ??
            punto?['nombrePunto'] ??
            punto?['nombreEdificio'] ??
            punto?['edificio'] ??
            punto?['building'],
      ),
      puntoRecoleccionEdificioId: _str(
        punto?['edificioId'] ??
            punto?['buildingId'] ??
            pickupLocation['buildingId'],
      ),
      puntoRecoleccionNombreEdificio: _str(
        punto?['nombreEdificio'] ??
            punto?['buildingName'] ??
            pickupLocation['buildingName'],
      ),
      puntoRecoleccionEdificio: _str(punto?['edificio'] ?? punto?['building']),
      puntoRecoleccionPiso: _str(
        punto?['piso'] ?? punto?['floor'] ?? punto?['numeroPiso'],
      ),
      puntoRecoleccionAula: _str(
        punto?['aula'] ?? punto?['classroom'] ?? punto?['numeroAula'],
      ),
      puntoRecoleccionDireccion: _str(
        punto?['direccion'] ??
            punto?['direccionCompleta'] ??
            punto?['address'] ??
            json['direccionPuntoRecoleccion'],
      ),
      puntoRecoleccionReferencias: _str(
        punto?['referenciasLugar'] ??
            punto?['referencias'] ??
            punto?['referencia'] ??
            json['referenciasPuntoRecoleccion'],
      ),
      puntoRecoleccionTelefono: _str(
        punto?['telefonoContacto'] ??
            punto?['telefono'] ??
            json['telefonoPuntoRecoleccion'],
      ),
      latitudRecolector: collectorLatitude,
      longitudRecolector: collectorLongitude,
      gpsRecolectorActivo: _gpsActive(
        collectorLocation?['activo'] ??
            collectorLocation?['active'] ??
            collectorLocation?['estado'] ??
            json['gpsActivo'],
      ),
      gpsRecolectorActualizadoEn: _date(
        collectorLocation?['capturadoEn'] ??
            collectorLocation?['actualizadoEn'] ??
            collectorLocation?['updatedAt'] ??
            collectorLocation?['timestamp'] ??
            json['gpsActualizadoEn'],
      ),
      referenciasEntrega: _str(json['referenciasEntrega']),
      direccionAlternativa: _str(json['direccionAlternativa']),
      estadoRaw: _str(json['estado']).toLowerCase(),
      campanaId: campana is Map
          ? _str(campana['_id'] ?? campana['id'])
          : _str(campana),
      campanaNombre: campana is Map
          ? _str(campana['nombre'] ?? campana['titulo'] ?? campana['title'])
          : '',
      campanaActiva: campana is Map
          ? _bool(campana['activa'] ?? campana['active'])
          : null,
      campanaCerrada: campaignClosed,
      donanteNombre: datosDonante == null
          ? ''
          : _str(datosDonante['nombre'] ?? datosDonante['nombreDonante']),
      donanteApellido: datosDonante == null
          ? ''
          : _str(datosDonante['apellido'] ?? datosDonante['apellidoDonante']),
      donanteTelefono: datosDonante == null
          ? _str(json['telefonoContacto'])
          : _str(datosDonante['telefono']),
      donanteDireccion: datosDonante == null
          ? _str(json['direccionEntrega'])
          : _str(datosDonante['direccion']),
      donanteExterno: donanteExterno is Map && donanteExterno.isNotEmpty,
      registradoPorRecolectorId: _id(registradoPorRecolector),
      recolectorId: _id(recolector),
      recolectorNombre: _person(recolector),
      recolectorTelefono: _str(recolector?['telefono']),
      motivoDevolucion: _str(json['motivoDevolucion']),
      nombresReceptor: _deliveryName(delivery, deliveryRecipient),
      apellidosReceptor: _str(delivery?['apellidosReceptor']),
      identificacionReceptor: _str(
        delivery?['recibeIdentificacion'] ??
            delivery?['identificacionReceptor'] ??
            delivery?['cedulaReceptor'] ??
            delivery?['documentoReceptor'] ??
            deliveryRecipient?['recibeIdentificacion'] ??
            deliveryRecipient?['identificacion'] ??
            deliveryRecipient?['cedula'] ??
            deliveryRecipient?['documento'],
      ),
      institucionReceptor: _str(
        delivery?['recibeInstitucion'] ??
            deliveryRecipient?['recibeInstitucion'] ??
            deliveryRecipient?['institucion'],
      ),
      telefonoReceptor: _str(delivery?['telefonoReceptor']),
      cargoReceptor: _str(delivery?['cargoReceptor']),
      descripcionBienesEntregados: _str(delivery?['descripcionBienes']),
      fechaEntrega: _date(delivery?['fecha'] ?? delivery?['fechaEntrega']),
      evidenciaEntregaUrl: _image(
        delivery?['imagenUrl'] ??
            delivery?['imagen'] ??
            delivery?['image'] ??
            delivery?['url'],
      ),
      campaignDelivery: campaignDeliveryJson is Map
          ? CampaignDelivery.fromJson(campaignDeliveryJson)
          : null,
      classifiedProducts: rawClassifiedProducts is List
          ? rawClassifiedProducts
                .whereType<Map>()
                .map(ClassifiedProduct.fromJson)
                .toList()
          : const [],
      evidences: evidences,
      statusHistory: statusHistory,
      collectorHistory: collectorHistory,
      metadata: _metadata(json['metadata']),
      createdAt: _date(json['createdAt'] ?? json['fechaRegistro']),
      updatedAt: _date(json['updatedAt']),
    );
  }

  static String _str(dynamic value) {
    return value == null ? '' : value.toString().trim();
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

  static String _id(dynamic value) {
    if (value is Map) {
      return _str(value['_id'] ?? value['id']);
    }
    return _str(value);
  }

  static String _person(dynamic value) {
    if (value is! Map) return '';

    return '${_str(value['nombre'])} ${_str(value['apellido'])}'.trim();
  }

  static String _deliveryName(
    Map<String, dynamic>? delivery,
    Map<String, dynamic>? recipient,
  ) {
    final direct = delivery?['nombresReceptor'] ?? delivery?['recibeNombre'];
    if (_str(direct).isNotEmpty) return _str(direct);
    final receiver = delivery?['receptor'];
    if (receiver is String && receiver.trim().isNotEmpty) {
      return receiver.trim();
    }
    return _person(recipient);
  }

  static String _stageName(dynamic value) {
    final stage = _str(value).toLowerCase();
    final normalized = stage
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .replaceAll('ó', 'o');
    return switch (normalized) {
      'recolectada' ||
      'recolectado' ||
      'collected' ||
      'recepcion' ||
      'reception' => 'recepcion',
      'finalizacion' ||
      'finalization' ||
      'entrega' ||
      'delivered' ||
      'entregada' => 'entrega',
      'devolucion' || 'returned' || 'devuelta' => 'devolucion',
      _ => stage,
    };
  }

  static Map<String, dynamic>? _firstMap(List<dynamic> values) {
    for (final value in values) {
      if (value is Map) return Map<String, dynamic>.from(value);
    }
    return null;
  }

  static double? _validCoordinate(
    dynamic value, {
    required double min,
    required double max,
  }) {
    final coordinate = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '');
    if (coordinate == null ||
        !coordinate.isFinite ||
        coordinate < min ||
        coordinate > max) {
      return null;
    }
    return coordinate;
  }

  static bool? _gpsActive(dynamic value) {
    if (value is bool) return value;
    if (value is String) {
      switch (value.trim().toLowerCase()) {
        case 'activo':
        case 'active':
        case 'true':
          return true;
        case 'inactivo':
        case 'inactive':
        case 'false':
        case 'desactualizado':
        case 'fuera':
          return false;
      }
    }
    return null;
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

  static Map<String, dynamic>? _assignedCollector(List<dynamic> values) {
    for (final value in values) {
      if (value is Map) return Map<String, dynamic>.from(value);
      if (value is String && value.trim().isNotEmpty) {
        return {'id': value.trim()};
      }
    }
    return null;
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

  static int? _cantidad(Map<String, dynamic> json) {
    // Primero busca cantidad como campo propio.
    final directValue = json['cantidad'];
    if (directValue is num) return directValue.toInt();
    if (directValue is String) {
      return int.tryParse(directValue.trim());
    }

    // Compatibilidad con registros anteriores que la guardaban en metadata.
    final metadata = _metadata(json['metadata']);
    if (metadata.isNotEmpty) {
      final value = metadata['cantidad'];

      if (value is num) return value.toInt();
      if (value is String) {
        return int.tryParse(value.trim());
      }
    }

    return null;
  }

  static Map<String, dynamic> _metadata(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is String && value.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } on FormatException {
        return const {};
      }
    }
    return const {};
  }

  static bool? _bool(dynamic value) => value is bool ? value : null;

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

    final deliveryEvidences = delivery?['evidencias'] ?? delivery?['evidences'];
    addEvidenceSource(deliveryEvidences, 'entrega');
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
        final eventStage = _str(event['etapa'] ?? event['stage']).isNotEmpty
            ? _str(event['etapa'] ?? event['stage'])
            : _str(event['estado'] ?? event['status']);
        final eventEvidences =
            event['evidencias'] ??
            event['evidences'] ??
            event['fotos'] ??
            event['imagenes'] ??
            event['fotografias'] ??
            event['evidencia'] ??
            event['fotoUrl'] ??
            event['evidenciaUrl'];
        addEvidenceSource(eventEvidences, eventStage);
        final directImage =
            event['imagenUrl'] ??
            event['imageUrl'] ??
            event['foto'] ??
            event['fotoUrl'] ??
            event['evidenciaUrl'] ??
            event['url'];
        if (directImage != null) {
          addEvidenceSource({
            'imagenUrl': directImage,
            'fecha': event['fecha'] ?? event['createdAt'],
            'etapa': eventStage,
          }, eventStage);
        }
      }
    }

    final evidences = <DonationEvidence>[];
    final seenUrls = <String>{};
    for (final (item, defaultStage) in rawItems) {
      final image =
          item['imagenUrl'] ??
          item['imagen'] ??
          item['imageUrl'] ??
          item['image'] ??
          item['url'] ??
          item['secure_url'] ??
          item['path'] ??
          item['archivo'];
      final imageUrl = _image(image);
      if (imageUrl.isEmpty || !seenUrls.add(imageUrl)) continue;
      evidences.add(
        DonationEvidence(
          id: _str(item['_id'] ?? item['id']),
          collectorId: _id(
            item['recolectorId'] ??
                item['recolector'] ??
                item['registradoPor'] ??
                item['collectorId'],
          ),
          collectorName: _person(
            _firstMap([
                  item['recolectorId'],
                  item['recolector'],
                  item['registradoPor'],
                  item['collectorId'],
                ]) ??
                const {},
          ),
          stage: _stageName(item['etapa'] ?? item['stage'] ?? defaultStage),
          imageUrl: imageUrl,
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

  static List<DonationStatusHistory> _statusHistory(dynamic value) {
    if (value is! List) return const [];
    final entries = value
        .whereType<Map>()
        .map((raw) {
          final item = Map<String, dynamic>.from(raw);
          final responsible = _firstMap([
            item['responsableDetalle'],
            item['responsable'],
          ]);
          return DonationStatusHistory(
            status: _str(item['estado'] ?? item['status']),
            responsibleRole: _str(
              item['rolResponsable'] ??
                  responsible?['rol'] ??
                  responsible?['role'],
            ),
            responsibleName: _person(responsible),
            responsibleId: _id(responsible),
            observations: _str(item['observaciones'] ?? item['nota']),
            date: _date(item['fecha'] ?? item['createdAt']),
          );
        })
        .where((entry) => entry.status.isNotEmpty)
        .toList();
    entries.sort((a, b) {
      if (a.date == null) return b.date == null ? 0 : -1;
      if (b.date == null) return 1;
      return a.date!.compareTo(b.date!);
    });
    return entries;
  }

  static List<DonationCollectorHistory> _collectorHistory(dynamic value) {
    if (value is! List) return const [];
    final entries = value.whereType<Map>().map((raw) {
      final item = Map<String, dynamic>.from(raw);
      final previousCollector =
          item['recolectorAnterior'] ??
          item['previousCollector'] ??
          item['responsableAnterior'];
      final newCollector =
          item['recolectorNuevo'] ??
          item['nuevoRecolector'] ??
          item['newCollector'] ??
          item['responsableNuevo'];
      final administrator = item['administrador'] ?? item['changedBy'];
      return DonationCollectorHistory(
        previousCollectorId: _id(previousCollector),
        previousCollectorName:
            _person(
              previousCollector is Map ? previousCollector : null,
            ).isNotEmpty
            ? _person(previousCollector is Map ? previousCollector : null)
            : _str(
                item['recolectorAnteriorNombre'] ??
                    item['previousCollectorName'],
              ),
        newCollectorId: _id(newCollector),
        newCollectorName:
            _person(newCollector is Map ? newCollector : null).isNotEmpty
            ? _person(newCollector is Map ? newCollector : null)
            : _str(item['recolectorNuevoNombre'] ?? item['newCollectorName']),
        previousPointId: _id(
          item['puntoRecoleccionAnterior'] ?? item['previousPoint'],
        ),
        newPointId: _id(item['puntoRecoleccionNuevo'] ?? item['newPoint']),
        status: _str(item['estado'] ?? item['status']),
        reason: _str(item['motivo'] ?? item['reason']),
        administratorId: _id(administrator),
        administratorName: _person(administrator is Map ? administrator : null),
        date: _date(item['fecha'] ?? item['fechaHora'] ?? item['createdAt']),
      );
    }).toList();
    entries.sort((a, b) {
      if (a.date == null) return b.date == null ? 0 : -1;
      if (b.date == null) return 1;
      return a.date!.compareTo(b.date!);
    });
    return entries;
  }

  static DateTime? _date(dynamic value) {
    if (value is! String || value.trim().isEmpty) return null;

    return DateTime.tryParse(value.trim())?.toLocal();
  }
}
