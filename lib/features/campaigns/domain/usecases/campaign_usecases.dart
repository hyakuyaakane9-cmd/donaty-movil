import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_history_entry.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_input.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_readiness.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_classification.dart';
import 'package:donaty_movil/features/campaigns/domain/repositories/campaign_repository.dart';

class GetCampaignsUseCase {
  final CampaignRepository repository;

  GetCampaignsUseCase(this.repository);

  Future<List<Campaign>> call({
    String query = '',
    String periodoAcademico = '',
  }) =>
      repository.getCampaigns(query: query, periodoAcademico: periodoAcademico);
}

class GetCollectorCampaignHistoryUseCase {
  final CampaignRepository repository;

  GetCollectorCampaignHistoryUseCase(this.repository);

  Future<List<Campaign>> call({
    required String collectorId,
    String query = '',
    String periodoAcademico = '',
  }) => repository.getCollectorCampaignHistory(
    collectorId: collectorId,
    query: query,
    periodoAcademico: periodoAcademico,
  );
}

class GetCampaignHistoryUseCase {
  final CampaignRepository repository;

  GetCampaignHistoryUseCase(this.repository);

  Future<List<CampaignHistoryEntry>> call({
    String query = '',
    String periodoAcademico = '',
    String campaignId = '',
    String status = '',
    String collectorId = '',
  }) => repository.getCampaignHistory(
    query: query,
    periodoAcademico: periodoAcademico,
    campaignId: campaignId,
    status: status,
    collectorId: collectorId,
  );
}

class GetCampaignDeliveryReadinessUseCase {
  final CampaignRepository repository;

  GetCampaignDeliveryReadinessUseCase(this.repository);

  Future<CampaignDeliveryReadiness> call(String campaignId) =>
      repository.getCampaignDeliveryReadiness(campaignId);
}

class RegisterCampaignDeliveryUseCase {
  final CampaignRepository repository;

  RegisterCampaignDeliveryUseCase(this.repository);

  Future<CampaignDelivery> call(
    String campaignId,
    CampaignDeliveryInput input,
  ) => repository.registerCampaignDelivery(campaignId, input);
}

class GetCampaignDeliveryUseCase {
  final CampaignRepository repository;

  GetCampaignDeliveryUseCase(this.repository);

  Future<CampaignDelivery?> call(String campaignId) =>
      repository.getCampaignDelivery(campaignId);
}

class GetCampaignClassificationsUseCase {
  final CampaignRepository repository;

  GetCampaignClassificationsUseCase(this.repository);

  Future<List<CampaignClassification>> call({
    required String campaignId,
    String? pointId,
  }) => repository.getCampaignClassifications(
    campaignId: campaignId,
    pointId: pointId,
  );
}
