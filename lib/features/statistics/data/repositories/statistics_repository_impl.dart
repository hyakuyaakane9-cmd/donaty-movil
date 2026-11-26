import 'package:donaty_movil/features/statistics/data/datasources/statistics_remote_datasource.dart';
import 'package:donaty_movil/features/statistics/domain/entities/statistics.dart';
import 'package:donaty_movil/features/statistics/domain/repositories/statistics_repository.dart';

class StatisticsRepositoryImpl implements StatisticsRepository {
  final StatisticsRemoteDataSource remote;

  StatisticsRepositoryImpl(this.remote);

  @override
  Future<GeneralStatistics> getGeneral(String period) =>
      remote.getGeneral(period);

  @override
  Future<CampaignStatistics> getCampaign(String id, String period) =>
      remote.getCampaign(id, period);
}
