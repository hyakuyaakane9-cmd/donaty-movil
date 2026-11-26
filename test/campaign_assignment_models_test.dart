import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_assignment_models.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';

void main() {
  test('parses campaign collector availability metrics', () {
    final snapshot = CampaignAssignmentSnapshot.fromJson({
      'numeroRecolectores': 4,
      'recolectoresActivos': 10,
      'recolectoresDisponibles': 6,
      'recolectoresRequeridos': 4,
      'recolectoresAsignados': 2,
      'recolectoresDisponiblesIds': ['collector-1', 'collector-2'],
      'puntos': <Map<String, dynamic>>[],
      'historialAsignaciones': <Map<String, dynamic>>[],
    });

    expect(snapshot.maxCollectors, 4);
    expect(snapshot.activeCollectors, 10);
    expect(snapshot.availableCollectors, 6);
    expect(snapshot.requiredCollectors, 4);
    expect(snapshot.assignedCollectors, 2);
    expect(snapshot.availableCollectorIds, ['collector-1', 'collector-2']);
  });

  test('distinguishes the point principal from secondary collectors', () {
    final snapshot = CampaignAssignmentSnapshot.fromJson({
      'campanaId': 'campaign-1',
      'puntos': [
        {
          'id': 'point-1',
          'nombrePunto': 'Punto A',
          'responsableRecolector': {
            '_id': 'collector-1',
            'nombre': 'Ana',
            'apellido': 'Principal',
          },
          'recolectores': [
            {'_id': 'collector-1', 'nombre': 'Ana', 'apellido': 'Principal'},
            {'_id': 'collector-2', 'nombre': 'Luis', 'apellido': 'Apoyo'},
          ],
        },
      ],
      'historialAsignaciones': [],
    });

    final point = snapshot.points.single;
    expect(snapshot.campaignId, 'campaign-1');
    expect(point.pointName, 'Punto A');
    expect(point.principalCollectorId, 'collector-1');
    expect(point.principalCollector?.fullName, 'Ana Principal');
    expect(point.secondaryCollectors.map((collector) => collector.id), [
      'collector-2',
    ]);
  });

  test(
    'counts the principal when the distribution omits them from the list',
    () {
      final snapshot = CampaignAssignmentSnapshot.fromJson({
        'puntos': [
          {
            'id': 'point-1',
            'responsableRecolector': {
              '_id': 'collector-1',
              'nombre': 'Ana',
              'apellido': 'Principal',
            },
            'recolectores': <Map<String, dynamic>>[],
          },
        ],
        'historialAsignaciones': [],
      });

      final point = snapshot.points.single;
      expect(point.collectors.map((collector) => collector.id), [
        'collector-1',
      ]);
      expect(point.principalCollector?.fullName, 'Ana Principal');
      expect(point.secondaryCollectors, isEmpty);
    },
  );

  test('reads the collector role associated with each point', () {
    final snapshot = CampaignAssignmentSnapshot.fromJson({
      'puntos': [
        {
          'id': 'point-1',
          'responsableRecolector': {'_id': 'collector-1'},
          'recolectores': [
            {'_id': 'collector-1', 'rolPunto': 'principal'},
            {'_id': 'collector-2', 'rolPunto': 'secundario'},
          ],
        },
      ],
      'historialAsignaciones': [],
    });

    expect(
      snapshot.points.single.collectors.map((collector) => collector.pointRole),
      ['principal', 'secundario'],
    );
  });

  test('uses the point role when the principal field is absent', () {
    final snapshot = CampaignAssignmentSnapshot.fromJson({
      'puntos': [
        {
          'id': 'point-1',
          'recolectores': [
            {
              '_id': 'collector-1',
              'nombre': 'Ana',
              'apellido': 'Principal',
              'rolPunto': 'principal',
            },
            {
              '_id': 'collector-2',
              'nombre': 'Luis',
              'apellido': 'Secundario',
              'rolPunto': 'secundario',
            },
          ],
        },
      ],
    });

    final point = snapshot.points.single;
    expect(point.principalCollectorId, 'collector-1');
    expect(point.principalCollector?.fullName, 'Ana Principal');
    expect(point.secondaryCollectors.map((collector) => collector.id), [
      'collector-2',
    ]);
  });

  test('recognizes the sole assigned collector without role metadata', () {
    final snapshot = CampaignAssignmentSnapshot.fromJson({
      'puntos': [
        {
          'id': 'point-1',
          'recolectores': [
            {'_id': 'collector-1', 'nombre': 'Ana'},
          ],
        },
      ],
      'historialAsignaciones': [],
    });

    expect(snapshot.hasOnlyAssignedCollector('collector-1'), isTrue);
    expect(snapshot.hasOnlyAssignedCollector('collector-2'), isFalse);
    expect(snapshot.hasOnlyAssignedCollector(''), isFalse);
  });

  test(
    'does not infer a campaign principal when several collectors are assigned',
    () {
      final snapshot = CampaignAssignmentSnapshot.fromJson({
        'puntos': [
          {
            'id': 'point-1',
            'recolectores': [
              {'_id': 'collector-1'},
              {'_id': 'collector-2'},
            ],
          },
        ],
        'historialAsignaciones': [],
      });

      expect(snapshot.hasOnlyAssignedCollector('collector-1'), isFalse);
    },
  );

  test(
    'reads current assignment roles and dates without fabricating dates',
    () {
      final snapshot = CampaignAssignmentSnapshot.fromJson({
        'puntos': <Map<String, dynamic>>[],
        'historialAsignaciones': [
          {
            'recolector': {
              '_id': 'collector-1',
              'nombre': 'Ana',
              'apellido': 'Principal',
            },
            'puntoNuevo': 'point-1',
            'rolPunto': 'principal',
            'vigente': true,
            'fecha': null,
          },
        ],
      });

      final assignment = snapshot.history.single;
      expect(assignment.collectorId, 'collector-1');
      expect(assignment.newPointId, 'point-1');
      expect(assignment.pointRole, 'principal');
      expect(assignment.current, isTrue);
      expect(assignment.date, isNull);
    },
  );

  test('keeps previous and new collector identity on reassignment history', () {
    final history = CampaignAssignmentSnapshot.fromJson({
      'puntos': <Map<String, dynamic>>[],
      'historialAsignaciones': [
        {
          'recolector': 'collector-new',
          'recolectorAnterior': 'collector-old',
          'recolectorNombre': 'Ana Pérez',
          'recolectorAnteriorNombre': 'Luis Vera',
          'puntoNuevo': 'point-1',
          'fecha': '2026-11-23T12:00:00Z',
        },
      ],
    }).history.single;

    expect(history.collectorId, 'collector-new');
    expect(history.collectorName, 'Ana Pérez');
    expect(history.previousCollectorId, 'collector-old');
    expect(history.previousCollectorName, 'Luis Vera');
    expect(history.actionLabel, 'Sustitución');
  });

  test('builds collection point schedule from the campaign schedule', () {
    final schedule = collectionPointScheduleForCampaign(
      const AdminCampaign(
        id: 'campaign-1',
        nombre: 'Campaña',
        diasAtencion: [7, 3, 6, 1],
        horaInicio: '09:00',
        horaFin: '16:00',
      ),
    );

    expect(schedule.map((entry) => entry.displayLabel), [
      'Lunes 09:00–16:00',
      'Miércoles 09:00–16:00',
    ]);
  });
}
