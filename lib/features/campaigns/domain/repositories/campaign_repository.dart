import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_history_entry.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_input.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_readiness.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_classification.dart';

abstract class CampaignRepository {
  Future<List<Campaign>> getCampaigns({
    String query = '',
    String periodoAcademico = '',
  });

  Future<List<Campaign>> getCollectorCampaignHistory({
    required String collectorId,
    String query = '',
    String periodoAcademico = '',
  });

  Future<List<CampaignHistoryEntry>> getCampaignHistory({
    String query = '',
    String periodoAcademico = '',
    String campaignId = '',
    String status = '',
    String collectorId = '',
  });

  Future<CampaignDeliveryReadiness> getCampaignDeliveryReadiness(
    String campaignId,
  );

  Future<CampaignDelivery> registerCampaignDelivery(
    String campaignId,
    CampaignDeliveryInput input,
  );

  Future<CampaignDelivery?> getCampaignDelivery(String campaignId);

  Future<List<CampaignClassification>> getCampaignClassifications({
    required String campaignId,
    String? pointId,
  });
}
