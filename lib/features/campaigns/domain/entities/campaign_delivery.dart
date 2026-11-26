import 'package:equatable/equatable.dart';

String _deliveryString(dynamic value) => value?.toString().trim() ?? '';

String _deliveryImageUrl(dynamic value) {
  if (value is Map) {
    return _deliveryString(
      value['secure_url'] ??
          value['url'] ??
          value['imagenUrl'] ??
          value['imageUrl'] ??
          value['path'],
    );
  }
  return _deliveryString(value);
}

String _deliveryPerson(dynamic value) {
  if (value is String) return _deliveryString(value);
  if (value is! Map) return '';
  final fullName = _deliveryString(value['nombreCompleto']);
  if (fullName.isNotEmpty) return fullName;
  return [
    _deliveryString(value['nombre']),
    _deliveryString(value['apellido']),
  ].where((part) => part.isNotEmpty).join(' ');
}

String _deliveryName(dynamic value) {
  if (value is Map) {
    return _deliveryString(
      value['nombre'] ?? value['name'] ?? value['categoria'],
    );
  }
  return _deliveryString(value);
}

String _deliveryId(dynamic value) {
  if (value is Map) return _deliveryString(value['_id'] ?? value['id']);
  return _deliveryString(value);
}

DateTime? _deliveryDate(dynamic value) {
  if (value is! String || value.trim().isEmpty) return null;
  final date = value.trim();
  if (date.length == 10) return DateTime.tryParse(date);
  return DateTime.tryParse(date)?.toLocal();
}

class CampaignDeliveryResponsible extends Equatable {
  final String fullName;
  final String role;

  const CampaignDeliveryResponsible({
    required this.fullName,
    required this.role,
  });

  factory CampaignDeliveryResponsible.fromJson(Map value) =>
      CampaignDeliveryResponsible(
        fullName: _deliveryPerson(value),
        role: _deliveryString(value['cargo']),
      );

  @override
  List<Object?> get props => [fullName, role];
}

class CampaignDeliveryProduct extends Equatable {
  final String classificationId;
  final String name;
  final String category;
  final String subcategory;
  final String collectionPoint;
  final num? quantity;
  final int donationsWithoutQuantity;
  final List<String> donationIds;

  const CampaignDeliveryProduct({
    this.classificationId = '',
    required this.name,
    required this.category,
    required this.subcategory,
    required this.collectionPoint,
    required this.quantity,
    required this.donationsWithoutQuantity,
    required this.donationIds,
  });

  factory CampaignDeliveryProduct.fromJson(Map value) =>
      CampaignDeliveryProduct(
        classificationId: _deliveryId(
          value['clasificacionId'] ?? value['clasificacionRef'],
        ),
        name: _deliveryString(value['nombreBien']),
        category: _deliveryString(value['categoria']),
        subcategory: _deliveryString(value['subcategoria']),
        collectionPoint: _deliveryString(value['puntoRecoleccionNombre']),
        quantity: value['cantidad'] is num ? value['cantidad'] as num : null,
        donationsWithoutQuantity: value['donacionesSinCantidad'] is num
            ? (value['donacionesSinCantidad'] as num).toInt()
            : 0,
        donationIds: value['donaciones'] is List
            ? (value['donaciones'] as List)
                  .map(_deliveryId)
                  .where((id) => id.isNotEmpty)
                  .toList()
            : const [],
      );

  @override
  List<Object?> get props => [
    classificationId,
    name,
    category,
    subcategory,
    collectionPoint,
    quantity,
    donationsWithoutQuantity,
    donationIds,
  ];
}

class CampaignDeliveryTrace extends Equatable {
  final String donationId;
  final String collectorName;
  final String collectionPointId;
  final String status;

  const CampaignDeliveryTrace({
    required this.donationId,
    required this.collectorName,
    required this.collectionPointId,
    required this.status,
  });

