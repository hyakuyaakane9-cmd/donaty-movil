import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';

abstract class DonationCategoryRepository {
  Future<List<DonationCategory>> getActiveCategories({String? campaignId});
  Future<List<DonationCategory>> getCampaignCategories(String campaignId);
  Future<DonationCategory> createCategory({
    String? campaignId,
    required String name,
    required String description,
    required String formTitle,
    required String formDescription,
    required String iconKey,
    int? maxUnitsPerDonation,
    required List<Map<String, dynamic>> fields,
  });
  Future<DonationCategory> updateCategory({
    required String id,
    required String name,
    required String description,
    required String formTitle,
    required String formDescription,
    required String iconKey,
    int? maxUnitsPerDonation,
    required List<Map<String, dynamic>> fields,
  });
  Future<DonationCategory> setCategoryActive(String id, bool active);
  Future<void> deleteCategory(String id);
  Future<List<CategoryDonation>> getCategoryDonations(String id);
}
