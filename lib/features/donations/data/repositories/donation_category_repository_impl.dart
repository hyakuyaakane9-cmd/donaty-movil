import 'package:donaty_movil/features/donations/data/datasources/donation_category_remote_datasource.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/domain/repositories/donation_category_repository.dart';

class DonationCategoryRepositoryImpl implements DonationCategoryRepository {
  final DonationCategoryRemoteDataSource remote;

  DonationCategoryRepositoryImpl(this.remote);

  @override
  Future<List<DonationCategory>> getActiveCategories({String? campaignId}) =>
      remote.getActiveCategories(campaignId: campaignId);

  @override
  Future<List<DonationCategory>> getCampaignCategories(String campaignId) =>
      remote.getCampaignCategories(campaignId);

  @override
  Future<DonationCategory> createCategory({
    String? campaignId,
    required String name,
    required String description,
    required String formTitle,
    required String formDescription,
    required String iconKey,
    int? maxUnitsPerDonation,
    required List<Map<String, dynamic>> fields,
  }) => remote.createCategory(
    campaignId: campaignId,
    name: name,
    description: description,
    formTitle: formTitle,
    formDescription: formDescription,
    iconKey: iconKey,
    maxUnitsPerDonation: maxUnitsPerDonation,
    fields: fields,
  );

  @override
  Future<DonationCategory> updateCategory({
    required String id,
    required String name,
    required String description,
    required String formTitle,
    required String formDescription,
    required String iconKey,
    int? maxUnitsPerDonation,
    required List<Map<String, dynamic>> fields,
  }) => remote.updateCategory(
    id: id,
    name: name,
    description: description,
    formTitle: formTitle,
    formDescription: formDescription,
    iconKey: iconKey,
    maxUnitsPerDonation: maxUnitsPerDonation,
    fields: fields,
  );

  @override
  Future<DonationCategory> setCategoryActive(String id, bool active) =>
      remote.setCategoryActive(id, active);

  @override
  Future<void> deleteCategory(String id) => remote.deleteCategory(id);

  @override
  Future<List<CategoryDonation>> getCategoryDonations(String id) =>
      remote.getCategoryDonations(id);
}
