import 'package:donaty_movil/features/campaigns/data/datasources/campaign_remote_datasource.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_history_entry.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_input.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_readiness.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_classification.dart';
import 'package:donaty_movil/features/campaigns/domain/repositories/campaign_repository.dart';

class CampaignRepositoryImpl implements CampaignRepository {
  final CampaignRemoteDataSource remote;

  CampaignRepositoryImpl(this.remote);

  @override
  Future<List<Campaign>> getCampaigns({
    String query = '',
    String periodoAcademico = '',
  }) => remote.getCampaigns(query: query, periodoAcademico: periodoAcademico);

  @override
  Future<List<Campaign>> getCollectorCampaignHistory({
    required String collectorId,
    String query = '',
    String periodoAcademico = '',
  }) => remote.getCollectorCampaignHistory(
    collectorId: collectorId,
    query: query,
    periodoAcademico: periodoAcademico,
  );

  @override
  Future<List<CampaignHistoryEntry>> getCampaignHistory({
    String query = '',
    String periodoAcademico = '',
    String campaignId = '',
    String status = '',
    String collectorId = '',
  }) => remote.getCampaignHistory(
    query: query,
    periodoAcademico: periodoAcademico,
    campaignId: campaignId,
    status: status,
    collectorId: collectorId,
  );

  @override
  Future<CampaignDeliveryReadiness> getCampaignDeliveryReadiness(
    String campaignId,
  ) => remote.getCampaignDeliveryReadiness(campaignId);

  @override
  Future<CampaignDelivery> registerCampaignDelivery(
    String campaignId,
    CampaignDeliveryInput input,
  ) => remote.registerCampaignDelivery(campaignId, input);

  @override
  Future<CampaignDelivery?> getCampaignDelivery(String campaignId) =>
      remote.getCampaignDelivery(campaignId);

  @override
  Future<List<CampaignClassification>> getCampaignClassifications({
    required String campaignId,
    String? pointId,
  }) => remote.getCampaignClassifications(
    campaignId: campaignId,
    pointId: pointId,
  );
}
