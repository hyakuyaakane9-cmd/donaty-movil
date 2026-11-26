import 'package:flutter/foundation.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';

String _str(dynamic v) => v == null ? '' : v.toString().trim();

int _int(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim()) ?? 0;
  return 0;
}

int? _optionalInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

int _countFromList(dynamic value) {
  if (value is List) return value.length;
  return _int(value);
}

num? _num(dynamic v) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v.trim());
  return null;
}

/// Las fechas "solo día" llegan como medianoche UTC: se conserva el mismo día
/// para que no se muestren un día antes por la zona horaria.
DateTime? parseServerDate(dynamic v) {
  if (v is! String || v.trim().isEmpty) return null;
  final parsed = DateTime.tryParse(v.trim());
  if (parsed == null) return null;
  if (parsed.isUtc &&
      parsed.hour == 0 &&
      parsed.minute == 0 &&
      parsed.second == 0) {
    return DateTime(parsed.year, parsed.month, parsed.day);
  }
  return parsed.toLocal();
}

class AdminCampaignModel extends AdminCampaign {
  const AdminCampaignModel({
    required super.id,
    required super.nombre,
    super.descripcion,
    super.imagenUrl,
    super.ubicacion,
    super.fechaInicio,
    super.fechaFin,
    super.periodoAcademico,
    super.diasAtencion,
    super.horaInicio,
    super.horaFin,
    super.estado,
    super.activa,
    super.numeroRecolectores,
    super.categoriasPermitidas,
    super.totalDonaciones,
    super.totalPuntos,
    super.puntosRecoleccion,
    super.meta,
    super.recaudado,
    super.metaDonaciones,
    super.createdAt,
    super.deliveryRegistered,
    super.cerrada,
    super.puedeEntregar,
  });

  factory AdminCampaignModel.fromJson(Map<String, dynamic> json) {
    final canDeliver = _adminBool(json['puedeEntregar']);
    if (kDebugMode) {
      debugPrint(
        'Campaña admin ${_str(json['_id'] ?? json['id'])}: '
        'puedeEntregar raw=${json['puedeEntregar']}, parsed=$canDeliver, '
        'debug=${json['debug']}',
      );
    }
    final rawDelivery = json['entregaGeneral'];
    final deliveryRegistered =
        json['entregaGeneralRegistrada'] == true ||
        json['cerrada'] == true ||
        (rawDelivery is Map &&
            (rawDelivery['registrada'] == true ||
                rawDelivery['entregaRegistrada'] == true ||
                rawDelivery['_id'] != null ||
                rawDelivery['id'] != null));
    return AdminCampaignModel(
      id: _str(json['_id'] ?? json['id']),
      nombre: _str(json['nombre']),
      descripcion: _str(json['descripcion']),
      imagenUrl: _str(
        json['imagenUrl'] ?? json['imagen'] ?? json['portada'] ?? json['image'],
      ),
      ubicacion: _str(json['ubicacion']),
      fechaInicio: parseServerDate(json['fechaInicio']),
      fechaFin: parseServerDate(json['fechaFin']),
      periodoAcademico: _str(json['periodoAcademico']),
      diasAtencion: _dayNumbers(json['diasAtencion']),
      horaInicio: _str(json['horaInicio']),
      horaFin: _str(json['horaFin']),
      estado: _str(
        json['estado'] ?? (json['activa'] == true ? 'activa' : 'borrador'),
      ),
      activa: json['activa'] == true,
      numeroRecolectores: _int(json['numeroRecolectores']),
      categoriasPermitidas: _stringIds(json['categoriasPermitidas']),
      totalDonaciones: _int(json['totalDonaciones']),
      totalPuntos: _countFromList(
        json['totalPuntos'] ??
            json['puntosTotales'] ??
            json['collectionPointsCount'] ??
            json['puntos'],
      ),
      puntosRecoleccion: json['puntos'] is List
          ? (json['puntos'] as List)
                .whereType<Map<String, dynamic>>()
                .map(CampaignCollectionPointModel.fromJson)
                .toList()
          : const [],
      meta: _num(json['meta'] ?? json['objetivo']),
      recaudado: _num(json['recaudado'] ?? json['actual']),
      metaDonaciones: _optionalInt(json['metaDonaciones']),
      createdAt: parseServerDate(json['createdAt']),
      deliveryRegistered: deliveryRegistered,
      cerrada: json['cerrada'] == true,
      puedeEntregar: canDeliver,
    );
  }
}

