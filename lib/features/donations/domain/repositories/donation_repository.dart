import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_image_analysis.dart';
import 'package:donaty_movil/features/donations/domain/entities/classified_product.dart';

abstract class DonationRepository {
  Future<DonationImageAnalysis> analyzeDonationImage({
    required String imagePath,
    required String campaignId,
    required String categoryId,
  });

  // Donante con cuenta
  Future<List<Donation>> getMyDonations();

  Future<DonationActionResult> createDonation(DonationInput input);

  Future<DonationActionResult> updateDonation(String id, DonationInput input);

  Future<DonationActionResult> deleteDonation(String id);

  // Recolector
  Future<List<Donation>> getAssignedDonations();
  Future<List<Donation>> getCampaignCollectorHistory({
    required String campaignId,
    String query = '',
    String periodoAcademico = '',
    String estado = '',
    String collectorId = '',
  });
  Future<Donation> getDonationById(String id);

  Future<DonationActionResult> markPendingPickup(String id);

  Future<DonationActionResult> collectDonation(
    String id, {
    List<String> evidencePaths = const [],
    String idempotencyKey = '',
  });

  Future<DonationActionResult> classifyDonation(
    String id, {
    required List<ClassifiedProduct> products,
  });

  Future<DonationActionResult> startDelivery(String id);

  Future<DonationActionResult> deliverDonation(
    String id, {
    required List<String> evidencePaths,
    required String idempotencyKey,
    required Map<String, String> deliveryDetails,
  });

  Future<DonationActionResult> returnDonation(
    String id,
    String reason, {
    List<String> evidencePaths = const [],
    String idempotencyKey = '',
  });

  Future<DonationActionResult> confirmReturn(
    String id, {
    List<String> evidencePaths = const [],
    String idempotencyKey = '',
  });

  // Registrar una donación de una persona sin cuenta.
  Future<DonationActionResult> registerExternalDonation({
    required ExternalDonorInput donor,
    required DonationInput donation,
  });
}
