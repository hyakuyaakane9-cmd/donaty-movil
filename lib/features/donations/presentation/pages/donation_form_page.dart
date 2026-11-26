// PANTALLA: Formulario de donación.
// FUNCIÓN: Registrar o editar una donación para la campaña y categoría elegidas.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/utils/validators.dart';
import 'package:donaty_movil/core/utils/form_validation.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/widgets/local_image_picker_field.dart';
import 'package:donaty_movil/core/widgets/location_map_picker.dart';
import 'package:donaty_movil/core/utils/collector_location_access.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_image_analysis.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_category_usecase.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_default_fields.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_usecases.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donation_categories_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/utils/donation_quantity_validation.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/profile/domain/entities/profile.dart';
import 'package:donaty_movil/features/profile/domain/usecases/profile_usecases.dart';
import 'package:donaty_movil/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:donaty_movil/features/profile/presentation/pages/settings_page.dart';

class _DonationRegistrationAssignment {
  final String campaignId;
  final String pointId;
  final String pointName;
  final String buildingId;
  final String buildingName;
  final String building;
  final String floor;
  final String classroom;

  const _DonationRegistrationAssignment({
    required this.campaignId,
    required this.pointId,
    required this.pointName,
    required this.buildingId,
    required this.buildingName,
    required this.building,
    required this.floor,
    required this.classroom,
  });

  factory _DonationRegistrationAssignment.fromJson(Map<String, dynamic> json) {
    String read(String key) => json[key]?.toString().trim() ?? '';
    return _DonationRegistrationAssignment(
      campaignId: read('campanaId'),
      pointId: read('puntoRecoleccionId'),
      pointName: read('puntoNombre'),
      buildingId: read('edificioId'),
      buildingName: read('nombreEdificio'),
      building: read('edificio'),
      floor: read('piso'),
      classroom: read('aula'),
    );
  }

  String get label => [
    if (pointName.isNotEmpty) pointName,
    if (buildingId.isNotEmpty) 'Edificio $buildingId',
    if (buildingName.isNotEmpty) buildingName,
    if (buildingId.isEmpty && buildingName.isEmpty && building.isNotEmpty)
      building,
    if (floor.isNotEmpty) 'Piso $floor',
    if (classroom.isNotEmpty) 'Aula $classroom',
  ].where((part) => part.trim().isNotEmpty).join(' • ');
}

class DonationFormPage extends StatefulWidget {
  final String? campaignId;
  final String campaignName;
  final DonationCategory? initialCategory;
  final String role;
  final Donation? donation;
  final String? initialAddress;
  final String? initialPhone;

  const DonationFormPage({
    super.key,
    this.campaignId,
    this.campaignName = '',
    this.initialCategory,
    this.role = AppRoles.donante,
    this.donation,
    this.initialAddress,
    this.initialPhone,
  });

  @override
  State<DonationFormPage> createState() => _DonationFormPageState();
}