  factory CampaignDeliveryTrace.fromJson(Map value) {
    final donation = value['donacion'];
    final collector = value['recolectorAsignado'];
    return CampaignDeliveryTrace(
      donationId: _deliveryId(donation),
      collectorName: _deliveryPerson(collector),
      collectionPointId: _deliveryId(value['puntoRecoleccionRef']),
      status: _deliveryString(value['estado']),
    );
  }

  @override
  List<Object?> get props => [
    donationId,
    collectorName,
    collectionPointId,
    status,
  ];
}

class CampaignDeliveryRow extends Equatable {
  final String product;
  final num? quantity;

  const CampaignDeliveryRow({required this.product, required this.quantity});

  factory CampaignDeliveryRow.fromJson(Map value) {
    final rawQuantity = value['cantidad'];
    return CampaignDeliveryRow(
      product: _deliveryString(
        value['producto'] ?? value['nombreBien'] ?? value['nombre'],
      ),
      quantity: rawQuantity is num
          ? rawQuantity
          : num.tryParse(rawQuantity?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props => [product, quantity];
}

class CampaignDeliveryTable extends Equatable {
  final String classificationId;
  final String classification;
  final List<CampaignDeliveryRow> rows;
  final num? total;

  const CampaignDeliveryTable({
    this.classificationId = '',
    required this.classification,
    required this.rows,
    required this.total,
  });

  factory CampaignDeliveryTable.fromJson(Map value) {
    final rawClassification =
        value['clasificacion'] ?? value['categoria'] ?? 'Sin clasificación';
    final rawRows = value['filas'];
    final rawTotal = value['total'];
    return CampaignDeliveryTable(
      classificationId: _deliveryId(
        value['clasificacionId'] ??
            value['clasificacionRef'] ??
            (rawClassification is Map ? rawClassification : null),
      ),
      classification: _deliveryName(rawClassification),
      rows: rawRows is List
          ? rawRows
                .whereType<Map>()
                .map(CampaignDeliveryRow.fromJson)
                .toList(growable: false)
          : const [],
      total: rawTotal is num ? rawTotal : num.tryParse('$rawTotal'),
    );
  }

  @override
  List<Object?> get props => [classificationId, classification, rows, total];
}

class CampaignDelivery extends Equatable {
  final bool registered;
  final String message;
  final String id;
  final String campaignId;
  final String receiver;
  final String institution;
  final String recipientFirstName;
  final String recipientLastName;
  final String recipientIdentification;
  final String recipientPhone;
  final String recipientRole;
  final String goodsDescription;
  final String observation;
  final DateTime? date;
  final String principalCollector;
  final String status;
  final List<CampaignDeliveryResponsible> responsibles;
  final List<CampaignDeliveryProduct> products;
  final List<CampaignDeliveryTrace> donationTraces;
  final List<String> evidenceUrls;
  final List<CampaignDeliveryTable> tables;

  const CampaignDelivery({
    required this.registered,
    this.message = '',
    this.id = '',
    this.campaignId = '',
    this.receiver = '',
    this.institution = '',
    this.recipientFirstName = '',
    this.recipientLastName = '',
    this.recipientIdentification = '',
    this.recipientPhone = '',
    this.recipientRole = '',
    this.goodsDescription = '',
    this.observation = '',
    this.date,
    this.principalCollector = '',
    this.status = '',
    this.responsibles = const [],
    this.products = const [],
    this.donationTraces = const [],
    this.evidenceUrls = const [],
    this.tables = const [],
  });

  factory CampaignDelivery.fromJson(dynamic value) {
    if (value is! Map) {
      throw const FormatException('El registro de entrega no es válido.');
    }

    final envelope = Map<dynamic, dynamic>.from(value);
    final data = envelope['data'];
    final deliveryGeneral =
        envelope['entregaGeneral'] ??
        (data is Map ? data['entregaGeneral'] : null);
    final rawDelivery = deliveryGeneral ?? envelope['entrega'];
    final nestedDelivery = rawDelivery is Map
        ? rawDelivery['entrega'] ?? rawDelivery['registroEntrega']
        : null;
    final raw = nestedDelivery is Map
        ? Map<dynamic, dynamic>.from(nestedDelivery)
        : rawDelivery is Map
        ? Map<dynamic, dynamic>.from(rawDelivery)
        : data is Map
        ? Map<dynamic, dynamic>.from(data)
        : envelope;
    final rawCampaign = envelope['campana'] ?? raw['campana'];
    final rawEvidence = raw['evidencias'];
    final rawResponsibles = raw['responsablesCampana'];
    final rawProducts = raw['productos'];
    final rawTraces = raw['donaciones'];
    final rawTables = envelope['tablas'] ?? raw['tablas'];
    final registered =
        (rawDelivery is Map && rawDelivery.isNotEmpty) ||
        raw['registrada'] == true ||
        raw['entregaRegistrada'] == true ||
        raw['_id'] != null ||
        raw['id'] != null ||
        (raw.isNotEmpty && envelope.containsKey('tablas'));
    final observation = _deliveryString(
      raw['observacion'] ?? raw['descripcionBienes'],
    );

    return CampaignDelivery(
      registered: registered,
      message: _deliveryString(raw['mensaje'] ?? raw['msg']),
      id: _deliveryId(raw),
      campaignId: _deliveryId(
        rawCampaign ?? raw['campanaId'] ?? raw['campaignId'],
      ),
      receiver: _deliveryString(raw['recibeNombre'] ?? raw['receptor']),
      institution: _deliveryString(raw['recibeInstitucion']),
      recipientFirstName: _deliveryString(raw['nombresReceptor']),
      recipientLastName: _deliveryString(raw['apellidosReceptor']),
      recipientIdentification: _deliveryString(
        raw['recibeIdentificacion'] ??
            raw['identificacionReceptor'] ??
            raw['cedulaReceptor'] ??
            raw['documentoReceptor'],
      ),
      recipientPhone: _deliveryString(raw['telefonoReceptor']),
      recipientRole: _deliveryString(raw['cargoReceptor']),
      goodsDescription: observation,
      observation: observation,
      date: _deliveryDate(raw['fecha'] ?? raw['fechaEntrega']),
      principalCollector: _deliveryPerson(
        raw['entregadoPor'] ?? raw['recolector'] ?? raw['recolectorPrincipal'],
      ),
      status: _deliveryString(raw['estado']),
      responsibles: rawResponsibles is List
          ? rawResponsibles
                .whereType<Map>()
                .map(CampaignDeliveryResponsible.fromJson)
                .toList()
          : const [],
      products: rawProducts is List
          ? rawProducts
                .whereType<Map>()
                .map(CampaignDeliveryProduct.fromJson)
                .toList()
          : const [],
      donationTraces: rawTraces is List
          ? rawTraces
                .whereType<Map>()
                .map(CampaignDeliveryTrace.fromJson)
                .toList()
          : const [],
      evidenceUrls: rawEvidence is List
          ? rawEvidence
                .map(
                  (evidence) => evidence is Map
                      ? _deliveryImageUrl(
                          evidence['imagenUrl'] ??
                              evidence['imagen'] ??
                              evidence['imageUrl'] ??
                              evidence['image'] ??
                              evidence['url'],
                        )
                      : '',
                )
                .where((url) => url.isNotEmpty)
                .toList()
          : const [],
      tables: rawTables is List
          ? rawTables
                .whereType<Map>()
                .map(CampaignDeliveryTable.fromJson)
                .toList(growable: false)
          : const [],
    );
  }

  @override
  List<Object?> get props => [
    registered,
    message,
    id,
    campaignId,
    receiver,
    institution,
    recipientFirstName,
    recipientLastName,
    recipientIdentification,
    recipientPhone,
    recipientRole,
    goodsDescription,
    observation,
    date,
    principalCollector,
    status,
    responsibles,
    products,
    donationTraces,
    evidenceUrls,
    tables,
  ];
}