bool _adminBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value == 1;
  if (value is String) return value.trim().toLowerCase() == 'true';
  return false;
}

class CampaignCollectionPointModel extends CampaignCollectionPoint {
  const CampaignCollectionPointModel({
    required super.id,
    required super.campaignId,
    super.edificio,
    super.piso,
    super.aula,
    super.horariosAtencion,
    super.nombre,
    super.direccion,
    super.descripcion,
    super.referenciasLugar,
    super.recolectoresAsignados,
    super.recolectoresRequeridos,
    super.estado,
    super.latitud,
    super.longitud,
    super.createdAt,
    super.updatedAt,
  });

  factory CampaignCollectionPointModel.fromJson(Map<String, dynamic> json) {
    final collectionPointId = _str(json['_id'] ?? json['id']);
    final campaign = json['campana'];
    final campaignId = _str(
      json['campanaId'] ??
          json['campaignId'] ??
          (campaign is Map ? campaign['_id'] ?? campaign['id'] : null) ??
          '',
    );
    final edificio = _str(
      json['edificio'] ??
          json['building'] ??
          json['nombreEdificio'] ??
          json['nombre'],
    );
    final piso = _str(json['piso'] ?? json['floor'] ?? json['numeroPiso']);
    final aula = _str(json['aula'] ?? json['classroom'] ?? json['numeroAula']);
    final nombre = _str(json['nombre']);
    return CampaignCollectionPointModel(
      id: collectionPointId,
      campaignId: campaignId,
      edificio: edificio,
      piso: piso,
      aula: aula,
      horariosAtencion: json['horariosAtencion'] is List
          ? (json['horariosAtencion'] as List)
                .whereType<Map>()
                .map(
                  (item) => CollectionPointSchedule(
                    dayOfWeek: _int(item['diaSemana']),
                    startTime: _str(item['horaInicio']),
                    endTime: _str(item['horaFin']),
                  ),
                )
                .toList()
          : const [],
      nombre: nombre,
      direccion: _str(json['direccion']),
      descripcion: _str(json['descripcion']),
      referenciasLugar: _str(json['referenciasLugar'] ?? json['referencias']),
      recolectoresAsignados: _int(
        json['recolectoresAsignados'] ??
            json['assignedCollectors'] ??
            json['cantidadRecolectores'],
      ),
      recolectoresRequeridos: _int(
        json['recolectoresRequeridos'] ??
            json['requiredCollectors'] ??
            json['cantidadRecolectoresRequeridos'],
      ),
      estado: _str(json['estado'] ?? json['status'] ?? 'activo'),
      latitud: _num(json['latitud'])?.toDouble(),
      longitud: _num(json['longitud'])?.toDouble(),
      createdAt: parseServerDate(json['createdAt']),
      updatedAt: parseServerDate(json['updatedAt']),
    );
  }
}

List<CampaignCollectionPointModel> parseCampaignCollectionPointsResponse(
  dynamic response, {
  required String campaignId,
}) {
  dynamic payload = response;
  if (payload is Map) {
    payload = payload['puntos'] ?? payload['points'];
    if (payload == null && response['data'] != null) {
      final nested = response['data'];
      if (nested is List) {
        payload = nested;
      } else if (nested is Map) {
        payload = nested['puntos'] ?? nested['points'];
      }
    }
  }

  if (payload is! List) {
    throw const FormatException(
      'La respuesta de puntos no contiene una lista en "puntos".',
    );
  }

  return payload.map((item) {
    if (item is! Map) {
      throw const FormatException('Un punto de recolección no es un objeto.');
    }
    final json = Map<String, dynamic>.from(item);
    final point = CampaignCollectionPointModel.fromJson(json);
    return CampaignCollectionPointModel(
      id: point.id,
      campaignId: point.campaignId.isEmpty ? campaignId : point.campaignId,
      edificio: point.edificio,
      piso: point.piso,
      aula: point.aula,
      nombre: point.nombre,
      direccion: point.direccion,
      descripcion: point.descripcion,
      referenciasLugar: point.referenciasLugar,
      recolectoresAsignados: point.recolectoresAsignados,
      recolectoresRequeridos: point.recolectoresRequeridos,
      estado: point.estado,
      latitud: point.latitud,
      longitud: point.longitud,
      createdAt: point.createdAt,
      updatedAt: point.updatedAt,
    );
  }).toList();
}

