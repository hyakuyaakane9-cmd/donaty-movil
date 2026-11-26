// PANTALLA: Detalle administrativo de categoría e historial.
// FUNCIÓN: Mostrar información de categoría y donaciones asociadas.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/category_donations_bloc.dart';

class CategoryDonationsPage extends StatelessWidget {
  final DonationCategory category;
  final String? campaignId;

  const CategoryDonationsPage({
    super.key,
    required this.category,
    this.campaignId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<CategoryDonationsBloc>()
            ..add(CategoryDonationsRequested(category.id)),
      child: _CategoryDonationsView(category: category, campaignId: campaignId),
    );
  }
}

class _CategoryDonationsView extends StatelessWidget {
  final DonationCategory category;
  final String? campaignId;

  const _CategoryDonationsView({required this.category, this.campaignId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD1D7DE), // Fondo general suave M3
      appBar: DonatyAppBar(
        title: category.name,
        subtitle: 'Donaciones de la categoría',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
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
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F4F7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _iconFor(category.iconKey),
                          color: const Color(0xFF2B3440),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          category.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2B3440),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: category.active
                              ? const Color(0xFFE6F6F0)
                              : const Color(0xFFF2F4F7),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          category.active ? 'Activa' : 'Inactiva',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: category.active
                                ? const Color(0xFF005236)
                                : const Color(0xFF566575),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (category.description.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      category.description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF566575),
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (category.subcategories.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F4F7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.subdirectory_arrow_right,
                            size: 16,
                            color: Color(0xFF2B3440),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Subcategorías: ${category.subcategories.map((item) => item.name).join(', ')}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2B3440),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: BlocBuilder<CategoryDonationsBloc, CategoryDonationsState>(
              builder: (context, state) {
                if (state is CategoryDonationsInitial ||
                    state is CategoryDonationsLoading) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFF2B3440)),
                  );
                }
                if (state is CategoryDonationsFailure) {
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
                              ),
                              onPressed: () => context
                                  .read<CategoryDonationsBloc>()
                                  .add(CategoryDonationsRequested(category.id)),
                              icon: const Icon(Icons.refresh, size: 18),
                              label: const Text(
                                'Reintentar',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
                final donations = (state as CategoryDonationsLoaded).donations;
                if (donations.isEmpty) {
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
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
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 40,
                          color: Color(0xFF566575),
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Esta categoría aún no tiene donaciones.',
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
                return RefreshIndicator(
                  onRefresh: () async => context
                      .read<CategoryDonationsBloc>()
                      .add(CategoryDonationsRequested(category.id)),
                  color: const Color(0xFF2B3440),
                  backgroundColor: const Color(0xFFF2F4F7),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: donations.length,
                    itemBuilder: (context, index) {
                      final donation = donations[index];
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
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                donation.description.isEmpty
                                    ? 'Donación ${donation.id}'
                                    : donation.description,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2B3440),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                [
                                  'Código: ${donation.id}',
                                  if (donation.type.isNotEmpty)
                                    'Tipo: ${donation.type}',
                                  if (donation.status.isNotEmpty)
                                    'Estado: ${donation.status}',
                                  if (donation.createdAt != null)
                                    'Registrada: ${_date(donation.createdAt!)}',
                                  if (donation.campaignId.isNotEmpty)
                                    'Campaña: ${donation.campaignId}',
                                  if (donation.categoryName.isNotEmpty)
                                    'Categoría: ${donation.categoryName}',
                                ].join('\n'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF566575),
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String key) => switch (key.trim().toLowerCase()) {
    'shirt' => Icons.checkroom_outlined,
    'coat' => Icons.dry_cleaning_outlined,
    _ => Icons.category_outlined,
  };

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
