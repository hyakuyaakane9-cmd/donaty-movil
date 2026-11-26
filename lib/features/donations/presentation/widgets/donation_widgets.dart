import 'package:flutter/material.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/widgets/remote_image.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';

const Color kDonationBg = Color(0xFFD1D7DE);
const Color kDonationDanger = Color(0xFFBA1A1A);
const Color kDonationSuccess = Color(0xFF009F6E);

class _Tone {
  final Color fg;
  final Color bg;

  const _Tone(this.fg, this.bg);
}

_Tone _toneFor(DonationStatus status) {
  switch (status) {
    case DonationStatus.pending:
      return const _Tone(Color(0xFF566575), Color(0xFFF2F4F7));
    case DonationStatus.assigned:
      return const _Tone(Color(0xFF1D4ED8), Color(0xFFE8EEFF));
    case DonationStatus.pendingPickup:
      return const _Tone(Color(0xFF566575), Color(0xFFF2F4F7));
    case DonationStatus.collected:
      return const _Tone(Color(0xFF005236), Color(0xFFE6F6F0));
    case DonationStatus.classified:
      return const _Tone(Color(0xFF2B3440), Color(0xFFF2F4F7));
    case DonationStatus.inDelivery:
      return const _Tone(Color(0xFF566575), Color(0xFFF2F4F7));
    case DonationStatus.delivered:
    case DonationStatus.paid:
      return const _Tone(Color(0xFF005236), Color(0xFFE6F6F0));
    case DonationStatus.returning:
      return const _Tone(Color(0xFF6B21A8), Color(0xFFF3E8FF));
    case DonationStatus.returned:
      return const _Tone(Color(0xFF374151), Color(0xFF9AA6B2));
    case DonationStatus.cancelled:
      return const _Tone(kDonationDanger, Color(0xFFFDECEC));
    case DonationStatus.finished:
      return const _Tone(Color(0xFF374151), Color(0xFF9AA6B2));
    case DonationStatus.unknown:
      return const _Tone(CampaignColors.muted, Color(0xFFF3F4F6));
  }
}

DonationStatus collectorDisplayStatus(DonationStatus status) => status;

String collectorStatusLabel(DonationStatus status) => status.label;

class DonationStatusChip extends StatelessWidget {
  final DonationStatus status;
  final bool collectorView;

  const DonationStatusChip({
    super.key,
    required this.status,
    this.collectorView = false,
  });

  @override
  Widget build(BuildContext context) {
    final tone = _toneFor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tone.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        collectorView ? collectorStatusLabel(status) : status.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: tone.fg,
        ),
      ),
    );
  }
}

class DonationCard extends StatelessWidget {
  final Donation donation;
  final VoidCallback onTap;
  final DonationStatus? displayStatus;
  final Widget? footer;

  /// Muestra los datos del donante en la vista del recolector.
  final bool showDonor;
  final bool simpleDonorSummary;

  const DonationCard({
    super.key,
    required this.donation,
    required this.onTap,
    this.showDonor = false,
    this.displayStatus,
    this.footer,
    this.simpleDonorSummary = false,
  });

