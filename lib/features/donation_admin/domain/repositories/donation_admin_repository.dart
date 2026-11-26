import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';

abstract class DonationAdminRepository {
  Future<List<AdminDonation>> getDonations();

  Future<List<AssignableCollector>> getAssignableCollectors();

  Future<AssignResult> assign({
    required String donationId,
    required String collectorId,
  });
}
