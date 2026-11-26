import 'dart:async';

// PANTALLA: Donaciones asociadas a una campaña para administración.
// FUNCIÓN: Consultar el listado y abrir el detalle de cada donación.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/bloc/campaign_donations_bloc.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/admin_campaign_widgets.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/campaigns/domain/usecases/campaign_usecases.dart';
import 'package:donaty_movil/features/campaigns/presentation/services/campaign_delivery_pdf.dart';
import 'package:donaty_movil/features/donation_admin/presentation/pages/admin_donation_detail_page.dart';

Future<void> _openDeliveryPdf(
  BuildContext context,
  CampaignDelivery record, {
  required String campaignName,
}) async {
  try {
    final bytes = await CampaignDeliveryPdf.generate(
      record,
      campaignName: campaignName,
    );
    await Printing.layoutPdf(
      name: 'entrega-general-${record.campaignId}.pdf',
      format: PdfPageFormat.a4,
      onLayout: (_) async => bytes,
    );
  } catch (error) {
    if (!context.mounted) return;
    AppDialog.message(
      context,
      'No se pudo generar el PDF de la entrega: '
      '${error.toString().replaceFirst('Failure: ', '')}',
    );
  }
}

Future<void> _openStoredDeliveryPdf(
  BuildContext context,
  String campaignId, {
  required String campaignName,
}) async {
  try {
    final delivery = await sl<GetCampaignDeliveryUseCase>()(campaignId);
    if (!context.mounted) return;
    if (delivery == null) {
      AppDialog.info(
        context,
        'El servidor no devolvió el registro de entrega.',
        title: 'No se pudo abrir el PDF',
      );
      return;
    }
    await _openDeliveryPdf(context, delivery, campaignName: campaignName);
  } catch (error) {
    if (!context.mounted) return;
    AppDialog.info(
      context,
      error.toString().replaceFirst('Failure: ', ''),
      title: 'No se pudo consultar la entrega',
    );
  }
}

class CampaignDonationsPage extends StatelessWidget {
  final AdminCampaign campaign;
  final bool openDeliveryPdf;

  const CampaignDonationsPage({
    super.key,
    required this.campaign,
    this.openDeliveryPdf = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<CampaignDonationsBloc>()
            ..add(CampaignDonationsRequested(campaign.id)),
      child: _DonationsView(
        campaign: campaign,
        openDeliveryPdf: openDeliveryPdf,
      ),
    );
  }
}

class _DonationsView extends StatefulWidget {
  final AdminCampaign campaign;
  final bool openDeliveryPdf;

  const _DonationsView({required this.campaign, required this.openDeliveryPdf});

  @override
  State<_DonationsView> createState() => _DonationsViewState();
}

class _DonationsViewState extends State<_DonationsView> {
  bool _deliveryPdfOpened = false;

  Future<void> _refresh(BuildContext context) {
    final completer = Completer<void>();
    context.read<CampaignDonationsBloc>().add(
      CampaignDonationsRequested(
        widget.campaign.id,
        silent: true,
        completer: completer,
      ),
    );
    return completer.future;
  }

