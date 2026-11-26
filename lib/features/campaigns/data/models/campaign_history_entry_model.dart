import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_history_entry.dart';

class CampaignHistoryEntryModel extends CampaignHistoryEntry {
  const CampaignHistoryEntryModel({
    required super.id,
    required super.name,
    required super.periodoAcademico,
    required super.registeredAt,
    required super.startsAt,
    required super.endsAt,
    required super.totalGoods,
    super.totalDonations,
    required super.status,
    required super.collectors,
    super.imageUrl,
  });

  factory CampaignHistoryEntryModel.fromJson(Map<String, dynamic> json) {
    DateTime? date(dynamic value) {
      if (value is! String || value.trim().isEmpty) return null;
      final parsed = DateTime.tryParse(value);
      if (parsed == null) return null;
      if (parsed.isUtc &&
          parsed.hour == 0 &&
          parsed.minute == 0 &&
          parsed.second == 0) {
        return DateTime(parsed.year, parsed.month, parsed.day);
      }
      return parsed.toLocal();
    }

    String collectorName(dynamic value) {
      if (value is String) return value.trim();
      if (value is! Map) return '';
      final nested = value['usuario'] ?? value['user'];
      final person = nested is Map ? nested : value;
      final directName =
          person['nombreCompleto'] ??
          person['fullName'] ??
          person['nombre'] ??
          person['name'];
      if (directName != null && directName.toString().trim().isNotEmpty) {
        return directName.toString().trim();
      }
      final parts = [
        person['nombres'] ?? person['firstName'],
        person['apellidos'] ?? person['lastName'],
      ].where((part) => part != null && part.toString().trim().isNotEmpty);
      return parts.map((part) => part.toString().trim()).join(' ');
    }

    final rawCollectors =
        json['recolectores'] ??
        json['recolector'] ??
        json['recolectorNombre'] ??
        json['collector'] ??
        json['collectorName'];
    final collectorValues = rawCollectors is List
        ? rawCollectors
        : rawCollectors == null
        ? const <dynamic>[]
        : [rawCollectors];
    var imageUrl = '';
    for (final key in const [
      'imagen',
      'imagenUrl',
      'imagenPortada',
      'portada',
      'foto',
      'image',
      'banner',
    ]) {
      final rawImage = json[key];
      final candidate = rawImage is Map
          ? (rawImage['secure_url'] ?? rawImage['url'] ?? '').toString().trim()
          : rawImage?.toString().trim() ?? '';
      if (candidate.isNotEmpty) {
        imageUrl = candidate;
        break;
      }
    }
    return CampaignHistoryEntryModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['nombre'] ?? json['titulo'] ?? '').toString(),
      periodoAcademico: (json['periodoAcademico'] ?? '').toString(),
      registeredAt: date(json['fechaRegistro']),
      startsAt:
          parseCampaignCalendarDate(json['fechaInicio']) ??
          date(json['fechaInicio']),
      endsAt:
          parseCampaignCalendarDate(json['fechaFin']) ?? date(json['fechaFin']),
      totalGoods: json['cantidadTotalBienes'] is num
          ? json['cantidadTotalBienes'] as num
          : num.tryParse(json['cantidadTotalBienes']?.toString() ?? ''),
      totalDonations: json['totalDonaciones'] is num
          ? (json['totalDonaciones'] as num).toInt()
          : int.tryParse(json['totalDonaciones']?.toString() ?? ''),
      status: (json['estado'] ?? 'No disponible').toString(),
      collectors: collectorValues
          .map(collectorName)
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList(),
      imageUrl: imageUrl,
    );
  }
}
