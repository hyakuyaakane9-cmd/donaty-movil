import 'package:flutter/material.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/core/widgets/remote_image.dart';

const Color kAdminCampaignBg = Color(0xFFD1D7DE);
const Color kAdminDanger = Color(0xFFBA1A1A);
const Color kAdminSuccess = Color(0xFF009F6E);

class CampaignActiveChip extends StatelessWidget {
  final bool active;
  final String? status;

  const CampaignActiveChip({super.key, required this.active, this.status});

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      'borrador' => 'Borrador',
      'finalizada' => 'Finalizada',
      'desactivada' => 'Desactivada',
      'proxima' => 'Próximamente',
      _ => active ? 'Activa' : 'Inactiva',
    };
    final isActive = status == 'activa' || (status == null && active);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFFE6F6F0) : const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isActive ? const Color(0xFF005236) : const Color(0xFF566575),
        ),
      ),
    );
  }
}

Future<bool> showCampaignConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: const Color(0xFFF2F4F7),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF2B3440),
        ),
      ),
      content: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 14,
          color: Color(0xFF566575),
          height: 1.4,
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            backgroundColor: const Color(0xFFF2F4F7),
            foregroundColor: const Color(0xFF2B3440),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text(
            'Cancelar',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: destructive
                ? kAdminDanger
                : const Color(0xFF2B3440),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(
            confirmLabel,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}

class AdminCampaignCard extends StatelessWidget {
  final AdminCampaign campaign;
  final bool busy;
  final bool showAdminActions;
  final bool showDailySchedule;
  final String donationCountLabel;
  final String singularDonationCountLabel;
  final Widget? footer;
  final Widget? deliveryAction;
  final String detailsLabel;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback? onViewDeliveryPdf;
  final ValueChanged<bool> onToggle;

  const AdminCampaignCard({
    super.key,
    required this.campaign,
    required this.busy,
    this.showAdminActions = true,
    this.showDailySchedule = false,
    this.donationCountLabel = 'donaciones QR registradas en total',
    this.singularDonationCountLabel = 'donación QR registrada en total',
    this.footer,
    this.deliveryAction,
    this.detailsLabel = 'Detalles',
    required this.onTap,
    required this.onEdit,
    this.onViewDeliveryPdf,
    required this.onToggle,
  });

  ButtonStyle _softButton() => TextButton.styleFrom(
    foregroundColor: const Color(0xFF2B3440),
    backgroundColor: const Color(0xFFF2F4F7),
    side: const BorderSide(color: Colors.black),
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
  );

  @override
  Widget build(BuildContext context) {
    final dates = campaign.dateRangeLabel;
    final count = campaign.totalDonaciones;
    final progress = campaign.progress;
    final progressPercent = progress == null ? null : (progress * 100).round();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF9AA6B2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CampaignActiveChip(
                active: campaign.activa,
                status: campaign.estado,
              ),
              if (campaign.estado == 'borrador') ...[
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Borrador: no visible para donantes ni recolectores',
                    style: TextStyle(fontSize: 11, color: Color(0xFF566575)),
                  ),
                ),
              ],
              const Spacer(),
              if (showAdminActions && busy)
                const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF2B3440),
                  ),
                )
              else if (showAdminActions &&
                  !campaign.isClosed &&
                  !campaign.isFinalized)
                SizedBox(
                  height: 24,
                  width: 44,
                  child: Switch.adaptive(
                    value: campaign.activa,
                    activeThumbColor: Colors.white,
                    activeTrackColor: const Color(0xFF2B3440),
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: const Color(0xFF9AA6B2),
                    onChanged:
                        campaign.estado == 'finalizada' && !campaign.activa
                        ? null
                        : onToggle,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 144,
              width: double.infinity,
              child: campaign.imagenUrl.isEmpty
                  ? Container(
                      color: const Color(0xFFF2F4F7),
                      child: const Icon(
                        Icons.campaign_outlined,
                        size: 48,
                        color: Color(0xFF2B3440),
                      ),
                    )
                  : RemoteImage(
                      url: campaign.imagenUrl,
                      fit: BoxFit.cover,
                      placeholder: Container(
                        color: const Color(0xFFF2F4F7),
                        child: const Icon(
                          Icons.campaign_outlined,
                          size: 48,
                          color: Color(0xFF2B3440),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            campaign.nombre.isEmpty ? 'Campaña sin nombre' : campaign.nombre,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2B3440),
              letterSpacing: -0.2,
            ),
          ),
          if (campaign.descripcion.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              campaign.descripcion,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Color(0xFF566575),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: Color(0xFF566575),
              ),
              const SizedBox(width: 6),
              Text(
                campaign.totalPuntos == 0
                    ? 'Sin puntos de recolección'
                    : '${campaign.totalPuntos} '
                          '${campaign.totalPuntos == 1 ? 'punto' : 'puntos'} '
                          'de recolección',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2B3440),
                ),
              ),
            ],
          ),
          if (campaign.puntosRecoleccion.isNotEmpty) ...[
            const SizedBox(height: 6),
            ...campaign.puntosRecoleccion.map((point) {
              final label = [
                if (point.edificio.trim().isNotEmpty) point.edificio.trim(),
                if (point.piso.trim().isNotEmpty) 'Piso ${point.piso.trim()}',
                if (point.aula.trim().isNotEmpty) 'Aula ${point.aula.trim()}',
              ].join(' • ');
              return Padding(
                padding: const EdgeInsets.only(left: 22, top: 4),
                child: Text(
                  label.isEmpty ? 'Punto sin ubicación detallada' : label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF566575),
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 12),
          if (dates != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_outlined,
                    size: 16,
                    color: Color(0xFF566575),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      dates,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF566575),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (showDailySchedule && campaign.dailyScheduleLabel != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.schedule_outlined,
                    size: 16,
                    color: Color(0xFF566575),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      campaign.dailyScheduleLabel!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF566575),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              const Icon(
                Icons.qr_code_scanner,
                size: 16,
                color: Color(0xFF566575),
              ),
              const SizedBox(width: 6),
              Text(
                count == 0
                    ? 'Sin $donationCountLabel'
                    : count == 1
                    ? '1 $singularDonationCountLabel'
                    : '$count $donationCountLabel',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2B3440),
                ),
              ),
            ],
          ),
          if (progress != null && progressPercent != null) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Progreso de donaciones',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF566575),
                  ),
                ),
                Text(
                  '$progressPercent%',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2B3440),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: const Color(0xFF9AA6B2),
                backgroundColor: const Color(0xFFF2F4F7),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              if (showAdminActions && !campaign.isFinalized) ...[
                Expanded(
                  child: campaign.deliveryRegistered || campaign.isClosed
                      ? TextButton.icon(
                          key: const ValueKey('admin-campaign-delivery-pdf'),
                          onPressed: onViewDeliveryPdf,
                          icon: const Icon(
                            Icons.picture_as_pdf_outlined,
                            size: 16,
                          ),
                          label: const Text('Ver PDF'),
                          style: _softButton(),
                        )
                      : TextButton.icon(
                          key: const ValueKey('admin-campaign-edit-button'),
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Editar'),
                          style: _softButton(),
                        ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: Text(detailsLabel),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2B3440),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              if (deliveryAction != null &&
                  (!showAdminActions || !campaign.isFinalized)) ...[
                const SizedBox(width: 10),
                Expanded(child: deliveryAction!),
              ],
            ],
          ),
          if (footer != null) ...[const SizedBox(height: 12), footer!],
        ],
      ),
    );
  }
}
