import 'package:flutter/material.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_classification.dart';
import 'package:donaty_movil/features/donations/domain/entities/classified_product.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';

Future<List<ClassifiedProduct>?> showClassifiedProductsDialog(
  BuildContext context,
  Donation donation, {
  String? campaignId,
  String? pointId,
  List<CampaignClassification> classifications = const [],
  List<CampaignPointClassificationSummary> pointSummaries = const [],
  String? summaryError,
}) => showDialog<List<ClassifiedProduct>>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _ClassifiedProductsDialog(
    key: ValueKey('${campaignId ?? donation.campanaId}:${donation.id}'),
    donation: donation,
    pointId: pointId ?? donation.puntoRecoleccionId,
    classifications: classifications,
    pointSummaries: pointSummaries,
    summaryError: summaryError,
  ),
);

class _ClassifiedProductsDialog extends StatefulWidget {
  final Donation donation;
  final String pointId;
  final List<CampaignClassification> classifications;
  final List<CampaignPointClassificationSummary> pointSummaries;
  final String? summaryError;

  const _ClassifiedProductsDialog({
    super.key,
    required this.donation,
    required this.pointId,
    required this.classifications,
    required this.pointSummaries,
    required this.summaryError,
  });

  @override
  State<_ClassifiedProductsDialog> createState() =>
      _ClassifiedProductsDialogState();
}

