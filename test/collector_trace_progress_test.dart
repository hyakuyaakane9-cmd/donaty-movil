import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/admin_history/domain/collector_trace_progress.dart';

void main() {
  test('detects the principal role without depending on capitalization', () {
    expect(isPrincipalCollectorRole('Recolector Principal'), isTrue);
    expect(isPrincipalCollectorRole('Recolector secundario'), isFalse);
    expect(isPrincipalCollectorRole(''), isFalse);
  });

  test('caps secondary collector progress at in delivery', () {
    expect(
      collectorVisibleStatusLabel('entregada', isPrincipal: false),
      'En entrega',
    );
    expect(
      collectorVisibleStatusLabel('recolectada', isPrincipal: false),
      'Recolectada',
    );
  });

  test('principal collector progress can reach delivered', () {
    expect(
      collectorVisibleStatusLabel('entregada', isPrincipal: true),
      'Entregada',
    );
  });

  test('collector trace hides events beyond their allowed progress', () {
    final history = [
      {'estado': 'recolectada'},
      {'estado': 'en_entrega'},
      {'estado': 'entregada'},
    ];

    expect(
      collectorVisibleTraceHistory(
        history,
        isPrincipal: false,
      ).map((event) => event['estado']),
      ['recolectada', 'en_entrega'],
    );
    expect(
      collectorVisibleTraceHistory(
        history,
        isPrincipal: true,
      ).map((event) => event['estado']),
      ['recolectada', 'en_entrega', 'entregada'],
    );
  });
}
