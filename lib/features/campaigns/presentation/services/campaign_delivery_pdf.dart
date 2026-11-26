import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';

class CampaignDeliveryPdf {
  CampaignDeliveryPdf._();

  static Future<Uint8List> generate(
    CampaignDelivery delivery, {
    required String campaignName,
  }) async {
    final regularFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
    );
    final boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
    );
    final logoData = await rootBundle.load('assets/images/portada.png');
    final logo = pw.MemoryImage(logoData.buffer.asUint8List());
    final document = pw.Document();
    final productsByClassification = <String, List<CampaignDeliveryProduct>>{};
    final classificationNames = <String, String>{};
    for (final entry in delivery.products.indexed) {
      final product = entry.$2;
      final classification = product.category.isNotEmpty
          ? product.category
          : product.subcategory.isNotEmpty
          ? product.subcategory
          : 'Sin clasificación';
      final classificationId = product.classificationId.isNotEmpty
          ? product.classificationId
          : 'missing-classification-id-${entry.$1}';
      classificationNames.putIfAbsent(classificationId, () => classification);
      productsByClassification
          .putIfAbsent(classificationId, () => [])
          .add(product);
    }

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(
          base: regularFont,
          bold: boldFont,
          italic: regularFont,
          boldItalic: boldFont,
        ),
        build: (_) => [
          pw.Row(
            children: [
              pw.Image(logo, width: 58, height: 48, fit: pw.BoxFit.contain),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'ENTREGA GENERAL DE CAMPAÑA',
                      style: pw.TextStyle(font: boldFont, fontSize: 16),
                    ),
                    pw.Text(campaignName),
                    if (delivery.campaignId.isNotEmpty)
                      pw.Text('ID de campaña: ${delivery.campaignId}'),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          _section('Datos de entrega', [
            ('Quién recibe', delivery.receiver),
            if (delivery.recipientIdentification.isNotEmpty)
              ('Identificación', delivery.recipientIdentification),
            if (delivery.institution.isNotEmpty)
              ('Institución', delivery.institution),
            if (delivery.date != null) ('Fecha', _formatDate(delivery.date!)),
            if (delivery.principalCollector.isNotEmpty)
              ('Quién entregó', delivery.principalCollector),
            if (delivery.observation.isNotEmpty)
              ('Observación', delivery.observation),
          ]),
          if (delivery.tables.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Donaciones por clasificación',
              style: pw.TextStyle(font: boldFont, fontSize: 13),
            ),
            for (final table in delivery.tables) ...[
              pw.SizedBox(height: 8),
              pw.Text(
                table.classification,
                style: pw.TextStyle(font: boldFont, fontSize: 11),
              ),
              pw.SizedBox(height: 4),
              pw.TableHelper.fromTextArray(
                headers: const ['Producto', 'Cantidad'],
                data: table.rows
                    .map(
                      (row) => [
                        row.product,
                        row.quantity?.toString() ?? 'No disponible',
                      ],
                    )
                    .toList(),
                headerStyle: pw.TextStyle(font: boldFont, fontSize: 9),
                cellStyle: const pw.TextStyle(fontSize: 9),
                border: pw.TableBorder.all(color: PdfColors.blueGrey200),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.blueGrey100,
                ),
                cellPadding: const pw.EdgeInsets.all(6),
              ),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  'Total de la clasificación: '
                  '${table.total ?? table.rows.where((row) => row.quantity != null).fold<num>(0, (total, row) => total + row.quantity!)}',
                  style: pw.TextStyle(font: boldFont),
                ),
              ),
            ],
          ] else if (productsByClassification.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Productos clasificados por categoría',
              style: pw.TextStyle(font: boldFont, fontSize: 13),
            ),
            for (final entry in productsByClassification.entries) ...[
              pw.SizedBox(height: 8),
              pw.Text(
                classificationNames[entry.key]!,
                style: pw.TextStyle(font: boldFont, fontSize: 11),
              ),
              pw.SizedBox(height: 4),
              pw.TableHelper.fromTextArray(
                headers: const ['Producto donado', 'Cantidad'],
                data: entry.value
                    .map(
                      (product) => [
                        product.name,
                        product.quantity?.toString() ?? 'No disponible',
                      ],
                    )
                    .toList(),
                headerStyle: pw.TextStyle(font: boldFont, fontSize: 9),
                cellStyle: const pw.TextStyle(fontSize: 9),
                border: pw.TableBorder.all(color: PdfColors.blueGrey200),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.blueGrey100,
                ),
                cellPadding: const pw.EdgeInsets.all(6),
              ),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  'Total de la clasificación: '
                  '${entry.value.where((product) => product.quantity != null).fold<num>(0, (total, product) => total + product.quantity!)}'
                  '${entry.value.any((product) => product.quantity == null) ? ' (hay cantidades no disponibles)' : ''}',
                  style: pw.TextStyle(font: boldFont),
                ),
              ),
            ],
          ],
          if (delivery.evidenceUrls.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              'Evidencias fotográficas',
              style: pw.TextStyle(font: boldFont, fontSize: 13),
            ),
            pw.SizedBox(height: 6),
            for (final url in delivery.evidenceUrls)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.UrlLink(
                  destination: url,
                  child: pw.Text(url, style: const pw.TextStyle(fontSize: 8)),
                ),
              ),
          ],
        ],
      ),
    );
    return document.save();
  }

  static pw.Widget _section(String title, List<(String, String)> rows) =>
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          for (final (label, value) in rows)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4),
              child: pw.RichText(
                text: pw.TextSpan(
                  children: [
                    pw.TextSpan(
                      text: '$label: ',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.TextSpan(text: value),
                  ],
                ),
              ),
            ),
        ],
      );

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