class _DonationFormPageState extends State<DonationFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apellido = TextEditingController();
  final _donorPhone = TextEditingController();
  final _descripcion = TextEditingController();
  final _nombreBien = TextEditingController();
  final _quantity = TextEditingController();
  final _direccion = TextEditingController();
  final _telefono = TextEditingController();
  final Map<String, TextEditingController> _customTextControllers = {};
  final Map<String, dynamic> _customFieldValues = {};
  final GlobalKey<LocalImagePickerFieldState> _imagePickerKey =
      GlobalKey<LocalImagePickerFieldState>();
  final Set<String> _manuallyEditedFields = {};
  final Set<String> _aiSuggestedFields = {};
  final Set<String> _aiReviewFields = {};
  bool _saving = false;
  bool _analyzing = false;
  bool _selectingAnalysisImage = false;
  bool _checkingCategory = false;
  bool _nombreBienEdited = false;
  bool _descripcionEdited = false;
  bool _cantidadEdited = false;
  int _analysisRequestId = 0;
  final Set<int> _analyzedImageSignatures = {};
  String? _imagePath;
  bool _categorySelectionRestored = false;
  bool _loadingDonorProfile = false;
  DonationCategory? _selectedCategory;
  DonationSubcategory? _selectedSubcategory;
  LocationSelection? _collectorLocationSelection;
  List<_DonationRegistrationAssignment> _collectorAssignments = const [];
  String? _selectedPointId;
  String? _collectorAssignmentError;
  bool _loadingCollectorAssignments = false;
  Profile? _donorProfile;
  String? _donorProfileError;
  late final DonationCategoriesBloc _categoriesBloc;

  bool get _busy => _saving || _analyzing || _checkingCategory;
  bool get _isCollector =>
      AppRoles.normalize(widget.role) == AppRoles.recolector;
  bool get _isDonor => AppRoles.normalize(widget.role) == AppRoles.donante;
  bool get _canRegister =>
      _isCollector || AppRoles.normalize(widget.role) == AppRoles.donante;
  String? get _selectedImagePath =>
      _imagePickerKey.currentState?.selectedImage?.path ?? _imagePath;

  String get _campaignLabel {
    final name = widget.campaignName.trim();
    if (name.isNotEmpty) return name;
    final existingName = widget.donation?.campanaNombre.trim() ?? '';
    if (existingName.isNotEmpty) return existingName;
    final id = (widget.campaignId ?? widget.donation?.campanaId ?? '').trim();
    if (id.isNotEmpty) return 'Campaña asignada ($id)';
    return 'Campaña no identificada';
  }

  @override
  void initState() {
    super.initState();
    final donation = widget.donation;
    _categoriesBloc = sl<DonationCategoriesBloc>()
      ..add(
        DonationCategoriesRequested(
          campaignId: widget.campaignId ?? donation?.campanaId,
        ),
      );
    _selectedCategory = widget.initialCategory;
    _descripcion.text = donation?.descripcion ?? '';
    _nombreBien.text = donation?.nombreBien ?? '';
    _quantity.text = donation?.cantidad?.toString() ?? '';
    _direccion.text = donation?.direccionEntrega ?? widget.initialAddress ?? '';
    _telefono.text = donation?.telefonoContacto ?? widget.initialPhone ?? '';
    if (_isDonor) _loadDonorProfile();
    if (_isCollector) unawaited(_loadCollectorAssignments());
  }

  @override
  void dispose() {
    _nombre.dispose();
    _apellido.dispose();
    _donorPhone.dispose();
    _descripcion.dispose();
    _nombreBien.dispose();
    _quantity.dispose();
    _direccion.dispose();
    _telefono.dispose();
    for (final controller in _customTextControllers.values) {
      controller.dispose();
    }
    _categoriesBloc.close();
    super.dispose();
  }

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? 'Este campo es obligatorio'
      : null;

  Future<void> _loadCollectorAssignments() async {
    final campaignId = (widget.campaignId ?? widget.donation?.campanaId ?? '')
        .trim();
    if (campaignId.isEmpty) {
      setState(() {
        _collectorAssignments = const [];
        _selectedPointId = null;
        _collectorAssignmentError =
            'No se identificó la campaña para consultar el punto asignado.';
      });
      return;
    }

    setState(() {
      _loadingCollectorAssignments = true;
      _collectorAssignmentError = null;
    });
    try {
      final response = await sl<DioClient>().dio.get(
        '/api/recolector/asignaciones-vigentes',
      );
      final body = response.data;
      final items = body is Map ? body['items'] : null;
      if (items is! List) {
        throw const FormatException(
          'El servidor devolvió una respuesta de asignaciones no válida.',
        );
      }

      final assignments = <_DonationRegistrationAssignment>[];
      final seenPointIds = <String>{};
      for (final item in items.whereType<Map>()) {
        final assignment = _DonationRegistrationAssignment.fromJson(
          Map<String, dynamic>.from(item),
        );
        if (assignment.campaignId != campaignId ||
            assignment.pointId.isEmpty ||
            !seenPointIds.add(assignment.pointId)) {
          continue;
        }
        assignments.add(assignment);
      }

      if (!mounted) return;
      setState(() {
        _collectorAssignments = assignments;
        _selectedPointId = assignments.length == 1
            ? assignments.single.pointId
            : null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _collectorAssignments = const [];
        _selectedPointId = null;
        _collectorAssignmentError =
            'No se pudieron cargar los puntos asignados: $error';
      });
    } finally {
      if (mounted) setState(() => _loadingCollectorAssignments = false);
    }
  }

  String? _validateQuantity(String? value) {
    return validateDonationQuantity(
      value,
      maximum: _selectedCategory?.maxUnitsPerDonation,
    );
  }

  String? _quantityHelperText() {
    final maximum = _selectedCategory?.maxUnitsPerDonation;
    if (maximum == null) return null;
    final quantity = int.tryParse(_quantity.text.trim()) ?? 0;
    final remaining = (maximum - quantity).clamp(0, maximum);
    if (remaining == 0) {
      return 'Máximo alcanzado: $maximum unidades. Para registrar el '
          'excedente, crea una nueva donación.';
    }
    return 'Puedes registrar hasta $remaining unidades más en esta donación '
        '(máximo $maximum).';
  }

  Future<void> _analyzeDonationImage() async {
    if (_analyzing || _selectingAnalysisImage) return;
    var requestId = _analysisRequestId;

    try {
      final selectedImage = _imagePickerKey.currentState?.selectedImage;
      var imagePath = _selectedImagePath;
      if (imagePath == null ||
          imagePath.isEmpty ||
          !await File(imagePath).exists()) {
        if (!mounted) return;
        if (selectedImage != null) {
          AppDialog.info(
            context,
            'No se puede acceder a la imagen seleccionada. Elige otra imagen para continuar.',
          );
          return;
        }
        if (_imagePath != null) {
          setState(() => _imagePath = null);
        }
        _selectingAnalysisImage = true;
        imagePath =
            (await _imagePickerKey.currentState?.pickFromGallery())?.path;
        _selectingAnalysisImage = false;
        if (!mounted || imagePath == null || imagePath.isEmpty) return;
      }

      requestId = ++_analysisRequestId;
      final extension = imagePath.split('.').last.toLowerCase();
      if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
        AppDialog.info(context, 'La imagen debe ser JPG, PNG o WebP.');
        return;
      }
      final imageSize = await File(imagePath).length();
      if (!mounted) return;
      if (imageSize > 5 * 1024 * 1024) {
        AppDialog.info(context, 'La foto no debe superar los 5 MB.');
        return;
      }
      final imageBytes = await File(imagePath).readAsBytes();
      final imageSignature = Object.hashAll(imageBytes);
      if (_analyzedImageSignatures.contains(imageSignature)) {
        AppDialog.info(
          context,
          'El autorrellenado se puede usar una vez por imagen. '
          'Elige otra imagen para volver a analizar.',
        );
        return;
      }

      final campaignId = (widget.campaignId ?? widget.donation?.campanaId ?? '')
          .trim();
      final categoryId = _selectedCategory?.id.trim() ?? '';
      if (campaignId.isEmpty || categoryId.isEmpty) {
        AppDialog.info(
          context,
          campaignId.isEmpty
              ? 'Selecciona una campaña activa antes de analizar.'
              : 'Selecciona una categoría antes de analizar.',
        );
        return;
      }
      setState(() => _analyzing = true);
      final DonationImageAnalysis analysis =
          await sl<AnalyzeDonationImageUseCase>()(
            imagePath: imagePath,
            campaignId: campaignId,
            categoryId: categoryId,
          );
      _analyzedImageSignatures.add(imageSignature);
      if (!mounted ||
          requestId != _analysisRequestId ||
          imagePath != _imagePath) {
        return;
      }
      final shouldApply = await _confirmAnalysis(
        confidence: analysis.confidence,
        requiresReview: analysis.requiresReview,
      );
      if (!mounted ||
          requestId != _analysisRequestId ||
          imagePath != _imagePath ||
          shouldApply != true) {
        return;
      }
      _applyAnalysisSuggestions(
        analysis.suggestions,
        reviewFields: analysis.fieldsRequiringReview,
        notIdentifiedFields: analysis.fieldsNotIdentified,
      );
      AppDialog.message(
        context,
        analysis.requiresReview
            ? 'Revisa y edita las sugerencias antes de confirmar.'
            : 'Sugerencias agregadas. Puedes editarlas antes de guardar.',
      );
    } catch (error) {
      if (!mounted || requestId != _analysisRequestId) return;
      AppDialog.error(
        context,
        error.toString().replaceFirst('Failure: ', ''),
        title: 'No se pudo analizar la foto',
      );
    } finally {
      _selectingAnalysisImage = false;
      if (mounted && requestId == _analysisRequestId) {
        setState(() => _analyzing = false);
      }
    }
  }

  Future<bool?> _confirmAnalysis({
    required Map<String, dynamic> confidence,
    required bool requiresReview,
  }) {
    final confidenceText = confidence.isEmpty
        ? ''
        : '\nConfianza: ${confidence.values.whereType<num>().map((value) => '${(value * 100).round()}%').join(', ')}';
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Resultado del análisis'),
        content: Text(
          'El análisis requiere revisión manual. '
          'Las sugerencias se cargarán en campos editables. '
          'No se creará la donación hasta que confirmes el formulario.'
          '$confidenceText',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Aplicar sugerencias'),
          ),
        ],
      ),
    );
  }

  List<DonationCategoryField> _fieldsForSelectedCategory() {
    return _selectedCategory?.fields.where((field) => field.active).toList() ??
        const [];
  }

  String _normalized(String value) => value
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');

  bool _isOtherValue(dynamic value) {
    final normalized = _normalized(value?.toString() ?? '');
    return normalized == 'otro' ||
        normalized == 'otros' ||
        normalized == 'otra' ||
        normalized == 'otras' ||
        normalized == 'other' ||
        normalized == 'others';
  }

  bool _isConditionalSpecificationField(DonationCategoryField field) {
    final key = _normalized(field.key);
    final label = _normalized(field.label);
    return key.contains('otro') ||
        key.contains('otra') ||
        label.contains('especifica');
  }

  bool _shouldShowCategoryField(DonationCategoryField field) {
    if (!_isConditionalSpecificationField(field)) return true;
    final key = _normalized(field.key);
    if (key.contains('talla')) {
      return _isOtherValue(_customFieldValues['talla']);
    }
    if (key.contains('unidad')) {
      return _isOtherValue(_customFieldValues['unidad_medida']);
    }
    if (key.contains('alimento')) {
      return _isOtherValue(_customFieldValues['tipo_alimento']);
    }
    if (key.contains('juguete')) {
      return _isOtherValue(_customFieldValues['tipo_juguete']);
    }
    if (key.contains('prenda')) {
      return _isOtherValue(_customFieldValues['tipo_prenda']);
    }
    return false;
  }

  void _clearOtherValueIfNeeded(DonationCategoryField field, dynamic value) {
    if (_isOtherValue(value)) return;
    final prefix = _normalized(field.key);
    final keys = _customFieldValues.keys
        .where((key) => _normalized(key).startsWith('${prefix}_'))
        .toList();
    for (final key in keys) {
      _customFieldValues.remove(key);
      _customTextControllers[key]?.clear();
    }
  }

  dynamic _validatedAnalysisValue(DonationCategoryField field, dynamic value) {
    if (value == null) return null;
    switch (field.type) {
      case DonationCategoryFieldType.dropdown:
        final candidate = value.toString().trim();
        return field.options
            .where(
              (option) =>
                  option.value == candidate ||
                  _normalized(option.value) == _normalized(candidate) ||
                  _normalized(option.label) == _normalized(candidate),
            )
            .map((option) => option.value)
            .cast<String?>()
            .firstWhere((value) => value != null, orElse: () => null);
      case DonationCategoryFieldType.unit:
        if (field.options.isNotEmpty) {
          final candidate = value.toString().trim();
          return field.options
              .where(
                (option) =>
                    option.value == candidate ||
                    _normalized(option.value) == _normalized(candidate) ||
                    _normalized(option.label) == _normalized(candidate),
              )
              .map((option) => option.value)
              .cast<String?>()
              .firstWhere((value) => value != null, orElse: () => null);
        }
        final unitValue = value is num ? value : num.tryParse(value.toString());
        return unitValue == null ? null : _withinFieldLimits(field, unitValue);
      case DonationCategoryFieldType.multiSelect:
        if (value is! List) return null;
        final values = <String>[];
        for (final item in value) {
          final normalized = _validatedAnalysisValue(
            DonationCategoryField(
              key: field.key,
              label: field.label,
              type: DonationCategoryFieldType.dropdown,
              options: field.options,
            ),
            item,
          );
          if (normalized is String) values.add(normalized);
        }
        return values.isEmpty ? null : values.toSet().toList();
      case DonationCategoryFieldType.integer:
        final number = value is num ? value : num.tryParse(value.toString());
        return number != null && number % 1 == 0
            ? _withinFieldLimits(field, number.toInt())
            : null;
      case DonationCategoryFieldType.decimal:
        final number = value is num ? value : num.tryParse(value.toString());
        return number == null ? null : _withinFieldLimits(field, number);
      case DonationCategoryFieldType.yesNo:
        return value is bool ? value : null;
      case DonationCategoryFieldType.date:
        return DateTime.tryParse(value.toString()) == null
            ? null
            : value.toString();
      case DonationCategoryFieldType.shortText:
      case DonationCategoryFieldType.longText:
        final text = value.toString().trim();
        return text.isEmpty ? null : text;
    }
  }

  dynamic _withinFieldLimits(DonationCategoryField field, num value) {
    if (field.minimum != null && value < field.minimum!) return null;
    if (field.maximum != null && value > field.maximum!) return null;
    return value;
  }

  void _applyAnalysisSuggestions(
    Map<String, dynamic> suggestions, {
    required List<String> reviewFields,
    required List<String> notIdentifiedFields,
  }) {
    final previousAiSuggestedFields = Set<String>.of(_aiSuggestedFields);
    final name = suggestions['nombreBien'];
    final description = suggestions['descripcion'];
    final quantity = suggestions['cantidad'];
    final validName = name is String && name.trim().isNotEmpty
        ? name.trim()
        : null;
    final validDescription =
        description is String && description.trim().isNotEmpty
        ? description.trim()
        : null;
    final parsedQuantity = quantity is num
        ? (quantity % 1 == 0 ? quantity.toInt() : null)
        : int.tryParse(quantity?.toString().trim() ?? '');
    final validQuantity =
        parsedQuantity != null &&
            validateDonationQuantity(
                  parsedQuantity.toString(),
                  maximum: _selectedCategory?.maxUnitsPerDonation,
                ) ==
                null
        ? parsedQuantity
        : null;
    final rawFields = suggestions['campos'];
    final fieldSuggestions = rawFields is Map
        ? Map<String, dynamic>.from(rawFields)
        : const <String, dynamic>{};
    final appliedFieldKeys = <String>[];
    final selectedFieldsByKey = {
      for (final field in _fieldsForSelectedCategory()) field.key: field,
    };
    var appliedName = false;
    var appliedDescription = false;
    var appliedQuantity = false;

    setState(() {
      if ((_nombreBien.text.trim().isEmpty ||
              (!_nombreBienEdited &&
                  previousAiSuggestedFields.contains('nombreBien'))) &&
          validName != null) {
        _nombreBien.text = validName;
        _nombreBienEdited = false;
        appliedName = true;
      }
      if ((_descripcion.text.trim().isEmpty ||
              (!_descripcionEdited &&
                  previousAiSuggestedFields.contains('descripcion'))) &&
          validDescription != null) {
        _descripcion.text = validDescription;
        _descripcionEdited = false;
        appliedDescription = true;
      }
      if ((_quantity.text.trim().isEmpty ||
              (!_cantidadEdited &&
                  previousAiSuggestedFields.contains('cantidad'))) &&
          validQuantity != null) {
        _quantity.text = validQuantity.toString();
        _cantidadEdited = false;
        _manuallyEditedFields.remove('cantidad');
        appliedQuantity = true;
      }
      for (final entry in fieldSuggestions.entries) {
        final field = selectedFieldsByKey[entry.key];
        if (field == null ||
            (field.type == DonationCategoryFieldType.unit &&
                field.options.isNotEmpty) ||
            !{
              DonationCategoryFieldType.shortText,
              DonationCategoryFieldType.longText,
              DonationCategoryFieldType.integer,
              DonationCategoryFieldType.decimal,
              DonationCategoryFieldType.unit,
            }.contains(field.type)) {
          continue;
        }
        final currentValue =
            _customFieldValues[field.key] ??
            _customTextControllers[field.key]?.text;
        if (currentValue != null &&
            currentValue.toString().trim().isNotEmpty &&
            (_manuallyEditedFields.contains(field.key) ||
                !previousAiSuggestedFields.contains(field.key))) {
          continue;
        }
        final normalizedValue = _validatedAnalysisValue(field, entry.value);
        if (normalizedValue == null) continue;
        _customFieldValues[field.key] = normalizedValue;
        if (field.type == DonationCategoryFieldType.shortText ||
            field.type == DonationCategoryFieldType.longText) {
          final controller = _customTextControllers[field.key];
          if (controller != null) {
            controller.value = TextEditingValue(
              text: normalizedValue.toString(),
              selection: TextSelection.collapsed(
                offset: normalizedValue.toString().length,
              ),
            );
          }
        }

        _manuallyEditedFields.remove(field.key);
        appliedFieldKeys.add(field.key);
      }
      _aiSuggestedFields
        ..clear()
        ..addAll(
          previousAiSuggestedFields.where(
            (field) =>
                !_manuallyEditedFields.contains(field) &&
                (field != 'nombreBien' || !_nombreBienEdited) &&
                (field != 'descripcion' || !_descripcionEdited) &&
                (field != 'cantidad' || !_cantidadEdited),
          ),
        )
        ..addAll([
          if (appliedName) 'nombreBien',
          if (appliedDescription) 'descripcion',
          if (appliedQuantity) 'cantidad',
          ...appliedFieldKeys,
        ]);
      _aiReviewFields
        ..clear()
        ..addAll(
          reviewFields.where(
            (field) =>
                field == 'nombreBien' ||
                field == 'descripcion' ||
                (field == 'cantidad' && appliedQuantity),
          ),
        )
        ..addAll(
          notIdentifiedFields.where(
            (field) =>
                field == 'nombreBien' ||
                field == 'descripcion' ||
                (field == 'cantidad' && appliedQuantity),
          ),
        );
      _aiReviewFields.addAll(reviewFields.where(appliedFieldKeys.contains));
    });
  }

  String? _externalName(String? value, String label) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Ingresa $label';
    if (trimmed.length > 40) return 'Máximo 40 caracteres';
    if (!RegExp(
      r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+(?:[ '\-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$",
    ).hasMatch(trimmed)) {
      return 'Usa solo letras, espacios, apóstrofes o guiones';
    }
    return null;
  }

  Future<void> _selectLocation(
    TextEditingController controller, {
    bool collectorLocation = false,
  }) async {
    FocusScope.of(context).unfocus();
    if (collectorLocation) {
      final selection = await showDialog<LocationSelection>(
        context: context,
        builder: (_) => const LocationMapPicker(collectorMode: true),
      );
      if (!mounted || selection == null) return;
      setState(() {
        controller.text = selection.address;
        _collectorLocationSelection = selection;
      });
    } else {
      final address = await showDialog<String>(
        context: context,
        builder: (_) => const LocationMapPicker(),
      );
      if (!mounted || address == null) return;
      setState(() => controller.text = address);
    }
  }

  Widget _confirmedCollectorLocationMap(LocationSelection selection) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 220,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: selection.coordinates,
            initialZoom: 16,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.donaty_movil',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: selection.coordinates,
                  width: 44,
                  height: 52,
                  child: const Icon(
                    Icons.location_pin,
                    color: CampaignColors.primary,
                    size: 44,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadDonorProfile() async {
    setState(() {
      _loadingDonorProfile = true;
      _donorProfileError = null;
    });
    try {
      final profile = await sl<GetProfileUseCase>()(widget.role);
      if (!mounted) return;
      setState(() {
        _donorProfile = profile;
        _loadingDonorProfile = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _donorProfileError = 'No se pudo cargar tu perfil.';
        _loadingDonorProfile = false;
      });
    }
  }

  Future<void> _openDonorProfile() async {
    final profile = _donorProfile;
    final user = User(
      id: profile?.id ?? '',
      name: profile?.fullName ?? '',
      email: profile?.email ?? '',
      role: widget.role,
    );
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) =>
              sl<ProfileBloc>()..add(ProfileLoadRequested(role: widget.role)),
          child: SettingsPage(user: user),
        ),
      ),
    );
    if (mounted) await _loadDonorProfile();
  }

  String? _validateDonorProfile() {
    final profile = _donorProfile;
    if (profile == null) {
      return _donorProfileError ??
          'Espera a que se cargue tu información de contacto.';
    }
    if (profile.telefono.trim().isEmpty) {
      return 'Completa tu teléfono en el perfil para registrar la donación.';
    }
    return null;
  }

  Widget _buildDonorContactSection() {
    final profile = _donorProfile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Información de contacto',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: CampaignColors.primaryDark,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: _loadingDonorProfile
                ? const Center(child: CircularProgressIndicator())
                : _donorProfileError != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_donorProfileError!),
                      TextButton.icon(
                        onPressed: _loadDonorProfile,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile?.fullName.isNotEmpty == true
                            ? profile!.fullName
                            : 'Nombre no disponible en el perfil',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      if (profile?.telefono.trim().isNotEmpty == true)
                        Text('Teléfono: ${profile!.telefono}')
                      else ...[
                        const Text(
                          'Agrega un teléfono en tu perfil para registrar la donación.',
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _openDonorProfile,
                            icon: const Icon(Icons.person_outline),
                            label: const Text('Completar perfil'),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 8),
        const Card(
          child: ListTile(
            leading: Icon(Icons.auto_awesome_outlined),
            title: Text('Asignación automática'),
            subtitle: Text(
              'El sistema asignará automáticamente el punto de recolección y '
              'un recolector después de registrar la donación.',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCollectorPointField() {
    if (_loadingCollectorAssignments) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final error = _collectorAssignmentError;
    if (error != null || _collectorAssignments.isEmpty) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.location_off_outlined),
          title: Text(
            error ?? 'No hay punto de recolección asignado a esta campaña.',
          ),
          trailing: IconButton(
            tooltip: 'Volver a consultar',
            onPressed: _loadCollectorAssignments,
            icon: const Icon(Icons.refresh),
          ),
        ),
      );
    }

    if (_collectorAssignments.length == 1) {
      final assignment = _collectorAssignments.single;
      return Card(
        child: ListTile(
          leading: const Icon(Icons.place_outlined),
          title: const Text('Punto de recolección asignado'),
          subtitle: Text(assignment.label),
        ),
      );
    }

    return DropdownButtonFormField<String>(
      initialValue: _selectedPointId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Punto de recolección *',
        prefixIcon: Icon(Icons.place_outlined),
        border: OutlineInputBorder(),
      ),
      items: _collectorAssignments
          .map(
            (assignment) => DropdownMenuItem(
              value: assignment.pointId,
              child: Text(assignment.label, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: _busy
          ? null
          : (pointId) => setState(() => _selectedPointId = pointId),
      validator: (value) => value == null || value.isEmpty
          ? 'Selecciona el punto de recolección'
          : null,
    );
  }

  bool _sameCategoryFieldConfiguration(
    List<DonationCategoryField> first,
    List<DonationCategoryField> second,
  ) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }

  bool _sameCategoryFieldValueContract(
    DonationCategoryField first,
    DonationCategoryField second,
  ) {
    if (first.type != second.type ||
        first.minimum != second.minimum ||
        first.maximum != second.maximum ||
        first.unit != second.unit ||
        first.options.length != second.options.length) {
      return false;
    }
    for (var index = 0; index < first.options.length; index++) {
      if (first.options[index] != second.options[index]) return false;
    }
    return true;
  }

  DonationSubcategory? _currentSubcategory(DonationCategory category) {
    final selected = _selectedSubcategory;
    if (selected == null) return null;
    for (final subcategory in category.subcategories) {
      if (selected.id.isNotEmpty && subcategory.id == selected.id) {
        return subcategory;
      }
      if (selected.name == subcategory.name) return subcategory;
    }
    return null;
  }

  Future<bool> _refreshCategoryConfiguration() async {
    final selected = _selectedCategory;
    final campaignId = (widget.campaignId ?? widget.donation?.campanaId ?? '')
        .trim();
    if (selected == null || campaignId.isEmpty) return false;

    try {
      final categories = await sl<GetCampaignDonationCategoriesUseCase>()(
        campaignId,
      );
      if (!mounted) return false;
      DonationCategory? refreshed;
      for (final category in categories) {
        if (category.id == selected.id && category.active) {
          refreshed = category;
          break;
        }
      }
      if (refreshed == null) {
        await AppDialog.info(
          context,
          'La categoría seleccionada ya no está activa en esta campaña. '
          'Regresa y elige una categoría disponible.',
          title: 'Categoría actualizada',
        );
        return false;
      }

      final fieldsChanged = !_sameCategoryFieldConfiguration(
        selected.fields,
        refreshed.fields,
      );
      if (fieldsChanged) {
        final previousFields = {
          for (final field in selected.fields) field.key: field,
        };
        final retainedValues = <String, dynamic>{};
        for (final field in refreshed.fields) {
          final previous = previousFields[field.key];
          if (previous != null &&
              _sameCategoryFieldValueContract(previous, field) &&
              _customFieldValues.containsKey(field.key)) {
            retainedValues[field.key] = _customFieldValues[field.key];
          }
        }

        for (final controller in _customTextControllers.values) {
          controller.dispose();
        }
        _customTextControllers.clear();
        setState(() {
          _selectedCategory = refreshed;
          _selectedSubcategory = _currentSubcategory(refreshed!);
          _customFieldValues
            ..clear()
            ..addAll(retainedValues);
          _manuallyEditedFields.removeWhere(
            (key) => !retainedValues.containsKey(key),
          );
          _aiSuggestedFields.removeWhere(
            (key) => !retainedValues.containsKey(key),
          );
          _aiReviewFields.removeWhere(
            (key) => !retainedValues.containsKey(key),
          );
        });
        AppDialog.message(
          context,
          'El administrador actualizó las preguntas. Revisa el '
          'formulario actualizado antes de guardar.',
        );
        return false;
      }

      setState(() {
        _selectedCategory = refreshed;
        _selectedSubcategory = _currentSubcategory(refreshed!);
      });
      return true;
    } catch (error) {
      if (mounted) {
        await AppDialog.error(
          context,
          error.toString().replaceFirst('Failure: ', ''),
          title: 'No se pudo actualizar la categoría',
        );
      }
      return false;
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_busy) return;
    if (widget.donation == null && !_canRegister) {
      AppDialog.info(
        context,
        'Solo el donante o el recolector pueden registrar donaciones.',
        title: 'Acceso no permitido',
      );
      return;
    }
    if (widget.donation == null &&
        _isCollector &&
        !await ensureCollectorLocationReady(context)) {
      return;
    }
    if (widget.donation == null &&
        _isCollector &&
        _collectorLocationSelection?.source !=
            LocationSelectionSource.realGps) {
      await AppDialog.info(
        context,
        'Obtén y confirma la ubicación actual por GPS antes de registrar la donación.',
        title: 'Ubicación GPS requerida',
      );
      return;
    }
    if (!mounted) return;
    final selectedImagePath = _selectedImagePath;
    if (widget.donation == null &&
        (selectedImagePath == null || selectedImagePath.isEmpty)) {
      await AppDialog.info(
        context,
        'Selecciona una foto del bien donado antes de continuar.',
        title: 'Foto requerida',
      );
      return;
    }
    if (_selectedCategory == null || _selectedCategory!.id.trim().isEmpty) {
      AppDialog.info(
        context,
        'La categoría seleccionada no está disponible. Regresa y elige una categoría.',
        title: 'Categoría requerida',
      );
      return;
    }
    if (_nombreBien.text.trim().isEmpty) {
      AppDialog.info(context, 'Indica el nombre del bien donado.');
      return;
    }
    final campaignId = widget.campaignId ?? widget.donation?.campanaId ?? '';
    if (campaignId.isEmpty) {
      AppDialog.info(
        context,
        'Abre primero una campaña y elige “Agregar donación”.',
        title: 'Selecciona una campaña',
      );
      return;
    }
    if (_isCollector) {
      if (_loadingCollectorAssignments) {
        AppDialog.info(
          context,
          'Espera a que se cargue el punto de recolección asignado.',
        );
        return;
      }
      if (_collectorAssignmentError != null) {
        AppDialog.info(context, _collectorAssignmentError!);
        return;
      }
      if (_collectorAssignments.isEmpty) {
        AppDialog.info(
          context,
          'No hay un punto de recolección asignado a esta campaña.',
        );
        return;
      }
      if (_collectorAssignments.length > 1 &&
          (_selectedPointId == null || _selectedPointId!.isEmpty)) {
        AppDialog.info(context, 'Selecciona el punto de recolección asignado.');
        return;
      }
    }
    setState(() => _checkingCategory = true);
    var categoryIsCurrent = false;
    try {
      categoryIsCurrent = await _refreshCategoryConfiguration();
    } finally {
      if (mounted) setState(() => _checkingCategory = false);
    }
    if (!mounted || !categoryIsCurrent) return;
    final category = _selectedCategory;
    if (category == null ||
        !await validateFormWithInfo(context, _formKey) ||
        !mounted) {
      return;
    }
    if (_isDonor) {
      final profileError = _validateDonorProfile();
      if (profileError != null) {
        AppDialog.info(context, profileError, title: 'Completa tu perfil');
        return;
      }
    }

    final donationInput = DonationInput(
      campanaId: campaignId,
      categoriaId: category.id,
      categoria: category.name,
      subcategoria: _selectedSubcategory?.name ?? '',
      subcategoriaId: _selectedSubcategory?.id ?? '',
      descripcion: _descripcion.text.trim(),
      nombreBien: _nombreBien.text.trim(),
      imagePath: selectedImagePath,
      cantidad: int.parse(_quantity.text.trim()),
      direccionEntrega: '',
      telefonoContacto: _isDonor
          ? ''
          : Validators.normalizePhone(_telefono.text.trim()),
      customFields: _customFieldsForSelectedCategory(),
      telefonoDesdePerfil: _isDonor,
      omitirDireccionEntrega: _isCollector,
      puntoRecoleccionId: _isCollector ? _selectedPointId : null,
      locationLatitude: _isCollector
          ? _collectorLocationSelection?.coordinates.latitude
          : null,
      locationLongitude: _isCollector
          ? _collectorLocationSelection?.coordinates.longitude
          : null,
      locationSource: _isCollector
          ? switch (_collectorLocationSelection?.source) {
              LocationSelectionSource.realGps => 'gps_real',
              LocationSelectionSource.simulated => 'simulated',
              LocationSelectionSource.map => 'map',
              null => null,
            }
          : null,
      collectionBuildingId: _collectorLocationSelection?.building?.number,
      collectionBuildingName: _collectorLocationSelection?.building?.name,
    );

    setState(() => _saving = true);
    try {
      final result = _isCollector
          ? await sl<RegisterExternalDonationUseCase>()(
              donor: ExternalDonorInput(
                nombre: _nombre.text.trim(),
                apellido: _apellido.text.trim(),
                telefono: Validators.normalizePhone(_donorPhone.text.trim()),
              ),
              donation: donationInput,
            )
          : await sl<SaveDonationUseCase>()(widget.donation?.id, donationInput);

      if (!mounted) return;
      await AppDialog.success(
        context,
        _successMessage(result),
        title: 'Donación registrada',
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Failure: ', '');
      final isInactiveField = message.contains(
        'no está activo en la categoría',
      );
      AppDialog.error(
        context,
        isInactiveField
            ? 'La categoría cambió mientras llenabas el formulario. La '
                  'donación no se guardó. Vuelve a abrir la categoría y revisa '
                  'sus preguntas activas antes de intentarlo otra vez.'
            : message,
        title: 'No se pudo registrar la donación',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _successMessage(DonationActionResult result) {
    final donation = result.donation;
    if (donation == null) return result.message;

    final assignment = <String>[
      if (donation.puntoRecoleccionNombre.isNotEmpty)
        'Punto: ${donation.puntoRecoleccionNombre}',
      if (donation.puntoRecoleccionDireccion.isNotEmpty)
        'Dirección: ${donation.puntoRecoleccionDireccion}',
      if (donation.puntoRecoleccionReferencias.isNotEmpty)
        'Referencias: ${donation.puntoRecoleccionReferencias}',
      if (donation.puntoRecoleccionTelefono.isNotEmpty)
        'Contacto del punto: ${donation.puntoRecoleccionTelefono}',
      if (donation.recolectorNombre.isNotEmpty)
        'Recolector: ${donation.recolectorNombre}',
      if (donation.recolectorTelefono.isNotEmpty)
        'Teléfono del recolector: ${donation.recolectorTelefono}',
    ];
    if (assignment.isEmpty) {
      return '${result.message}\n\n'
          'La donación se registró. Los datos del punto de recolección y del '
          'recolector todavía no están disponibles; consulta Mis donaciones '
          'más tarde para verlos.';
    }
    return '${result.message}\n\n${assignment.join('\n')}';
  }

  void _restoreCategorySelection(List<DonationCategory> categories) {
    if (_categorySelectionRestored) return;
    _categorySelectionRestored = true;

    final donation = widget.donation;
    final categoryId =
        donation?.categoriaId.trim() ?? widget.initialCategory?.id.trim() ?? '';
    final categoryName = donation?.categoria.trim().toLowerCase() ?? '';
    final category = categories.cast<DonationCategory?>().firstWhere(
      (item) => categoryId.isNotEmpty
          ? item!.id == categoryId
          : categoryName.isNotEmpty &&
                item!.name.trim().toLowerCase() == categoryName,
      orElse: () => null,
    );
    if (category == null) {
      if (mounted) setState(() => _selectedCategory = null);
      return;
    }

    final subcategoryName = donation?.subcategoria.trim().toLowerCase() ?? '';
    final subcategory = category.subcategories
        .cast<DonationSubcategory?>()
        .firstWhere(
          (item) => item!.name.trim().toLowerCase() == subcategoryName,
          orElse: () => null,
        );
    final metadataFields = donation?.metadata['campos'];
    final savedFields = metadataFields is Map
        ? Map<String, dynamic>.from(metadataFields)
        : <String, dynamic>{};
    setState(() {
      _selectedCategory = category;
      _selectedSubcategory = subcategory;
      _manuallyEditedFields.clear();
      _aiSuggestedFields.clear();
      _aiReviewFields.clear();
      _customFieldValues
        ..clear()
        ..addEntries(
          category.fields
              .where((field) => savedFields.containsKey(field.key))
              .map((field) => MapEntry(field.key, savedFields[field.key])),
        );
      for (final controller in _customTextControllers.values) {
        controller.dispose();
      }
      _customTextControllers.clear();
    });
  }

  Map<String, dynamic> _customFieldsForSelectedCategory() {
    final fieldsByKey = {
      for (final field in _fieldsForSelectedCategory()) field.key: field,
    };
    return Map<String, dynamic>.fromEntries(
      _customFieldValues.entries
          .where((entry) {
            final value = entry.value;
            if (!fieldsByKey.containsKey(entry.key) || value == null) {
              return false;
            }
            if (value is String) return value.trim().isNotEmpty;
            if (value is List) return value.isNotEmpty;
            return true;
          })
          .map((entry) {
            final field = fieldsByKey[entry.key]!;
            if ({
                  DonationCategoryFieldType.integer,
                  DonationCategoryFieldType.decimal,
                }.contains(field.type) ||
                (field.type == DonationCategoryFieldType.unit &&
                    field.options.isEmpty)) {
              final number = entry.value is num
                  ? entry.value
                  : num.tryParse(entry.value.toString());
              if (number != null) return MapEntry(entry.key, number);
            }
            return entry;
          }),
    );
  }

  TextEditingController _customController(DonationCategoryField field) {
    return _customTextControllers.putIfAbsent(
      field.key,
      () => TextEditingController(
        text: _customFieldValues[field.key]?.toString() ?? '',
      ),
    );
  }

  String? _validateCategoryField(DonationCategoryField field, dynamic value) {
    final isRequired = field.required || widget.donation == null;
    final isEmpty =
        value == null ||
        (value is String && value.trim().isEmpty) ||
        (value is List && value.isEmpty);
    if (isEmpty) return isRequired ? 'Este campo es obligatorio' : null;

    switch (field.type) {
      case DonationCategoryFieldType.integer:
      case DonationCategoryFieldType.decimal:
        final number = value is num ? value : num.tryParse(value.toString());
        if (number == null ||
            (field.type == DonationCategoryFieldType.integer &&
                number % 1 != 0)) {
          return field.type == DonationCategoryFieldType.integer
              ? 'Ingresa un número entero válido'
              : 'Ingresa un número válido';
        }
        if (field.minimum != null && number < field.minimum!) {
          return 'El valor mínimo es ${field.minimum}';
        }
        if (field.maximum != null && number > field.maximum!) {
          return 'El valor máximo es ${field.maximum}';
        }
        break;
      case DonationCategoryFieldType.dropdown:
        if (field.options.isNotEmpty &&
            !field.options.any((option) => option.value == value)) {
          return 'Selecciona una opción válida';
        }
        break;
      case DonationCategoryFieldType.unit:
        if (field.options.isNotEmpty) {
          if (!field.options.any((option) => option.value == value)) {
            return 'Selecciona una opción válida';
          }
          break;
        }
        final number = value is num ? value : num.tryParse(value.toString());
        if (number == null) return 'Ingresa un número válido';
        if (field.minimum != null && number < field.minimum!) {
          return 'El valor mínimo es ${field.minimum}';
        }
        if (field.maximum != null && number > field.maximum!) {
          return 'El valor máximo es ${field.maximum}';
        }
        break;
      case DonationCategoryFieldType.multiSelect:
        final selected = value is List ? value : const [];
        if (selected.any(
          (item) => !field.options.any((option) => option.value == item),
        )) {
          return 'Selecciona opciones válidas';
        }
        break;
      case DonationCategoryFieldType.date:
        if (DateTime.tryParse(value.toString()) == null) {
          return 'Selecciona una fecha válida';
        }
        break;
      case DonationCategoryFieldType.shortText:
      case DonationCategoryFieldType.longText:
      case DonationCategoryFieldType.yesNo:
        break;
    }
    return null;
  }

  Widget _buildCategoryField(DonationCategoryField field) {
    if (!_shouldShowCategoryField(field)) return const SizedBox.shrink();
    final aiSuggested = _aiSuggestedFields.contains(field.key);
    final label =
        '${field.label}${field.required || widget.donation == null ? ' *' : ''}';
    final requiresReview = _aiReviewFields.contains(field.key);

    switch (field.type) {
      case DonationCategoryFieldType.dropdown:
        return _buildCategoryDropdown(
          field,
          label,
          aiSuggested,
          requiresReview,
        );
      case DonationCategoryFieldType.multiSelect:
        return _buildCategoryMultiSelect(
          field,
          label,
          aiSuggested,
          requiresReview,
        );
      case DonationCategoryFieldType.yesNo:
        return _buildCategoryYesNo(field, label, aiSuggested, requiresReview);
      case DonationCategoryFieldType.unit:
        if (field.options.isNotEmpty) {
          return _buildCategoryDropdown(
            field,
            label,
            aiSuggested,
            requiresReview,
          );
        }
        return _buildCategoryTextField(
          field,
          label,
          aiSuggested,
          requiresReview,
          isDecimal: true,
        );
      case DonationCategoryFieldType.integer:
        return _buildCategoryTextField(
          field,
          label,
          aiSuggested,
          requiresReview,
          isInteger: true,
        );
      case DonationCategoryFieldType.decimal:
        return _buildCategoryTextField(
          field,
          label,
          aiSuggested,
          requiresReview,
          isDecimal: true,
        );
      case DonationCategoryFieldType.date:
        return _buildCategoryDateField(
          field,
          label,
          aiSuggested,
          requiresReview,
        );
      case DonationCategoryFieldType.shortText:
        return _buildCategoryTextField(
          field,
          label,
          aiSuggested,
          requiresReview,
        );
      case DonationCategoryFieldType.longText:
        return _buildCategoryTextField(
          field,
          label,
          aiSuggested,
          requiresReview,
          isLongText: true,
        );
    }
  }

  Widget _buildCategoryDropdown(
    DonationCategoryField field,
    String label,
    bool aiSuggested,
    bool requiresReview,
  ) {
    final value = _customFieldValues[field.key];
    final selected =
        value is String && field.options.any((option) => option.value == value)
        ? value
        : null;
    return DropdownButtonFormField<String>(
      key: ValueKey('${field.key}:$selected'),
      initialValue: selected,
      isExpanded: true,
      decoration: _categoryFieldDecoration(
        label,
        aiSuggested: aiSuggested,
        requiresReview: requiresReview,
      ),
      items: [
        for (final option in field.options)
          DropdownMenuItem(value: option.value, child: Text(option.label)),
      ],
      validator: (selectedValue) =>
          _validateCategoryField(field, selectedValue),
      onChanged: _busy
          ? null
          : (selectedValue) {
              setState(() {
                _customFieldValues[field.key] = selectedValue;
                _manuallyEditedFields.add(field.key);
              });
              _clearOtherValueIfNeeded(field, selectedValue);
            },
    );
  }

  Widget _buildCategoryYesNo(
    DonationCategoryField field,
    String label,
    bool aiSuggested,
    bool requiresReview,
  ) {
    final value = _customFieldValues[field.key];
    return FormField<bool>(
      key: ValueKey(field.key),
      initialValue: value is bool ? value : null,
      validator: (selected) => _validateCategoryField(field, selected),
      builder: (formState) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          RadioListTile<bool>(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sí'),
            value: true,
            groupValue: formState.value,
            onChanged: _busy
                ? null
                : (selected) {
                    if (selected == null) return;
                    formState.didChange(selected);
                    setState(() {
                      _customFieldValues[field.key] = selected;
                      _manuallyEditedFields.add(field.key);
                    });
                  },
          ),
          RadioListTile<bool>(
            contentPadding: EdgeInsets.zero,
            title: const Text('No'),
            value: false,
            groupValue: formState.value,
            onChanged: _busy
                ? null
                : (selected) {
                    if (selected == null) return;
                    formState.didChange(selected);
                    setState(() {
                      _customFieldValues[field.key] = selected;
                      _manuallyEditedFields.add(field.key);
                    });
                  },
          ),
          if (aiSuggested)
            Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 4),
              child: _analysisSuffixIcon(
                suggested: true,
                requiresReview: requiresReview,
              ),
            ),
          if (formState.errorText != null)
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 4),
              child: Text(
                formState.errorText!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryMultiSelect(
    DonationCategoryField field,
    String label,
    bool aiSuggested,
    bool requiresReview,
  ) {
    final value = _customFieldValues[field.key];
    final selectedValues = value is List
        ? value.map((item) => item.toString()).toSet()
        : <String>{};
    return FormField<List<String>>(
      key: ValueKey(field.key),
      initialValue: selectedValues.toList(),
      validator: (selected) =>
          _validateCategoryField(field, selected ?? const <String>[]),
      builder: (formState) {
        final selected = (formState.value ?? const <String>[]).toSet();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (aiSuggested)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: _analysisSuffixIcon(
                  suggested: true,
                  requiresReview: requiresReview,
                ),
              ),
            const SizedBox(height: 4),
            for (final option in field.options)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(option.label),
                value: selected.contains(option.value),
                onChanged: _busy
                    ? null
                    : (checked) {
                        if (checked == null) return;
                        final updated = {...selected};
                        if (checked) {
                          updated.add(option.value);
                        } else {
                          updated.remove(option.value);
                        }
                        final values = updated.toList();
                        formState.didChange(values);
                        setState(() {
                          _customFieldValues[field.key] = values;
                          _manuallyEditedFields.add(field.key);
                        });
                      },
              ),
            if (formState.errorText != null)
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 4),
                child: Text(
                  formState.errorText!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCategoryDateField(
    DonationCategoryField field,
    String label,
    bool aiSuggested,
    bool requiresReview,
  ) {
    final controller = _customController(field);
    return TextFormField(
      controller: controller,
      readOnly: true,
      enabled: !_busy,
      decoration: _categoryFieldDecoration(
        label,
        aiSuggested: aiSuggested,
        requiresReview: requiresReview,
      ).copyWith(suffixIcon: const Icon(Icons.calendar_month_outlined)),
      validator: (date) => _validateCategoryField(field, date),
      onTap: () async {
        final now = DateTime.now();
        final current = DateTime.tryParse(controller.text);
        final selected = await showDatePicker(
          context: context,
          initialDate: current ?? now,
          firstDate: DateTime(1900),
          lastDate: DateTime(2100),
        );
        if (selected == null || !mounted) return;
        final month = selected.month.toString().padLeft(2, '0');
        final day = selected.day.toString().padLeft(2, '0');
        final isoDate = '${selected.year}-$month-$day';
        setState(() {
          controller.text = isoDate;
          _customFieldValues[field.key] = isoDate;
          _manuallyEditedFields.add(field.key);
        });
      },
    );
  }

  Widget _buildCategoryTextField(
    DonationCategoryField field,
    String label,
    bool aiSuggested,
    bool requiresReview, {
    bool isInteger = false,
    bool isDecimal = false,
    bool isLongText = false,
  }) {
    return _field(
      controller: _customController(field),
      label: label,
      icon: Icons.tune_outlined,
      keyboardType: isInteger
          ? TextInputType.number
          : isDecimal
          ? const TextInputType.numberWithOptions(decimal: true, signed: true)
          : TextInputType.text,
      maxLines: isLongText ? 4 : 1,
      suffixText: field.unit.isEmpty ? null : field.unit,
      suffixIcon: _analysisSuffixIcon(
        suggested: aiSuggested,
        requiresReview: requiresReview,
      ),
      validator: (raw) => _validateCategoryField(field, raw),
      onChanged: (raw) {
        _customFieldValues[field.key] = raw;
        _manuallyEditedFields.add(field.key);
      },
    );
  }

  Widget? _analysisSuffixIcon({
    required bool suggested,
    required bool requiresReview,
  }) {
    if (!suggested) return null;
    return Tooltip(
      message: requiresReview
          ? 'Sugerido por IA; requiere revisión'
          : 'Sugerido por IA',
      child: Icon(
        requiresReview
            ? Icons.warning_amber_outlined
            : Icons.auto_awesome_outlined,
        color: requiresReview
            ? Colors.orange.shade700
            : CampaignColors.primaryDark,
      ),
    );
  }

  InputDecoration _categoryFieldDecoration(
    String label, {
    bool aiSuggested = false,
    bool requiresReview = false,
  }) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: CampaignColors.surfaceContainer,
    suffixIcon: _analysisSuffixIcon(
      suggested: aiSuggested,
      requiresReview: requiresReview,
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: CampaignColors.border),
    ),
  );

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    bool readOnly = false,
    VoidCallback? onTap,
    VoidCallback? onLocationPressed,
    String? suffixText,
    Widget? suffixIcon,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_busy,
      readOnly: readOnly,
      onTap: onTap,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      inputFormatters: inputFormatters,
      textCapitalization: TextCapitalization.sentences,
      onChanged: onChanged,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: CampaignColors.muted, fontSize: 14),
        prefixIcon: Icon(icon, size: 20, color: CampaignColors.primaryDark),
        filled: true,
        fillColor: CampaignColors.surfaceContainer,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CampaignColors.border),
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
        suffixIcon:
            suffixIcon ??
            (onLocationPressed == null
                ? suffixText == null
                      ? null
                      : Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            suffixText,
                            style: const TextStyle(color: CampaignColors.muted),
                          ),
                        )
                : IconButton(
                    tooltip: 'Elegir en el mapa',
                    onPressed: _busy ? null : onLocationPressed,
                    icon: const Icon(Icons.my_location_outlined),
                  )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DonationCategoriesBloc>.value(
      value: _categoriesBloc,
      child: BlocListener<DonationCategoriesBloc, DonationCategoriesState>(
        listener: (context, state) {
          if (state is DonationCategoriesLoaded) {
            _restoreCategorySelection(state.categories);
          }
        },
        child: Scaffold(
          backgroundColor: CampaignColors.background,
          appBar: DonatyAppBar(
            title: widget.donation == null
                ? 'Nueva Donación'
                : 'Editar Donación',
            subtitle: 'Registro de aportes para campañas',
            centerTitle: false,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back,
                color: CampaignColors.primaryDark,
                size: 20,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _busy ? null : _analyzeDonationImage,
            icon: _analyzing
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.auto_awesome_outlined),
            label: Text(_analyzing ? 'Analizando...' : 'Autorrellenar'),
          ),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 104),
                children: [
                  // Tarjeta de Indicador de Paso e Información de Campaña
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: CampaignColors.border),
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
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: CampaignColors.surfaceContainer,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.inventory_2,
                                    size: 14,
                                    color: CampaignColors.primaryDark,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Paso 1 de 1: Datos del bien',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: CampaignColors.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF6FFBBE,
                                ).withOpacity(0.35),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Activa',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF005236),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(
                              Icons.campaign_outlined,
                              color: CampaignColors.primaryDark,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Campaña de la donación',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: CampaignColors.muted,
                                    ),
                                  ),
                                  Text(
                                    _campaignLabel,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: CampaignColors.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Completa la información para que un recolector politécnico gestione el acopio y trazabilidad de tus bienes.',
                          style: TextStyle(
                            fontSize: 12,
                            color: CampaignColors.muted,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_isCollector) ...[
                    _buildCollectorPointField(),
                    const SizedBox(height: 14),
                    const Text(
                      'Datos de la persona donante',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: CampaignColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      controller: _nombre,
                      label: 'Nombres *',
                      icon: Icons.person_outline,
                      maxLength: 40,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ '\-]"),
                        ),
                        LengthLimitingTextInputFormatter(40),
                      ],
                      validator: (value) => _externalName(value, 'el nombre'),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      controller: _apellido,
                      label: 'Apellidos *',
                      icon: Icons.badge_outlined,
                      maxLength: 40,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ '\-]"),
                        ),
                        LengthLimitingTextInputFormatter(40),
                      ],
                      validator: (value) => _externalName(value, 'el apellido'),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      controller: _donorPhone,
                      label: 'Teléfono de la persona donante *',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: 12),
                    const SizedBox(height: 16),
                  ],

                  // Contenedor principal de datos de la donación
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: CampaignColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_selectedCategory?.formTitle.trim().isNotEmpty ==
                            true)
                          Text(
                            _selectedCategory!.formTitle,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: CampaignColors.primaryDark,
                            ),
                          ),
                        if (_selectedCategory?.formDescription
                                .trim()
                                .isNotEmpty ==
                            true) ...[
                          const SizedBox(height: 6),
                          Text(
                            _selectedCategory!.formDescription,
                            style: const TextStyle(
                              color: CampaignColors.muted,
                              height: 1.4,
                            ),
                          ),
                        ],
                        if (_selectedCategory?.formTitle.trim().isNotEmpty ==
                                true ||
                            _selectedCategory?.formDescription
                                    .trim()
                                    .isNotEmpty ==
                                true)
                          const SizedBox(height: 12),
                        const Text(
                          'Datos de la donación',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: CampaignColors.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_selectedCategory != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _selectedCategory!.name,
                            style: const TextStyle(
                              fontSize: 20,
                              color: CampaignColors.primaryDark,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_selectedSubcategory != null)
                            Text(
                              'Subcategoría: ${_selectedSubcategory!.name}',
                              style: const TextStyle(
                                color: CampaignColors.muted,
                                fontSize: 12,
                              ),
                            ),
                        ],
                        const SizedBox(height: 14),
                        DonationDefaultTextField(
                          controller: _nombreBien,
                          label: 'Nombre del bien',
                          icon: Icons.inventory_2_outlined,
                          enabled: !_busy,
                          required: true,
                          validator: _required,
                          onChanged: (_) {
                            _nombreBienEdited = true;
                            setState(() {});
                          },
                        ),
                        const SizedBox(height: 14),
                        DonationDefaultTextField(
                          controller: _quantity,
                          label: 'Cantidad de unidades',
                          icon: Icons.numbers_outlined,
                          enabled: !_busy,
                          required: true,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: _validateQuantity,
                          helperText: _quantityHelperText(),
                          onChanged: (_) {
                            _cantidadEdited = true;
                            _manuallyEditedFields.add('cantidad');
                            setState(() {});
                          },
                        ),
                        const SizedBox(height: 14),
                        LocalImagePickerField(
                          key: _imagePickerKey,
                          galleryButtonLabel: widget.donation == null
                              ? 'Galería'
                              : 'Elegir foto existente',
                          title: widget.donation == null
                              ? 'Imagen del bien *'
                              : 'Imagen del bien',
                          initialImageUrl: widget.donation?.imagenUrl ?? '',
                          enabled: !_saving && !_analyzing,
                          onChanged: (image) {
                            _analysisRequestId++;
                            setState(() => _imagePath = image?.path);
                          },
                        ),
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'Autorrellenar propone nombre, descripción y campos '
                            'de texto o número activos de la categoría. Si '
                            'editas una donación y el archivo ya no está en el '
                            'móvil, elige la foto existente desde la galería; '
                            'el autorrellenado se puede usar una vez por imagen. '
                            'Para analizar otra vez, elige una imagen diferente. '
                            'La IA no guarda la donación; revisa y guarda el '
                            'formulario.',
                            style: TextStyle(
                              color: CampaignColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        DonationDefaultTextField(
                          controller: _descripcion,
                          label: widget.donation == null
                              ? 'Descripción del bien *'
                              : 'Descripción del bien',
                          icon: Icons.notes_outlined,
                          enabled: !_busy,
                          maxLines: 3,
                          required: widget.donation == null,
                          validator: widget.donation == null ? _required : null,
                          onChanged: (_) => _descripcionEdited = true,
                        ),
                        if (_selectedCategory != null)
                          for (final field in _fieldsForSelectedCategory()) ...[
                            const SizedBox(height: 14),
                            _buildCategoryField(field),
                          ],
                        if (_isDonor) ...[
                          const SizedBox(height: 20),
                          _buildDonorContactSection(),
                        ],
                        if (_isCollector) ...[
                          const SizedBox(height: 14),
                          _field(
                            controller: _direccion,
                            label: 'Punto de recolección en el mapa *',
                            icon: Icons.location_on_outlined,
                            readOnly: true,
                            onTap: () => _selectLocation(
                              _direccion,
                              collectorLocation: true,
                            ),
                            onLocationPressed: () => _selectLocation(
                              _direccion,
                              collectorLocation: true,
                            ),
                            validator: _required,
                          ),
                          if (_collectorLocationSelection
                              case final selection?) ...[
                            const SizedBox(height: 10),
                            _confirmedCollectorLocationMap(selection),
                            const SizedBox(height: 6),
                            const Text(
                              'Ubicación GPS confirmada. El mapa está bloqueado; '
                              'usa el campo para cambiarla y confirmar de nuevo.',
                              style: TextStyle(
                                color: CampaignColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text(
                              'Obtén y confirma la ubicación actual por GPS. '
                              'Se guardarán las coordenadas reales, no una '
                              'dirección escrita.',
                              style: TextStyle(
                                color: CampaignColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                        if (_isCollector) ...[
                          const SizedBox(height: 14),
                          _field(
                            controller: _telefono,
                            label: 'Teléfono de contacto *',
                            icon: Icons.phone_in_talk_outlined,
                            keyboardType: TextInputType.phone,
                            maxLength: 10,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            validator: Validators.phone,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Banner Informativo de Trazabilidad Politécnica
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: CampaignColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: CampaignColors.border),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: CampaignColors.primaryDark,
                          size: 20,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Trazabilidad Politécnica',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: CampaignColors.primaryDark,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Al registrar con éxito, la donación se creará en estado "Pendiente de recolección". Podrás editarla o cancelarla hasta que un recolector sea asignado.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: CampaignColors.muted,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Botones de Acción Simétricos Inferiores
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: CampaignColors.surfaceContainer,
                              foregroundColor: CampaignColors.primaryDark,
                              side: const BorderSide(
                                color: CampaignColors.border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            onPressed: _busy
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Text('Cancelar'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: FilledButton.icon(
                            onPressed: _busy ? null : _submit,
                            icon: _saving
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check_circle, size: 18),
                            label: Text(_saving ? 'Guardando...' : 'Confirmar'),
                            style: FilledButton.styleFrom(
                              backgroundColor: CampaignColors.primaryDark,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
