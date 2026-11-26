// PANTALLA: Formulario administrativo de categoría de donación.
// FUNCIÓN: Crear o editar los campos configurables de una categoría.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/utils/form_validation.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_default_fields.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donation_category_admin_bloc.dart';
import 'package:donaty_movil/features/donation_admin/presentation/pages/admin_category_donations_page.dart';

class DonationCategoryAdminSection extends StatelessWidget {
  final String campaignId;

  const DonationCategoryAdminSection({super.key, required this.campaignId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<DonationCategoryAdminBloc>()
            ..add(DonationCategoryAdminRequested(campaignId)),
      child: _DonationCategoryAdminPanel(campaignId: campaignId),
    );
  }
}

class _DonationCategoryAdminPanel extends StatelessWidget {
  final String campaignId;

  const _DonationCategoryAdminPanel({required this.campaignId});

  Future<void> _edit(BuildContext context, {DonationCategory? category}) async {
    final result = await Navigator.of(context).push<_CategoryFormResult>(
      MaterialPageRoute<_CategoryFormResult>(
        builder: (_) => _CategoryFormPage(category: category),
      ),
    );
    if (result == null || !context.mounted) return;
    final bloc = context.read<DonationCategoryAdminBloc>();
    if (category == null) {
      bloc.add(
        DonationCategoryCreateRequested(
          campaignId: campaignId,
          name: result.name,
          description: result.description,
          formTitle: result.formTitle,
          formDescription: result.formDescription,
          iconKey: result.iconKey,
          maxUnitsPerDonation: result.maxUnitsPerDonation,
          fields: result.fields,
        ),
      );
    } else {
      bloc.add(
        DonationCategoryUpdateRequested(
          id: category.id,
          name: result.name,
          description: result.description,
          formTitle: result.formTitle,
          formDescription: result.formDescription,
          iconKey: result.iconKey,
          maxUnitsPerDonation: result.maxUnitsPerDonation,
          fields: result.fields,
        ),
      );
    }
  }

