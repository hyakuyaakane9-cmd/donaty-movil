import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';

class CampaignStatistics {
  final List<CampaignDonation> donations;

  const CampaignStatistics(this.donations);

  CampaignStatistics filtered({
    DateTime? start,
    DateTime? end,
    DonationStatus? status,
  }) {
    return CampaignStatistics(
      donations.where((donation) {
        final date = donation.createdAt;
        if (start != null &&
            (date == null || date.isBefore(_dayStart(start)))) {
          return false;
        }
        if (end != null && (date == null || date.isAfter(_dayEnd(end)))) {
          return false;
        }
        return status == null || statusOf(donation) == status;
      }).toList(),
    );
  }

  int count(DonationStatus status) =>
      donations.where((donation) => statusOf(donation) == status).length;

  static DonationStatus statusOf(CampaignDonation donation) =>
      donationStatusFromString(donation.estado);

  Map<String, int> get byCategory {
    final result = <String, int>{};
    for (final donation in donations) {
      final category = donation.categoria.trim().isEmpty
          ? 'Sin categoría'
          : donation.categoria.trim();
      result.update(category, (count) => count + 1, ifAbsent: () => 1);
    }
    return result;
  }

  static DateTime _dayStart(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime _dayEnd(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
}
