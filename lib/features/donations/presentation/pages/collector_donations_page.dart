// PANTALLA: Donaciones asignadas al recolector.
// FUNCIÓN: Consultar recolecciones autorizadas, abrir detalles y escanear QR.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/utils/collector_location_access.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_category_usecase.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/collector_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_donation_detail_page.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_location_page.dart';
import 'package:donaty_movil/features/donations/presentation/pages/donation_form_page.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_widgets.dart';

enum _CollectorDonationFilter {
  all,
  assigned,
  pendingPickup,
  collected,
  classified,
  inDelivery,
  delivered,
  returning,
  returned,
}

class CollectorDonationsPage extends StatefulWidget {
  final String? campaignId;
  final String campaignName;
  final bool canRegisterDonations;

  const CollectorDonationsPage({
    super.key,
    this.campaignId,
    this.campaignName = '',
    this.canRegisterDonations = true,
  });

  @override
  State<CollectorDonationsPage> createState() => _CollectorDonationsPageState();
}

class _CollectorDonationsPageState extends State<CollectorDonationsPage> {
  _CollectorDonationFilter _filter = _CollectorDonationFilter.all;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh(BuildContext context) {
    final completer = Completer<void>();

    context.read<CollectorDonationsBloc>().add(
      CollectorDonationsRequested(silent: true, completer: completer),
    );

    return completer.future;
  }

  void _open(BuildContext context, Donation donation) {
    final bloc = context.read<CollectorDonationsBloc>();

    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: CollectorDonationDetailPage(donationId: donation.id),
        ),
      ),
    );
  }

  Future<void> _addDonation(BuildContext context) async {
    if (!widget.canRegisterDonations) return;
    final campaignId = widget.campaignId?.trim() ?? '';
    if (campaignId.isEmpty) {
      AppDialog.info(
        context,
        'Selecciona una campaña antes de registrar la donación.',
      );
      return;
    }

    DonationCategory? category;
    try {
      final categories = await sl<GetCampaignDonationCategoriesUseCase>()(
        campaignId,
      );
      if (!context.mounted) return;
      category = await showModalBottomSheet<DonationCategory>(
        context: context,
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(
                title: Text(
                  'Selecciona una categoría',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              for (final item in categories)
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: Text(item.name),
                  subtitle: item.description.isEmpty
                      ? null
                      : Text(item.description),
                  onTap: () => Navigator.of(context).pop(item),
                ),
            ],
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      AppDialog.error(
        context,
        error.toString().replaceFirst('Failure: ', ''),
        title: 'No se pudieron cargar las categorías',
      );
      return;
    }
    if (!context.mounted || category == null) return;
    if (!await ensureCollectorLocationReady(context) || !context.mounted) {
      return;
    }

    final registered = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => DonationFormPage(
          campaignId: campaignId,
          campaignName: widget.campaignName,
          initialCategory: category,
          role: AppRoles.recolector,
        ),
      ),
    );
    if (registered == true && context.mounted) {
      await _refresh(context);
    }
  }

  List<Donation> _sortAssigned(List<Donation> donations) {
    final sorted = [...donations];

    sorted.sort((a, b) {
      final aDate = a.createdAt ?? DateTime(0);
      final bDate = b.createdAt ?? DateTime(0);
      return bDate.compareTo(aDate);
    });

    return sorted;
  }

  bool _matchesFilter(Donation donation, _CollectorDonationFilter filter) {
    switch (filter) {
      case _CollectorDonationFilter.all:
        return true;
      case _CollectorDonationFilter.assigned:
        return donation.collectorStatus == DonationStatus.assigned;
      case _CollectorDonationFilter.pendingPickup:
        return donation.collectorStatus == DonationStatus.pendingPickup;
      case _CollectorDonationFilter.collected:
        return donation.collectorStatus == DonationStatus.collected;
      case _CollectorDonationFilter.classified:
        return donation.collectorStatus == DonationStatus.classified;
      case _CollectorDonationFilter.inDelivery:
        return donation.collectorStatus == DonationStatus.inDelivery;
      case _CollectorDonationFilter.delivered:
        return donation.collectorStatus == DonationStatus.delivered;
      case _CollectorDonationFilter.returning:
        return donation.collectorStatus == DonationStatus.returning;
      case _CollectorDonationFilter.returned:
        return donation.collectorStatus == DonationStatus.returned;
    }
  }

  bool _matchesSearch(Donation donation) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return true;
    return [
      donation.id,
      donation.title,
      donation.categoria,
      donation.subcategoria,
      donation.campanaNombre,
      donation.donanteNombre,
      donation.donanteApellido,
      donation.direccionEntrega,
    ].any((value) => value.toLowerCase().contains(query));
  }

  Widget _filterChip(
    String label,
    _CollectorDonationFilter filter,
    List<Donation> donations,
  ) {
    final selected = _filter == filter;
    final count = donations
        .where((donation) => _matchesFilter(donation, filter))
        .length;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$label ($count)'),
        selected: selected,
        showCheckmark: false,
        selectedColor: CampaignColors.primaryDark,
        backgroundColor: const Color(0xFFF2F4F7),
        side: BorderSide(
          color: selected ? CampaignColors.primaryDark : CampaignColors.border,
        ),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : CampaignColors.text,
        ),
        onSelected: (_) => setState(() => _filter = filter),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CollectorDonationsBloc, CollectorDonationsState>(
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent == true &&
            state is CollectorRefreshFailure) {
          AppDialog.info(
            context,
            state.message,
            title: 'No se pudo actualizar',
          );
        }
      },
      builder: (context, state) {
        if (state is CollectorDonationsFailure) {
          return Scaffold(
            backgroundColor: CampaignColors.background,
            body: _ErrorView(
              message: state.message,
              onRetry: () => context.read<CollectorDonationsBloc>().add(
                const CollectorDonationsRequested(),
              ),
            ),
          );
        }

        if (state is! CollectorDonationsLoaded) {
          return const Scaffold(
            backgroundColor: CampaignColors.background,
            body: Center(
              child: CircularProgressIndicator(
                color: CampaignColors.primaryDark,
              ),
            ),
          );
        }

        var donations = _sortAssigned(state.data.assigned);

        if (widget.campaignId != null) {
          donations = donations
              .where((donation) => donation.campanaId == widget.campaignId)
              .toList();
        }
        final searched = donations.where(_matchesSearch).toList();
        final visible = searched
            .where((donation) => _matchesFilter(donation, _filter))
            .toList();

        return Scaffold(
          backgroundColor: CampaignColors.background,
          appBar: widget.campaignId == null
              ? null
              : DonatyAppBar(
                  title: 'Donaciones de campaña',
                  subtitle: 'Seguimiento y trazabilidad de donaciones',
                  leading: IconButton(
                    tooltip: 'Volver',
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  actions: [
                    IconButton(
                      tooltip: 'Activar ubicación',
                      icon: const Icon(Icons.gps_fixed),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CollectorLocationPage(
                            campaignId: widget.campaignId,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
          body: _DonationList(
            donations: visible,
            allDonations: searched,
            searchQuery: _searchQuery,
            onSearchChanged: (value) => setState(() => _searchQuery = value),
            searchController: _searchController,
            filterBuilder: (items) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _filterChip('Todas', _CollectorDonationFilter.all, items),
                  _filterChip(
                    'Asignadas',
                    _CollectorDonationFilter.assigned,
                    items,
                  ),
                  _filterChip(
                    'Pendiente de recolección',
                    _CollectorDonationFilter.pendingPickup,
                    items,
                  ),
                  _filterChip(
                    'Recolectadas',
                    _CollectorDonationFilter.collected,
                    items,
                  ),
                  _filterChip(
                    'Clasificadas',
                    _CollectorDonationFilter.classified,
                    items,
                  ),
                  _filterChip(
                    'En entrega',
                    _CollectorDonationFilter.inDelivery,
                    items,
                  ),
                  _filterChip(
                    'Entregadas',
                    _CollectorDonationFilter.delivered,
                    items,
                  ),
                  _filterChip(
                    'Devolución',
                    _CollectorDonationFilter.returning,
                    items,
                  ),
                  _filterChip(
                    'Devueltas',
                    _CollectorDonationFilter.returned,
                    items,
                  ),
                ],
              ),
            ),
            emptyMessage: widget.campaignId == null
                ? 'No tienes donaciones asignadas para recoger.'
                : 'No tienes recolecciones asignadas para esta campaña.',
            onRefresh: () => _refresh(context),
            onTap: (donation) => _open(context, donation),
          ),
          floatingActionButton:
              widget.campaignId == null || !widget.canRegisterDonations
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _addDonation(context),
                  backgroundColor: CampaignColors.primaryDark,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar donación'),
                ),
        );
      },
    );
  }
}

