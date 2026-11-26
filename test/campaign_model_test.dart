import 'package:donaty_movil/features/campaign_admin/domain/repositories/campaign_admin_repository.dart';
import 'package:donaty_movil/features/campaign_admin/domain/usecases/campaign_admin_usecases.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/bloc/campaign_admin_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_assignment_models.dart';
import 'package:donaty_movil/features/campaign_admin/data/models/campaign_admin_models.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/campaign_statistics.dart';
import 'package:donaty_movil/features/campaigns/data/models/campaign_model.dart';
import 'package:donaty_movil/features/campaigns/data/models/campaign_history_entry_model.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';

void main() {
  test('campaign reads the delivery eligibility flag', () {
    final campaign = CampaignModel.fromJson({
      '_id': 'campaign-1',
      'nombre': 'Campaña',
      'descripcion': '',
      'puedeEntregar': true,
    });

    expect(campaign.puedeEntregar, isTrue);
  });

  test('campaign closed flag disables new donations', () {
    final campaign = CampaignModel.fromJson({
      '_id': 'campaign-closed',
      'estado': 'activa',
      'cerrada': true,
    });

    expect(campaign.cerrada, isTrue);
    expect(campaign.isFinalized, isTrue);
    expect(campaign.canAcceptDonations, isFalse);
  });

  test(
    'campaign delivery eligibility accepts supported API boolean values',
    () {
      for (final value in [true, 1, 'true', ' TRUE ']) {
        expect(
          CampaignModel.fromJson({
            '_id': 'campaign-1',
            'puedeEntregar': value,
          }).puedeEntregar,
          isTrue,
          reason: 'Expected $value to be treated as true',
        );
      }

      for (final value in [false, 0, 'false', null]) {
        expect(
          CampaignModel.fromJson({
            '_id': 'campaign-1',
            'puedeEntregar': value,
          }).puedeEntregar,
          isFalse,
          reason: 'Expected $value to be treated as false',
        );
      }
    },
  );

  test(
    'admin campaign delivery eligibility accepts string and numeric flags',
    () {
      for (final value in [1, 'true']) {
        expect(
          AdminCampaignModel.fromJson({
            '_id': 'admin-campaign-1',
            'puedeEntregar': value,
          }).puedeEntregar,
          isTrue,
        );
      }
    },
  );

  test(
    'assignment reads populated secondary collectors from the API field',
    () {
      final point = CampaignPointAssignment.fromJson({
        '_id': 'point-1',
        'responsableRecolector': {
          '_id': 'collector-main',
          'nombre': 'María',
          'apellido': 'Paz',
        },
        'recolectoresSecundarios': [
          {
            'recolector': {
              '_id': 'collector-secondary',
              'nombre': 'Pedro',
              'apellido': 'Sol',
            },
            'rolPunto': 'secundario',
          },
        ],
      });

      expect(point.principalCollector?.fullName, 'María Paz');
      expect(point.secondaryCollectors, hasLength(1));
      expect(point.secondaryCollectors.single.fullName, 'Pedro Sol');
      expect(point.secondaryCollectors.single.pointRole, 'secundario');
    },
  );

  test(
    'assignment keeps secondary collector IDs when names are not populated',
    () {
      final point = CampaignPointAssignment.fromJson({
        '_id': 'point-2',
        'responsableRecolector': 'collector-main',
        'recolectoresSecundarios': ['collector-secondary'],
      });

      expect(point.secondaryCollectors.map((collector) => collector.id), [
        'collector-secondary',
      ]);
      expect(point.secondaryCollectors.single.fullName, isEmpty);
    },
  );

  test('assignment history parses its point and time interval', () {
    final entry = CampaignAssignmentHistory.fromJson({
      'recolector': {'_id': 'collector-1', 'nombre': 'Ana', 'apellido': 'Paz'},
      'puntoAnterior': {'_id': 'point-1'},
      'puntoNuevo': {'_id': 'point-2'},
      'fecha': '2026-11-01T10:00:00.000Z',
      'fechaFin': '2026-11-02T10:00:00.000Z',
      'vigente': false,
      'motivo': 'Cobertura',
      'administrador': {'nombre': 'Luis', 'apellido': 'Sol'},
    });

    expect(entry.collectorName, 'Ana Paz');
    expect(entry.previousPointId, 'point-1');
    expect(entry.newPointId, 'point-2');
    expect(entry.actionLabel, 'Reasignación');
    expect(entry.dateEnd, isNotNull);
    expect(entry.dateEnd!.isAfter(entry.date!), isTrue);
    expect(entry.motive, 'Cobertura');
    expect(entry.administratorName, 'Luis Sol');
  });

  test('collection points parser reads the API response contract', () {
    final points = parseCampaignCollectionPointsResponse({
      'campanaId': 'campaign-1',
      'totalPuntos': 1,
      'puntos': [
        {
          'id': 'point-1',
          '_id': 'point-1',
          'campanaId': 'campaign-1',
          'nombre': 'Punto 16 / 2 / 203',
          'edificio': '16 - Facultad de Ingeniería',
          'piso': '2',
          'aula': '203',
          'recolectoresRequeridos': 2,
          'estado': 'activo',
        },
      ],
    }, campaignId: 'campaign-1');

    expect(points, hasLength(1));
    expect(points.single.id, 'point-1');
    expect(points.single.campaignId, 'campaign-1');
    expect(points.single.label, '16 - Facultad de Ingeniería / 2 / 203');
    expect(points.single.recolectoresRequeridos, 2);
  });

  test(
    'collection points parser accepts empty responses and rejects invalid data',
    () {
      expect(
        parseCampaignCollectionPointsResponse({
          'campanaId': 'campaign-1',
          'totalPuntos': 0,
          'puntos': <dynamic>[],
        }, campaignId: 'campaign-1'),
        isEmpty,
      );
      expect(
        () => parseCampaignCollectionPointsResponse({
          'message': 'invalid response',
        }, campaignId: 'campaign-1'),
        throwsFormatException,
      );
    },
  );

  test('admin campaign reads location and allowed category IDs', () {
    final campaign = AdminCampaignModel.fromJson({
      '_id': 'admin-campaign-1',
      'nombre': 'Campaña de apoyo',
      'ubicacion': 'Campus principal',
      'categoriasPermitidas': [
        {'_id': 'category-1', 'nombre': 'Alimentos'},
        'category-2',
      ],
    });

    expect(campaign.ubicacion, 'Campus principal');
    expect(campaign.categoriasPermitidas, ['category-1', 'category-2']);
  });

  test('admin campaign reads required hours and explicit campaign state', () {
    final campaign = AdminCampaignModel.fromJson({
      '_id': 'admin-campaign-hours',
      'nombre': 'Campaña con horario',
      'horaInicio': '09:00',
      'horaFin': '23:00',
      'estado': 'borrador',
      'activa': false,
    });

    expect(campaign.horaInicio, '09:00');
    expect(campaign.horaFin, '23:00');
    expect(campaign.estado, 'borrador');
    expect(campaign.activa, isFalse);
  });

  test('admin campaign is closed when its status is finalized', () {
    final closed = AdminCampaignModel.fromJson({
      '_id': 'admin-campaign-closed',
      'estado': 'finalizada',
      'cerrada': true,
    });
    final finalizedWithoutDelivery = AdminCampaignModel.fromJson({
      '_id': 'admin-campaign-finalized',
      'estado': 'finalizada',
      'cerrada': false,
    });

    expect(closed.deliveryRegistered, isTrue);
    expect(closed.isClosed, isTrue);
    expect(finalizedWithoutDelivery.isClosed, isTrue);
  });

  test('campaign bloc rejects direct mutations after finalization', () async {
    final campaign = AdminCampaign(
      id: 'closed-campaign',
      nombre: 'Campaña cerrada',
      estado: 'finalizada',
      activa: false,
    );
    final repository = _CampaignAdminRepository([campaign]);
    final bloc = CampaignAdminBloc(
      getCampaignsUseCase: GetAdminCampaignsUseCase(repository),
      saveCampaignUseCase: SaveCampaignUseCase(repository),
      setActiveUseCase: SetCampaignActiveUseCase(repository),
      setStatusUseCase: SetCampaignStatusUseCase(repository),
      deleteCampaignUseCase: DeleteCampaignUseCase(repository),
    );
    addTearDown(bloc.close);

    final loaded = bloc.stream.firstWhere(
      (state) => state is CampaignAdminLoaded,
    );
    bloc.add(const CampaignAdminRequested());
    await loaded;

    final events = <CampaignAdminEvent>[
      CampaignSaveRequested(
        id: campaign.id,
        input: const CampaignInput(
          nombre: 'Cambio',
          descripcion: 'Descripción',
        ),
      ),
      CampaignActiveChangeRequested(campaign: campaign, active: true),
      CampaignStatusChangeRequested(campaign: campaign, status: 'activa'),
      CampaignDeleteRequested(campaign),
    ];
    for (final event in events) {
      final failure = bloc.stream.firstWhere(
        (state) => state is CampaignAdminActionFailure,
      );
      bloc.add(event);
      final failedState = await failure;
      expect(
        (failedState as CampaignAdminActionFailure).message,
        contains('ya finalizó'),
      );
    }

    expect(repository.mutationCalls, 0);
  });

  test('campaign bloc still permits active campaign changes', () async {
    final campaign = AdminCampaign(
      id: 'active-campaign',
      nombre: 'Campaña activa',
      estado: 'activa',
      activa: true,
    );
    final repository = _CampaignAdminRepository([campaign]);
    final bloc = CampaignAdminBloc(
      getCampaignsUseCase: GetAdminCampaignsUseCase(repository),
      saveCampaignUseCase: SaveCampaignUseCase(repository),
      setActiveUseCase: SetCampaignActiveUseCase(repository),
      setStatusUseCase: SetCampaignStatusUseCase(repository),
      deleteCampaignUseCase: DeleteCampaignUseCase(repository),
    );
    addTearDown(bloc.close);

    final loaded = bloc.stream.firstWhere(
      (state) => state is CampaignAdminLoaded,
    );
    bloc.add(const CampaignAdminRequested());
    await loaded;

    final saved = bloc.stream.firstWhere(
      (state) => state is CampaignAdminActionSuccess,
    );
    bloc.add(CampaignActiveChangeRequested(campaign: campaign, active: false));
    expect(await saved, isA<CampaignAdminActionSuccess>());
    expect(repository.mutationCalls, 1);
  });

  test('admin campaign restores period and attention days', () {
    final campaign = AdminCampaignModel.fromJson({
      '_id': 'admin-campaign-calendar',
      'nombre': 'Campaña institucional',
      'periodoAcademico': '2026-A',
      'diasAtencion': [1, 3, 5, 3, 9],
    });

    expect(campaign.periodoAcademico, '2026-A');
    expect(campaign.diasAtencion, [1, 3, 5]);
    expect(
      formatCampaignAttentionDays(campaign.diasAtencion),
      'Lunes, Miércoles, Viernes',
    );
  });

  test(
    'admin campaign parses collection point building, floor and classroom',
    () {
      final campaign = AdminCampaignModel.fromJson({
        '_id': 'admin-campaign-points',
        'nombre': 'Campaña con puntos',
        'puntos': [
          {
            '_id': 'point-1',
            'campanaId': 'admin-campaign-points',
            'edificio': 'Bloque A',
            'piso': '2',
            'aula': '203',
          },
        ],
      });

      expect(campaign.totalPuntos, 1);
      expect(campaign.puntosRecoleccion.single.label, 'Bloque A / 2 / 203');
    },
  );

  test('campaign statistics count and filter supplied campaign donations', () {
    final donations = [
      CampaignDonation(
        id: 'd1',
        tipo: 'fisica',
        categoria: 'Alimentos',
        estado: 'pendiente_recoleccion',
        createdAt: DateTime(2026, 11, 1, 10),
      ),
      CampaignDonation(
        id: 'd2',
        tipo: 'fisica',
        categoria: 'Ropa',
        estado: 'entregada',
        createdAt: DateTime(2026, 11, 2, 10),
      ),
    ];
    final stats = CampaignStatistics(donations);

    expect(stats.donations, hasLength(2));
    expect(stats.count(DonationStatus.pendingPickup), 1);
    expect(stats.count(DonationStatus.delivered), 1);
    expect(stats.byCategory, {'Alimentos': 1, 'Ropa': 1});
    expect(
      stats
          .filtered(
            start: DateTime(2026, 11, 2),
            status: DonationStatus.delivered,
          )
          .donations
          .map((donation) => donation.id),
      ['d2'],
    );
  });

  test(
    'campaign donation reads quantity from metadata and preserves state',
    () {
      final donation = CampaignDonationModel.fromJson({
        '_id': 'donation-metadata-quantity',
        'tipo': 'fisica',
        'estado': 'entregada',
        'campana': {'activa': false},
        'metadata': {'cantidad': 4},
        'createdAt': '2026-11-04T10:00:00.000Z',
      });

      expect(donation.cantidad, 4);
      expect(CampaignStatistics.statusOf(donation), DonationStatus.delivered);
    },
  );

  group('CampaignModel active status', () {
    test('campaign dates preserve the backend calendar day across offsets', () {
      final campaign = CampaignModel.fromJson({
        '_id': 'campaign-calendar-date',
        'nombre': 'Campaña',
        'fechaInicio': '2026-11-05T00:00:00.000+14:00',
        'fechaFin': '2026-11-08T00:00:00.000+14:00',
      });

      expect(campaign.fechaInicio, DateTime(2026, 11, 5));
      expect(campaign.fechaFin, DateTime(2026, 11, 8));
      expect(campaign.dateRangeLabel, 'Del 05/11/2026 al 08/11/2026');
    });

    test(
      'collector campaign history preserves calendar days across offsets',
      () {
        final campaign = CampaignHistoryEntryModel.fromJson({
          '_id': 'campaign-history-calendar',
          'nombre': 'Campaña',
          'fechaInicio': '2026-11-05T00:00:00.000+14:00',
          'fechaFin': '2026-11-08T00:00:00.000+14:00',
        });

        expect(campaign.startsAt, DateTime(2026, 11, 5));
        expect(campaign.endsAt, DateTime(2026, 11, 8));
      },
    );

    test(
      'campaign daily hours are displayed as 24-hour Ecuador local time',
      () {
        final campaign = CampaignModel.fromJson({
          '_id': 'campaign-daily-hours',
          'nombre': 'Campaña',
          'fechaInicio': '2026-11-05',
          'fechaFin': '2026-11-08',
          'horaInicio': '9:00 AM',
          'horaFin': '5:00 PM',
        });

        expect(
          campaign.dailyScheduleLabel,
          'Todos los días, de 09:00 a 17:00 (hora de Ecuador)',
        );
      },
    );

    test('explicit inactive flag wins over a stale active text status', () {
      final campaign = CampaignModel.fromJson({
        '_id': 'campaign-1',
        'nombre': 'Campaña',
        'estado': 'activa',
        'activa': false,
      });

      expect(campaign.status, CampaignStatus.finished);
      expect(campaign.isInactive, isTrue);
      expect(campaign.isFinalized, isFalse);
      expect(campaign.canAcceptDonations, isFalse);
    });

    test('finalized campaigns retain their cover and disable registration', () {
      final campaign = CampaignModel.fromJson({
        '_id': 'campaign-finalized',
        'nombre': 'Campaña finalizada',
        'estado': 'finalizada',
        'activa': false,
        'imagen': 'https://example.test/cover.jpg',
      });

      expect(campaign.status, CampaignStatus.finished);
      expect(campaign.isFinalized, isTrue);
      expect(campaign.isInactive, isFalse);
      expect(campaign.canAcceptDonations, isFalse);
      expect(campaign.imagenUrl, 'https://example.test/cover.jpg');
    });

    test('active campaign is classified as active', () {
      final campaign = CampaignModel.fromJson({
        '_id': 'campaign-2',
        'nombre': 'Campaña',
        'estado': 'activa',
        'activa': true,
      });

      expect(campaign.status, CampaignStatus.active);
    });

    test('reads the image URL returned by the backend', () {
      final campaign = CampaignModel.fromJson({
        '_id': 'campaign-image',
        'nombre': 'Campaña',
        'imagenUrl': 'https://res.cloudinary.com/demo/campana.jpg',
      });

      expect(campaign.imagenUrl, 'https://res.cloudinary.com/demo/campana.jpg');
    });

    test('parses campaign creation date from timestamps', () {
      final campaign = CampaignModel.fromJson({
        '_id': 'campaign-created',
        'nombre': 'Campaña',
        'createdAt': '2026-11-04T00:00:00.000Z',
      });

      expect(campaign.createdAt, DateTime(2026, 11, 4));
    });

    test('restores period and attention days from campaign data', () {
      final campaign = CampaignModel.fromJson({
        '_id': 'campaign-calendar',
        'nombre': 'Campaña institucional',
        'periodoAcademico': '2026-B',
        'diasAtencion': [6, 7],
      });

      expect(campaign.periodoAcademico, '2026-B');
      expect(campaign.diasAtencion, [6, 7]);
      expect(
        formatCampaignAttentionDays(campaign.diasAtencion),
        'Sábado, Domingo',
      );
    });

    test('parses names of active categories assigned to a campaign', () {
      final campaign = CampaignModel.fromJson({
        '_id': 'campaign-categories',
        'nombre': 'Campaña',
        'categoriasPermitidas': [
          {'_id': 'category-1', 'nombre': 'Alimentos'},
          {'_id': 'category-2', 'nombre': 'Ropa'},
        ],
        'categoriasPermitidasNombres': ['Alimentos', 'Ropa'],
      });

      expect(campaign.categoriasPermitidas, ['category-1', 'category-2']);
      expect(campaign.categoriasPermitidasNombres, ['Alimentos', 'Ropa']);
    });

    test('parses campaign hours, donation target and active point count', () {
      final campaign = CampaignModel.fromJson({
        '_id': 'campaign-detail',
        'nombre': 'Campaña detallada',
        'horaInicio': '09:00',
        'horaFin': '17:00',
        'metaDonaciones': 80,
        'numeroRecolectores': 12,
        'puntosRecoleccion': [
          {'_id': 'point-active', 'activo': true, 'estado': 'activo'},
          {'_id': 'point-inactive', 'activo': false, 'estado': 'inactivo'},
        ],
      });

      expect(campaign.horaInicio, '09:00');
      expect(campaign.horaFin, '17:00');
      expect(campaign.meta, 80);
      expect(campaign.numeroRecolectores, 12);
      expect(campaign.totalPuntosRecoleccion, 1);
    });
  });
}

