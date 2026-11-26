import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery_input.dart';
import 'package:donaty_movil/features/campaigns/domain/usecases/campaign_usecases.dart';
import 'package:donaty_movil/features/campaigns/presentation/services/campaign_delivery_pdf.dart';

class CollectorCampaignDeliveryPage extends StatefulWidget {
  final String campaignId;
  final String campaignName;

  const CollectorCampaignDeliveryPage({
    super.key,
    required this.campaignId,
    required this.campaignName,
  });

  @override
  State<CollectorCampaignDeliveryPage> createState() =>
      _CollectorCampaignDeliveryPageState();
}

class _CollectorCampaignDeliveryPageState
    extends State<CollectorCampaignDeliveryPage> {
  final _formKey = GlobalKey<FormState>();
  final _receiverName = TextEditingController();
  final _identification = TextEditingController();
  final _institution = TextEditingController();
  final _observation = TextEditingController();
  DateTime _date = DateTime.now();
  bool _submitting = false;

  @override
  void dispose() {
    _receiverName.dispose();
    _identification.dispose();
    _institution.dispose();
    _observation.dispose();
    super.dispose();
  }

  String _dateTimeLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year} '
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}:'
      '${date.second.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    final registeredAt = DateTime.now();
    setState(() {
      _submitting = true;
      _date = registeredAt;
    });
    try {
      final saved = await sl<RegisterCampaignDeliveryUseCase>()(
        widget.campaignId,
        CampaignDeliveryInput(
          receiverName: _receiverName.text,
          receiverIdentification: _identification.text,
          institution: _institution.text,
          date: registeredAt,
          observation: _observation.text,
        ),
      );
      CampaignDelivery? result;
      try {
        result = await sl<GetCampaignDeliveryUseCase>()(widget.campaignId);
      } catch (error) {
        if (!mounted) return;
        await AppDialog.message(
          context,
          'La entrega se guardó (${saved.id}), pero no se pudo consultar '
          'el PDF: ${error.toString().replaceFirst('Failure: ', '')}',
        );
        Navigator.of(context).pop(true);
        return;
      }
      if (result == null) {
        if (!mounted) return;
        await AppDialog.message(
          context,
          'La entrega se guardó, pero no se recibió el PDF.',
        );
        Navigator.of(context).pop(true);
        return;
      }
      if (!mounted) return;
      await _showSuccess(result);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      AppDialog.message(
        context,
        error.toString().replaceFirst('Failure: ', ''),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _showSuccess(CampaignDelivery delivery) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Entrega registrada'),
      content: const Text('La entrega general se guardó correctamente.'),
      actions: [
        TextButton(
          onPressed: () async {
            await _printDelivery(delivery);
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
          },
          child: const Text('Ver / Descargar PDF'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Continuar'),
        ),
      ],
    ),
  );

  Future<void> _printDelivery(CampaignDelivery delivery) async {
    try {
      final bytes = await CampaignDeliveryPdf.generate(
        delivery,
        campaignName: widget.campaignName,
      );
      await Printing.layoutPdf(
        name: 'entrega-general-${widget.campaignId}.pdf',
        format: PdfPageFormat.a4,
        onLayout: (_) async => bytes,
      );
    } catch (error) {
      if (!mounted) return;
      AppDialog.message(
        context,
        'No se pudo generar el PDF de la entrega: '
        '${error.toString().replaceFirst('Failure: ', '')}',
      );
    }
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    int maxLength = 180,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      enabled: !_submitting,
      maxLength: maxLength,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        counterText: '',
      ),
      validator: validator,
    ),
  );

  String? _requiredValidator(String? value) =>
      value == null || value.trim().isEmpty
      ? 'Este dato es obligatorio.'
      : null;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CampaignColors.background,
    appBar: DonatyAppBar(
      title: 'Registrar entrega',
      subtitle: widget.campaignName,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new),
        onPressed: _submitting ? null : () => Navigator.of(context).pop(),
      ),
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _textField(
            _receiverName,
            'Nombre de quien recibe',
            validator: _requiredValidator,
          ),
          _textField(
            _identification,
            'Identificación',
            maxLength: 30,
            validator: _requiredValidator,
          ),
          _textField(
            _institution,
            'Institución',
            validator: _requiredValidator,
          ),
          _textField(_observation, 'Observación', maxLength: 2000, maxLines: 3),
          Card(
            child: ListTile(
              leading: const Icon(Icons.schedule_outlined),
              title: const Text('Fecha y hora de entrega'),
              subtitle: Text(_dateTimeLabel(_date)),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'El PDF incluirá las donaciones agrupadas por clasificación, '
                'con una fila independiente por donación.',
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            icon: _submitting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline),
            label: Text(_submitting ? 'Guardando…' : 'Guardar entrega'),
          ),
        ],
      ),
    ),
  );
}
