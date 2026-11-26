import 'package:equatable/equatable.dart';

class ClassifiedProduct extends Equatable {
  final String id;
  final String classificationId;
  final String category;
  final String product;
  final String itemName;
  final int? quantity;

  const ClassifiedProduct({
    this.id = '',
    this.classificationId = '',
    required this.category,
    required this.product,
    required this.itemName,
    this.quantity,
  });

  factory ClassifiedProduct.fromJson(Map value) => ClassifiedProduct(
    id: value['_id']?.toString() ?? '',
    classificationId: _classificationId(
      value['clasificacionId'] ?? value['clasificacion'],
    ),
    category: value['categoria']?.toString().trim() ?? '',
    product: value['producto']?.toString().trim() ?? '',
    itemName: value['nombreBien']?.toString().trim() ?? '',
    quantity: value['cantidad'] is num
        ? (value['cantidad'] as num).toInt()
        : int.tryParse(value['cantidad']?.toString() ?? ''),
  );

  static String _classificationId(dynamic value) {
    if (value is Map) {
      return value['_id']?.toString() ?? value['id']?.toString() ?? '';
    }
    return value?.toString().trim() ?? '';
  }

  Map<String, dynamic> toRequestJson() => {
    if (classificationId.isNotEmpty) 'clasificacionId': classificationId,
    'clasificacion': category.trim(),
    'categoria': category.trim(),
    'producto': product.trim(),
    'nombreBien': itemName.trim(),
    'cantidad': quantity,
  };

  @override
  List<Object?> get props => [
    id,
    classificationId,
    category,
    product,
    itemName,
    quantity,
  ];
}
