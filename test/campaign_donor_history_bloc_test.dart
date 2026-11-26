import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_history_entry.dart';
import 'package:donaty_movil/features/campaigns/domain/repositories/campaign_repository.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_input.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_readiness.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_classification.dart';
import 'package:donaty_movil/features/campaigns/domain/usecases/campaign_usecases.dart';
import 'package:donaty_movil/features/campaigns/presentation/bloc/campaigns_bloc.dart';

void main() {
  test(
    'donor campaign load merges history while preserving campaign images',
    () async {
      final repository = _CampaignRepositoryFake(
        campaigns: [
          const Campaign(
            id: 'active-campaign',
            titulo: 'Activa',
            descripcion: '',
            estadoTexto: 'activa',
          ),
        ],
        history: [
          CampaignHistoryEntry(
            id: 'finished-campaign',
            name: 'Finalizada',
            periodoAcademico: '2026-A',
            registeredAt: null,
            startsAt: DateTime(2026, 1, 1),
            endsAt: DateTime(2026, 1, 31),
            totalGoods: null,
            totalDonations: 3,
            status: 'finalizada',
            collectors: const [],
            imageUrl: 'https://cdn.example.test/campaign.jpg',
          ),
        ],
      );
      final bloc = CampaignsBloc(
        GetCampaignsUseCase(repository),
        getCampaignHistoryUseCase: GetCampaignHistoryUseCase(repository),
      );
      final result = bloc.stream.firstWhere(
        (state) => state is CampaignsLoaded,
      );

      bloc.add(const CampaignsRequested(includeDonorHistory: true));

      final state = await result as CampaignsLoaded;
      final finished = state.campaigns.singleWhere(
        (campaign) => campaign.id == 'finished-campaign',
      );
      expect(finished.status, CampaignStatus.finished);
      expect(finished.imagenUrl, 'https://cdn.example.test/campaign.jpg');
      expect(repository.historyRequested, isTrue);
      await bloc.close();
    },
  );

  test(
    'donor history failure keeps the normal campaign list visible',
    () async {
      final repository = _CampaignRepositoryFake(
        campaigns: const [
          Campaign(
            id: 'active-campaign',
            titulo: 'Activa',
            descripcion: '',
            estadoTexto: 'activa',
          ),
        ],
        historyFailure: const Failure('Sin permiso para consultar historial'),
      );
      final bloc = CampaignsBloc(
        GetCampaignsUseCase(repository),
        getCampaignHistoryUseCase: GetCampaignHistoryUseCase(repository),
      );
      final result = bloc.stream.firstWhere(
        (state) => state is CampaignsHistoryFailure,
      );

      bloc.add(const CampaignsRequested(includeDonorHistory: true));

      final state = await result as CampaignsHistoryFailure;
      expect(state.campaigns.map((campaign) => campaign.id), [
        'active-campaign',
      ]);
      expect(state.message, 'Sin permiso para consultar historial');
      await bloc.close();
    },
  );
}

class _CampaignRepositoryFake implements CampaignRepository {
  final List<Campaign> campaigns;
  final List<CampaignHistoryEntry> history;
  final Failure? historyFailure;
  bool historyRequested = false;

  _CampaignRepositoryFake({
    this.campaigns = const [],
    this.history = const [],
    this.historyFailure,
  });

  @override
  Future<List<Campaign>> getCampaigns({
    String query = '',
    String periodoAcademico = '',
  }) async => campaigns;

  @override
  Future<List<CampaignHistoryEntry>> getCampaignHistory({
    String query = '',
    String periodoAcademico = '',
    String campaignId = '',
    String status = '',
    String collectorId = '',
  }) async {
    historyRequested = true;
    final failure = historyFailure;
    if (failure != null) throw failure;
    return history;
  }

  @override
  Future<List<Campaign>> getCollectorCampaignHistory({
    required String collectorId,
    String query = '',
    String periodoAcademico = '',
  }) => throw UnimplementedError();

  @override
  Future<CampaignDeliveryReadiness> getCampaignDeliveryReadiness(
    String campaignId,
  ) => throw UnimplementedError();

  @override
  Future<CampaignDelivery> registerCampaignDelivery(
    String campaignId,
    CampaignDeliveryInput input,
  ) => throw UnimplementedError();

  @override
  Future<CampaignDelivery?> getCampaignDelivery(String campaignId) =>
      throw UnimplementedError();

  @override
  Future<List<CampaignClassification>> getCampaignClassifications({
    required String campaignId,
    String? pointId,
  }) => throw UnimplementedError();
}
