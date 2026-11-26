class CollectorTrackingAssignment {
  final String campaignId;
  final String pointId;
  final DateTime? fechaAsignacion;

  const CollectorTrackingAssignment({
    required this.campaignId,
    required this.pointId,
    this.fechaAsignacion,
  });

  String get key => '$campaignId:$pointId';

  factory CollectorTrackingAssignment.fromJson(Map<dynamic, dynamic> json) {
    final campaignId = (json['campanaId'] ?? '').toString().trim();
    final pointId = (json['puntoRecoleccionId'] ?? '').toString().trim();
    if (campaignId.isEmpty || pointId.isEmpty) {
      throw const FormatException(
        'La asignación activa no tiene una campaña y un punto válidos.',
      );
    }
    return CollectorTrackingAssignment(
      campaignId: campaignId,
      pointId: pointId,
      fechaAsignacion: parseCollectorAssignmentDate(json['fechaAsignacion']),
    );
  }
}

DateTime? parseCollectorAssignmentDate(dynamic value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value.trim())?.toLocal();
}

String formatCollectorAssignmentDate(DateTime? date) {
  if (date == null) return 'No registrada';
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year} '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

List<CollectorTrackingAssignment> parseCollectorTrackingAssignments(
  dynamic response,
) {
  if (response is! Map || response['items'] is! List) {
    throw const FormatException(
      'El servidor devolvió una lista de asignaciones no válida.',
    );
  }
  return (response['items'] as List)
      .whereType<Map>()
      .map(CollectorTrackingAssignment.fromJson)
      .toList(growable: false);
}

CollectorTrackingAssignment? selectCollectorTrackingAssignment(
  List<CollectorTrackingAssignment> assignments, {
  String? currentKey,
}) {
  if (assignments.isEmpty) return null;
  for (final assignment in assignments) {
    if (assignment.key == currentKey) return assignment;
  }
  return assignments.first;
}

bool isValidCollectorTrackingFix({
  required double latitude,
  required double longitude,
  required double accuracyMeters,
  double maxAccuracyMeters = 50,
}) =>
    latitude.isFinite &&
    latitude >= -90 &&
    latitude <= 90 &&
    longitude.isFinite &&
    longitude >= -180 &&
    longitude <= 180 &&
    accuracyMeters.isFinite &&
    accuracyMeters >= 0 &&
    accuracyMeters <= maxAccuracyMeters;

bool isFreshCollectorTrackingFix({
  required DateTime capturedAt,
  DateTime? newerThan,
  DateTime? now,
  Duration maxAge = const Duration(minutes: 1),
}) {
  final age = (now ?? DateTime.now()).toUtc().difference(capturedAt.toUtc());
  return age <= maxAge &&
      age >= const Duration(seconds: -30) &&
      (newerThan == null || capturedAt.isAfter(newerThan));
}

const collectorLocationUpdateInterval = Duration(minutes: 5);