class _ClassifiedProductsDialogState extends State<_ClassifiedProductsDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _classificationController;
  late final FocusNode _classificationFocusNode;
  String _selectedClassificationId = '';
  bool _addingNewClassification = false;

  String get _originalItemName => widget.donation.nombreBien.isNotEmpty
      ? widget.donation.nombreBien
      : widget.donation.title;

  String get _originalProduct => widget.donation.subcategoria.isNotEmpty
      ? widget.donation.subcategoria
      : _originalItemName;

  List<CampaignClassification> get _knownCategories {
    final byId = <String, CampaignClassification>{};
    for (final classification in widget.classifications) {
      if (classification.id.isNotEmpty && classification.name.isNotEmpty) {
        byId[classification.id] = classification;
      }
    }
    for (final point in widget.pointSummaries) {
      if (point.pointId != widget.pointId) continue;
      for (final category in point.categories) {
        if (category.id.isNotEmpty && category.category.isNotEmpty) {
          byId.putIfAbsent(
            category.id,
            () => CampaignClassification(
              id: category.id,
              name: category.category,
              total: category.quantityTotal,
            ),
          );
        }
      }
    }
    return byId.values.toList()
      ..sort((first, second) => first.name.compareTo(second.name));
  }

  CampaignClassification? get _selectedClassification {
    for (final category in _knownCategories) {
      if (_selectedClassificationId.isNotEmpty &&
          category.id == _selectedClassificationId) {
        return category;
      }
    }
    return null;
  }

  int? get _selectedClassificationTotal {
    final selected = _selectedClassification;
    if (selected == null) return null;
    final currentDonationQuantity = widget.donation.cantidad ?? 0;
    final alreadyIncluded = widget.pointSummaries
        .where((point) => point.pointId == widget.pointId)
        .expand((point) => point.categories)
        .where((category) => category.id == selected.id)
        .expand((category) => category.details)
        .where((detail) => detail.donationId == widget.donation.id)
        .fold<int>(0, (total, detail) => total + detail.quantity);
    return selected.total - alreadyIncluded + currentDonationQuantity;
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.donation.classifiedProducts;
    final existingProduct = existing.isEmpty ? null : existing.first;
    final existingId = existingProduct?.classificationId ?? '';
    final existingName = existingProduct?.category ?? '';
    CampaignClassification? matchingClassification;
    for (final classification in _knownCategories) {
      if (existingId.isNotEmpty && classification.id == existingId) {
        matchingClassification = classification;
        break;
      }
    }
    _selectedClassificationId = matchingClassification?.id ?? '';
    _addingNewClassification = _knownCategories.isEmpty;
    _classificationController = TextEditingController(
      text: _addingNewClassification && existingId.isEmpty ? existingName : '',
    );
    _classificationFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _classificationController.dispose();
    _classificationFocusNode.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final selected = _selectedClassification;
    Navigator.of(context).pop([
      ClassifiedProduct(
        category: _addingNewClassification
            ? _classificationController.text.trim()
            : selected!.name,
        classificationId: _addingNewClassification
            ? ''
            : _selectedClassificationId,
        product: _originalProduct,
        itemName: _originalItemName,
        quantity: widget.donation.cantidad,
      ),
    ]);
  }

  Widget _classificationField() {
    final categories = _knownCategories;
    if (categories.isEmpty || _addingNewClassification) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _classificationController,
            focusNode: _classificationFocusNode,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() => _selectedClassificationId = ''),
            decoration: const InputDecoration(
              labelText: 'Producto / clasificación',
              hintText: 'Escribe el nombre del producto',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Escribe una clasificación'
                : null,
          ),
          if (categories.isNotEmpty) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => setState(() {
                _addingNewClassification = false;
                _classificationController.clear();
                _selectedClassificationId = '';
              }),
              icon: const Icon(Icons.list_alt),
              label: const Text('Elegir producto existente'),
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue:
              categories.any(
                (category) => category.id == _selectedClassificationId,
              )
              ? _selectedClassificationId
              : null,
          decoration: const InputDecoration(
            labelText: 'Producto recibido',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: [
            for (final category in categories)
              DropdownMenuItem(
                value: category.id,
                child: Text('${category.name} · ${category.total}'),
              ),
          ],
          onChanged: (id) {
            if (id == null) return;
            final selected = categories.firstWhere(
              (category) => category.id == id,
            );
            setState(() {
              _selectedClassificationId = selected.id;
              _classificationController.text = selected.name;
            });
          },
          validator: (id) =>
              id == null || id.isEmpty ? 'Selecciona un producto' : null,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() {
              _addingNewClassification = true;
              _selectedClassificationId = '';
              _classificationController.clear();
            }),
            icon: const Icon(Icons.add),
            label: const Text('Agregar otro producto'),
          ),
        ),
      ],
    );
  }

  Widget _pointSummary() {
    if (widget.summaryError != null) {
      return Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          widget.summaryError!,
          style: const TextStyle(color: CampaignColors.primaryDark),
        ),
      );
    }

    final categories = widget.pointSummaries
        .where((point) => point.pointId == widget.pointId)
        .expand((point) => point.categories)
        .where((category) => category.category.isNotEmpty)
        .toList();
    if (categories.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CampaignColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Clasificación registrada en este punto',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 100,
            child: ListView(
              children: [
                for (final category in categories)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${category.category}: ${category.quantityTotal} unidades',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        for (final detail in category.details)
                          Text(
                            [
                              if (detail.donorName.isNotEmpty) detail.donorName,
                              if (detail.product.isNotEmpty) detail.product,
                              if (detail.itemName.isNotEmpty &&
                                  detail.itemName != detail.product)
                                detail.itemName,
                              '${detail.quantity} unidades',
                            ].join(' • '),
                            style: const TextStyle(
                              color: CampaignColors.muted,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return AlertDialog(
      backgroundColor: CampaignColors.background,
      title: const Text('Clasificar productos recibidos'),
      content: SizedBox(
        width: size.width > 700 ? 700 : size.width * 0.9,
        height: size.height * 0.65,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: CampaignColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.donation.nombreCompletoDonante.isEmpty
                            ? 'Donación recibida'
                            : 'Donación de ${widget.donation.nombreCompletoDonante}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text('Producto recibido: $_originalItemName'),
                      Text(
                        'Cantidad total: '
                        '${widget.donation.cantidad?.toString() ?? 'No registrada'}'
                        '${widget.donation.cantidad == null ? '' : ' unidades'}',
                      ),
                    ],
                  ),
                ),
                _pointSummary(),
                const SizedBox(height: 8),
                Text(
                  'Bien donado: $_originalItemName',
                  style: const TextStyle(
                    color: CampaignColors.muted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Table(
                  border: TableBorder.all(
                    color: CampaignColors.border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  columnWidths: const {
                    0: FlexColumnWidth(3),
                    1: FlexColumnWidth(1),
                  },
                  children: [
                    const TableRow(
                      decoration: BoxDecoration(
                        color: CampaignColors.surfaceContainer,
                      ),
                      children: [
                        Padding(
                          padding: EdgeInsets.all(10),
                          child: Text(
                            'Producto',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.all(10),
                          child: Text(
                            'Cantidad',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    TableRow(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: _classificationField(),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Center(
                            child: Text(
                              widget.donation.cantidad?.toString() ??
                                  'No registrada',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (_selectedClassificationTotal != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Total acumulado de esta clasificación tras guardar: '
                    '$_selectedClassificationTotal unidades',
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Guardar clasificación'),
        ),
      ],
    );
  }
}