  @override
  Widget build(BuildContext context) {
    final created = donation.createdAt;

    final subtitle = simpleDonorSummary
        ? ''
        : [
            if (donation.categoria.isNotEmpty) donation.categoria,
            if (donation.cantidad != null) 'Cantidad: ${donation.cantidad}',
          ].join(' · ');
    final title = simpleDonorSummary && donation.nombreBien.trim().isNotEmpty
        ? donation.nombreBien.trim()
        : donation.title;

    final donorName = donation.nombreCompletoDonante.isNotEmpty
        ? donation.nombreCompletoDonante
        : 'Donante no identificado';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 60,
                        height: 60,
                        child: donation.imagenUrl.isEmpty
                            ? const ColoredBox(
                                color: CampaignColors.surfaceContainer,
                                child: Icon(
                                  Icons.inventory_2_outlined,
                                  color: CampaignColors.primaryDark,
                                ),
                              )
                            : Image.network(
                                donation.imagenUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const ColoredBox(
                                  color: CampaignColors.surfaceContainer,
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: CampaignColors.muted,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: CampaignColors.primaryDark,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (subtitle.isNotEmpty)
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: CampaignColors.muted,
                              ),
                            ),
                          if (donation.campanaNombre.isNotEmpty ||
                              simpleDonorSummary) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.campaign_outlined,
                                  size: 14,
                                  color: CampaignColors.muted,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    donation.campanaNombre.isNotEmpty
                                        ? donation.campanaNombre
                                        : 'Sin campaña',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: CampaignColors.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (showDonor) ...[
                            const SizedBox(height: 4),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.person_outline,
                                  size: 14,
                                  color: CampaignColors.muted,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    donorName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: CampaignColors.muted,
                                    ),
                                  ),
                                ),
                                if (donation.donanteExterno)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 4),
                                    child: Icon(
                                      Icons.person_add_alt_1_outlined,
                                      size: 14,
                                      color: CampaignColors.muted,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              DonationStatusChip(
                                status: displayStatus ?? donation.status,
                                collectorView: showDonor,
                              ),
                              if (created != null)
                                Text(
                                  simpleDonorSummary
                                      ? 'Registrada: ${formatDonationDate(created)}'
                                      : formatDonationDate(created),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: CampaignColors.muted,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Center(
                      child: Icon(
                        Icons.chevron_right,
                        color: CampaignColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: footer,
              ),
          ],
        ),
      ),
    );
  }
}

class DonationDeliverySection extends StatelessWidget {
  final Donation donation;

  const DonationDeliverySection({super.key, required this.donation});

  @override
  Widget build(BuildContext context) {
    final receiver = '${donation.nombresReceptor} ${donation.apellidosReceptor}'
        .trim();
    final hasDelivery =
        receiver.isNotEmpty ||
        donation.identificacionReceptor.isNotEmpty ||
        donation.institucionReceptor.isNotEmpty ||
        donation.fechaEntrega != null ||
        donation.deliveryEvidenceUrls.isNotEmpty;
    if (!hasDelivery) return const SizedBox.shrink();

    return Card(
      color: CampaignColors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Entrega de donación',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: CampaignColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (receiver.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: const Text('Entregada a'),
                subtitle: Text(receiver),
              ),
            if (donation.identificacionReceptor.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Identificación'),
                subtitle: Text(donation.identificacionReceptor),
              ),
            if (donation.institucionReceptor.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.account_balance_outlined),
                title: const Text('Institución'),
                subtitle: Text(donation.institucionReceptor),
              ),
            if (donation.fechaEntrega != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: const Text('Fecha de entrega'),
                subtitle: Text(formatDonationDate(donation.fechaEntrega!)),
              ),
            DonationDeliveryEvidenceSection(donation: donation),
          ],
        ),
      ),
    );
  }
}

class CampaignDeliveryRegistrationSection extends StatelessWidget {
  final CampaignDelivery delivery;

  const CampaignDeliveryRegistrationSection({
    super.key,
    required this.delivery,
  });

  @override
  Widget build(BuildContext context) {
    final receiver = delivery.receiver.isNotEmpty
        ? delivery.receiver
        : [
            delivery.recipientFirstName,
            delivery.recipientLastName,
          ].where((name) => name.isNotEmpty).join(' ');
    if (!delivery.registered ||
        (receiver.isEmpty &&
            delivery.recipientIdentification.isEmpty &&
            delivery.institution.isEmpty &&
            delivery.date == null)) {
      return const SizedBox.shrink();
    }

    return Card(
      color: CampaignColors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Registro de entrega de campaña',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: CampaignColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (receiver.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: const Text('Entregada a'),
                subtitle: Text(receiver),
              ),
            if (delivery.recipientIdentification.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Identificación'),
                subtitle: Text(delivery.recipientIdentification),
              ),
            if (delivery.institution.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.account_balance_outlined),
                title: const Text('Institución'),
                subtitle: Text(delivery.institution),
              ),
            if (delivery.date != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: const Text('Fecha de entrega'),
                subtitle: Text(formatDonationDate(delivery.date!)),
              ),
          ],
        ),
      ),
    );
  }
}

class DonationDeliveryEvidenceSection extends StatelessWidget {
  final Donation donation;
  final bool compact;

