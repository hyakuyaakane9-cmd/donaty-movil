import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donation_categories_bloc.dart';

class DonationCategorySelector extends StatelessWidget {
  final DonationCategory? selectedCategory;
  final DonationSubcategory? selectedSubcategory;
  final ValueChanged<DonationCategory> onCategorySelected;
  final ValueChanged<DonationSubcategory?> onSubcategorySelected;
  final bool enabled;
  final bool categoryEnabled;
  final bool showCategoryError;
  final String? campaignId;

  const DonationCategorySelector({
    super.key,
    required this.selectedCategory,
    required this.selectedSubcategory,
    required this.onCategorySelected,
    required this.onSubcategorySelected,
    this.enabled = true,
    this.categoryEnabled = true,
    this.showCategoryError = false,
    this.campaignId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DonationCategoriesBloc, DonationCategoriesState>(
      builder: (context, state) {
        if (campaignId == null || campaignId!.isEmpty) {
          return _message(
            context,
            'Esta donación no está vinculada a una campaña con categorías disponibles.',
          );
        }
        if (state is DonationCategoriesLoading ||
            state is DonationCategoriesInitial) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: CircularProgressIndicator(
                color: CampaignColors.primaryDark,
              ),
            ),
          );
        }

        if (state is DonationCategoriesFailure) {
          return _message(
            context,
            state.message,
            action: TextButton.icon(
              onPressed: enabled
                  ? () => context.read<DonationCategoriesBloc>().add(
                      DonationCategoriesRequested(campaignId: campaignId),
                    )
                  : null,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reintentar'),
              style: TextButton.styleFrom(
                foregroundColor: CampaignColors.primaryDark,
              ),
            ),
          );
        }

        if (state is! DonationCategoriesLoaded || state.categories.isEmpty) {
          return _message(context, 'No hay categorías activas disponibles.');
        }

        final categories = state.categories;
        final selected = selectedCategory == null
            ? null
            : categories.cast<DonationCategory?>().firstWhere(
                (category) => category!.id == selectedCategory!.id,
                orElse: () => null,
              );
        final visibleSubcategories = selected?.subcategories ?? const [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Categoría *',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: CampaignColors.primaryDark,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: selected?.id,
              isExpanded: true,
              style: const TextStyle(color: CampaignColors.text, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Elige una categoría',
                hintStyle: const TextStyle(
                  color: CampaignColors.muted,
                  fontSize: 14,
                ),
                prefixIcon: const Icon(
                  Icons.category_outlined,
                  color: CampaignColors.primaryDark,
                  size: 20,
                ),
                filled: true,
                fillColor: CampaignColors.surfaceContainer,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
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
              items: [
                for (final category in categories)
                  DropdownMenuItem(
                    value: category.id,
                    child: Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: enabled && categoryEnabled
                  ? (id) {
                      if (id == null) return;
                      onCategorySelected(
                        categories.firstWhere((category) => category.id == id),
                      );
                    }
                  : null,
            ),
            if (selectedCategory == null && showCategoryError)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  'Selecciona una categoría.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            if (visibleSubcategories.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'Subcategoría (opcional)',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: CampaignColors.primaryDark,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: visibleSubcategories.map((subcategory) {
                  final isSelected = subcategory.id == selectedSubcategory?.id;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    child: ChoiceChip(
                      avatar: Icon(
                        _iconFor(subcategory.iconKey),
                        size: 16,
                        color: isSelected
                            ? Colors.white
                            : CampaignColors.primaryDark,
                      ),
                      label: Text(subcategory.name),
                      selected: isSelected,
                      showCheckmark: false,
                      selectedColor: CampaignColors.primaryDark,
                      backgroundColor: const Color(0xFFF2F4F7),
                      elevation: isSelected ? 2 : 0,
                      pressElevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      side: BorderSide(
                        color: isSelected
                            ? CampaignColors.primaryDark
                            : CampaignColors.border,
                        width: isSelected ? 1.5 : 1.0,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected ? Colors.white : CampaignColors.text,
                      ),
                      onSelected: enabled
                          ? (value) => onSubcategorySelected(
                              value ? subcategory : null,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _message(BuildContext context, String text, {Widget? action}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        border: Border.all(color: CampaignColors.border),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: const TextStyle(fontSize: 13, color: CampaignColors.muted),
          ),
          if (action != null) ...[const SizedBox(height: 6), action],
        ],
      ),
    );
  }

  static IconData _iconFor(String key) => switch (key.trim().toLowerCase()) {
    'shirt' => Icons.checkroom_outlined,
    'coat' => Icons.dry_cleaning_outlined,
    _ => Icons.category_outlined,
  };
}
