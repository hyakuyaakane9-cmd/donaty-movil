import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/domain/repositories/donation_category_repository.dart';

class GetDonationCategoriesUseCase {
  final DonationCategoryRepository repository;

  GetDonationCategoriesUseCase(this.repository);

  Future<List<DonationCategory>> call({String? campaignId}) =>
      repository.getActiveCategories(campaignId: campaignId);
}

class GetCampaignDonationCategoriesUseCase {
  final DonationCategoryRepository repository;

  GetCampaignDonationCategoriesUseCase(this.repository);

  Future<List<DonationCategory>> call(String campaignId) =>
      repository.getCampaignCategories(campaignId);
}

class CreateDonationCategoryUseCase {
  final DonationCategoryRepository repository;

  CreateDonationCategoryUseCase(this.repository);

  Future<DonationCategory> call({
    String? campaignId,
    required String name,
    required String description,
    required String formTitle,
    required String formDescription,
    required String iconKey,
    int? maxUnitsPerDonation,
    required List<Map<String, dynamic>> fields,
  }) => repository.createCategory(
    campaignId: campaignId,
    name: name,
    description: description,
    formTitle: formTitle,
    formDescription: formDescription,
    iconKey: iconKey,
    maxUnitsPerDonation: maxUnitsPerDonation,
    fields: fields,
  );
}

class UpdateDonationCategoryUseCase {
  final DonationCategoryRepository repository;

  UpdateDonationCategoryUseCase(this.repository);

  Future<DonationCategory> call({
    required String id,
    required String name,
    required String description,
    required String formTitle,
    required String formDescription,
    required String iconKey,
    int? maxUnitsPerDonation,
    required List<Map<String, dynamic>> fields,
  }) => repository.updateCategory(
    id: id,
    name: name,
    description: description,
    formTitle: formTitle,
    formDescription: formDescription,
    iconKey: iconKey,
    maxUnitsPerDonation: maxUnitsPerDonation,
    fields: fields,
  );
}

class SetDonationCategoryActiveUseCase {
  final DonationCategoryRepository repository;

  SetDonationCategoryActiveUseCase(this.repository);

  Future<DonationCategory> call(String id, bool active) =>
      repository.setCategoryActive(id, active);
}

class DeleteDonationCategoryUseCase {
  final DonationCategoryRepository repository;

  DeleteDonationCategoryUseCase(this.repository);

  Future<void> call(String id) => repository.deleteCategory(id);
}

class GetCategoryDonationsUseCase {
  final DonationCategoryRepository repository;

  GetCategoryDonationsUseCase(this.repository);

  Future<List<CategoryDonation>> call(String id) =>
      repository.getCategoryDonations(id);
}
