import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';

const epnMapWidth = 1147.0;
const epnMapHeight = 990.0;

Offset _p(double x, double y) => Offset(x / epnMapWidth, y / epnMapHeight);

enum EpnCampusFacilityType { building, sports, other }

const epnEnabledCollectionPointBuildings = <int>{
  1,
  2,
  3,
  4,
  5,
  6,
  8,
  9,
  10,
  11,
  12,
  13,
  14,
  15,
  16,
  17,
  18,
  19,
  20,
  21,
  22,
  23,
  24,
  25,
  26,
  27,
};

class EpnCampusBuilding {
  final int number;
  final String name;
  final List<List<Offset>> outlines;
  final List<List<Offset>> exclusions;
  final EpnCampusFacilityType type;
  final Offset? marker;

  const EpnCampusBuilding({
    required this.number,
    required this.name,
    required this.outlines,
    this.exclusions = const [],
    this.type = EpnCampusFacilityType.building,
    this.marker,
  });

  String get label => '$number - $name';

  bool get configuredForCollection =>
      type == EpnCampusFacilityType.building &&
      outlines.isNotEmpty &&
      epnEnabledCollectionPointBuildings.contains(number);

  bool contains(Offset normalizedPoint) => outlines.any((outline) {
    if (normalizedPoint.dx < 0 ||
        normalizedPoint.dx > 1 ||
        normalizedPoint.dy < 0 ||
        normalizedPoint.dy > 1) {
      return false;
    }
    final insideOutline = (Path()..addPolygon(outline, true)).contains(
      normalizedPoint,
    );
    final insideExclusion = exclusions.any(
      (exclusion) =>
          (Path()..addPolygon(exclusion, true)).contains(normalizedPoint),
    );
    return insideOutline && !insideExclusion;
  });

  Offset get markerPosition {
    if (marker != null) return marker!;
    final outline = outlines.first;
    final sum = outline.fold<Offset>(
      Offset.zero,
      (total, point) => total + point,
    );
    return sum / outline.length.toDouble();
  }
}

