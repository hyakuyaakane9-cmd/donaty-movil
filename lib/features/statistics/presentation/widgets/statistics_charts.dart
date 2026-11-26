import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:donaty_movil/features/statistics/domain/entities/statistics.dart';

const _chartColors = [
  Color(0xFF1769AA),
  Color(0xFF40A578),
  Color(0xFFF2A541),
  Color(0xFF9B59B6),
  Color(0xFFE05A47),
  Color(0xFF2A9DAD),
];

class StatisticsBarChart extends StatelessWidget {
  final List<StatisticsPoint> points;
  final String emptyMessage;

  const StatisticsBarChart({
    super.key,
    required this.points,
    this.emptyMessage = 'Sin datos para mostrar.',
  });

  @override
  Widget build(BuildContext context) {
    final visible = points.take(12).toList();
    final max = visible.fold<int>(
      0,
      (largest, point) => math.max(largest, point.total),
    );
    if (visible.isEmpty) {
      return Text(
        emptyMessage,
        style: const TextStyle(color: Color(0xFF566575)),
      );
    }

    return Column(
      children: [
        for (final point in visible)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(
              children: [
                SizedBox(
                  width: 88,
                  child: Text(
                    point.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                Expanded(
                  child: LinearProgressIndicator(
                    value: max == 0 ? 0 : point.total / max,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(8),
                    color:
                        _chartColors[visible.indexOf(point) %
                            _chartColors.length],
                    backgroundColor: const Color(0xFFEAF0F6),
                  ),
                ),
                SizedBox(
                  width: 38,
                  child: Text(
                    '${point.total}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class StatisticsDonutChart extends StatelessWidget {
  final List<StatisticsPoint> points;
  final String emptyMessage;

  const StatisticsDonutChart({
    super.key,
    required this.points,
    this.emptyMessage = 'Sin datos para mostrar.',
  });

  @override
  Widget build(BuildContext context) {
    final visible = points.where((point) => point.total > 0).take(12).toList();
    final total = visible.fold<int>(0, (sum, point) => sum + point.total);
    if (total == 0) {
      return Text(
        emptyMessage,
        style: const TextStyle(color: Color(0xFF566575)),
      );
    }

    return Column(
      children: [
        SizedBox(
          width: 164,
          height: 164,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size.square(164),
                painter: _DonutPainter(
                  values: visible.map((item) => item.total).toList(),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$total',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text('donaciones'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var index = 0; index < visible.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 5,
                  backgroundColor: _chartColors[index % _chartColors.length],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    visible[index].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${visible[index].total} (${(visible[index].total * 100 / total).toStringAsFixed(1)}%)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class CampaignDonationGoal extends StatelessWidget {
  final int donations;
  final int? goal;

  const CampaignDonationGoal({
    super.key,
    required this.donations,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    final target = goal;
    if (target == null || target < 1) {
      return const Text(
        'Sin meta de donaciones configurada.',
        style: TextStyle(color: Color(0xFF566575)),
      );
    }
    final percentage = donations * 100 / target;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Meta: $target donaciones · Registradas: $donations'),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: (donations / target).clamp(0.0, 1.0),
          minHeight: 10,
          borderRadius: BorderRadius.circular(8),
        ),
        const SizedBox(height: 4),
        Text(
          '${percentage.toStringAsFixed(1)}% de la meta',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<int> values;

  const _DonutPainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<int>(0, (sum, value) => sum + value);
    if (total == 0) return;
    final bounds = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.butt;
    var start = -math.pi / 2;
    for (var index = 0; index < values.length; index++) {
      final sweep = values[index] / total * math.pi * 2;
      paint.color = _chartColors[index % _chartColors.length];
      canvas.drawArc(bounds.deflate(12), start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.values != values;
}