List<String> _stringIds(dynamic value) {
  if (value is! List) return const [];
  return value
      .map((item) {
        if (item is Map) return _str(item['_id'] ?? item['id']);
        return _str(item);
      })
      .where((id) => id.isNotEmpty)
      .toList();
}

List<int> _dayNumbers(dynamic value) {
  if (value is! List) return const [];
  return value
      .map((item) => item is num ? item.toInt() : int.tryParse('$item'))
      .whereType<int>()
      .where((day) => day >= 1 && day <= 7)
      .toSet()
      .toList()
    ..sort();
}

class CampaignDonationModel extends CampaignDonation {
  const CampaignDonationModel({
    required super.id,
    required super.tipo,
    super.categoria,
    super.descripcion,
    super.imagenUrl,
    super.cantidad,
    super.direccionEntrega,
    super.telefonoContacto,
    super.monto,
    super.moneda,
    super.estado,
    super.campanaActiva,
    super.donanteNombre,
    super.donanteApellido,
    super.donanteEmail,
    super.donanteTelefono,
    super.donanteDireccion,
    super.donanteExterno,
    super.recolectorNombre,
    super.recolectorTelefono,
    super.motivoDevolucion,
    super.createdAt,
    super.updatedAt,
  });

  factory CampaignDonationModel.fromJson(Map<String, dynamic> json) {
    final campaign = json['campana'];
    final metadata = json['metadata'];
    final donante = json['donante'];
    final externo = json['donanteExterno'];
    final recolector = json['recolector'];
    final donorDetails = externo is Map && externo.isNotEmpty
        ? externo
        : donante is Map
        ? donante
        : null;
    var nombre = '';
    var apellido = '';
    var email = '';
    if (donorDetails != null) {
      nombre = _str(donorDetails['nombre']);
      apellido = _str(donorDetails['apellido']);
      email = _str(donorDetails['email']);
    }
    final activeValue = campaign is Map
        ? campaign['activa'] ?? campaign['active']
        : null;

    return CampaignDonationModel(
      id: _str(json['_id'] ?? json['id']),
      tipo: _str(json['tipo']).toLowerCase(),
      categoria: _str(json['categoria']),
      descripcion: _str(json['descripcion']),
      imagenUrl: _str(json['imagenUrl']),
      cantidad:
          _optionalInt(json['cantidad']) ??
          (metadata is Map ? _optionalInt(metadata['cantidad']) : null),
      direccionEntrega: _str(json['direccionEntrega']),
      telefonoContacto: _str(json['telefonoContacto']),
      monto: _num(json['monto']),
      moneda: _str(json['moneda']).isEmpty
          ? 'usd'
          : _str(json['moneda']).toLowerCase(),
      estado: _str(json['estado']).toLowerCase(),
      campanaActiva: activeValue is bool ? activeValue : null,
      donanteNombre: nombre,
      donanteApellido: apellido,
      donanteEmail: email,
      donanteTelefono: donorDetails == null
          ? _str(json['telefonoContacto'])
          : _str(donorDetails['telefono']),
      donanteDireccion: donorDetails == null
          ? _str(json['direccionEntrega'])
          : _str(donorDetails['direccion']),
      donanteExterno: externo is Map && externo.isNotEmpty,
      recolectorNombre: _person(recolector),
      recolectorTelefono: recolector is Map ? _str(recolector['telefono']) : '',
      motivoDevolucion: _str(json['motivoDevolucion']),
      createdAt: parseServerDate(json['createdAt']),
      updatedAt: parseServerDate(json['updatedAt']),
    );
  }

  static String _person(dynamic value) {
    if (value is! Map) return '';
    return '${_str(value['nombre'])} ${_str(value['apellido'])}'.trim();
  }
}
