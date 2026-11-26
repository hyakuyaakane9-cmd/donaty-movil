import 'package:donaty_movil/features/donations/data/datasources/donation_remote_datasource.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/entities/classified_product.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_image_analysis.dart';
import 'package:donaty_movil/features/donations/domain/repositories/donation_repository.dart';

class DonationRepositoryImpl implements DonationRepository {
  final DonationRemoteDataSource remote;

  DonationRepositoryImpl(this.remote);

  @override
  Future<DonationImageAnalysis> analyzeDonationImage({
    required String imagePath,
    required String campaignId,
    required String categoryId,
  }) => remote.analyzeDonationImage(
    imagePath: imagePath,
    campaignId: campaignId,
    categoryId: categoryId,
  );

  @override
  Future<List<Donation>> getMyDonations() => remote.getMyDonations();

  @override
  Future<DonationActionResult> createDonation(DonationInput input) =>
      remote.createDonation(input);

  @override
  Future<DonationActionResult> updateDonation(String id, DonationInput input) =>
      remote.updateDonation(id, input);

  @override
  Future<DonationActionResult> deleteDonation(String id) =>
      remote.deleteDonation(id);

  @override
  Future<DonationActionResult> registerExternalDonation({
    required ExternalDonorInput donor,
    required DonationInput donation,
  }) => remote.registerExternalDonation(donor: donor, donation: donation);

  @override
  Future<List<Donation>> getAssignedDonations() =>
      remote.getAssignedDonations();

  @override
  Future<List<Donation>> getCampaignCollectorHistory({
    required String campaignId,
    String query = '',
    String periodoAcademico = '',
    String estado = '',
    String collectorId = '',
  }) => remote.getCampaignCollectorHistory(
    campaignId: campaignId,
    query: query,
    periodoAcademico: periodoAcademico,
    estado: estado,
    collectorId: collectorId,
  );

  @override
  Future<Donation> getDonationById(String id) => remote.getDonationById(id);

  @override
  Future<DonationActionResult> markPendingPickup(String id) =>
      remote.markPendingPickup(id);

  @override
  Future<DonationActionResult> collectDonation(
    String id, {
    List<String> evidencePaths = const [],
    String idempotencyKey = '',
  }) => remote.collectDonation(
    id,
    evidencePaths: evidencePaths,
    idempotencyKey: idempotencyKey,
  );

  @override
  Future<DonationActionResult> classifyDonation(
    String id, {
    required List<ClassifiedProduct> products,
  }) => remote.classifyDonation(id, products: products);

  @override
  Future<DonationActionResult> startDelivery(String id) =>
      remote.startDelivery(id);

  @override
  Future<DonationActionResult> deliverDonation(
    String id, {
    required List<String> evidencePaths,
    required String idempotencyKey,
    required Map<String, String> deliveryDetails,
  }) => remote.deliverDonation(
    id,
    evidencePaths: evidencePaths,
    idempotencyKey: idempotencyKey,
    deliveryDetails: deliveryDetails,
  );

  @override
  Future<DonationActionResult> returnDonation(
    String id,
    String reason, {
    List<String> evidencePaths = const [],
    String idempotencyKey = '',
  }) => remote.returnDonation(
    id,
    reason,
    evidencePaths: evidencePaths,
    idempotencyKey: idempotencyKey,
  );

  @override
  Future<DonationActionResult> confirmReturn(
    String id, {
    List<String> evidencePaths = const [],
    String idempotencyKey = '',
  }) => remote.confirmReturn(
    id,
    evidencePaths: evidencePaths,
    idempotencyKey: idempotencyKey,
  );
}
