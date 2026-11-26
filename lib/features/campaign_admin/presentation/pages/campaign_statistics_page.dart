// PANTALLA: Estadísticas de campaña.
// FUNCIÓN: Consultar los datos estadísticos de la campaña seleccionada.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/statistics/domain/entities/statistics.dart';
import 'package:donaty_movil/features/statistics/presentation/bloc/statistics_bloc.dart';
import 'package:donaty_movil/features/statistics/presentation/widgets/statistics_charts.dart';

class CampaignStatisticsPage extends StatelessWidget {
  final StatisticsCampaign campaign;
  const CampaignStatisticsPage({super.key, required this.campaign});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.I<StatisticsBloc>()..add(LoadCampaignStatistics(campaign.id)),
      child: _CampaignView(campaign: campaign),
    );
  }
}

class _CampaignView extends StatelessWidget {
  final StatisticsCampaign campaign;
  const _CampaignView({required this.campaign});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const DonatyBackButton(),
        title: const Text('Detalle de campaña'),
      ),
      body: BlocBuilder<StatisticsBloc, StatisticsState>(
        builder: (context, state) {
          if (state is StatisticsLoading || state is StatisticsInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is StatisticsFailure) {
            return Center(child: Text(state.message));
          }
          final data = (state as CampaignStatisticsLoaded).data;
          return RefreshIndicator(
            onRefresh: () async => context.read<StatisticsBloc>().add(
              LoadCampaignStatistics(campaign.id, state.period),
            ),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _Header(campaign: data.campaign),
                const SizedBox(height: 16),
                _PeriodSelector(period: state.period),
                const SizedBox(height: 16),
                _Metrics(data.totals),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: CampaignDonationGoal(
                      donations: data.campaign.donations,
                      goal: data.campaign.donationGoal,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _DetailChart(
                  title: 'Evolución de donaciones',
                  points: data.evolution,
                ),
                _DetailDonut(
                  title: 'Donaciones por estado',
                  points: data.byState,
                ),
                _DetailChart(
                  title: 'Donaciones por categoría',
                  points: data.byCategory,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final StatisticsCampaign campaign;
  const _Header({required this.campaign});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: const Color(0xFFEAF3FF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (campaign.imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  campaign.imageUrl,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            if (campaign.imageUrl.isNotEmpty) const SizedBox(height: 12),
            Text(
              campaign.name.isEmpty ? 'Campaña sin nombre' : campaign.name,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            if (campaign.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(campaign.description),
            ],
            const SizedBox(height: 8),
            Text(
              campaign.active ? 'Activa' : 'Finalizada',
              style: TextStyle(
                color: campaign.active ? Colors.green : Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  final String period;
  const _PeriodSelector({required this.period});

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: period,
      decoration: const InputDecoration(
        labelText: 'Período',
        border: OutlineInputBorder(),
      ),
      items: const [
        DropdownMenuItem(value: '7d', child: Text('Últimos 7 días')),
        DropdownMenuItem(value: '30d', child: Text('Últimos 30 días')),
        DropdownMenuItem(value: '3m', child: Text('Últimos 3 meses')),
        DropdownMenuItem(value: 'all', child: Text('Todo el período')),
      ],
      onChanged: (value) {
        if (value != null) {
          final bloc = context.read<StatisticsBloc>();
          bloc.add(
            LoadCampaignStatistics(
              bloc.state is CampaignStatisticsLoaded
                  ? campaignIdFromState(bloc.state)
                  : '',
              value,
            ),
          );
        }
      },
    );
  }
}

String campaignIdFromState(StatisticsState state) =>
    (state as CampaignStatisticsLoaded).data.campaign.id;

class _Metrics extends StatelessWidget {
  final StatisticsTotals totals;
  const _Metrics(this.totals);
  @override
  Widget build(BuildContext context) => GridView.count(
    crossAxisCount: 2,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    mainAxisSpacing: 10,
    crossAxisSpacing: 10,
    childAspectRatio: 1.7,
    children:
        [
              ('Recibidas', totals.total),
              ('Completadas', totals.completed),
              ('En proceso', totals.inProcess),
              ('Pendientes', totals.pending),
            ]
            .map(
              (item) => Card(
                elevation: 0,
                color: const Color(0xFFF1F6FB),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.$2}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(item.$1),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
  );
}

class _DetailChart extends StatelessWidget {
  final String title;
  final List<StatisticsPoint> points;
  const _DetailChart({required this.title, required this.points});
  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFDCE6F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            StatisticsBarChart(
              points: points,
              emptyMessage: 'Esta campaña no tiene donaciones en el período.',
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailDonut extends StatelessWidget {
  final String title;
  final List<StatisticsPoint> points;

  const _DetailDonut({required this.title, required this.points});

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Color(0xFFDCE6F0)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          StatisticsDonutChart(
            points: points,
            emptyMessage: 'Esta campaña no tiene donaciones en el período.',
          ),
        ],
      ),
    ),
  );
}
