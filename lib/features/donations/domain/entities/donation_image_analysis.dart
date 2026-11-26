class DonationImageAnalysis {
  final Map<String, dynamic> suggestions;
  final Map<String, dynamic> confidence;
  final List<String> fieldsRequiringReview;
  final List<String> fieldsNotIdentified;
  final bool requiresReview;

  const DonationImageAnalysis({
    required this.suggestions,
    required this.confidence,
    required this.fieldsRequiringReview,
    required this.fieldsNotIdentified,
    required this.requiresReview,
  });

  factory DonationImageAnalysis.fromJson(Map<String, dynamic> json) {
    return DonationImageAnalysis(
      suggestions: _map(json['sugerencias']),
      confidence: _map(json['confianza']),
      fieldsRequiringReview: _stringList(json['camposRequierenRevision']),
      fieldsNotIdentified: _stringList(json['camposNoIdentificados']),
      requiresReview: json['requiereRevision'] == true,
    );
  }

  static Map<String, dynamic> _map(dynamic value) {
    return value is Map ? Map<String, dynamic>.from(value) : {};
  }

  static List<String> _stringList(dynamic value) {
    return value is List
        ? value.whereType<String>().where((item) => item.isNotEmpty).toList()
        : const [];
  }
}
