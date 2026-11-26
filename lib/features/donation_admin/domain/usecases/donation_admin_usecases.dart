import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';
import 'package:donaty_movil/features/donation_admin/domain/repositories/donation_admin_repository.dart';

class GetAdminDonationsUseCase {
  final DonationAdminRepository repository;

  GetAdminDonationsUseCase(this.repository);

  Future<List<AdminDonation>> call() => repository.getDonations();
}

class GetAssignableCollectorsUseCase {
  final DonationAdminRepository repository;

  GetAssignableCollectorsUseCase(this.repository);

  Future<List<AssignableCollector>> call() =>
      repository.getAssignableCollectors();
}

/// Asigna la donación si está pendiente, o la reasigna si ya estaba asignada.
class AssignDonationUseCase {
  final DonationAdminRepository repository;

  AssignDonationUseCase(this.repository);

  Future<AssignResult> call({
    required String donationId,
    required String collectorId,
  }) {
    return repository.assign(donationId: donationId, collectorId: collectorId);
  }
}
