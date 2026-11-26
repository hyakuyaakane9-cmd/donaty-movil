import 'package:donaty_movil/features/donation_admin/data/datasources/donation_admin_remote_datasource.dart';
import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';
import 'package:donaty_movil/features/donation_admin/domain/repositories/donation_admin_repository.dart';

class DonationAdminRepositoryImpl implements DonationAdminRepository {
  final DonationAdminRemoteDataSource remote;

  DonationAdminRepositoryImpl(this.remote);

  @override
  Future<List<AdminDonation>> getDonations() => remote.getDonations();

  @override
  Future<List<AssignableCollector>> getAssignableCollectors() =>
      remote.getAssignableCollectors();

  @override
  Future<AssignResult> assign({
    required String donationId,
    required String collectorId,
  }) {
    return remote.assign(donationId: donationId, collectorId: collectorId);
  }
}
