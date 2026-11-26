import 'package:equatable/equatable.dart';

enum DonationCategoryFieldType {
  shortText,
  longText,
  integer,
  decimal,
  date,
  dropdown,
  multiSelect,
  yesNo,
  unit,
}

class DonationCategoryFieldOption extends Equatable {
  final String value;
  final String label;

  const DonationCategoryFieldOption({required this.value, required this.label});

  factory DonationCategoryFieldOption.fromJson(dynamic json) {
    if (json is Map) {
      final value = (json['value'] ?? json['valor'] ?? json['id'] ?? '')
          .toString()
          .trim();
      final label =
          (json['label'] ?? json['etiqueta'] ?? json['nombre'] ?? value)
              .toString()
              .trim();
      return DonationCategoryFieldOption(value: value, label: label);
    }
    final value = json?.toString().trim() ?? '';
    return DonationCategoryFieldOption(value: value, label: value);
  }

  @override
  List<Object?> get props => [value, label];
}

class DonationCategoryField extends Equatable {
  final String key;
  final String label;
  final DonationCategoryFieldType type;
  final bool required;
  final List<DonationCategoryFieldOption> options;
  final num? minimum;
  final num? maximum;
  final String unit;
  final int order;
  final bool active;

  const DonationCategoryField({
    required this.key,
    required this.label,
    required this.type,
    this.required = false,
    this.options = const [],
    this.minimum,
    this.maximum,
    this.unit = '',
    this.order = 0,
    this.active = true,
  });

  factory DonationCategoryField.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'] ?? json['opciones'];
    final typeName = (json['type'] ?? json['tipo'] ?? 'text')
        .toString()
        .trim()
        .toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');
    final options = rawOptions is List
        ? rawOptions
              .map(DonationCategoryFieldOption.fromJson)
              .where((option) => option.value.isNotEmpty)
              .toList()
        : const <DonationCategoryFieldOption>[];

    return DonationCategoryField(
      key:
          (json['key'] ?? json['clave'] ?? json['name'] ?? json['nombre'] ?? '')
              .toString()
              .trim(),
      label: (json['label'] ?? json['etiqueta'] ?? json['nombre'] ?? '')
          .toString()
          .trim(),
      type: _parseDonationCategoryFieldType(typeName),
      required: json['required'] == true || json['obligatorio'] == true,
      options: options,
      minimum: _parseNum(json['min'] ?? json['minimo']),
      maximum: _parseNum(json['max'] ?? json['maximo']),
      unit: (json['unit'] ?? json['unidad'] ?? '').toString().trim(),
      order: _parseInt(json['order'] ?? json['orden']),
      active: json['active'] != false && json['activo'] != false,
    );
  }

  static DonationCategoryFieldType _parseDonationCategoryFieldType(
    String type,
  ) {
    switch (type) {
      case 'long_text':
      case 'longtext':
      case 'textarea':
      case 'descripcion_larga':
      case 'texto_largo':
        return DonationCategoryFieldType.longText;
      case 'integer':
      case 'int':
      case 'numero_entero':
        return DonationCategoryFieldType.integer;
      case 'decimal':
      case 'number':
      case 'numero_decimal':
        return DonationCategoryFieldType.decimal;
      case 'date':
      case 'fecha':
        return DonationCategoryFieldType.date;
      case 'dropdown':
      case 'select':
      case 'lista_desplegable':
        return DonationCategoryFieldType.dropdown;
      case 'multi_select':
      case 'multiselect':
      case 'seleccion_multiple':
        return DonationCategoryFieldType.multiSelect;
      case 'yes_no':
      case 'yesno':
      case 'boolean':
      case 'si_no':
        return DonationCategoryFieldType.yesNo;
      case 'unit':
      case 'unidad':
      case 'unidad_medida':
        return DonationCategoryFieldType.unit;
      default:
        return DonationCategoryFieldType.shortText;
    }
  }

  static num? _parseNum(dynamic value) {
    if (value is num) return value;
    return num.tryParse(value?.toString().trim() ?? '');
  }

  static int _parseInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString().trim() ?? '') ?? 0;
  }

  @override
  List<Object?> get props => [
    key,
    label,
    type,
    required,
    options,
    minimum,
    maximum,
    unit,
    order,
    active,
  ];
}

class DonationSubcategory extends Equatable {
  final String id;
  final String name;
  final String description;
  final String iconKey;

  const DonationSubcategory({
    required this.id,
    required this.name,
    this.description = '',
    this.iconKey = '',
  });

  @override
  List<Object?> get props => [id, name, description, iconKey];
}

class DonationCategory extends Equatable {
  final String id;
  final String campaignId;
  final String name;
  final String description;
  final String formTitle;
  final String formDescription;
  final String iconKey;
  final bool active;
  final int totalDonaciones;
  final int? maxUnitsPerDonation;
  final List<DonationSubcategory> subcategories;
  final List<DonationCategoryField> fields;

  const DonationCategory({
    required this.id,
    required this.name,
    this.campaignId = '',
    this.description = '',
    this.formTitle = '',
    this.formDescription = '',
    this.iconKey = '',
    this.active = true,
    this.totalDonaciones = 0,
    this.maxUnitsPerDonation,
    this.subcategories = const [],
    this.fields = const [],
  });

  @override
  List<Object?> get props => [
    id,
    campaignId,
    name,
    description,
    formTitle,
    formDescription,
    iconKey,
    active,
    totalDonaciones,
    maxUnitsPerDonation,
    subcategories,
    fields,
  ];
}

class CategoryDonation extends Equatable {
  final String id;
  final String campaignId;
  final String categoryName;
  final String type;
  final String status;
  final String description;
  final DateTime? createdAt;

  const CategoryDonation({
    required this.id,
    this.campaignId = '',
    this.categoryName = '',
    this.type = '',
    this.status = '',
    this.description = '',
    this.createdAt,
  });

  @override
  List<Object?> get props => [
    id,
    campaignId,
    categoryName,
    type,
    status,
    description,
    createdAt,
  ];
}
