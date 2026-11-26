class StatisticsPoint {
  final String label;
  final int total;

  const StatisticsPoint({required this.label, required this.total});

  factory StatisticsPoint.fromJson(Map<String, dynamic> json) =>
      StatisticsPoint(
        label: '${json['label'] ?? ''}',
        total: (json['total'] as num?)?.toInt() ?? 0,
      );
}

class StatisticsTotals {
  final int total;
  final int completed;
  final int pending;
  final int inProcess;
  final int activeUsers;
  final int activeCampaigns;
  final int finalized;

  const StatisticsTotals({
    required this.total,
    required this.completed,
    required this.pending,
    required this.inProcess,
    this.activeUsers = 0,
    this.activeCampaigns = 0,
    this.finalized = 0,
  });

  factory StatisticsTotals.fromJson(Map<String, dynamic> json) =>
      StatisticsTotals(
        total: (json['total'] as num?)?.toInt() ?? 0,
        completed: (json['completed'] as num?)?.toInt() ?? 0,
        pending: (json['pending'] as num?)?.toInt() ?? 0,
        inProcess: (json['inProcess'] as num?)?.toInt() ?? 0,
        activeUsers: (json['activeUsers'] as num?)?.toInt() ?? 0,
        activeCampaigns: (json['activeCampaigns'] as num?)?.toInt() ?? 0,
        finalized: (json['finalized'] as num?)?.toInt() ?? 0,
      );
}

class StatisticsCampaign {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final bool active;
  final DateTime? startDate;
  final DateTime? endDate;
  final int donations;
  final int completedDonations;
  final int? donationGoal;

  const StatisticsCampaign({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.active,
    required this.startDate,
    required this.endDate,
    required this.donations,
    required this.completedDonations,
    required this.donationGoal,
  });

  factory StatisticsCampaign.fromJson(Map<String, dynamic> json) =>
      StatisticsCampaign(
        id: '${json['_id'] ?? json['id'] ?? ''}',
        name: '${json['nombre'] ?? ''}',
        description: '${json['descripcion'] ?? ''}',
        imageUrl: '${json['imagenUrl'] ?? ''}',
        active: json['activa'] == true,
        startDate: DateTime.tryParse('${json['fechaInicio'] ?? ''}'),
        endDate: DateTime.tryParse('${json['fechaFin'] ?? ''}'),
        donations: (json['totalDonaciones'] as num?)?.toInt() ?? 0,
        completedDonations:
            (json['donacionesCompletadas'] as num?)?.toInt() ?? 0,
        donationGoal: (json['metaDonaciones'] as num?)?.toInt(),
      );
}

class GeneralStatistics {
  final StatisticsTotals totals;
  final List<StatisticsPoint> byState;
  final List<StatisticsPoint> byCategory;
  final List<StatisticsPoint> evolution;
  final List<StatisticsCampaign> campaigns;

  const GeneralStatistics({
    required this.totals,
    required this.byState,
    required this.byCategory,
    required this.evolution,
    required this.campaigns,
  });

  factory GeneralStatistics.fromJson(Map<String, dynamic> json) =>
      GeneralStatistics(
        totals: StatisticsTotals.fromJson(
          (json['totals'] as Map?)?.cast<String, dynamic>() ?? {},
        ),
        byState: _points(json['byState']),
        byCategory: _points(json['byCategory']),
        evolution: _points(json['evolution']),
        campaigns: (json['campaigns'] as List? ?? [])
            .whereType<Map>()
            .map((item) => StatisticsCampaign.fromJson(item.cast()))
            .toList(),
      );
}

class CampaignStatistics {
  final StatisticsCampaign campaign;
  final StatisticsTotals totals;
  final List<StatisticsPoint> byState;
  final List<StatisticsPoint> byCategory;
  final List<StatisticsPoint> evolution;

  const CampaignStatistics({
    required this.campaign,
    required this.totals,
    required this.byState,
    required this.byCategory,
    required this.evolution,
  });

  factory CampaignStatistics.fromJson(Map<String, dynamic> json) =>
      CampaignStatistics(
        campaign: StatisticsCampaign.fromJson(
          (json['campaign'] as Map?)?.cast<String, dynamic>() ?? {},
        ),
        totals: StatisticsTotals.fromJson(
          (json['totals'] as Map?)?.cast<String, dynamic>() ?? {},
        ),
        byState: _points(json['byState']),
        byCategory: _points(json['byCategory']),
        evolution: _points(json['evolution']),
      );
}

List<StatisticsPoint> _points(dynamic value) => (value as List? ?? [])
    .whereType<Map>()
    .map((item) => StatisticsPoint.fromJson(item.cast()))
    .toList();
