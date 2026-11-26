import 'package:donaty_movil/features/statistics/domain/entities/statistics.dart';
import 'package:donaty_movil/features/statistics/domain/repositories/statistics_repository.dart';

class GetGeneralStatisticsUseCase {
  final StatisticsRepository repository;

  GetGeneralStatisticsUseCase(this.repository);

  Future<GeneralStatistics> call(String period) =>
      repository.getGeneral(period);
}

class GetCampaignStatisticsUseCase {
  final StatisticsRepository repository;

  GetCampaignStatisticsUseCase(this.repository);

  Future<CampaignStatistics> call(String id, String period) =>
      repository.getCampaign(id, period);
}
