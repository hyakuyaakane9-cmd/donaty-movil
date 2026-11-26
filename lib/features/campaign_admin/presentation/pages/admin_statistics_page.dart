import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:donaty_movil/features/statistics/domain/entities/statistics.dart';
import 'package:donaty_movil/features/statistics/presentation/bloc/statistics_bloc.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_statistics_page.dart';
import 'package:donaty_movil/features/statistics/presentation/widgets/statistics_charts.dart';

class AdminStatisticsPage extends StatelessWidget {
  const AdminStatisticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.I<StatisticsBloc>()..add(const LoadGeneralStatistics()),
      child: const _GeneralView(),
    );
  }
}

class _GeneralView extends StatelessWidget {
  const _GeneralView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StatisticsBloc, StatisticsState>(
      builder: (context, state) {
        if (state is StatisticsLoading || state is StatisticsInitial) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is StatisticsFailure) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 44),
                  const SizedBox(height: 12),
                  Text(state.message, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.read<StatisticsBloc>().add(
                      const LoadGeneralStatistics(),
                    ),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        }
        final data = (state as GeneralStatisticsLoaded).data;
        return RefreshIndicator(
          onRefresh: () async => context.read<StatisticsBloc>().add(
            LoadGeneralStatistics(state.period),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              const Text(
                'Estadísticas',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'Resumen general de la plataforma',
                style: TextStyle(color: Color(0xFF566575)),
              ),
              const SizedBox(height: 18),
              _Metrics(data.totals, general: true),
              if (data.totals.total == 0) ...[
                const SizedBox(height: 8),
                const _EmptyStatistics(),
              ],
              const SizedBox(height: 18),
              _ChartCard(
                title: 'Evolución de donaciones',
                points: data.evolution,
              ),
              _DonutCard(title: 'Donaciones por estado', points: data.byState),
              _ChartCard(
                title: 'Donaciones por categoría',
                points: data.byCategory,
              ),
              _ChartCard(
                title: 'Donaciones por campaña',
                points: data.campaigns
                    .map(
                      (campaign) => StatisticsPoint(
                        label: campaign.name,
                        total: campaign.donations,
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              const Text(
                'Campañas',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (data.campaigns.isEmpty)
                const _Message(message: 'No hay campañas registradas.')
              else
                ...data.campaigns.map((campaign) => _CampaignTile(campaign)),
            ],
          ),
        );
      },
    );
  }
}

class _Metrics extends StatelessWidget {
  final StatisticsTotals totals;
  final bool general;
  const _Metrics(this.totals, {this.general = false});

  @override
  Widget build(BuildContext context) {
    final items = general
        ? [
            ('Donaciones', totals.total, Icons.volunteer_activism),
            ('Usuarios activos', totals.activeUsers, Icons.people_alt_outlined),
            (
              'Campañas activas',
              totals.activeCampaigns,
              Icons.campaign_outlined,
            ),
            ('Finalizadas', totals.finalized, Icons.check_circle_outline),
          ]
        : [
            ('Recibidas', totals.total, Icons.volunteer_activism),
            ('Completadas', totals.completed, Icons.check_circle_outline),
            ('En proceso', totals.inProcess, Icons.sync),
            ('Pendientes', totals.pending, Icons.pending_actions),
          ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.65,
      children: items
          .map(
            (item) => Card(
              elevation: 0,
              color: const Color(0xFFEAF3FF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(item.$3, color: const Color(0xFF1769AA)),
                    const Spacer(),
                    Text(
                      '${item.$2}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      item.$1,
                      style: const TextStyle(
                        color: Color(0xFF566575),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final List<StatisticsPoint> points;
  const _ChartCard({required this.title, required this.points});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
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
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            StatisticsBarChart(points: points),
          ],
        ),
      ),
    );
  }
}

class _DonutCard extends StatelessWidget {
  final String title;
  final List<StatisticsPoint> points;

  const _DonutCard({required this.title, required this.points});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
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
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            StatisticsDonutChart(points: points),
          ],
        ),
      ),
    );
  }
}

class _CampaignTile extends StatelessWidget {
  final StatisticsCampaign campaign;
  const _CampaignTile(this.campaign);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFDCE6F0)),
      ),
      child: Column(
        children: [
          ListTile(
            onTap: campaign.id.isEmpty
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          CampaignStatisticsPage(campaign: campaign),
                    ),
                  ),
            leading: campaign.imageUrl.isEmpty
                ? const CircleAvatar(child: Icon(Icons.campaign_outlined))
                : CircleAvatar(
                    backgroundImage: NetworkImage(campaign.imageUrl),
                  ),
            title: Text(
              campaign.name.isEmpty ? 'Campaña sin nombre' : campaign.name,
            ),
            subtitle: Text(
              '${campaign.donations} donaciones · ${campaign.active ? 'Activa' : 'Finalizada'}',
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: CampaignDonationGoal(
              donations: campaign.donations,
              goal: campaign.donationGoal,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyStatistics extends StatelessWidget {
  const _EmptyStatistics();

  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFFF4F8FC),
    child: const Padding(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(Icons.insert_chart_outlined, size: 34),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Aún no hay donaciones registradas. Aquí se mostrarán los datos reales cuando existan.',
            ),
          ),
        ],
      ),
    ),
  );
}

class _Message extends StatelessWidget {
  final String message;
  const _Message({required this.message});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(padding: const EdgeInsets.all(24), child: Text(message)),
  );
}