class _DonationList extends StatelessWidget {
  final List<Donation> donations;
  final List<Donation> allDonations;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final TextEditingController searchController;
  final Widget Function(List<Donation>) filterBuilder;
  final String emptyMessage;
  final Future<void> Function() onRefresh;
  final ValueChanged<Donation> onTap;

  const _DonationList({
    required this.donations,
    required this.allDonations,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.searchController,
    required this.filterBuilder,
    required this.emptyMessage,
    required this.onRefresh,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: CampaignColors.primaryDark,
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: [
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Buscar por código, bien o campaña...',
              hintStyle: const TextStyle(color: CampaignColors.muted),
              prefixIcon: const Icon(
                Icons.search,
                color: CampaignColors.primaryDark,
              ),
              suffixIcon: searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpiar búsqueda',
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                      icon: const Icon(Icons.close),
                    ),
              filled: true,
              fillColor: CampaignColors.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: CampaignColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: CampaignColors.primaryDark,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          filterBuilder(allDonations),
          const SizedBox(height: 8),
          if (donations.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
              child: Text(
                allDonations.isEmpty
                    ? emptyMessage
                    : 'No hay donaciones con este filtro.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: CampaignColors.primary,
                ),
              ),
            )
          else
            for (final donation in donations)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: DonationCard(
                  donation: donation,
                  showDonor: true,
                  displayStatus: collectorDisplayStatus(
                    donation.collectorStatus,
                  ),
                  onTap: () => onTap(donation),
                ),
              ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline,
                size: 48,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No se pudieron cargar las donaciones asignadas',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: CampaignColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: CampaignColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: CampaignColors.primaryDark,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