  Future<void> _delete(BuildContext context, DonationCategory category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFFF2F4F7),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Eliminar categoría',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: Text(
          '¿Eliminar "${category.name}"? No tiene donaciones asociadas.',
          style: const TextStyle(fontSize: 13, color: CampaignColors.muted),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: CampaignColors.muted),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFBA1A1A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<DonationCategoryAdminBloc>().add(
        DonationCategoryDeleteRequested(
          id: category.id,
          campaignId: campaignId,
        ),
      );
    }
  }

  Future<void> _toggleActive(
    BuildContext context,
    DonationCategory category,
    bool active,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFFF2F4F7),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(active ? 'Activar categoría' : 'Desactivar categoría'),
        content: Text(
          active
              ? '¿Activar "${category.name}" para permitir nuevas donaciones?'
              : '¿Desactivar "${category.name}"? Se conservará el historial de donaciones.',
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: CampaignColors.primaryDark,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(active ? 'Activar' : 'Desactivar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    context.read<DonationCategoryAdminBloc>().add(
      DonationCategoryActiveRequested(
        campaignId: campaignId,
        id: category.id,
        active: active,
      ),
    );
  }

  void _viewDonations(BuildContext context, DonationCategory category) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AdminCategoryDonationsPage(
          category: category,
          campaignId: campaignId,
        ),
      ),
    );
  }

  Future<bool> _confirmDeactivation(
    BuildContext context,
    String message,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: const Color(0xFFF2F4F7),
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'No se puede eliminar',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            content: Text(
              '$message\n\n¿Deseas desactivarla y conservar el historial?',
              style: const TextStyle(fontSize: 13, color: CampaignColors.muted),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text(
                  'Ahora no',
                  style: TextStyle(color: CampaignColors.muted),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: CampaignColors.primaryDark,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Desactivar'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DonationCategoryAdminBloc, DonationCategoryAdminState>(
      listener: (context, state) async {
        if (state is! DonationCategoryAdminLoaded) return;
        if (state.failedDeleteId != null && state.error != null) {
          final deactivate = await _confirmDeactivation(context, state.error!);
          if (deactivate && context.mounted) {
            context.read<DonationCategoryAdminBloc>().add(
              DonationCategoryActiveRequested(
                campaignId: campaignId,
                id: state.failedDeleteId!,
                active: false,
              ),
            );
          }
          return;
        }
        final message = state.message ?? state.error;
        if (message != null && context.mounted) {
          if (state.error != null) {
            await AppDialog.info(
              context,
              message,
              title: 'No se pudo completar la acción',
            );
          } else {
            await AppDialog.success(context, message);
          }
        }
      },
      builder: (context, state) {
        if (state is DonationCategoryAdminInitial ||
            state is DonationCategoryAdminLoading) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: CircularProgressIndicator(
                color: CampaignColors.primaryDark,
              ),
            ),
          );
        }
        if (state is DonationCategoryAdminFailure) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  state.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: CampaignColors.muted),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: CampaignColors.primaryDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => context
                      .read<DonationCategoryAdminBloc>()
                      .add(DonationCategoryAdminRequested(campaignId)),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          );
        }

        final loaded = state as DonationCategoryAdminLoaded;
        final activeCount = loaded.categories
            .where((item) => item.active)
            .length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Categorías de la campaña',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: CampaignColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Actualizar categorías',
                  onPressed: loaded.saving
                      ? null
                      : () => context.read<DonationCategoryAdminBloc>().add(
                          DonationCategoryAdminRequested(campaignId),
                        ),
                  icon: const Icon(
                    Icons.refresh,
                    color: CampaignColors.primaryDark,
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: CampaignColors.primaryDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  tooltip: 'Crear categoría',
                  onPressed: loaded.saving ? null : () => _edit(context),
                  icon: const Icon(Icons.add, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '$activeCount categorías activas',
              style: const TextStyle(fontSize: 13, color: CampaignColors.muted),
            ),
            const SizedBox(height: 16),
            if (loaded.categories.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 40,
                  horizontal: 20,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F4F7),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: CampaignColors.border),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.category_outlined,
                      size: 40,
                      color: CampaignColors.muted,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Aún no hay categorías.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: CampaignColors.text,
                      ),
                    ),
                  ],
                ),
              ),
            for (final category in loaded.categories) ...[
              Container(
                key: ValueKey(category.id),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: CampaignColors.surfaceContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _iconFor(category.iconKey),
                            color: CampaignColors.primaryDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                category.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: CampaignColors.primaryDark,
                                ),
                              ),
                              if (category.description.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  category.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: CampaignColors.muted,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: category.active
                                      ? const Color(0xFFE8F5E9)
                                      : CampaignColors.surfaceContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${category.totalDonaciones} ${category.totalDonaciones == 1 ? 'donación asociada' : 'donaciones asociadas'} · ${category.active ? 'Activa' : 'Inactiva'}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: category.active
                                        ? const Color(0xFF2E7D32)
                                        : CampaignColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 24,
                          width: 44,
                          child: Switch.adaptive(
                            value: category.active,
                            activeThumbColor: Colors.white,
                            activeTrackColor: CampaignColors.primaryDark,
                            inactiveThumbColor: Colors.white,
                            inactiveTrackColor: CampaignColors.border,
                            onChanged: loaded.saving
                                ? null
                                : (active) =>
                                      _toggleActive(context, category, active),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: CampaignColors.primaryDark,
                              side: const BorderSide(
                                color: CampaignColors.border,
                              ),
                              backgroundColor: const Color(0xFFF2F4F7),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () => _viewDonations(context, category),
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 14,
                            ),
                            label: const Text(
                              'Donaciones',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: CampaignColors.primaryDark,
                              side: const BorderSide(
                                color: CampaignColors.border,
                              ),
                              backgroundColor: const Color(0xFFF2F4F7),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: loaded.saving
                                ? null
                                : () => _edit(context, category: category),
                            icon: const Icon(Icons.edit_outlined, size: 14),
                            label: const Text(
                              'Actualizar',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 10),
                            ),
                          ),
                        ),
                        if (category.totalDonaciones == 0) ...[
                          const SizedBox(width: 6),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFBA1A1A),
                                side: const BorderSide(
                                  color: CampaignColors.border,
                                ),
                                backgroundColor: const Color(0xFFF2F4F7),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: loaded.saving
                                  ? null
                                  : () => _delete(context, category),
                              icon: const Icon(Icons.delete_outline, size: 14),
                              label: const Text(
                                'Eliminar',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 10),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (loaded.saving)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: CircularProgressIndicator(
                    color: CampaignColors.primaryDark,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CategoryFormResult {
  final String name;
  final String description;
  final String formTitle;
  final String formDescription;
  final String iconKey;
  final int? maxUnitsPerDonation;
  final List<Map<String, dynamic>> fields;

  const _CategoryFormResult({
    required this.name,
    required this.description,
    required this.formTitle,
    required this.formDescription,
    required this.iconKey,
    required this.maxUnitsPerDonation,
    required this.fields,
  });
}

class _CategoryFormPage extends StatefulWidget {
  final DonationCategory? category;

  const _CategoryFormPage({required this.category});

  @override
  State<_CategoryFormPage> createState() => _CategoryFormPageState();
}

class _CategoryFormPageState extends State<_CategoryFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _formTitle;
  late final TextEditingController _formDescription;
  late final TextEditingController _icon;
  late final TextEditingController _maxUnits;
  bool _submitted = false;
  late final List<Map<String, dynamic>> _fields;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.category?.name ?? '');
    _description = TextEditingController(
      text: widget.category?.description ?? '',
    );
    _formTitle = TextEditingController(
      text: widget.category?.formTitle ?? widget.category?.name ?? '',
    );
    _formDescription = TextEditingController(
      text:
          widget.category?.formDescription ??
          widget.category?.description ??
          '',
    );
    _icon = TextEditingController(text: widget.category?.iconKey ?? '');
    _maxUnits = TextEditingController(
      text: widget.category?.maxUnitsPerDonation?.toString() ?? '',
    );
    _fields =
        widget.category?.fields
            .map(
              (field) => {
                'key': field.key,
                'label': field.label,
                'type': field.type.name,
                'required': field.required,
                'options': field.options
                    .map(
                      (option) => {
                        'value': option.value,
                        'label': option.label,
                      },
                    )
                    .toList(),
                if (field.minimum != null) 'min': field.minimum,
                if (field.maximum != null) 'max': field.maximum,
                if (field.unit.isNotEmpty) 'unit': field.unit,
                'order': field.order,
                'active': field.active,
              },
            )
            .toList() ??
        [];
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _formTitle.dispose();
    _formDescription.dispose();
    _icon.dispose();
    _maxUnits.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitted || !await validateFormWithInfo(context, _formKey)) return;
    if (!mounted) return;
    for (final field in _fields) {
      final label = field['label']?.toString().trim() ?? '';
      final type = field['type']?.toString() ?? '';
      final options = (field['options'] as List?) ?? const [];
      final optionValues = options
          .map(
            (option) => option is Map ? option['value']?.toString().trim() : '',
          )
          .whereType<String>()
          .where((value) => value.isNotEmpty)
          .toList();
      if (label.isEmpty) {
        _showBuilderError('Todas las preguntas deben tener un enunciado.');
        return;
      }
      if ((type == 'dropdown' || type == 'multiSelect') &&
          (optionValues.isEmpty ||
              optionValues.toSet().length != optionValues.length)) {
        _showBuilderError(
          'Las preguntas de selección requieren opciones únicas y no vacías.',
        );
        return;
      }
    }
    final rawMaxUnits = _maxUnits.text.trim();
    final maxUnits = rawMaxUnits.isEmpty ? null : int.tryParse(rawMaxUnits);
    if (rawMaxUnits.isNotEmpty && (maxUnits == null || maxUnits <= 0)) {
      _showBuilderError('El máximo de unidades debe ser un entero positivo.');
      return;
    }
    _submitted = true;
    Navigator.of(context).pop(
      _CategoryFormResult(
        name: _name.text.trim(),
        description: _description.text.trim(),
        formTitle: _formTitle.text.trim(),
        formDescription: _formDescription.text.trim(),
        iconKey: _icon.text.trim(),
        maxUnitsPerDonation: maxUnits,
        fields: List.unmodifiable(_fields),
      ),
    );
  }

  void _showBuilderError(String message) {
    AppDialog.message(context, message);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CampaignColors.background,
    appBar: AppBar(
      automaticallyImplyLeading: false,
      leading: const DonatyBackButton(),
      title: Text(
        widget.category == null ? 'Nueva categoría' : 'Editar categoría',
      ),
      backgroundColor: CampaignColors.surfaceContainerLowest,
      foregroundColor: CampaignColors.primaryDark,
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Diseña el formulario',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: CampaignColors.primaryDark,
            ),
          ),
          const SizedBox(height: 4),
          const SizedBox(height: 16),
          TextFormField(
            controller: _name,
            maxLength: 80,
            decoration: const InputDecoration(
              labelText: 'Nombre de la categoría *',
            ),
            onChanged: (_) => setState(() {}),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'El nombre es obligatorio'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _formTitle,
            maxLength: 120,
            decoration: const InputDecoration(
              labelText: 'Título del formulario *',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'El título es obligatorio'
                : null,
          ),
          TextFormField(
            controller: _formDescription,
            maxLength: 500,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Descripción general del formulario',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _maxUnits,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Máximo de unidades por donación (opcional)',
              helperText:
                  'Se aplica solo a esta categoría. Déjalo vacío si no hay límite.',
            ),
            validator: (value) {
              final raw = value?.trim() ?? '';
              if (raw.isEmpty) return null;
              final parsed = int.tryParse(raw);
              return parsed == null || parsed <= 0
                  ? 'Ingresa un entero positivo'
                  : null;
            },
          ),
          const SizedBox(height: 12),
          _defaultFieldsSection(),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final editor = _questionEditor();
              final types = _questionTypes();
              if (constraints.maxWidth < 760) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [editor, const SizedBox(height: 16), types],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: editor),
                  const SizedBox(width: 16),
                  SizedBox(width: 240, child: types),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _description,
            maxLength: 500,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Descripción'),
          ),
          TextFormField(
            controller: _icon,
            maxLength: 64,
            decoration: const InputDecoration(
              labelText: 'Icono (opcional)',
              hintText: 'Ej. shirt',
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _submit,
                  child: Text(widget.category == null ? 'Crear' : 'Guardar'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _questionEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Preguntas personalizadas',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: CampaignColors.primaryDark,
          ),
        ),
        const SizedBox(height: 8),
        if (_fields.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: CampaignColors.border),
            ),
            child: const Text(
              'Agrega una pregunta desde el panel de tipos.',
              textAlign: TextAlign.center,
              style: TextStyle(color: CampaignColors.muted),
            ),
          ),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _fields.length,
          onReorder: (oldIndex, newIndex) {
            setState(() {
              if (newIndex > oldIndex) newIndex -= 1;
              final field = _fields.removeAt(oldIndex);
              _fields.insert(newIndex, field);
              _normalizeOrders();
            });
          },
          itemBuilder: (context, index) => _questionCard(_fields[index], index),
        ),
      ],
    );
  }

  Widget _defaultFieldsSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CampaignColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CampaignColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Información de la donación (campos predeterminados)',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: CampaignColors.primaryDark,
            ),
          ),
          const SizedBox(height: 8),
          DonationDefaultTextField(
            label: 'Categoría seleccionada',
            icon: Icons.category_outlined,
            value: _name.text,
            placeholder: 'Se determina con esta categoría',
            readOnly: true,
          ),
          const SizedBox(height: 12),
          const DonationDefaultTextField(
            label: 'Nombre del bien donado',
            icon: Icons.inventory_2_outlined,
            placeholder: 'Se completa al registrar la donación',
            readOnly: true,
          ),
          const SizedBox(height: 12),
          const DonationDefaultTextField(
            label: 'Cantidad de unidades',
            icon: Icons.numbers_outlined,
            placeholder: 'Se define al registrar la donación',
            readOnly: true,
          ),
          const SizedBox(height: 12),
          DonationDefaultPhotoField(
            title: 'Fotografía del bien donado',
            readOnly: true,
            imageHeight: 190,
            image: const ColoredBox(
              color: Color(0xFFF7FAFC),
              child: Center(
                child: Icon(
                  Icons.add_a_photo_outlined,
                  size: 32,
                  color: CampaignColors.muted,
                ),
              ),
            ),
            helperText: 'Campo fijo para el donante',
          ),
          const SizedBox(height: 12),
          const DonationDefaultTextField(
            label: 'Descripción del bien donado',
            icon: Icons.notes_outlined,
            placeholder: 'Se completa al registrar la donación',
            readOnly: true,
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  Widget _questionTypes() {
    const types = [
      ('shortText', 'Respuesta corta', Icons.short_text),
      ('longText', 'Párrafo', Icons.notes),
      ('integer', 'Número entero', Icons.pin),
      ('decimal', 'Número decimal', Icons.calculate_outlined),
      ('date', 'Fecha', Icons.calendar_today_outlined),
      ('dropdown', 'Lista desplegable', Icons.arrow_drop_down_circle_outlined),
      (
        'multiSelect',
        'Selección múltiple (casillas)',
        Icons.check_box_outlined,
      ),
      ('yesNo', 'Sí o no', Icons.help_outline),
      ('unit', 'Cantidad y unidad', Icons.straighten),
    ];
    return Card(
      color: CampaignColors.surfaceContainerLowest,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: CampaignColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Tipos de pregunta',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: CampaignColors.primaryDark,
              ),
            ),
            const SizedBox(height: 8),
            ...types.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: OutlinedButton.icon(
                  icon: Icon(item.$3, size: 18),
                  label: Text(item.$2, textAlign: TextAlign.left),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    foregroundColor: CampaignColors.primaryDark,
                    side: const BorderSide(color: CampaignColors.border),
                  ),
                  onPressed: () => _addField(item.$1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _questionCard(Map<String, dynamic> field, int index) {
    final type = field['type']?.toString() ?? 'shortText';
    final hasOptions = type == 'dropdown' || type == 'multiSelect';
    final hasBounds = [
      'integer',
      'decimal',
      'date',
      'shortText',
      'longText',
      'unit',
    ].contains(type);
    return Card(
      key: ValueKey('${field['key']}:$index'),
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: CampaignColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.drag_handle, color: CampaignColors.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pregunta ${index + 1}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: CampaignColors.primaryDark,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Duplicar pregunta',
                  icon: const Icon(Icons.copy_outlined),
                  onPressed: () => _duplicateField(index),
                ),
                IconButton(
                  tooltip: 'Eliminar pregunta',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => setState(() => _fields.removeAt(index)),
                ),
              ],
            ),
            TextFormField(
              initialValue: field['label']?.toString() ?? '',
              decoration: const InputDecoration(
                labelText: 'Pregunta *',
                hintText: 'Escribe el enunciado',
              ),
              onChanged: (value) => field['label'] = value,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Escribe una pregunta'
                  : null,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: type,
              decoration: const InputDecoration(labelText: 'Tipo de respuesta'),
              items: _typeItems(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  field['type'] = value;
                  field['options'] = <Map<String, dynamic>>[];
                  field.remove('unit');
                  field.remove('min');
                  field.remove('max');
                });
              },
            ),
            if (hasOptions) ...[
              const SizedBox(height: 10),
              _optionsEditor(field),
            ],
            if (type == 'unit' || type == 'integer' || type == 'decimal')
              TextFormField(
                initialValue: field['unit']?.toString() ?? '',
                decoration: const InputDecoration(
                  labelText: 'Unidad (opcional)',
                  hintText: 'Ej. kg, unidades',
                ),
                onChanged: (value) => field['unit'] = value.trim(),
              ),
            if (hasBounds) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: field['min']?.toString() ?? '',
                      decoration: const InputDecoration(labelText: 'Mínimo'),
                      keyboardType: TextInputType.number,
                      onChanged: (value) => _setBound(field, 'min', value),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      initialValue: field['max']?.toString() ?? '',
                      decoration: const InputDecoration(labelText: 'Máximo'),
                      keyboardType: TextInputType.number,
                      onChanged: (value) => _setBound(field, 'max', value),
                    ),
                  ),
                ],
              ),
            ],
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Pregunta obligatoria'),
              value: field['required'] == true,
              onChanged: (value) => setState(() => field['required'] = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _optionsEditor(Map<String, dynamic> field) {
    final options = (field['options'] as List?) ?? <Map<String, dynamic>>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Opciones de respuesta',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        ...options.asMap().entries.map(
          (entry) => Row(
            children: [
              const Icon(Icons.drag_handle, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  key: ValueKey('${field['key']}-option-${entry.key}'),
                  initialValue: entry.value['label']?.toString() ?? '',
                  decoration: const InputDecoration(
                    hintText: 'Opción',
                    isDense: true,
                  ),
                  onChanged: (value) {
                    entry.value['label'] = value;
                    entry.value['value'] = value.trim();
                  },
                ),
              ),
              IconButton(
                tooltip: 'Eliminar opción',
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => options.removeAt(entry.key)),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Agregar opción'),
            onPressed: () => setState(() {
              options.add({'value': '', 'label': ''});
              field['options'] = options;
            }),
          ),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Permitir "Otro"'),
          value: options.any((option) => option['value'] == 'otro'),
          onChanged: (value) => setState(() {
            final hasOther = options.any((option) => option['value'] == 'otro');
            if (value == true && !hasOther) {
              options.add({'value': 'otro', 'label': 'Otro'});
            } else if (value != true && hasOther) {
              options.removeWhere((option) => option['value'] == 'otro');
            }
            field['options'] = options;
          }),
        ),
      ],
    );
  }

  List<DropdownMenuItem<String>> _typeItems() => const [
    DropdownMenuItem(value: 'shortText', child: Text('Respuesta corta')),
    DropdownMenuItem(value: 'longText', child: Text('Párrafo')),
    DropdownMenuItem(value: 'integer', child: Text('Número entero')),
    DropdownMenuItem(value: 'decimal', child: Text('Número decimal')),
    DropdownMenuItem(value: 'date', child: Text('Fecha')),
    DropdownMenuItem(value: 'dropdown', child: Text('Lista desplegable')),
    DropdownMenuItem(
      value: 'multiSelect',
      child: Text('Selección múltiple (casillas)'),
    ),
    DropdownMenuItem(value: 'yesNo', child: Text('Sí o no')),
    DropdownMenuItem(value: 'unit', child: Text('Cantidad y unidad')),
  ];

  void _addField(String type) {
    setState(() {
      final index = _fields.length;
      _fields.add({
        'key': 'pregunta_${DateTime.now().microsecondsSinceEpoch}',
        'label': '',
        'type': type,
        'required': false,
        'options': <Map<String, dynamic>>[],
        'order': index,
        'active': true,
      });
    });
  }

  void _duplicateField(int index) {
    setState(() {
      final copy = Map<String, dynamic>.from(_fields[index]);
      copy['key'] = 'pregunta_${DateTime.now().microsecondsSinceEpoch}';
      copy['options'] = ((copy['options'] as List?) ?? [])
          .map((option) => Map<String, dynamic>.from(option as Map))
          .toList();
      _fields.insert(index + 1, copy);
      _normalizeOrders();
    });
  }

  void _normalizeOrders() {
    for (var index = 0; index < _fields.length; index++) {
      _fields[index]['order'] = index;
    }
  }

  void _setBound(Map<String, dynamic> field, String key, String value) {
    if (value.trim().isEmpty) {
      field.remove(key);
    } else if (field['type'] == 'date') {
      field[key] = value.trim();
    } else {
      final parsed = num.tryParse(value.trim());
      if (parsed != null) field[key] = parsed;
    }
  }
}

IconData _iconFor(String key) => switch (key.trim().toLowerCase()) {
  'shirt' => Icons.checkroom_outlined,
  'coat' => Icons.dry_cleaning_outlined,
  _ => Icons.category_outlined,
};
