import 'package:equatable/equatable.dart';

class CampaignClassification extends Equatable {
  final String id;
  final String name;
  final int total;

  const CampaignClassification({
    required this.id,
    required this.name,
    required this.total,
  });

  factory CampaignClassification.fromJson(Map value) {
    final id = (value['id'] ?? value['_id'] ?? '').toString().trim();
    final name = (value['nombre'] ?? value['name'] ?? '').toString().trim();
    final rawTotal = value['total'] ?? value['cantidadTotal'];
    final total = rawTotal is num
        ? rawTotal.toInt()
        : int.tryParse(rawTotal?.toString() ?? '');
    if (id.isEmpty || name.isEmpty || total == null || total < 0) {
      throw const FormatException(
        'El servidor devolvió una clasificación incompleta.',
      );
    }
    return CampaignClassification(id: id, name: name, total: total);
  }

  @override
  List<Object?> get props => [id, name, total];
}
