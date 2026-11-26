import 'package:equatable/equatable.dart';

class CampaignHistoryEntry extends Equatable {
  final String id;
  final String name;
  final String periodoAcademico;
  final DateTime? registeredAt;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final num? totalGoods;
  final int? totalDonations;
  final String status;
  final List<String> collectors;
  final String imageUrl;

  const CampaignHistoryEntry({
    required this.id,
    required this.name,
    required this.periodoAcademico,
    required this.registeredAt,
    required this.startsAt,
    required this.endsAt,
    required this.totalGoods,
    this.totalDonations,
    required this.status,
    required this.collectors,
    this.imageUrl = '',
  });

  String get totalGoodsLabel {
    final quantity = totalGoods;
    if (quantity == null) return 'No disponible';
    return quantity % 1 == 0 ? quantity.toInt().toString() : '$quantity';
  }

  @override
  List<Object?> get props => [
    id,
    name,
    periodoAcademico,
    registeredAt,
    startsAt,
    endsAt,
    totalGoods,
    totalDonations,
    status,
    collectors,
    imageUrl,
  ];
}
