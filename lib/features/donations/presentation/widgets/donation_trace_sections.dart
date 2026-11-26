import 'package:flutter/material.dart';

import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_widgets.dart';

class TraceVerificationBanner extends StatelessWidget {
  final String message;
  final bool locked;

  const TraceVerificationBanner({
    super.key,
    required this.message,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    final background = locked
        ? const Color(0xFF002B1B)
        : CampaignColors.primaryContainer;
    final foreground = locked ? CampaignColors.tertiaryFixed : Colors.white;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            locked ? Icons.verified_user_outlined : Icons.shield_outlined,
            size: 22,
            color: foreground,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  locked ? 'Seguimiento protegido' : 'Trazabilidad de donación',
                  style: TextStyle(
                    color: foreground,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(
                    color: foreground.withValues(alpha: 0.88),
                    fontSize: 12,
                    height: 1.35,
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

class TraceIdentityCard extends StatelessWidget {
  final String id;
  final String title;
  final DonationStatus status;
  final bool collectorView;
  final VoidCallback? onCopy;

  const TraceIdentityCard({
    super.key,
    required this.id,
    required this.title,
    required this.status,
    this.collectorView = false,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return TraceSection(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'IDENTIFICADOR DE DONACIÓN',
                  style: TextStyle(
                    color: CampaignColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              DonationStatusChip(status: status, collectorView: collectorView),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  '#${id.toUpperCase()}',
                  style: const TextStyle(
                    color: CampaignColors.primaryContainer,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (onCopy != null)
                IconButton(
                  tooltip: 'Copiar identificador',
                  onPressed: onCopy,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.content_copy_outlined, size: 18),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: CampaignColors.primary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class TraceSection extends StatelessWidget {
  final String? title;
  final IconData? icon;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final bool adminStyle;

  const TraceSection({
    super.key,
    this.title,
    this.icon,
    required this.child,
    this.trailing,
    this.padding = const EdgeInsets.all(15),
    this.adminStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: CampaignColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: adminStyle
            ? Border.all(color: CampaignColors.surfaceContainer)
            : Border.all(color: CampaignColors.surfaceContainerHigh),
        boxShadow: [
          BoxShadow(
            color: CampaignColors.primary.withValues(
              alpha: adminStyle ? 0.035 : 0.045,
            ),
            blurRadius: adminStyle ? 8 : 10,
            offset: Offset(0, adminStyle ? 2 : 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 19, color: CampaignColors.primaryContainer),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    title!,
                    style: TextStyle(
                      color: CampaignColors.primary,
                      fontSize: adminStyle ? 17 : 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

class TraceActor extends StatelessWidget {
  final IconData icon;
  final String role;
  final String name;
  final String? detail;
  final bool active;
  final bool complete;
  final bool last;
  final bool adminStyle;

  const TraceActor({
    super.key,
    required this.icon,
    required this.role,
    required this.name,
    this.detail,
    this.active = false,
    this.complete = false,
    this.last = false,
    this.adminStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    final avatarColor = active
        ? CampaignColors.primaryContainer
        : CampaignColors.surfaceContainer;
    final avatarForeground = active
        ? Colors.white
        : CampaignColors.primaryContainer;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  width: adminStyle ? 36 : 32,
                  height: adminStyle ? 36 : 32,
                  decoration: BoxDecoration(
                    color: avatarColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    complete ? Icons.check : icon,
                    size: adminStyle ? 18 : 17,
                    color: complete
                        ? CampaignColors.onTertiaryFixedVariant
                        : avatarForeground,
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: complete
                          ? CampaignColors.tertiaryFixed
                          : CampaignColors.surfaceContainerHigh,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: last ? 0 : 10),
              padding: EdgeInsets.all(adminStyle ? 10 : 11),
              decoration: BoxDecoration(
                color: active
                    ? CampaignColors.surfaceContainerHigh
                    : CampaignColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(adminStyle ? 8 : 9),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role.toUpperCase(),
                    style: TextStyle(
                      color: active
                          ? CampaignColors.primaryContainer
                          : CampaignColors.secondary,
                      fontSize: adminStyle ? 10 : 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    name,
                    style: const TextStyle(
                      color: CampaignColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (detail != null && detail!.trim().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      detail!,
                      style: const TextStyle(
                        color: CampaignColors.muted,
                        fontSize: 11,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TraceTechnicalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasize;
  final bool adminStyle;

  const TraceTechnicalRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasize = false,
    this.adminStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: adminStyle ? 4 : 7),
      padding: EdgeInsets.symmetric(
        horizontal: adminStyle ? 10 : 0,
        vertical: adminStyle ? 9 : 0,
      ),
      decoration: adminStyle
          ? BoxDecoration(
              color: CampaignColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: CampaignColors.muted, fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: emphasize
                    ? CampaignColors.primaryContainer
                    : CampaignColors.text,
                fontSize: 12,
                fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TraceQuantityBadge extends StatelessWidget {
  final int quantity;

  const TraceQuantityBadge({super.key, required this.quantity});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: CampaignColors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$quantity ${quantity == 1 ? 'ítem' : 'ítems'}',
        style: const TextStyle(
          color: CampaignColors.primaryContainer,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
