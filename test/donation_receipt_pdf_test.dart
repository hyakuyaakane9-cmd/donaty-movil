import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/presentation/services/donation_receipt_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'receipt QR uses the donation QR payload and only allows collected status',
    () {
      const donation = Donation(id: 'donation-123', estadoRaw: 'recolectada');
      const classified = Donation(id: 'donation-123', estadoRaw: 'clasificada');

      expect(DonationReceiptPdf.qrContent(donation), 'DONATY:donation-123');
      expect(DonationReceiptPdf.canPrint(donation), isTrue);
      expect(DonationReceiptPdf.canPrint(classified), isFalse);
    },
  );

  test('generates a PDF for the selected donation', () async {
    final donation = Donation(
      id: 'donation-456',
      estadoRaw: 'recolectada',
      tipo: 'Ropa',
      campanaNombre: 'Campaña de prueba',
      nombreBien: 'Abrigo',
      cantidad: 3,
      donanteNombre: 'Ana',
      donanteApellido: 'Pérez',
      donanteTelefono: '0991234567',
      recolectorNombre: 'Luis Gómez',
      createdAt: DateTime.utc(2026, 11, 8, 8),
      statusHistory: [
        DonationStatusHistory(
          status: 'recolectada',
          date: DateTime.utc(2026, 11, 8, 9),
        ),
      ],
    );

    final pdf = await DonationReceiptPdf.generate(donation);

    expect(utf8.decode(pdf.take(8).toList()), startsWith('%PDF-'));
    expect(pdf.length, greaterThan(1000));
  });
}
