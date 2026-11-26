import 'package:flutter/material.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_category_usecase.dart';
import 'package:donaty_movil/features/donations/presentation/pages/campaign_category_donations_page.dart';

class CollectorCampaignCategoriesPage extends StatefulWidget {
  final String campaignId;
  final String campaignName;
  final bool canRegisterDonations;

  const CollectorCampaignCategoriesPage({
    super.key,
    required this.campaignId,
    required this.campaignName,
    required this.canRegisterDonations,
  });

  @override
  State<CollectorCampaignCategoriesPage> createState() =>
      _CollectorCampaignCategoriesPageState();
}

class _CollectorCampaignCategoriesPageState
    extends State<CollectorCampaignCategoriesPage> {
  bool _loading = true;
  String? _error;
  List<DonationCategory> _categories = const [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final categories = await sl<GetCampaignDonationCategoriesUseCase>()(
        widget.campaignId,
      );
      if (!mounted) return;
      setState(() {
        _categories = categories.where((category) => category.active).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Failure: ', '');
        _loading = false;
      });
    }
  }

  void _openCategory(DonationCategory category) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CampaignCategoryDonationsPage(
          campaignId: widget.campaignId,
          campaignName: widget.campaignName,
          role: AppRoles.recolector,
          category: category,
          canRegisterDonations: widget.canRegisterDonations,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CampaignColors.background,
      appBar: DonatyAppBar(
        title: 'Categorías',
        subtitle: widget.campaignName,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: CampaignColors.primaryDark,
              ),
            )
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _loadCategories,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            )
          : _categories.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Esta campaña no tiene categorías disponibles para registrar donaciones.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: CampaignColors.muted),
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadCategories,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _categories.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final category = _categories[index];
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.inventory_2_outlined),
                      ),
                      title: Text(
                        category.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: category.description.isEmpty
                          ? null
                          : Text(category.description),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openCategory(category),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
