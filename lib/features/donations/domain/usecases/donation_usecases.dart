import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_image_analysis.dart';
import 'package:donaty_movil/features/donations/domain/entities/classified_product.dart';
import 'package:donaty_movil/features/donations/domain/repositories/donation_repository.dart';

class GetMyDonationsUseCase {
  final DonationRepository repository;

  GetMyDonationsUseCase(this.repository);

  Future<List<Donation>> call() {
    return repository.getMyDonations();
  }
}

class AnalyzeDonationImageUseCase {
  final DonationRepository repository;

  AnalyzeDonationImageUseCase(this.repository);

  Future<DonationImageAnalysis> call({
    required String imagePath,
    required String campaignId,
    required String categoryId,
  }) {
    return repository.analyzeDonationImage(
      imagePath: imagePath,
      campaignId: campaignId,
      categoryId: categoryId,
    );
  }
}

/// Registra una donación nueva o actualiza una existente.
class SaveDonationUseCase {
  final DonationRepository repository;

  SaveDonationUseCase(this.repository);

  Future<DonationActionResult> call(String? id, DonationInput input) {
    if (id == null) {
      return repository.createDonation(input);
    }

    return repository.updateDonation(id, input);
  }
}

class DeleteDonationUseCase {
  final DonationRepository repository;

  DeleteDonationUseCase(this.repository);

  Future<DonationActionResult> call(String id) {
    return repository.deleteDonation(id);
  }
}

/// Obtiene las donaciones asignadas al recolector autenticado.
class GetCollectorDonationsUseCase {
  final DonationRepository repository;

  GetCollectorDonationsUseCase(this.repository);

  Future<CollectorDonations> call() async =>
      CollectorDonations(assigned: await repository.getAssignedDonations());
}

class GetDonationByIdUseCase {
  final DonationRepository repository;

  GetDonationByIdUseCase(this.repository);

  Future<Donation> call(String id) => repository.getDonationById(id);
}

class GetCampaignCollectorHistoryUseCase {
  final DonationRepository repository;

  GetCampaignCollectorHistoryUseCase(this.repository);

  Future<List<Donation>> call({
    required String campaignId,
    String query = '',
    String periodoAcademico = '',
    String estado = '',
    String collectorId = '',
  }) => repository.getCampaignCollectorHistory(
    campaignId: campaignId,
    query: query,
    periodoAcademico: periodoAcademico,
    estado: estado,
    collectorId: collectorId,
  );
}

/// Registra una donación física de una persona que todavía no tiene cuenta.
/// Requiere que el repositorio implemente registerExternalDonation.
class RegisterExternalDonationUseCase {
  final DonationRepository repository;

  RegisterExternalDonationUseCase(this.repository);

  Future<DonationActionResult> call({
    required ExternalDonorInput donor,
    required DonationInput donation,
  }) {
    return repository.registerExternalDonation(
      donor: donor,
      donation: donation,
    );
  }
}

/// Ejecuta acciones sobre una donación asignada al recolector.
class RunCollectorActionUseCase {
  final DonationRepository repository;

  RunCollectorActionUseCase(this.repository);

  Future<DonationActionResult> call(
    String id,
    CollectorAction action, {
    String reason = '',
    List<ClassifiedProduct> classifiedProducts = const [],
    List<String> evidencePaths = const [],
    String idempotencyKey = '',
    Map<String, String> deliveryDetails = const {},
  }) async {
    switch (action) {
      case CollectorAction.markPendingPickup:
        return repository.markPendingPickup(id);

      case CollectorAction.collect:
        return repository.collectDonation(
          id,
          evidencePaths: evidencePaths,
          idempotencyKey: idempotencyKey,
        );

      case CollectorAction.classify:
        return repository.classifyDonation(id, products: classifiedProducts);

      case CollectorAction.startDelivery:
        return repository.startDelivery(id);

      case CollectorAction.deliver:
        return repository.deliverDonation(
          id,
          evidencePaths: evidencePaths,
          idempotencyKey: idempotencyKey,
          deliveryDetails: deliveryDetails,
        );
      case CollectorAction.returnToDonor:
        return repository.returnDonation(
          id,
          reason,
          evidencePaths: evidencePaths,
          idempotencyKey: idempotencyKey,
        );
      case CollectorAction.confirmReturn:
        return repository.confirmReturn(
          id,
          evidencePaths: evidencePaths,
          idempotencyKey: idempotencyKey,
        );
    }
  }
}
