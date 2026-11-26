import 'package:flutter/material.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/presentation/widgets/campaign_cover_image.dart';

class CampaignCard extends StatelessWidget {
  static const _line = Color(0xFFE1E8EE);

  final Campaign campaign;
  final bool isAdmin;
  final String role;
  final VoidCallback onTap;
  final ValueChanged<bool>? onToggleStatus;
  final VoidCallback? onManageGoods;
  final VoidCallback? onEdit;

  const CampaignCard({
    super.key,
    required this.campaign,
    required this.isAdmin,
    this.role = AppRoles.donante,
    required this.onTap,
    this.onToggleStatus,
    this.onManageGoods,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final roleKey = AppRoles.normalize(role);
    final publicView =
        !isAdmin &&
        (roleKey == AppRoles.donante || roleKey == AppRoles.recolector);
    final count = roleKey == AppRoles.recolector
        ? campaign.donacionesAsignadas
        : campaign.donacionesRegistradas;
    final presentation = _status;

    return LayoutBuilder(
      builder: (context, constraints) {
        final sideImage = constraints.maxWidth >= 680;
        final cover = _CampaignCover(
          imageUrl: campaign.imagenUrl,
          sideLayout: sideImage,
        );
        final details = _CampaignDetails(
          campaign: campaign,
          status: presentation,
          count: count,
          isAdmin: isAdmin,
          donorView: publicView,
          onTap: onTap,
          onToggleStatus: onToggleStatus,
          onManageGoods: onManageGoods,
          onEdit: onEdit,
        );

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _line),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0C17324D),
                    blurRadius: 16,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: sideImage
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 260, child: cover),
                        Expanded(child: details),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [cover, details],
                    ),
            ),
          ),
        );
      },
    );
  }

  _StatusPresentation get _status {
    if (campaign.isInactive) {
      return const _StatusPresentation(
        'Inactiva',
        Color(0xFF657789),
        Color(0xFFF0F3F6),
        Icons.pause_circle_outline,
      );
    }
    if (campaign.status == CampaignStatus.upcoming) {
      return const _StatusPresentation(
        'Próximamente',
        Color(0xFF397EAA),
        Color(0xFFEAF4FA),
        Icons.schedule_outlined,
      );
    }
    if (campaign.status == CampaignStatus.finished) {
      return const _StatusPresentation(
        'Finalizada',
        Color(0xFF657789),
        Color(0xFFF0F3F6),
        Icons.check_circle_outline,
      );
    }
    return const _StatusPresentation(
      'En curso',
      Color(0xFF25845B),
      Color(0xFFEAF5EF),
      Icons.radio_button_checked,
    );
  }
}

class _StatusPresentation {
  final String label;
  final Color color;
  final Color background;
  final IconData icon;

  const _StatusPresentation(this.label, this.color, this.background, this.icon);
}

class _CampaignCover extends StatelessWidget {
  final String imageUrl;
  final bool sideLayout;

  const _CampaignCover({required this.imageUrl, required this.sideLayout});

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: sideLayout ? 0.82 : 16 / 8.5,
    child: Stack(
      fit: StackFit.expand,
      children: [
        CampaignCoverImage(imageUrl: imageUrl),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0x520D2438)],
            ),
          ),
        ),
        Positioned(
          left: 16,
          bottom: 14,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.volunteer_activism_outlined,
              color: Color(0xFF397EAA),
            ),
          ),
        ),
      ],
    ),
  );
}

class _CampaignDetails extends StatelessWidget {
  final Campaign campaign;
  final _StatusPresentation status;
  final int? count;
  final bool isAdmin;
  final bool donorView;
  final VoidCallback onTap;
  final ValueChanged<bool>? onToggleStatus;
  final VoidCallback? onManageGoods;
  final VoidCallback? onEdit;

  const _CampaignDetails({
    required this.campaign,
    required this.status,
    required this.count,
    required this.isAdmin,
    required this.donorView,
    required this.onTap,
    required this.onToggleStatus,
    required this.onManageGoods,
    required this.onEdit,
  });

  static const _ink = Color(0xFF17324D);
  static const _muted = Color(0xFF657789);
  static const _blue = Color(0xFF4A8DB7);
  static const _line = Color(0xFFE1E8EE);

