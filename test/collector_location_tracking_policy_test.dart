import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/location/collector_location_tracking_policy.dart';
import 'package:donaty_movil/core/utils/collector_location_access.dart';

void main() {
  test('parses only active assignments returned by the backend', () {
    final assignments = parseCollectorTrackingAssignments({
      'items': [
        {
          'campanaId': 'campaign-1',
          'puntoRecoleccionId': 'point-1',
          'fechaAsignacion': '2026-11-08T05:30:00.000Z',
        },
      ],
    });

    expect(assignments, hasLength(1));
    expect(assignments.single.key, 'campaign-1:point-1');
    expect(
      assignments.single.fechaAsignacion,
      DateTime.parse('2026-11-08T05:30:00.000Z').toLocal(),
    );
    expect(
      formatCollectorAssignmentDate(assignments.single.fechaAsignacion),
      matches(RegExp(r'^\d{2}/\d{2}/2026 \d{2}:\d{2}$')),
    );
  });

  test('keeps missing assignment dates null and labels them honestly', () {
    final assignments = parseCollectorTrackingAssignments({
      'items': [
        {
          'campanaId': 'campaign-1',
          'puntoRecoleccionId': 'point-1',
          'fechaAsignacion': null,
        },
      ],
    });

    expect(assignments.single.fechaAsignacion, isNull);
    expect(formatCollectorAssignmentDate(null), 'No registrada');
  });

  test('keeps the tracked point while it remains actively assigned', () {
    final assignments = [
      const CollectorTrackingAssignment(
        campaignId: 'campaign-1',
        pointId: 'point-1',
      ),
      const CollectorTrackingAssignment(
        campaignId: 'campaign-2',
        pointId: 'point-2',
      ),
    ];

    expect(
      selectCollectorTrackingAssignment(
        assignments,
        currentKey: 'campaign-2:point-2',
      ),
      assignments.last,
    );
    expect(
      selectCollectorTrackingAssignment(
        assignments,
        currentKey: 'ended-campaign:ended-point',
      ),
      assignments.first,
    );
    expect(selectCollectorTrackingAssignment(const []), isNull);
  });

  test('accepts only finite in-range GPS fixes with sufficient accuracy', () {
    expect(
      isValidCollectorTrackingFix(
        latitude: -0.21,
        longitude: -78.49,
        accuracyMeters: 15,
      ),
      isTrue,
    );
    expect(
      isValidCollectorTrackingFix(
        latitude: 91,
        longitude: -78.49,
        accuracyMeters: 15,
      ),
      isFalse,
    );
    expect(
      isValidCollectorTrackingFix(
        latitude: -0.21,
        longitude: -78.49,
        accuracyMeters: 51,
      ),
      isFalse,
    );
  });

  test('accepts only fresh GPS fixes newer than the last recorded fix', () {
    final now = DateTime.utc(2026, 11, 6, 4, 0);
    final lastFix = now.subtract(const Duration(minutes: 2));

    expect(
      isFreshCollectorTrackingFix(
        capturedAt: now,
        newerThan: lastFix,
        now: now,
      ),
      isTrue,
    );
    expect(
      isFreshCollectorTrackingFix(
        capturedAt: now.subtract(const Duration(seconds: 61)),
        now: now,
      ),
      isFalse,
    );
    expect(
      isFreshCollectorTrackingFix(
        capturedAt: lastFix,
        newerThan: lastFix,
        now: now,
      ),
      isFalse,
    );
  });

  test(
    'collector actions are not blocked by being outside the authorized area',
    () {
      expect(
        collectorLocationAllowsOperations(
          geographicState: 'fuera',
          permitsOperation: false,
        ),
        isTrue,
      );
      expect(
        collectorLocationAllowsOperations(
          geographicState: 'dentro',
          permitsOperation: true,
        ),
        isTrue,
      );
      expect(
        collectorLocationAllowsOperations(
          geographicState: 'dentro',
          permitsOperation: false,
        ),
        isFalse,
      );
      expect(
        collectorLocationAllowsOperations(
          geographicState: 'desactualizado',
          permitsOperation: false,
        ),
        isFalse,
      );
    },
  );
}