final epnCampusBuildings = <EpnCampusBuilding>[
  EpnCampusBuilding(
    number: 1,
    name: 'Teatro Politécnico',
    outlines: [
      [
        _p(526, 733),
        _p(541, 726),
        _p(552, 734),
        _p(569, 747),
        _p(578, 750),
        _p(568, 756),
        _p(553, 758),
        _p(538, 751),
        _p(525, 745),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 2,
    name: 'Instituto de Ciencias Biológicas y Museo de Historia Natural',
    outlines: [
      [
        _p(519, 760),
        _p(537, 750),
        _p(556, 760),
        _p(573, 774),
        _p(578, 787),
        _p(565, 801),
        _p(546, 805),
        _p(527, 792),
        _p(516, 778),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 3,
    name: 'Administración Central',
    outlines: [
      [
        _p(462, 752),
        _p(471, 732),
        _p(482, 726),
        _p(499, 733),
        _p(516, 741),
        _p(520, 760),
        _p(513, 782),
        _p(497, 796),
        _p(478, 789),
        _p(461, 778),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 4,
    name: 'Facultad de Ciencias Administrativas',
    outlines: [
      [
        _p(389, 866),
        _p(406, 844),
        _p(424, 848),
        _p(441, 861),
        _p(447, 875),
        _p(435, 891),
        _p(434, 909),
        _p(418, 917),
        _p(405, 905),
        _p(391, 899),
        _p(385, 885),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 5,
    name: 'Centro de Investigación de la Vivienda',
    outlines: [
      [
        _p(312, 845),
        _p(331, 824),
        _p(351, 831),
        _p(368, 846),
        _p(370, 861),
        _p(359, 879),
        _p(354, 894),
        _p(338, 899),
        _p(321, 886),
        _p(309, 871),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 6,
    name: 'Facultad de Ingeniería Civil y Ambiental e Instituto Geofísico',
    outlines: [
      [
        _p(377, 842),
        _p(389, 821),
        _p(405, 803),
        _p(419, 814),
        _p(426, 829),
        _p(414, 838),
        _p(402, 840),
        _p(390, 836),
        _p(380, 840),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 7,
    name: 'Departamento de Ciencias Nucleares',
    outlines: [],
  ),
  EpnCampusBuilding(
    number: 8,
    name: 'Centro de Investigación Aplicada a Polímeros',
    outlines: [
      [
        _p(253, 715),
        _p(278, 696),
        _p(305, 710),
        _p(289, 737),
        _p(270, 746),
        _p(254, 733),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 9,
    name: 'Laboratorio de Aguas y Microbiología',
    outlines: [
      [
        _p(323, 713),
        _p(339, 690),
        _p(356, 698),
        _p(370, 709),
        _p(359, 736),
        _p(347, 754),
        _p(329, 746),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 10,
    name: 'Edificio de Hidráulica',
    outlines: [
      [
        _p(377, 766),
        _p(392, 755),
        _p(412, 765),
        _p(433, 780),
        _p(426, 797),
        _p(409, 802),
        _p(390, 793),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 11,
    name: 'Centro de Investigaciones y Control Ambiental',
    outlines: [
      [
        _p(397, 728),
        _p(410, 712),
        _p(429, 716),
        _p(452, 733),
        _p(454, 744),
        _p(442, 754),
        _p(423, 753),
        _p(405, 750),
        _p(394, 741),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 12,
    name: 'Facultad de Ciencias',
    outlines: [
      [
        _p(568, 668),
        _p(591, 647),
        _p(613, 664),
        _p(612, 680),
        _p(597, 695),
        _p(579, 687),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 13,
    name: 'Facultad de Ingeniería en Geología y Petróleos',
    marker: _p(640, 628),
    outlines: [
      [
        _p(572, 601),
        _p(584, 583),
        _p(600, 571),
        _p(605, 584),
        _p(618, 579),
        _p(623, 599),
        _p(641, 609),
        _p(640, 628),
        _p(664, 635),
        _p(684, 641),
        _p(687, 663),
        _p(715, 663),
        _p(715, 676),
        _p(700, 683),
        _p(677, 672),
        _p(666, 653),
        _p(645, 650),
        _p(633, 634),
        _p(612, 628),
        _p(601, 612),
        _p(584, 615),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 14,
    name: 'Departamento de Formación Básica',
    outlines: [
      [
        _p(481, 532),
        _p(492, 513),
        _p(511, 501),
        _p(527, 507),
        _p(536, 524),
        _p(552, 540),
        _p(542, 556),
        _p(520, 566),
        _p(506, 552),
        _p(491, 547),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 15,
    name: 'Facultad de Ingeniería Mecánica',
    outlines: [
      [
        _p(526, 417),
        _p(538, 404),
        _p(556, 393),
        _p(574, 399),
        _p(585, 415),
        _p(597, 431),
        _p(588, 451),
        _p(600, 465),
        _p(587, 483),
        _p(577, 503),
        _p(560, 515),
        _p(547, 497),
        _p(534, 482),
        _p(520, 465),
        _p(526, 451),
        _p(515, 438),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 16,
    name: 'Facultad de Ingeniería Eléctrica y Electrónica',
    outlines: [
      [
        _p(596, 379),
        _p(631, 350),
        _p(651, 359),
        _p(678, 374),
        _p(670, 389),
        _p(650, 404),
        _p(632, 421),
        _p(613, 416),
        _p(594, 400),
        _p(585, 391),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 17,
    name: 'Edificio Química-Eléctrica',
    outlines: [
      [
        _p(629, 427),
        _p(650, 407),
        _p(670, 390),
        _p(687, 403),
        _p(708, 420),
        _p(696, 438),
        _p(677, 453),
        _p(658, 470),
        _p(642, 463),
        _p(630, 448),
        _p(615, 440),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 18,
    name: 'Facultad de Ingeniería Química y Agroindustrias',
    marker: _p(735, 500),
    exclusions: [
      [
        _p(683, 498),
        _p(697, 485),
        _p(709, 491),
        _p(716, 503),
        _p(707, 516),
        _p(694, 513),
      ],
    ],
    outlines: [
      [
        _p(665, 474),
        _p(672, 455),
        _p(684, 470),
        _p(704, 476),
        _p(726, 487),
        _p(743, 502),
        _p(754, 519),
        _p(736, 533),
        _p(716, 523),
        _p(700, 514),
        _p(681, 509),
        _p(665, 500),
        _p(648, 489),
        _p(641, 473),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 19,
    name: 'Departamento de Ciencia de Alimentos y Biotecnología',
    outlines: [
      [
        _p(683, 498),
        _p(697, 485),
        _p(709, 491),
        _p(716, 503),
        _p(707, 516),
        _p(694, 513),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 20,
    name:
        'Bienestar Estudiantil y Social, Librería Politécnica, Federación de Estudiantes EPN y Comedor',
    outlines: [
      [
        _p(679, 534),
        _p(704, 522),
        _p(727, 535),
        _p(748, 550),
        _p(749, 571),
        _p(744, 586),
        _p(734, 601),
        _p(709, 611),
        _p(691, 601),
        _p(681, 581),
        _p(669, 562),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 21,
    name: 'Escuela de Formación de Tecnólogos',
    outlines: [
      [
        _p(750, 543),
        _p(774, 528),
        _p(799, 520),
        _p(816, 531),
        _p(828, 548),
        _p(810, 559),
        _p(787, 568),
        _p(765, 581),
        _p(751, 566),
      ],
      [
        _p(738, 591),
        _p(759, 581),
        _p(777, 592),
        _p(786, 612),
        _p(805, 591),
        _p(824, 582),
        _p(842, 595),
        _p(856, 617),
        _p(843, 631),
        _p(862, 648),
        _p(842, 672),
        _p(817, 689),
        _p(797, 680),
        _p(783, 694),
        _p(765, 683),
        _p(747, 668),
        _p(730, 654),
        _p(719, 634),
        _p(731, 617),
      ],
      [_p(791, 581), _p(809, 575), _p(827, 586), _p(821, 606), _p(804, 611)],
    ],
  ),
  EpnCampusBuilding(
    number: 22,
    name: 'Departamento de Metalurgia Extractiva',
    outlines: [
      [
        _p(870, 333),
        _p(890, 316),
        _p(909, 295),
        _p(930, 283),
        _p(943, 294),
        _p(935, 314),
        _p(918, 328),
        _p(901, 350),
        _p(884, 363),
        _p(872, 354),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 23,
    name: 'Laboratorio de Energía',
    outlines: [
      [
        _p(973, 250),
        _p(1003, 217),
        _p(1026, 193),
        _p(1045, 206),
        _p(1023, 233),
        _p(1007, 254),
        _p(989, 266),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 24,
    name:
        'Centro de Investigación en Vehículos y Procesos de Producción Mecánica',
    outlines: [
      [
        _p(1016, 269),
        _p(1030, 249),
        _p(1046, 252),
        _p(1067, 268),
        _p(1096, 286),
        _p(1088, 310),
        _p(1071, 324),
        _p(1048, 310),
        _p(1030, 297),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 25,
    name: 'Edificio de Aulas y Relación con el Medio Externo',
    outlines: [
      [
        _p(941, 371),
        _p(960, 339),
        _p(976, 310),
        _p(995, 285),
        _p(1015, 299),
        _p(1039, 316),
        _p(1067, 330),
        _p(1090, 349),
        _p(1078, 371),
        _p(1062, 393),
        _p(1041, 391),
        _p(1027, 408),
        _p(1006, 400),
        _p(989, 420),
        _p(971, 409),
        _p(953, 397),
        _p(936, 390),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 26,
    name: 'Centro de Investigaciones y Estudios en Recursos Hídricos',
    outlines: [
      [
        _p(910, 473),
        _p(931, 447),
        _p(950, 429),
        _p(970, 438),
        _p(993, 454),
        _p(1009, 466),
        _p(996, 486),
        _p(982, 504),
        _p(961, 523),
        _p(942, 510),
        _p(925, 499),
        _p(909, 491),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 27,
    name: 'Lingüística CEC',
    outlines: [
      [
        _p(176, 863),
        _p(194, 850),
        _p(214, 860),
        _p(235, 873),
        _p(227, 894),
        _p(215, 910),
        _p(194, 904),
        _p(178, 891),
        _p(168, 880),
      ],
    ],
  ),
  EpnCampusBuilding(
    number: 28,
    name: 'Estadio de fútbol',
    outlines: const [],
    type: EpnCampusFacilityType.sports,
  ),
  EpnCampusBuilding(
    number: 29,
    name: 'Canchas deportivas',
    outlines: const [],
    type: EpnCampusFacilityType.sports,
  ),
  EpnCampusBuilding(
    number: 30,
    name: 'Cancha de mecánica',
    outlines: const [],
    type: EpnCampusFacilityType.sports,
  ),
  EpnCampusBuilding(
    number: 31,
    name: 'Ágora de Tecnólogos',
    outlines: const [],
    type: EpnCampusFacilityType.other,
  ),
];

EpnCampusBuilding? epnFacilityAt(Offset normalizedPoint) {
  for (final facility in epnCampusBuildings.reversed) {
    if (facility.contains(normalizedPoint)) return facility;
  }
  return null;
}

EpnCampusBuilding? epnBuildingAt(Offset normalizedPoint) {
  final facility = epnFacilityAt(normalizedPoint);
  return facility?.configuredForCollection == true ? facility : null;
}

EpnCampusBuilding? epnBuildingForLabel(String label) {
  final normalized = label.trim().toLowerCase();
  if (normalized.isEmpty) return null;

  final number = int.tryParse(
    RegExp(r'^(?:edificio\s*)?(\d+)\b').firstMatch(normalized)?.group(1) ?? '',
  );
  if (number != null) {
    for (final building in epnCampusBuildings) {
      if (building.number == number && building.configuredForCollection) {
        return building;
      }
    }
    return null;
  }

  for (final building in epnCampusBuildings) {
    if (building.configuredForCollection &&
        normalized == building.name.toLowerCase()) {
      return building;
    }
  }
  return null;
}

class EpnCampusMap extends StatefulWidget {
  final EpnCampusBuilding? selectedBuilding;
  final List<CampaignCollectionPoint> points;
  final ValueChanged<EpnCampusBuilding?> onFacilityTapped;
  final double height;
  final bool readOnly;
  final bool highlightOnlySelected;

  const EpnCampusMap({
    super.key,
    required this.selectedBuilding,
    required this.points,
    required this.onFacilityTapped,
    this.height = 330,
    this.readOnly = false,
    this.highlightOnlySelected = false,
  });

  @override
  State<EpnCampusMap> createState() => _EpnCampusMapState();
}

class _EpnCampusMapState extends State<EpnCampusMap> {
  final TransformationController _transformationController =
      TransformationController();

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  void _zoom(double factor) {
    final currentScale = _transformationController.value.getMaxScaleOnAxis();
    final nextScale = (currentScale * factor).clamp(1.0, 8.0);
    _transformationController.value = Matrix4.identity()
      ..scaleByDouble(nextScale, nextScale, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportHeight = widget.height;
        final width = math.min(
          constraints.maxWidth,
          viewportHeight * epnMapWidth / epnMapHeight,
        );
        final height = width * epnMapHeight / epnMapWidth;

        return SizedBox(
          height: viewportHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              InteractiveViewer(
                transformationController: _transformationController,
                alignment: Alignment.center,
                minScale: 1,
                maxScale: 8,
                boundaryMargin: const EdgeInsets.all(100),
                child: GestureDetector(
                  key: const ValueKey('epn-campus-map'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: widget.readOnly
                      ? null
                      : (details) {
                          final normalized = Offset(
                            details.localPosition.dx / width,
                            details.localPosition.dy / height,
                          );
                          widget.onFacilityTapped(epnFacilityAt(normalized));
                        },
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/mapa_epn.jpg',
                          fit: BoxFit.fill,
                          errorBuilder: (_, _, _) => const Center(
                            child: Text(
                              'No se pudo cargar el plano de la EPN.',
                            ),
                          ),
                        ),
                        CustomPaint(
                          painter: _CampusOverlayPainter(
                            selectedBuilding: widget.selectedBuilding,
                            points: widget.points,
                            highlightOnlySelected: widget.highlightOnlySelected,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Column(
                  children: [
                    _MapControlButton(
                      tooltip: 'Acercar',
                      icon: Icons.add,
                      onPressed: () => _zoom(1.35),
                    ),
                    const SizedBox(height: 6),
                    _MapControlButton(
                      tooltip: 'Alejar',
                      icon: Icons.remove,
                      onPressed: () => _zoom(1 / 1.35),
                    ),
                  ],
                ),
              ),
              if (!widget.readOnly)
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      child: Text(
                        'Pellizca para ampliar y arrastra para desplazarte',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  const _MapControlButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    elevation: 3,
    child: IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      visualDensity: VisualDensity.compact,
    ),
  );
}

class _CampusOverlayPainter extends CustomPainter {
  final EpnCampusBuilding? selectedBuilding;
  final List<CampaignCollectionPoint> points;
  final bool highlightOnlySelected;

  const _CampusOverlayPainter({
    required this.selectedBuilding,
    required this.points,
    required this.highlightOnlySelected,
  });

  Path _pathFor(List<Offset> outline, Size size) => Path()
    ..addPolygon(
      outline
          .map((point) => Offset(point.dx * size.width, point.dy * size.height))
          .toList(),
      true,
    );

  @override
  void paint(Canvas canvas, Size size) {
    for (final facility in epnCampusBuildings) {
      final isSelected = facility.number == selectedBuilding?.number;
      if (highlightOnlySelected && !isSelected) continue;
      for (final outline in facility.outlines) {
        var path = _pathFor(outline, size);
        for (final exclusion in facility.exclusions) {
          path = Path.combine(
            PathOperation.difference,
            path,
            _pathFor(exclusion, size),
          );
        }
        if (isSelected) {
          canvas.drawPath(
            path,
            Paint()
              ..color = const Color(0x883F8EFC)
              ..style = PaintingStyle.fill,
          );
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = isSelected
                ? const Color(0xFF1557B0)
                : const Color(0xCCFFFFFF)
            ..strokeWidth = isSelected ? 2.5 : 1.25
            ..style = PaintingStyle.stroke,
        );
        _paintNumber(
          canvas,
          facility.number.toString(),
          Offset(
            facility.markerPosition.dx * size.width,
            facility.markerPosition.dy * size.height,
          ),
          isSelected,
        );
      }
    }

    if (highlightOnlySelected) return;
    for (final point in points) {
      final building = epnCampusBuildings.cast<EpnCampusBuilding?>().firstWhere(
        (candidate) =>
            candidate?.configuredForCollection == true &&
            (point.edificio == candidate!.label ||
                point.edificio.startsWith('${candidate.number} -')),
        orElse: () => null,
      );
      if (building == null) continue;
      final marker = Offset(
        building.markerPosition.dx * size.width,
        building.markerPosition.dy * size.height,
      );
      canvas.drawCircle(marker, 11, Paint()..color = const Color(0xFFBA1A1A));
    }
  }

  void _paintNumber(
    Canvas canvas,
    String number,
    Offset center,
    bool selected,
  ) {
    final radius = number.length > 1 ? 8.0 : 7.0;
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = selected ? const Color(0xFF1557B0) : Colors.white,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFF263238)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke,
    );
    final painter = TextPainter(
      text: TextSpan(
        text: number,
        style: TextStyle(
          color: selected ? Colors.white : const Color(0xFF263238),
          fontSize: number.length > 1 ? 8 : 9,
          fontWeight: FontWeight.bold,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _CampusOverlayPainter oldDelegate) =>
      selectedBuilding != oldDelegate.selectedBuilding ||
      points != oldDelegate.points ||
      highlightOnlySelected != oldDelegate.highlightOnlySelected;
}
