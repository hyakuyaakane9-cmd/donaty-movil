import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';

abstract class CampaignAdminRepository {
  Future<List<AdminCampaign>> getCampaigns();

  Future<CampaignSaveResult> createCampaign(CampaignInput input);

  Future<CampaignSaveResult> updateCampaign(String id, CampaignInput input);

  Future<CampaignSaveResult> setActive(String id, bool active);

  Future<CampaignSaveResult> setStatus(String id, String status);

  Future<CampaignDeleteResult> deleteCampaign(String id);

  Future<CampaignDonationsResult> getDonations(String id);

  Future<List<CampaignCollectionPoint>> getCollectionPoints(String campaignId);

  Future<List<CampaignCollectorPointRole>> getCollectorPointRoles(
    String campaignId,
  );
}