  Future<void> _openDonationDetails(
    BuildContext context,
    CampaignDonation donation,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AdminDonationDetailPage(donationId: donation.id),
      ),
    );
    if (context.mounted) await _refresh(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD1D7DE), // Fondo suave general M3
      appBar: DonatyAppBar(
        title: 'Donaciones de Campaña',
        subtitle: 'Seguimiento y trazabilidad de donaciones',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<CampaignDonationsBloc, CampaignDonationsState>(
          listener: (context, state) {
            if (state is CampaignDonationsRefreshFailure) {
              AppDialog.info(
                context,
                state.message,
                title: 'No se pudo actualizar',
              );
            }
            if (widget.openDeliveryPdf &&
                !_deliveryPdfOpened &&
                state is CampaignDonationsLoaded) {
              _deliveryPdfOpened = true;
              unawaited(
                _openStoredDeliveryPdf(
                  context,
                  widget.campaign.id,
                  campaignName: state.result.campaign.nombre,
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is CampaignDonationsFailure) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF9AA6B2)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 48,
                          color: Color(0xFFBA1A1A),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No se pudieron cargar las donaciones',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2B3440),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          state.message,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF566575),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF2B3440),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                          onPressed: () =>
                              context.read<CampaignDonationsBloc>().add(
                                CampaignDonationsRequested(widget.campaign.id),
                              ),
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text(
                            'Reintentar',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            if (state is! CampaignDonationsLoaded) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFF2B3440)),
              );
            }

            final donations = state.result.donations;
            final current = state.result.campaign;

            return RefreshIndicator(
              onRefresh: () => _refresh(context),
              color: const Color(0xFF2B3440),
              backgroundColor: const Color(0xFFF2F4F7),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  // Tarjeta de cabecera de la campaña
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF9AA6B2)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                current.nombre,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2B3440),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                donations.length == 1
                                    ? '1 donación asociada'
                                    : '${donations.length} donaciones asociadas',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF566575),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        CampaignActiveChip(
                          active: current.activa,
                          status: current.estado,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  _CampaignDeliveryCard(
                    delivery: state.result.delivery,
                    campaignId: current.id,
                    campaignName: current.nombre,
                  ),
                  const SizedBox(height: 16),

                  if (donations.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 48,
                        horizontal: 24,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F4F7),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF9AA6B2)),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 40,
                            color: Color(0xFF566575),
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Esta campaña aún no tiene donaciones asociadas.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2B3440),
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Jala hacia abajo para actualizar.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF566575),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final donation in donations)
                      _DonationCard(
                        donation: donation,
                        onTap: () => _openDonationDetails(context, donation),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CampaignDeliveryCard extends StatelessWidget {
  final CampaignDelivery? delivery;
  final String campaignId;
  final String campaignName;

  const _CampaignDeliveryCard({
    required this.delivery,
    required this.campaignId,
    required this.campaignName,
  });

  @override
  Widget build(BuildContext context) {
    final record = delivery;
    if (record == null || !record.registered) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'La entrega general de esta campaña aún no ha sido registrada.',
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Registro de entrega de campaña',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => _openStoredDeliveryPdf(
                  context,
                  campaignId,
                  campaignName: campaignName,
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Ver / Descargar PDF'),
              ),
            ),
            const SizedBox(height: 8),
            if (record.receiver.isNotEmpty)
              _DeliveryDetailLine(label: 'Receptor', value: record.receiver),
            if (record.recipientFirstName.isNotEmpty ||
                record.recipientLastName.isNotEmpty)
              _DeliveryDetailLine(
                label: 'Nombre',
                value:
                    '${record.recipientFirstName} ${record.recipientLastName}'
                        .trim(),
              ),
            if (record.recipientIdentification.isNotEmpty)
              _DeliveryDetailLine(
                label: 'Identificación',
                value: record.recipientIdentification,
              ),
            if (record.institution.isNotEmpty)
              _DeliveryDetailLine(
                label: 'Institución',
                value: record.institution,
              ),
            if (record.recipientPhone.isNotEmpty)
              _DeliveryDetailLine(
                label: 'Teléfono',
                value: record.recipientPhone,
              ),
            if (record.recipientRole.isNotEmpty)
              _DeliveryDetailLine(
                label: 'Cargo o función',
                value: record.recipientRole,
              ),
            if (record.date != null)
              _DeliveryDetailLine(
                label: 'Fecha',
                value: formatAdminDate(record.date!),
              ),
            if (record.principalCollector.isNotEmpty)
              _DeliveryDetailLine(
                label: 'Recolector principal',
                value: record.principalCollector,
              ),
            if (record.observation.isNotEmpty)
              _DeliveryDetailLine(
                label: 'Observación',
                value: record.observation,
              ),
            if (record.responsibles.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Responsables',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              for (final responsible in record.responsibles)
                _DeliveryDetailLine(
                  label: responsible.fullName,
                  value: responsible.role,
                ),
            ],
            if (record.products.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Productos y cantidades consolidadas',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              for (final product in record.products)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: Text(product.name),
                  subtitle: Text(
                    [
                      if (product.category.isNotEmpty) product.category,
                      if (product.subcategory.isNotEmpty) product.subcategory,
                      if (product.collectionPoint.isNotEmpty)
                        'Punto: ${product.collectionPoint}',
                      if (product.donationsWithoutQuantity > 0)
                        '${product.donationsWithoutQuantity} donación(es) sin cantidad',
                    ].join(' • '),
                  ),
                  trailing: Text(
                    product.quantity?.toString() ?? 'No disponible',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
            if (record.tables.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Donaciones por clasificación',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              for (final table in record.tables) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(table.classification),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final row in table.rows)
                        Text(
                          '${row.product} · '
                          '${row.quantity?.toString() ?? 'No disponible'}',
                        ),
                      Text(
                        'Total: ${table.total ?? 'No disponible'}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            if (record.donationTraces.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Trazabilidad de donaciones',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              for (final trace in record.donationTraces)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.qr_code_2_outlined),
                  title: Text(
                    trace.donationId.isEmpty
                        ? 'Donación'
                        : 'Donación ${trace.donationId}',
                  ),
                  subtitle: Text(
                    [
                      if (trace.collectorName.isNotEmpty)
                        'Recolector asignado: ${trace.collectorName}',
                      if (trace.status.isNotEmpty) 'Estado: ${trace.status}',
                    ].join(' • '),
                  ),
                ),
            ],
            if (record.evidenceUrls.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Evidencias fotográficas',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              for (final url in record.evidenceUrls)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      url,
                      width: double.infinity,
                      height: 190,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(
                        height: 100,
                        child: Center(child: Icon(Icons.broken_image_outlined)),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DeliveryDetailLine extends StatelessWidget {
  final String label;
  final String value;

  const _DeliveryDetailLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

class _DonationCard extends StatelessWidget {
  final CampaignDonation donation;
  final VoidCallback onTap;

  const _DonationCard({required this.donation, required this.onTap});

  Color _stateColor() {
    if (donation.estadoLabel == 'Finalizada') {
      return const Color(0xFF374151);
    }
    switch (donation.estado) {
      case 'pagado':
      case 'entregada':
        return const Color(0xFF005236);
      case 'asignada':
        return const Color(0xFF1D4ED8);
      case 'cancelada':
        return const Color(0xFFBA1A1A);
      default:
        return const Color(0xFF566575);
    }
  }

  Color _stateBackground() {
    if (donation.estadoLabel == 'Finalizada') {
      return const Color(0xFF9AA6B2);
    }
    switch (donation.estado) {
      case 'pagado':
      case 'entregada':
        return const Color(0xFFE6F6F0);
      case 'asignada':
        return const Color(0xFFE8EEFF);
      case 'cancelada':
        return const Color(0xFFFDECEC);
      default:
        return const Color(0xFFF2F4F7);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = donation.amountLabel;
    final created = donation.createdAt;
    final donor = donation.donanteNombre.isEmpty
        ? 'Donante sin nombre'
        : donation.donanteNombre;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF9AA6B2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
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
                    width: 58,
                    height: 58,
                    child: donation.imagenUrl.isEmpty
                        ? Container(
                            color: const Color(0xFFF2F4F7),
                            child: Icon(
                              donation.isMoney
                                  ? Icons.payments_outlined
                                  : Icons.inventory_2_outlined,
                              color: const Color(0xFF2B3440),
                            ),
                          )
                        : Image.network(
                            donation.imagenUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: const Color(0xFFF2F4F7),
                              child: const Icon(
                                Icons.broken_image_outlined,
                                color: Color(0xFF566575),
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
                        donation.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2B3440),
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        donor,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF566575),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _stateBackground(),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              donation.estadoLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _stateColor(),
                              ),
                            ),
                          ),
                          if (created != null)
                            Text(
                              formatAdminDate(created),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF566575),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (amount != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    amount,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2B3440),
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                const Center(
                  child: Icon(
                    Icons.chevron_right,
                    color: Color(0xFF566575),
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
