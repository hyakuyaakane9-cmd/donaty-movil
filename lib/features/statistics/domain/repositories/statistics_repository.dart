import 'package:donaty_movil/features/statistics/domain/entities/statistics.dart';

abstract class StatisticsRepository {
  Future<GeneralStatistics> getGeneral(String period);
  Future<CampaignStatistics> getCampaign(String id, String period);
}
