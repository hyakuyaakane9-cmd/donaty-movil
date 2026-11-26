import 'package:donaty_movil/features/donations/domain/entities/donation.dart';

bool isPrincipalCollectorRole(String role) =>
    role.trim().toLowerCase().contains('principal');

DonationStatus collectorVisibleStatus(
  dynamic rawStatus, {
  required bool isPrincipal,
}) {
  final status = donationStatusFromString(rawStatus?.toString() ?? '');
  if (status == DonationStatus.unknown) return status;

  final maximumStatus = isPrincipal
      ? DonationStatus.delivered
      : DonationStatus.inDelivery;
  return status.chronologyOrder <= maximumStatus.chronologyOrder
      ? status
      : maximumStatus;
}

String collectorVisibleStatusLabel(
  dynamic rawStatus, {
  required bool isPrincipal,
}) {
  final status = collectorVisibleStatus(rawStatus, isPrincipal: isPrincipal);
  return status == DonationStatus.unknown
      ? rawStatus?.toString().trim() ?? ''
      : status.label;
}

List<Map<String, dynamic>> collectorVisibleTraceHistory(
  Iterable<Map<String, dynamic>> history, {
  required bool isPrincipal,
}) {
  final maximumOrder = isPrincipal
      ? DonationStatus.delivered.chronologyOrder
      : DonationStatus.inDelivery.chronologyOrder;
  return history.where((event) {
    final status = donationStatusFromString(event['estado']?.toString() ?? '');
    return status != DonationStatus.unknown &&
        status.chronologyOrder <= maximumOrder;
  }).toList();
}
