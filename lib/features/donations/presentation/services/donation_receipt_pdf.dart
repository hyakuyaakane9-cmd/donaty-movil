import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';

class DonationReceiptPdf {
  DonationReceiptPdf._();

  static bool canPrint(Donation donation) =>
      donationStatusFromString(donation.estadoRaw) == DonationStatus.collected;

  static String qrContent(Donation donation) => 'DONATY:${donation.id}';

  static Future<Uint8List> generate(Donation donation) async {
    if (donation.id.trim().isEmpty) {
      throw StateError(
        'La donación no tiene identificador para generar su QR.',
      );
    }

    final qrData = await QrPainter(
      data: qrContent(donation),
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.M,
    ).toImageData(900, format: ui.ImageByteFormat.png);
    if (qrData == null) {
      throw StateError('No se pudo generar el código QR de la donación.');
    }

    final qrImage = pw.MemoryImage(
      qrData.buffer.asUint8List(qrData.offsetInBytes, qrData.lengthInBytes),
    );
    final logoData = await rootBundle.load('assets/images/portada.png');
    final logo = pw.MemoryImage(logoData.buffer.asUint8List());
    final regularFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
    );
    final boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
    );
    final collectedAt = _collectionDate(donation);
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(24, 20, 24, 20),
        theme: pw.ThemeData.withFont(
          base: regularFont,
          bold: boldFont,
          italic: regularFont,
          boldItalic: boldFont,
        ),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Expanded(
              child: _copySection(
                title: 'COPIA PARA EL DONANTE',
                donation: donation,
                qrImage: qrImage,
                logo: logo,
                details: [
                  ('Donante', donation.nombreCompletoDonante),
                  ('Contacto', donation.donanteTelefono),
                  ('Campaña', donation.campanaNombre),
                  if (donation.createdAt != null)
                    ('Fecha', _formatDateTime(donation.createdAt!)),
                  ('Identificador', donation.id),
                ],
              ),
            ),
            pw.Container(
              margin: const pw.EdgeInsets.symmetric(vertical: 8),
              child: pw.Row(
                children: [
                  pw.Expanded(child: pw.Divider(color: PdfColors.blueGrey400)),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 8),
                    child: pw.Text(
                      'RECORTAR',
                      style: const pw.TextStyle(
                        fontSize: 7,
                        color: PdfColors.blueGrey600,
                      ),
                    ),
                  ),
                  pw.Expanded(child: pw.Divider(color: PdfColors.blueGrey400)),
                ],
              ),
            ),
            pw.Expanded(
              child: _copySection(
                title: 'COPIA PARA COLOCAR EN LA DONACIÓN',
                donation: donation,
                qrImage: qrImage,
                logo: logo,
                details: [
                  (
                    'Producto',
                    donation.nombreBien.trim().isEmpty
                        ? donation.title
                        : donation.nombreBien.trim(),
                  ),
                  if (donation.categoria.trim().isNotEmpty)
                    ('Categoría', donation.categoria.trim()),
                  if (donation.subcategoria.trim().isNotEmpty)
                    ('Subcategoría', donation.subcategoria.trim()),
                  if (donation.cantidad != null)
                    ('Cantidad', '${donation.cantidad}'),
                  if (donation.descripcion.trim().isNotEmpty)
                    ('Descripción', donation.descripcion.trim()),
                  if (collectedAt != null)
                    ('Recolectada', _formatDateTime(collectedAt)),
                  ('Identificador', donation.id),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return pdf.save();
  }

  static pw.Widget _copySection({
    required String title,
    required Donation donation,
    required pw.MemoryImage qrImage,
    required pw.MemoryImage logo,
    required List<(String, String)> details,
  }) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Row(
        children: [
          pw.Image(logo, width: 45, height: 38, fit: pw.BoxFit.contain),
          pw.SizedBox(width: 8),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'DONATY-EC',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blueGrey900,
                  ),
                ),
                pw.Text(title, style: const pw.TextStyle(fontSize: 8)),
              ],
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 5),
      pw.Divider(color: PdfColors.blueGrey300),
      pw.SizedBox(height: 4),
      pw.Expanded(
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.all(5),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                border: pw.Border.all(color: PdfColors.blueGrey200),
              ),
              child: pw.Image(qrImage, width: 112, height: 112),
            ),
            pw.SizedBox(width: 12),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Text(
                    donation.campanaNombre.trim().isEmpty
                        ? 'Donación'
                        : donation.campanaNombre.trim(),
                    maxLines: 2,
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  for (final (label, value) in details)
                    if (value.trim().isNotEmpty) _detailRow(label, value),
                ],
              ),
            ),
          ],
        ),
      ),
      pw.SizedBox(height: 3),
      pw.Text(
        'El código QR identifica esta donación.',
        textAlign: pw.TextAlign.center,
        style: const pw.TextStyle(fontSize: 7, color: PdfColors.blueGrey700),
      ),
    ],
  );

  static pw.Widget _detailRow(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 66,
          child: pw.Text(
            '$label:',
            style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            value,
            maxLines: 2,
            style: const pw.TextStyle(fontSize: 7),
          ),
        ),
      ],
    ),
  );

  static DateTime? _collectionDate(Donation donation) {
    final dates = donation.statusHistory
        .where(
          (entry) =>
              donationStatusFromString(entry.status) ==
                  DonationStatus.collected &&
              entry.date != null,
        )
        .map((entry) => entry.date!)
        .toList();
    return dates.isEmpty ? null : dates.last;
  }

  static String _formatDateTime(DateTime value) {
    final date = value.toLocal();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} $hour:$minute';
  }
}