  const DonationDeliveryEvidenceSection({
    super.key,
    required this.donation,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final urlsByResolvedUrl = <String, String>{};
    final evidenceUrls = donation.evidences
        .map((evidence) => evidence.imageUrl.trim())
        .where((url) => url.isNotEmpty)
        .map((url) {
          final resolved = resolveImageUrl(url);
          return resolved.isEmpty ? url : resolved;
        })
        .toSet();
    for (final url in donation.deliveryEvidenceUrls) {
      final resolved = resolveImageUrl(url);
      if (evidenceUrls.contains(resolved.isEmpty ? url : resolved)) continue;
      urlsByResolvedUrl.putIfAbsent(
        resolved.isEmpty ? url : resolved,
        () => url,
      );
    }
    final urls = urlsByResolvedUrl.values.toList(growable: false);
    if (urls.isEmpty) return const SizedBox.shrink();

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Text(
              'Fotografías de entrega',
              style: TextStyle(
                color: CampaignColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: urls.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) =>
                  TraceEvidenceImage(url: urls[index], width: 120, height: 92),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        const Text(
          'Fotografías de entrega',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        for (final url in urls) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TraceEvidenceImage(
              url: url,
              width: double.infinity,
              height: 190,
            ),
          ),
        ],
      ],
    );
  }
}

class DonationEvidenceGallery extends StatelessWidget {
  final List<DonationEvidence> evidences;
  final bool compact;

  const DonationEvidenceGallery({
    super.key,
    required this.evidences,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final imagesByUrl = <String, DonationEvidence>{};
    for (final evidence in evidences) {
      final url = evidence.imageUrl.trim();
      if (url.isEmpty) continue;
      final resolved = resolveImageUrl(url);
      imagesByUrl.putIfAbsent(
        resolved.isEmpty ? url : resolved,
        () => evidence,
      );
    }
    final images = imagesByUrl.values.toList(growable: false);
    if (images.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          compact ? 'Fotos de trazabilidad' : 'Evidencias fotográficas',
          style: TextStyle(
            color: compact ? CampaignColors.muted : CampaignColors.primaryDark,
            fontSize: compact ? 12 : 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (compact)
          SizedBox(
            height: 110,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final evidence = images[index];
                return SizedBox(
                  width: 116,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TraceEvidenceImage(
                          url: evidence.imageUrl,
                          width: 116,
                          height: 80,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _evidenceStageLabel(evidence.stage),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: CampaignColors.muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          )
        else
          for (final evidence in images) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _evidenceStageLabel(evidence.stage),
                    style: const TextStyle(
                      color: CampaignColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 5),
                  TraceEvidenceImage(
                    url: evidence.imageUrl,
                    width: double.infinity,
                    height: 190,
                  ),
                ],
              ),
            ),
          ],
      ],
    );
  }

  String _evidenceStageLabel(String stage) {
    final normalized = stage
        .trim()
        .toLowerCase()
        .replaceAll('_', '')
        .replaceAll('-', '');
    return switch (normalized) {
      'recepcion' || 'reception' || 'recolectada' => 'Recolección',
      'finalizacion' || 'finalization' || 'entrega' || 'delivery' => 'Entrega',
      'devolucion' || 'return' => 'Devolución',
      _ => stage.isEmpty ? 'Etapa no informada' : stage,
    };
  }
}

class DonationTraceHistorySection extends StatelessWidget {
  final Donation donation;

  const DonationTraceHistorySection({super.key, required this.donation});

