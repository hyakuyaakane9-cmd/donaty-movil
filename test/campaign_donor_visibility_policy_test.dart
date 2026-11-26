import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';

void main() {
  test('donors see closed campaigns only when they have donated there', () {
    final finalized = Campaign(
      id: 'finalized',
      titulo: 'Finalizada',
      descripcion: '',
      estadoTexto: 'finalizada',
      activaFlag: false,
    );
    final inactive = Campaign(
      id: 'inactive',
      titulo: 'Inactiva',
      descripcion: '',
      estadoTexto: 'inactiva',
      activaFlag: false,
    );
    final active = Campaign(
      id: 'active',
      titulo: 'Activa',
      descripcion: '',
      estadoTexto: 'activa',
      activaFlag: true,
    );

    expect(finalized.isVisibleToDonor(const {}), isFalse);
    expect(finalized.isVisibleToDonor({'finalized'}), isTrue);
    expect(inactive.isVisibleToDonor(const {}), isFalse);
    expect(inactive.isVisibleToDonor({'inactive'}), isTrue);
    expect(active.isVisibleToDonor(const {}), isTrue);
  });

  test('campaign donation availability respects configured days and hours', () {
    const campaign = Campaign(
      id: 'scheduled',
      titulo: 'Con horario',
      descripcion: '',
      estadoTexto: 'activa',
      activaFlag: true,
      diasAtencion: [4],
      horaInicio: '09:00',
      horaFin: '17:00',
    );

    expect(
      campaign.isWithinAttentionScheduleAt(DateTime(2026, 11, 26, 9)),
      isTrue,
    );
    expect(
      campaign.isWithinAttentionScheduleAt(DateTime(2026, 11, 26, 16, 59)),
      isTrue,
    );
    expect(
      campaign.isWithinAttentionScheduleAt(DateTime(2026, 11, 26, 17)),
      isFalse,
    );
    expect(
      campaign.isWithinAttentionScheduleAt(DateTime(2026, 11, 27, 10)),
      isFalse,
    );
  });

  test('overnight campaign schedule carries into the following day', () {
    const campaign = Campaign(
      id: 'overnight',
      titulo: 'Horario nocturno',
      descripcion: '',
      diasAtencion: [4],
      horaInicio: '22:00',
      horaFin: '02:00',
    );

    expect(
      campaign.isWithinAttentionScheduleAt(DateTime(2026, 11, 26, 23)),
      isTrue,
    );
    expect(
      campaign.isWithinAttentionScheduleAt(DateTime(2026, 11, 27, 1)),
      isTrue,
    );
    expect(
      campaign.isWithinAttentionScheduleAt(DateTime(2026, 11, 27, 3)),
      isFalse,
    );
  });

  test(
    'active campaign remains open for donations only during the schedule',
    () {
      const campaign = Campaign(
        id: 'scheduled-active',
        titulo: 'Activa',
        descripcion: '',
        estadoTexto: 'activa',
        activaFlag: true,
        diasAtencion: [4],
        horaInicio: '09:00',
        horaFin: '17:00',
      );

      expect(campaign.canAcceptDonations, isTrue);
      expect(campaign.canAcceptDonationsAt(DateTime(2026, 11, 26, 10)), isTrue);
      expect(
        campaign.canAcceptDonationsAt(DateTime(2026, 11, 26, 18)),
        isFalse,
      );
      expect(campaign.isVisibleToDonor(const {}), isTrue);
    },
  );

  test(
    'explicit active status keeps campaign visible when API active flag reflects schedule',
    () {
      const campaign = Campaign(
        id: 'outside-hours',
        titulo: 'Fuera de horario',
        descripcion: '',
        estadoTexto: 'activa',
        activaFlag: false,
        diasAtencion: [4],
        horaInicio: '09:00',
        horaFin: '17:00',
      );

      expect(campaign.isInactive, isFalse);
      expect(campaign.isVisibleToDonor(const {}), isTrue);
      expect(campaign.canAcceptDonations, isTrue);
      expect(
        campaign.canAcceptDonationsAt(DateTime(2026, 11, 26, 18)),
        isFalse,
      );
    },
  );
}