class _CampaignAdminRepository implements CampaignAdminRepository {
  final List<AdminCampaign> campaigns;
  int mutationCalls = 0;

  _CampaignAdminRepository(this.campaigns);

  @override
  Future<List<AdminCampaign>> getCampaigns() async => campaigns;

  @override
  Future<CampaignSaveResult> setActive(String id, bool active) async {
    mutationCalls++;
    return CampaignSaveResult(
      campaign: campaigns.first,
      message: 'Estado actualizado',
    );
  }

  @override
  Future<CampaignSaveResult> createCampaign(CampaignInput input) async {
    mutationCalls++;
    return CampaignSaveResult(campaign: campaigns.first, message: 'Creada');
  }

  @override
  Future<CampaignSaveResult> updateCampaign(
    String id,
    CampaignInput input,
  ) async {
    mutationCalls++;
    return CampaignSaveResult(
      campaign: campaigns.first,
      message: 'Actualizada',
    );
  }

  @override
  Future<CampaignSaveResult> setStatus(String id, String status) async {
    mutationCalls++;
    return CampaignSaveResult(
      campaign: campaigns.first,
      message: 'Estado actualizado',
    );
  }

  @override
  Future<CampaignDeleteResult> deleteCampaign(String id) async {
    mutationCalls++;
    return CampaignDeleteResult(id: id, message: 'Eliminada');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