  @override
  Widget build(BuildContext context) {
    final entries = <_DonationHistoryDisplayEntry>[
      for (final event in donation.statusHistory)
        _DonationHistoryDisplayEntry(
          date: event.date,
          title: _statusLabel(event.status),
          detail: [
            if (event.responsibleName.isNotEmpty)
              'Responsable: ${event.responsibleName}',
            if (event.responsibleRole.isNotEmpty)
              'Rol: ${event.responsibleRole}',
            if (event.observations.isNotEmpty) event.observations,
          ].join('\n'),
          order: donationStatusFromString(event.status).chronologyOrder,
        ),
      for (final change in donation.collectorHistory)
        _DonationHistoryDisplayEntry(
          date: change.date,
          title: 'Recolector reasignado',
          detail: [
            if (change.previousCollectorName.isNotEmpty ||
                change.newCollectorName.isNotEmpty)
              '${change.previousCollectorName.isEmpty ? 'No informado' : change.previousCollectorName}'
                  ' → '
                  '${change.newCollectorName.isEmpty ? 'No informado' : change.newCollectorName}',
            if (change.administratorName.isNotEmpty)
              'Reasignado por: ${change.administratorName}',
            if (change.reason.isNotEmpty) change.reason,
          ].join('\n'),
          order: DonationStatus.unknown.chronologyOrder,
        ),
      for (final evidence in donation.evidences)
        _DonationHistoryDisplayEntry(
          date: evidence.registeredAt,
          title: 'Evidencia · ${_evidenceLabel(evidence.stage)}',
          detail: evidence.collectorName.isEmpty
              ? ''
              : 'Recolector: ${evidence.collectorName}',
          imageUrl: evidence.imageUrl,
          order: DonationStatus.unknown.chronologyOrder,
        ),
    ];
    if (entries.every((entry) => entry.date != null)) {
      final indexedEntries = entries.asMap().entries.toList();
      indexedEntries.sort((a, b) {
        final byDate = a.value.date!.compareTo(b.value.date!);
        return byDate != 0 ? byDate : a.key.compareTo(b.key);
      });
      entries
        ..clear()
        ..addAll(indexedEntries.map((entry) => entry.value));
    } else if (entries.every((entry) => entry.date == null) &&
        entries.every(
          (entry) => entry.order < DonationStatus.unknown.chronologyOrder,
        )) {
      final indexedEntries = entries.asMap().entries.toList();
      indexedEntries.sort((a, b) {
        final byStatus = a.value.order.compareTo(b.value.order);
        return byStatus != 0 ? byStatus : a.key.compareTo(b.key);
      });
      entries
        ..clear()
        ..addAll(indexedEntries.map((entry) => entry.value));
    }

    if (entries.isEmpty) return const SizedBox.shrink();
    return Card(
      color: CampaignColors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Historial y trazabilidad',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: CampaignColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            for (final entry in entries) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  entry.imageUrl.isEmpty
                      ? Icons.sync_alt
                      : Icons.photo_camera_outlined,
                  color: CampaignColors.primaryContainer,
                ),
                title: Text(entry.title),
                subtitle: Text(
                  [
                    if (entry.date != null)
                      formatDonationDate(entry.date!)
                    else
                      'Fecha no informada por el servidor',
                    if (entry.detail.isNotEmpty) entry.detail,
                  ].join('\n'),
                ),
              ),
              if (entry.imageUrl.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TraceEvidenceImage(
                    url: entry.imageUrl,
                    width: double.infinity,
                    height: 180,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  String _statusLabel(String raw) {
    final status = donationStatusFromString(raw);
    return status == DonationStatus.unknown ? raw : status.label;
  }

  String _evidenceLabel(String raw) {
    final normalized = raw
        .trim()
        .toLowerCase()
        .replaceAll('_', '')
        .replaceAll('-', '');
    return switch (normalized) {
      'recepcion' || 'reception' || 'recolectada' => 'recolección',
      'finalizacion' || 'finalization' || 'entrega' || 'delivery' => 'entrega',
      'devolucion' || 'return' => 'devolución',
      _ => raw.isEmpty ? 'sin etapa informada' : raw,
    };
  }
}

class _DonationHistoryDisplayEntry {
  final DateTime? date;
  final String title;
  final String detail;
  final String imageUrl;
  final int order;

  const _DonationHistoryDisplayEntry({
    required this.date,
    required this.title,
    required this.detail,
    this.imageUrl = '',
    required this.order,
  });
}

class TraceEvidenceImage extends StatelessWidget {
  final String url;
  final double width;
  final double height;

  const TraceEvidenceImage({
    required this.url,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: SizedBox(
      width: width,
      height: height,
      child: RemoteImage(
        url: url,
        semanticLabel: 'Fotografía de evidencia de la donación',
        placeholder: const ColoredBox(
          color: CampaignColors.surfaceContainer,
          child: Center(
            child: Icon(
              Icons.broken_image_outlined,
              color: CampaignColors.muted,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Seguimiento de la donación según su estado actual.
class DonationTrace extends StatelessWidget {
  final DonationStatus status;
  final bool collectorView;
  final bool adminStyle;

  const DonationTrace({
    super.key,
    required this.status,
    this.collectorView = false,
    this.adminStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    if (status == DonationStatus.unknown ||
        status == DonationStatus.cancelled ||
        status == DonationStatus.paid) {
      return const SizedBox.shrink();
    }

    final displayedStatus = collectorView
        ? collectorDisplayStatus(status)
        : status;
    final inReturn =
        displayedStatus == DonationStatus.returning ||
        displayedStatus == DonationStatus.returned;

    final steps = collectorView
        ? inReturn
              ? const [
                  DonationStatus.assigned,
                  DonationStatus.pendingPickup,
                  DonationStatus.collected,
                  DonationStatus.returning,
                  DonationStatus.returned,
                ]
              : const [
                  DonationStatus.assigned,
                  DonationStatus.pendingPickup,
                  DonationStatus.collected,
                  DonationStatus.classified,
                  DonationStatus.inDelivery,
                  DonationStatus.delivered,
                ]
        : inReturn
        ? const [
            DonationStatus.pending,
            DonationStatus.assigned,
            DonationStatus.pendingPickup,
            DonationStatus.collected,
            DonationStatus.returning,
            DonationStatus.returned,
          ]
        : const [
            DonationStatus.pending,
            DonationStatus.assigned,
            DonationStatus.pendingPickup,
            DonationStatus.collected,
            DonationStatus.classified,
            DonationStatus.inDelivery,
            DonationStatus.delivered,
          ];

    final current = steps.indexOf(displayedStatus);

    if (current < 0) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: EdgeInsets.all(adminStyle ? 14 : 16),
      decoration: BoxDecoration(
        color: adminStyle
            ? CampaignColors.surfaceContainerLowest
            : Colors.white,
        borderRadius: BorderRadius.circular(adminStyle ? 12 : 16),
        border: adminStyle
            ? Border.all(color: CampaignColors.surfaceContainer)
            : Border.all(color: CampaignColors.border),
        boxShadow: [
          BoxShadow(
            color: CampaignColors.primary.withOpacity(
              adminStyle ? 0.035 : 0.03,
            ),
            blurRadius: adminStyle ? 8 : 10,
            offset: Offset(0, adminStyle ? 2 : 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            adminStyle ? 'Seguimiento de la donación' : 'Seguimiento',
            style: TextStyle(
              fontSize: adminStyle ? 17 : 16,
              fontWeight: FontWeight.bold,
              color: CampaignColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < steps.length; i++)
            _TraceStep(
              label: steps[i].label,
              done: i < current,
              active: i == current,
              isLast: i == steps.length - 1,
              adminStyle: adminStyle,
            ),
        ],
      ),
    );
  }
}

class _TraceStep extends StatelessWidget {
  final String label;
  final bool done;
  final bool active;
  final bool isLast;
  final bool adminStyle;

  const _TraceStep({
    required this.label,
    required this.done,
    required this.active,
    required this.isLast,
    this.adminStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = active && adminStyle
        ? CampaignColors.secondary
        : (done || active)
        ? kDonationSuccess
        : CampaignColors.muted;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            margin: EdgeInsets.only(bottom: isLast ? 0 : 6),
            padding: EdgeInsets.symmetric(
              horizontal: adminStyle ? 10 : 0,
              vertical: adminStyle ? 7 : 0,
            ),
            decoration: adminStyle && active
                ? BoxDecoration(
                    color: CampaignColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  )
                : null,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Icon(
                      done
                          ? Icons.check_circle
                          : active
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 19,
                      color: color,
                    ),
                    if (!isLast)
                      Container(
                        width: 2,
                        height: 18,
                        color: done
                            ? kDonationSuccess
                            : CampaignColors.surfaceContainerHigh,
                      ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: active ? FontWeight.bold : FontWeight.w500,
                        color: (done || active)
                            ? CampaignColors.primary
                            : CampaignColors.muted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class DonationInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const DonationInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: CampaignColors.primaryDark),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: CampaignColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: CampaignColors.primaryDark,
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

Future<bool> showDonationConfirm(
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
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
      ),
      content: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: CampaignColors.muted),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text(
            'Cancelar',
            style: TextStyle(color: CampaignColors.muted),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: destructive
                ? kDonationDanger
                : CampaignColors.primaryDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );

  return result ?? false;
}
