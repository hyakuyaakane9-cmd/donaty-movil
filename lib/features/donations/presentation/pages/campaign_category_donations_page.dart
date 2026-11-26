// PANTALLA: Donaciones de una categoría de campaña.
// FUNCIÓN: Mostrar las donaciones autorizadas y abrir el formulario de alta.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/collector_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donor_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_donation_detail_page.dart';
import 'package:donaty_movil/features/donations/presentation/pages/donor_donation_detail_page.dart';
import 'package:donaty_movil/features/donations/presentation/pages/donation_form_page.dart';

class CampaignCategoryDonationsPage extends StatefulWidget {
  final String campaignId;
  final String campaignName;
  final String role;
  final DonationCategory category;
  final bool canRegisterDonations;
  final String? donationUnavailableMessage;

  const CampaignCategoryDonationsPage({
    super.key,
    required this.campaignId,
    required this.campaignName,
    required this.role,
    required this.category,
    required this.canRegisterDonations,
    this.donationUnavailableMessage,
  });

  @override
  State<CampaignCategoryDonationsPage> createState() =>
      _CampaignCategoryDonationsPageState();
}

class _CampaignCategoryDonationsPageState
    extends State<CampaignCategoryDonationsPage> {
  DonorDonationsBloc? _donorBloc;
  CollectorDonationsBloc? _collectorBloc;

  bool get _isDonor => AppRoles.normalize(widget.role) == AppRoles.donante;
  bool get _isCollector =>
      AppRoles.normalize(widget.role) == AppRoles.recolector;

  @override
  void initState() {
    super.initState();
    if (_isDonor) {
      _donorBloc = sl<DonorDonationsBloc>()
        ..add(const DonorDonationsRequested());
    } else {
      _collectorBloc = sl<CollectorDonationsBloc>()
        ..add(const CollectorDonationsRequested());
    }
  }

  @override
  void dispose() {
    _donorBloc?.close();
    _collectorBloc?.close();
    super.dispose();
  }

  Future<void> _addDonation() async {
    if (!widget.canRegisterDonations) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => DonationFormPage(
          campaignId: widget.campaignId,
          campaignName: widget.campaignName,
          initialCategory: widget.category,
          role: widget.role,
        ),
      ),
    );
    if (saved != true || !mounted) return;
    if (_isDonor) {
      _donorBloc!.add(const DonorDonationsRequested());
    } else {
      _collectorBloc!.add(const CollectorDonationsRequested());
    }
  }

  void _openDonation(Donation donation) {
    if (_isDonor) {
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider.value(
            value: _donorBloc!,
            child: DonorDonationDetailPage(donationId: donation.id),
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: _collectorBloc!,
          child: CollectorDonationDetailPage(donationId: donation.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final providers = <BlocProvider<dynamic>>[
      if (_donorBloc != null)
        BlocProvider<DonorDonationsBloc>.value(value: _donorBloc!),
      if (_collectorBloc != null)
        BlocProvider<CollectorDonationsBloc>.value(value: _collectorBloc!),
    ];

    return MultiBlocProvider(
      providers: providers,
      child: Scaffold(
        backgroundColor: const Color(0xFFD1D7DE), // Fondo general suave M3
        appBar: DonatyAppBar(
          title: widget.category.name,
          subtitle: 'Donaciones de ${widget.campaignName}',
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        floatingActionButton:
            (_isDonor || _isCollector) && widget.canRegisterDonations
            ? FloatingActionButton.extended(
                onPressed: _addDonation,
                elevation: 2,
                icon: const Icon(Icons.add),
                label: Text(
                  _isCollector ? 'Registrar donación' : 'Agregar donación',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                backgroundColor: const Color(0xFF2B3440),
                foregroundColor: Colors.white,
              )
            : null,
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                width: double.infinity,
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.campaignName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF566575),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F4F7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _iconFor(widget.category.iconKey),
                            color: const Color(0xFF2B3440),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            widget.category.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2B3440),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (widget.category.description.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        widget.category.description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF566575),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (widget.donationUnavailableMessage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE6A23C)),
                  ),
                  child: Text(
                    widget.donationUnavailableMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF704B00),
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _isDonor
                  ? _DonorCategoryList(
                      campaignId: widget.campaignId,
                      categoryId: widget.category.id,
                      onTap: _openDonation,
                    )
                  : _CollectorCategoryList(
                      campaignId: widget.campaignId,
                      categoryId: widget.category.id,
                      onTap: _openDonation,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(String key) => switch (key.trim().toLowerCase()) {
    'shirt' => Icons.checkroom_outlined,
    'coat' => Icons.dry_cleaning_outlined,
    _ => Icons.category_outlined,
  };
}

class _DonorCategoryList extends StatelessWidget {
  final String campaignId;
  final String categoryId;
  final ValueChanged<Donation> onTap;

  const _DonorCategoryList({
    required this.campaignId,
    required this.categoryId,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<DonorDonationsBloc, DonorDonationsState>(
        builder: (context, state) {
          if (state is DonorDonationsInitial ||
              state is DonorDonationsLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF2B3440)),
            );
          }
          if (state is DonorDonationsFailure) {
            return _ListError(
              message: state.message,
              onRetry: () => context.read<DonorDonationsBloc>().add(
                const DonorDonationsRequested(),
              ),
            );
          }
          final donations = state is DonorDonationsLoaded
              ? state.items
                    .where(
                      (item) =>
                          item.campanaId == campaignId &&
                          item.categoriaId == categoryId,
                    )
                    .toList()
              : const <Donation>[];
          return _DonationList(donations: donations, onTap: onTap);
        },
      );
}

class _CollectorCategoryList extends StatelessWidget {
  final String campaignId;
  final String categoryId;
  final ValueChanged<Donation> onTap;

  const _CollectorCategoryList({
    required this.campaignId,
    required this.categoryId,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CollectorDonationsBloc, CollectorDonationsState>(
        builder: (context, state) {
          if (state is CollectorDonationsInitial ||
              state is CollectorDonationsLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF2B3440)),
            );
          }
          if (state is CollectorDonationsFailure) {
            return _ListError(
              message: state.message,
              onRetry: () => context.read<CollectorDonationsBloc>().add(
                const CollectorDonationsRequested(),
              ),
            );
          }
          final donations = state is CollectorDonationsLoaded
              ? state.data.assigned
                    .where(
                      (item) =>
                          item.campanaId == campaignId &&
                          item.categoriaId == categoryId,
                    )
                    .toList()
              : const <Donation>[];
          return _DonationList(donations: donations, onTap: onTap);
        },
      );
}

class _DonationList extends StatelessWidget {
  final List<Donation> donations;
  final ValueChanged<Donation> onTap;

  const _DonationList({required this.donations, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (donations.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        decoration: BoxDecoration(
          color: const Color(0xFFF2F4F7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF9AA6B2)),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_outlined, size: 40, color: Color(0xFF566575)),
            SizedBox(height: 12),
            Text(
              'Todavía no hay donaciones disponibles en esta categoría.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2B3440),
              ),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
      itemCount: donations.length,
      itemBuilder: (context, index) {
        final donation = donations[index];
        final date = donation.createdAt;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: CampaignColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CampaignColors.surfaceContainer),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onTap(donation),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: CampaignColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 72,
                          height: 72,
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
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              donation.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: CampaignColors.primary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              [
                                donation.status.label,
                                if (date != null) formatDonationDate(date),
                              ].join(' · '),
                              style: const TextStyle(
                                fontSize: 12,
                                color: CampaignColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Padding(
                        padding: EdgeInsets.only(top: 24),
                        child: Icon(
                          Icons.chevron_right,
                          color: CampaignColors.muted,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ListError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ListError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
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
            const Icon(Icons.error_outline, size: 48, color: Color(0xFFBA1A1A)),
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
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF566575), fontSize: 13),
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
              onPressed: onRetry,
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
