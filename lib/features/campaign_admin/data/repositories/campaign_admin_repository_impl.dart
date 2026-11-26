import 'package:donaty_movil/features/campaign_admin/data/datasources/campaign_admin_remote_datasource.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/domain/repositories/campaign_admin_repository.dart';

class CampaignAdminRepositoryImpl implements CampaignAdminRepository {
  final CampaignAdminRemoteDataSource remote;

  CampaignAdminRepositoryImpl(this.remote);

  @override
  Future<List<AdminCampaign>> getCampaigns() => remote.getCampaigns();

  @override
  Future<CampaignSaveResult> createCampaign(CampaignInput input) =>
      remote.createCampaign(input);

  @override
  Future<CampaignSaveResult> updateCampaign(String id, CampaignInput input) =>
      remote.updateCampaign(id, input);

  @override
  Future<CampaignSaveResult> setActive(String id, bool active) =>
      remote.setActive(id, active);

  @override
  Future<CampaignSaveResult> setStatus(String id, String status) =>
      remote.setStatus(id, status);

  @override
  Future<CampaignDeleteResult> deleteCampaign(String id) =>
      remote.deleteCampaign(id);

  @override
  Future<CampaignDonationsResult> getDonations(String id) =>
      remote.getDonations(id);

  @override
  Future<List<CampaignCollectionPoint>> getCollectionPoints(
    String campaignId,
  ) => remote.getCollectionPoints(campaignId);

  @override
  Future<List<CampaignCollectorPointRole>> getCollectorPointRoles(
    String campaignId,
  ) => remote.getCollectorPointRoles(campaignId);
}