  @override
  Widget build(BuildContext context) {
    final active = campaign.status == CampaignStatus.active;
    final title = campaign.titulo.trim().isEmpty
        ? 'Campaña sin título'
        : campaign.titulo.trim();
    final description = campaign.descripcion.trim();
    final progress = campaign.progress;
    final percent = progress == null ? null : (progress * 100).round();
    final categoryNames = campaign.categoriasPermitidasNombres.isNotEmpty
        ? campaign.categoriasPermitidasNombres
        : (!donorView && campaign.categoria.trim().isNotEmpty
              ? [campaign.categoria.trim()]
              : const <String>[]);

    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!donorView || categoryNames.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (!donorView) _StatusChip(status: status),
                      for (final name in categoryNames)
                        _CategoryChip(label: name),
                    ],
                  ),
                ),
                if (isAdmin)
                  SizedBox(
                    height: 30,
                    child: Switch.adaptive(
                      value: active,
                      onChanged: onToggleStatus,
                    ),
                  ),
              ],
            ),
          if (!donorView || categoryNames.isNotEmpty)
            const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              height: 1.18,
            ),
          ),
          if (donorView && campaign.createdAt != null) ...[
            const SizedBox(height: 10),
            _CampaignCreationDate(date: campaign.createdAt!),
          ],
          if (campaign.dateRangeLabel != null) ...[
            const SizedBox(height: 12),
            _DateRange(campaign: campaign),
          ],
          if (campaign.dailyScheduleLabel != null) ...[
            const SizedBox(height: 8),
            _DailySchedule(label: campaign.dailyScheduleLabel!),
          ],
          if (description.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              description,
              style: const TextStyle(color: _muted, fontSize: 14, height: 1.5),
            ),
          ],
          if (!donorView && campaign.ubicacion.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined, size: 18, color: _blue),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    campaign.ubicacion.trim(),
                    style: const TextStyle(fontSize: 13, color: _muted),
                  ),
                ),
              ],
            ),
          ],
          if (!donorView && _hasStats) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Divider(height: 1, color: _line),
            ),
            Wrap(
              spacing: 18,
              runSpacing: 14,
              children: [
                if (campaign.meta != null)
                  _Stat(
                    icon: Icons.flag_outlined,
                    label: 'Meta',
                    value: _formatNumber(campaign.meta!),
                  ),
                if (campaign.recaudado != null)
                  _Stat(
                    icon: Icons.volunteer_activism_outlined,
                    label: 'Recaudado',
                    value: _formatNumber(campaign.recaudado!),
                  ),
                if (count != null)
                  _Stat(
                    icon: Icons.inventory_2_outlined,
                    label: isAdmin ? 'Donaciones' : 'Registradas para ti',
                    value: '$count',
                  ),
              ],
            ),
          ],
          if (!donorView && progress != null) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Avance de la meta',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$percent%',
                  style: const TextStyle(
                    color: Color(0xFF25845B),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0).toDouble(),
                minHeight: 8,
                backgroundColor: const Color(0xFFE8EEF2),
                valueColor: const AlwaysStoppedAnimation(Color(0xFF2D9A69)),
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (isAdmin)
            _AdminActions(
              onManageGoods: onManageGoods,
              onEdit: onEdit,
              onTap: onTap,
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onTap,
                icon: Icon(
                  active ? Icons.arrow_forward : Icons.visibility_outlined,
                  size: 18,
                ),
                label: Text(active ? 'Ver campaña' : 'Ver detalles'),
                style: FilledButton.styleFrom(
                  backgroundColor: _ink,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  bool get _hasStats =>
      campaign.meta != null || campaign.recaudado != null || count != null;

  static String _formatNumber(num value) =>
      value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
}

class _StatusChip extends StatelessWidget {
  final _StatusPresentation status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: status.background,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(status.icon, size: 14, color: status.color),
        const SizedBox(width: 5),
        Text(
          status.label,
          style: TextStyle(
            color: status.color,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _CategoryChip extends StatelessWidget {
  final String label;

  const _CategoryChip({required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF3F8),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Color(0xFF397EAA),
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _DateRange extends StatelessWidget {
  final Campaign campaign;

  const _DateRange({required this.campaign});

  @override
  Widget build(BuildContext context) {
    final start = campaign.fechaInicio;
    final end = campaign.fechaFin;
    return Row(
      children: [
        if (start != null)
          Expanded(
            child: _DateItem(label: 'Inicio', date: start),
          ),
        if (start != null && end != null)
          Container(width: 1, height: 34, color: const Color(0xFFE1E8EE)),
        if (end != null)
          Expanded(
            child: _DateItem(label: 'Cierre', date: end),
          ),
      ],
    );
  }
}

class _CampaignCreationDate extends StatelessWidget {
  final DateTime date;

  const _CampaignCreationDate({required this.date});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(Icons.schedule_outlined, size: 16, color: Color(0xFF4A8DB7)),
      const SizedBox(width: 7),
      Text(
        'Creada el ${formatCampaignDate(date)}',
        style: const TextStyle(
          color: Color(0xFF657789),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

class _DateItem extends StatelessWidget {
  final String label;
  final DateTime date;

  const _DateItem({required this.label, required this.date});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          const Icon(Icons.event_outlined, size: 17, color: Color(0xFF4A8DB7)),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF657789),
                  ),
                ),
                Text(
                  formatCampaignDate(date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF17324D),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DailySchedule extends StatelessWidget {
  final String label;

  const _DailySchedule({required this.label});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(Icons.schedule_outlined, size: 16, color: Color(0xFF4A8DB7)),
      const SizedBox(width: 7),
      Expanded(
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF657789),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _Stat({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 18, color: const Color(0xFF4A8DB7)),
      const SizedBox(width: 7),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF657789), fontSize: 11),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF17324D),
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ],
  );
}

class _AdminActions extends StatelessWidget {
  final VoidCallback? onManageGoods;
  final VoidCallback? onEdit;
  final VoidCallback onTap;

  const _AdminActions({
    required this.onManageGoods,
    required this.onEdit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      OutlinedButton.icon(
        onPressed: onManageGoods,
        icon: const Icon(Icons.inventory_2_outlined, size: 16),
        label: const Text('Bienes'),
      ),
      OutlinedButton.icon(
        onPressed: onEdit,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.black,
          side: const BorderSide(color: Colors.black),
        ),
        icon: const Icon(Icons.edit_outlined, size: 16),
        label: const Text('Editar'),
      ),
      FilledButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.visibility_outlined, size: 16),
        label: const Text('Detalles'),
        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF17324D)),
      ),
    ],
  );
}
