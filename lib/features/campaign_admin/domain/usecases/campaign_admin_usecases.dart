import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/domain/repositories/campaign_admin_repository.dart';

class GetAdminCampaignsUseCase {
  final CampaignAdminRepository repository;

  GetAdminCampaignsUseCase(this.repository);

  Future<List<AdminCampaign>> call() => repository.getCampaigns();
}

/// Crea la campaña si [id] es null; si no, edita la existente.
class SaveCampaignUseCase {
  final CampaignAdminRepository repository;

  SaveCampaignUseCase(this.repository);

  Future<CampaignSaveResult> call(String? id, CampaignInput input) {
    return id == null
        ? repository.createCampaign(input)
        : repository.updateCampaign(id, input);
  }
}

class SetCampaignActiveUseCase {
  final CampaignAdminRepository repository;

  SetCampaignActiveUseCase(this.repository);

  Future<CampaignSaveResult> call(String id, bool active) =>
      repository.setActive(id, active);
}

class SetCampaignStatusUseCase {
  final CampaignAdminRepository repository;

  SetCampaignStatusUseCase(this.repository);

  Future<CampaignSaveResult> call(String id, String status) =>
      repository.setStatus(id, status);
}

class DeleteCampaignUseCase {
  final CampaignAdminRepository repository;

  DeleteCampaignUseCase(this.repository);

  Future<CampaignDeleteResult> call(String id) => repository.deleteCampaign(id);
}

class GetCampaignDonationsUseCase {
  final CampaignAdminRepository repository;

  GetCampaignDonationsUseCase(this.repository);

  Future<CampaignDonationsResult> call(String id) =>
      repository.getDonations(id);
}

class GetCampaignCollectionPointsUseCase {
  final CampaignAdminRepository repository;

  GetCampaignCollectionPointsUseCase(this.repository);

  Future<List<CampaignCollectionPoint>> call(String campaignId) =>
      repository.getCollectionPoints(campaignId);
}

class GetCampaignCollectorPointRolesUseCase {
  final CampaignAdminRepository repository;

  GetCampaignCollectorPointRolesUseCase(this.repository);

  Future<List<CampaignCollectorPointRole>> call(String campaignId) =>
      repository.getCollectorPointRoles(campaignId);
}
