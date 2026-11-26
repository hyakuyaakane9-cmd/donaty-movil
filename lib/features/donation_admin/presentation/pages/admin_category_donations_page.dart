import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';
import 'package:donaty_movil/features/donation_admin/presentation/bloc/admin_donations_bloc.dart';
import 'package:donaty_movil/features/donation_admin/presentation/pages/admin_donation_detail_page.dart';
import 'package:donaty_movil/features/donation_admin/presentation/widgets/admin_donation_widgets.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';

enum _CategoryDonationFilter { all, pending, assigned, delivered, returns }

class AdminCategoryDonationsPage extends StatelessWidget {
  final DonationCategory category;
  final String campaignId;

  const AdminCategoryDonationsPage({
    super.key,
    required this.category,
    required this.campaignId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<AdminDonationsBloc>()..add(const AdminDonationsRequested()),
      child: _AdminCategoryDonationsView(
        category: category,
        campaignId: campaignId,
      ),
    );
  }
}

class _AdminCategoryDonationsView extends StatefulWidget {
  final DonationCategory category;
  final String campaignId;

  const _AdminCategoryDonationsView({
    required this.category,
    required this.campaignId,
  });

  @override
  State<_AdminCategoryDonationsView> createState() =>
      _AdminCategoryDonationsViewState();
}

class _AdminCategoryDonationsViewState
    extends State<_AdminCategoryDonationsView> {
  _CategoryDonationFilter _filter = _CategoryDonationFilter.all;

  DonationCategory get category => widget.category;
  String get campaignId => widget.campaignId;

  Future<void> _refresh(BuildContext context) {
    final completer = Completer<void>();
    context.read<AdminDonationsBloc>().add(
      AdminDonationsRequested(silent: true, completer: completer),
    );
    return completer.future;
  }

  void _openDetail(BuildContext context, AdminDonation donation) {
    final bloc = context.read<AdminDonationsBloc>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: AdminDonationDetailPage(donationId: donation.id),
        ),
      ),
    );
  }

  Future<void> _assign(BuildContext context, AdminDonation donation) async {
    final collector = await showCollectorPicker(context, donation: donation);
    if (collector == null || !context.mounted) return;
    context.read<AdminDonationsBloc>().add(
      AdminDonationAssignRequested(donation: donation, collector: collector),
    );
  }

  List<AdminDonation> _categoryDonations(List<AdminDonation> all) {
    final categoryName = category.name.trim().toLowerCase();
    return all
        .where(
          (donation) =>
              donation.campanaId == campaignId &&
              (donation.categoriaId == category.id ||
                  donation.categoria.trim().toLowerCase() == categoryName),
        )
        .toList();
  }

  bool _matchesFilter(AdminDonation donation, _CategoryDonationFilter filter) {
    switch (filter) {
      case _CategoryDonationFilter.all:
        return true;
      case _CategoryDonationFilter.pending:
        return donation.status == DonationStatus.pending;
      case _CategoryDonationFilter.assigned:
        return donation.status == DonationStatus.assigned;
      case _CategoryDonationFilter.delivered:
        return donation.status == DonationStatus.delivered;
      case _CategoryDonationFilter.returns:
        return donation.status == DonationStatus.returning ||
            donation.status == DonationStatus.returned;
    }
  }

  Widget _filterChip(
    String label,
    _CategoryDonationFilter value,
    List<AdminDonation> donations,
  ) {
    final selected = _filter == value;
    final count = donations.where((item) => _matchesFilter(item, value)).length;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$label ($count)'),
        selected: selected,
        showCheckmark: false,
        selectedColor: const Color(0xFF2B3440),
        backgroundColor: const Color(0xFFF2F4F7),
        side: BorderSide(
          color: selected ? const Color(0xFF2B3440) : const Color(0xFF9AA6B2),
        ),
        labelStyle: TextStyle(
          color: selected ? Colors.white : const Color(0xFF566575),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD1D7DE),
      appBar: DonatyAppBar(
        title: 'Donaciones de ${category.name}',
        subtitle: 'Seguimiento y asignación de donaciones',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: BlocConsumer<AdminDonationsBloc, AdminDonationsState>(
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state is AdminDonationsRefreshFailure) {
            AppDialog.info(
              context,
              state.message,
              title: 'No se pudieron actualizar las donaciones',
            );
          } else if (state is AdminAssignSuccess) {
            AppDialog.success(
              context,
              state.message,
              title: 'Asignación guardada',
            );
          } else if (state is AdminAssignFailure) {
            AppDialog.info(context, state.message, title: 'No se pudo asignar');
          }
        },
        builder: (context, state) {
          if (state is AdminDonationsFailure) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(state.message, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => context.read<AdminDonationsBloc>().add(
                        const AdminDonationsRequested(),
                      ),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (state is! AdminDonationsLoaded) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF2B3440)),
            );
          }

          final allDonations = _categoryDonations(state.items);
          final donations = allDonations
              .where((donation) => _matchesFilter(donation, _filter))
              .toList();
          final busyId = state is AdminDonationsBusy ? state.busyId : null;

          return RefreshIndicator(
            onRefresh: () => _refresh(context),
            color: const Color(0xFF2B3440),
            backgroundColor: const Color(0xFFF2F4F7),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  '${allDonations.length} ${allDonations.length == 1 ? 'donación' : 'donaciones'} · ${category.name}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF566575),
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _filterChip(
                        'Todas',
                        _CategoryDonationFilter.all,
                        allDonations,
                      ),
                      _filterChip(
                        'Pendientes',
                        _CategoryDonationFilter.pending,
                        allDonations,
                      ),
                      _filterChip(
                        'Asignadas',
                        _CategoryDonationFilter.assigned,
                        allDonations,
                      ),
                      _filterChip(
                        'Entregadas',
                        _CategoryDonationFilter.delivered,
                        allDonations,
                      ),
                      _filterChip(
                        'Devoluciones',
                        _CategoryDonationFilter.returns,
                        allDonations,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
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
                    child: Column(
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 40,
                          color: Color(0xFF566575),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          allDonations.isEmpty
                              ? 'No hay donaciones registradas en esta categoría.'
                              : 'No hay donaciones para este estado.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2B3440),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final donation in donations)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AdminDonationCard(
                        donation: donation,
                        busy: busyId == donation.id,
                        onTap: () => _openDetail(context, donation),
                        onAssign: () => _assign(context, donation),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
