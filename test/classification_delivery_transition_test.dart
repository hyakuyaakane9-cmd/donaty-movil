import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/donations/domain/entities/classified_product.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/repositories/donation_repository.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_usecases.dart';

void main() {
  test('classification uses the backend classification action only', () async {
    final repository = _ClassificationRepository();
    final useCase = RunCollectorActionUseCase(repository);

    await useCase(
      'donation-1',
      CollectorAction.classify,
      classifiedProducts: const [
        ClassifiedProduct(
          category: 'Peluches',
          product: 'Oso',
          itemName: 'Peluche de oso',
          quantity: 2,
        ),
      ],
    );

    expect(repository.calls, ['classify']);
  });
}

class _ClassificationRepository implements DonationRepository {
  final List<String> calls = [];

  @override
  Future<DonationActionResult> classifyDonation(
    String id, {
    required List<ClassifiedProduct> products,
  }) async {
    calls.add('classify');
    return const DonationActionResult('Clasificada');
  }

  @override
  Future<DonationActionResult> startDelivery(String id) async {
    calls.add('inDelivery');
    return const DonationActionResult('En entrega');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
