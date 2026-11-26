import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/admin_statistics_page.dart';
import 'package:donaty_movil/features/statistics/domain/entities/statistics.dart';
import 'package:donaty_movil/features/statistics/domain/repositories/statistics_repository.dart';
import 'package:donaty_movil/features/statistics/domain/usecases/statistics_usecases.dart';
import 'package:donaty_movil/features/statistics/presentation/bloc/statistics_bloc.dart';

void main() {
  tearDown(() async => GetIt.I.reset());

  testWidgets(
    'statistics screen renders real chart sections and goal progress',
    (tester) async {
      final repository = _StatisticsRepository();
      GetIt.I.registerFactory(
        () => StatisticsBloc(
          getGeneral: GetGeneralStatisticsUseCase(repository),
          getCampaign: GetCampaignStatisticsUseCase(repository),
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AdminStatisticsPage())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Estadísticas'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Donaciones por estado'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Donaciones por estado'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Donaciones por categoría'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Donaciones por categoría'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Donaciones por campaña'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Donaciones por campaña'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('105.0% de la meta'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('105.0% de la meta'), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    },
  );
}

class _StatisticsRepository implements StatisticsRepository {
  final _campaign = const StatisticsCampaign(
    id: 'campaign-1',
    name: 'Campaña real',
    description: '',
    imageUrl: '',
    active: true,
    startDate: null,
    endDate: null,
    donations: 105,
    completedDonations: 80,
    donationGoal: 100,
  );

  @override
  Future<GeneralStatistics> getGeneral(String period) async =>
      GeneralStatistics(
        totals: const StatisticsTotals(
          total: 105,
          completed: 80,
          pending: 5,
          inProcess: 20,
        ),
        byState: const [StatisticsPoint(label: 'entregada', total: 80)],
        byCategory: const [StatisticsPoint(label: 'Alimentos', total: 105)],
        evolution: const [StatisticsPoint(label: '2026-11-04', total: 105)],
        campaigns: [_campaign],
      );

  @override
  Future<CampaignStatistics> getCampaign(String id, String period) async =>
      CampaignStatistics(
        campaign: _campaign,
        totals: const StatisticsTotals(
          total: 105,
          completed: 80,
          pending: 5,
          inProcess: 20,
        ),
        byState: const [StatisticsPoint(label: 'entregada', total: 80)],
        byCategory: const [StatisticsPoint(label: 'Alimentos', total: 105)],
        evolution: const [],
      );
}
