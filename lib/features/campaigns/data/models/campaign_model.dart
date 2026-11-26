import 'package:flutter/foundation.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';

class CampaignModel extends Campaign {
  const CampaignModel({
    required super.id,
    required super.titulo,
    required super.descripcion,
    super.imagenUrl,
    super.categoria,
    super.categoriasPermitidas,
    super.categoriasPermitidasNombres,
    super.ubicacion,
    super.horaInicio,
    super.horaFin,
    super.fechaInicio,
    super.fechaFin,
    super.periodoAcademico,
    super.diasAtencion,
    super.createdAt,
    super.meta,
    super.recaudado,
    super.numeroRecolectores,
    super.totalPuntosRecoleccion,
    super.donacionesRegistradas,
    super.donacionesAsignadas,
    super.activaFlag,
    super.estadoTexto,
    super.puedeEntregar,
    super.cerrada,
  });

  factory CampaignModel.fromJson(Map<String, dynamic> json) {
    final canDeliver = _bool(json['puedeEntregar']);
    final closed = _bool(json['cerrada']);
    if (kDebugMode) {
      debugPrint(
        'Campaña ${_str(json['_id'] ?? json['id'])}: '
        'puedeEntregar raw=${json['puedeEntregar']}, parsed=$canDeliver, '
        'cerrada raw=${json['cerrada']}, parsed=$closed, '
        'debug=${json['debug']}',
      );
    }
    final rawActive = json['activa'] ?? json['activo'];
    final rawStatus = json['estado'] ?? json['status'];
    final activeFlag = rawActive is bool
        ? rawActive
        : rawStatus is bool
        ? rawStatus
        : null;
    final statusText = rawStatus is String ? rawStatus : '';

    return CampaignModel(
      id: _str(json['_id'] ?? json['id']),
      titulo: _str(json['titulo'] ?? json['nombre'] ?? json['title']),
      descripcion: _str(json['descripcion'] ?? json['description']),
      imagenUrl: _image(json),
      categoria: _str(json['categoria'] ?? json['tipo'] ?? json['category']),
      categoriasPermitidas: _stringIds(json['categoriasPermitidas']),
      categoriasPermitidasNombres: _stringNames(
        json['categoriasPermitidasNombres'] ?? json['categoriasPermitidas'],
      ),
      ubicacion: _str(
        json['ubicacion'] ??
            json['lugar'] ??
            json['puntoRecoleccion'] ??
            json['location'],
      ),
      horaInicio: _str(json['horaInicio']),
      horaFin: _str(json['horaFin']),
      fechaInicio: _campaignDate(
        json['fechaInicio'] ??
            json['fecha_inicio'] ??
            json['inicio'] ??
            json['startDate'],
      ),
      fechaFin: _campaignDate(
        json['fechaFin'] ?? json['fecha_fin'] ?? json['fin'] ?? json['endDate'],
      ),
      periodoAcademico: _str(json['periodoAcademico']),
      diasAtencion: _dayNumbers(json['diasAtencion']),
      createdAt: _date(json['createdAt'] ?? json['fechaCreacion']),
      meta: _num(
        json['metaDonaciones'] ??
            json['meta'] ??
            json['objetivo'] ??
            json['goal'],
      ),
      recaudado: _num(
        json['recaudado'] ??
            json['actual'] ??
            json['progreso'] ??
            json['collected'],
      ),
      numeroRecolectores: _int(json['numeroRecolectores']),
      totalPuntosRecoleccion: _activePointCount(
        json['puntosRecoleccion'] ?? json['puntos'],
      ),
      donacionesRegistradas: _int(
        json['donacionesRegistradas'] ??
            json['donacionesDelDonante'] ??
            json['misDonaciones'] ??
            json['qrRegistrados'],
      ),
      donacionesAsignadas: _int(
        json['donacionesAsignadas'] ??
            json['asignadasAlRecolector'] ??
            json['misAsignaciones'] ??
            json['qrAsignados'],
      ),
      activaFlag: activeFlag,
      estadoTexto: statusText,
      puedeEntregar: canDeliver,
      cerrada: closed,
    );
  }

  static bool _bool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    if (value is String) return value.trim().toLowerCase() == 'true';
    return false;
  }

  static String _str(dynamic v) {
    if (v == null) return '';
    if (v is Map) {
      return _str(v['nombre'] ?? v['direccion'] ?? v['name']);
    }
    return v.toString().trim();
  }

  static List<String> _stringIds(dynamic value) {
    if (value is! List) return const [];
    return value
        .map((item) {
          if (item is Map) return _str(item['_id'] ?? item['id']);
          return _str(item);
        })
        .where((id) => id.isNotEmpty)
        .toList();
  }

  static List<String> _stringNames(dynamic value) {
    if (value is! List) return const [];
    return value
        .map((item) {
          if (item is String) return item.trim();
          if (item is Map) return _str(item['nombre'] ?? item['name']);
          return '';
        })
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

  static List<int> _dayNumbers(dynamic value) {
    if (value is! List) return const [];
    return value
        .map((item) => item is num ? item.toInt() : int.tryParse('$item'))
        .whereType<int>()
        .where((day) => day >= 1 && day <= 7)
        .toSet()
        .toList()
      ..sort();
  }

  static num? _num(dynamic v) {
    if (v is num) return v;
    if (v is String) return num.tryParse(v.trim());
    return null;
  }

  static int? _int(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  static int _activePointCount(dynamic value) {
    if (value is! List) return 0;
    return value.whereType<Map>().where((point) {
      final active = point['activo'] != false;
      final status = (point['estado'] ?? '').toString().toLowerCase();
      return active && status != 'inactivo';
    }).length;
  }

  static DateTime? _date(dynamic v) {
    DateTime? parsed;
    if (v is String && v.trim().isNotEmpty) {
      parsed = DateTime.tryParse(v.trim());
    } else if (v is int) {
      parsed = DateTime.fromMillisecondsSinceEpoch(v);
    }
    if (parsed == null) return null;

    // Fechas "solo día" guardadas como medianoche UTC: se conserva el mismo día
    // para que no se muestren un día antes por la zona horaria.
    if (parsed.isUtc &&
        parsed.hour == 0 &&
        parsed.minute == 0 &&
        parsed.second == 0) {
      return DateTime(parsed.year, parsed.month, parsed.day);
    }
    return parsed.toLocal();
  }

  static DateTime? _campaignDate(dynamic value) =>
      parseCampaignCalendarDate(value) ?? _date(value);

  static String _image(Map<String, dynamic> json) {
    const keys = [
      'imagen',
      'imagenUrl',
      'imagenPortada',
      'portada',
      'foto',
      'image',
      'banner',
    ];
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is Map) {
        final url = value['secure_url'] ?? value['url'];
        if (url is String && url.trim().isNotEmpty) return url.trim();
      }
    }
    return '';
  }
}
