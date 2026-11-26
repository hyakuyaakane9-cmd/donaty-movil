import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';

class DonationQrWidget extends StatelessWidget {
  final String donationId;

  const DonationQrWidget({super.key, required this.donationId});

  @override
  Widget build(BuildContext context) {
    final id = donationId.trim();

    if (id.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF2F4F7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: CampaignColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Text(
          'No se puede generar el QR porque falta el identificador '
          'de la donación.',
          textAlign: TextAlign.center,
          style: TextStyle(color: CampaignColors.muted, fontSize: 13),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CampaignColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Código QR de la donación',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: CampaignColors.primaryDark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          const Text(
            'Este código identifica la donación para facilitar '
            'su seguimiento.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: CampaignColors.muted),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: CampaignColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CampaignColors.border),
            ),
            child: QrImageView(
              data: 'DONATY:$id',
              version: QrVersions.auto,
              size: 200,
              backgroundColor: const Color(0xFFF2F4F7),
              errorCorrectionLevel: QrErrorCorrectLevel.M,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Identificador de donación',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: CampaignColors.primaryDark,
            ),
          ),
          const SizedBox(height: 4),
          SelectableText(
            id,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: CampaignColors.muted),
          ),
        ],
      ),
    );
  }
}
