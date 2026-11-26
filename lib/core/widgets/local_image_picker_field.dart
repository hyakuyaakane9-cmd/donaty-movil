import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_default_fields.dart';
import 'package:donaty_movil/features/donations/presentation/services/selected_donation_image.dart';
import 'package:donaty_movil/core/widgets/remote_image.dart';

class LocalImagePickerField extends StatefulWidget {
  final ValueChanged<XFile?> onChanged;
  final Future<String?> Function(XFile image)? validateImage;
  final bool enabled;
  final String title;
  final String initialImageUrl;
  final String galleryButtonLabel;

  const LocalImagePickerField({
    super.key,
    required this.onChanged,
    this.validateImage,
    this.enabled = true,
    this.title = 'Fotografía',
    this.initialImageUrl = '',
    this.galleryButtonLabel = 'Galería',
  });

  @override
  LocalImagePickerFieldState createState() => LocalImagePickerFieldState();
}

class LocalImagePickerFieldState extends State<LocalImagePickerField>
    with WidgetsBindingObserver {
  final ImagePicker _picker = ImagePicker();
  XFile? _image;
  Uint8List? _imageBytes;
  SelectedDonationImage? _stagedImage;
  bool _picking = false;

  XFile? get selectedImage => _image;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_recoverLostImage());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _picking) {
      unawaited(_recoverLostImage());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final stagedImage = _stagedImage;
    _stagedImage = null;
    if (stagedImage != null) {
      stagedImage.delete().catchError((Object error) {
        debugPrint('No se pudo limpiar la copia temporal de la imagen: $error');
      });
    }
    super.dispose();
  }

  Future<void> _recoverLostImage() async {
    try {
      final response = await _picker.retrieveLostData();
      final files = response.files;
      if (files != null && files.isNotEmpty) {
        await _acceptImage(files.first);
      } else if (response.exception != null && mounted) {
        _showImageError(response.exception!);
      }
    } catch (error) {
      if (mounted) _showImageError(error);
    }
  }

  Future<XFile?> pickFromGallery() => _pick(ImageSource.gallery);

  Future<XFile?> _pick(ImageSource source) async {
    if (!widget.enabled || _picking) return null;
    setState(() => _picking = true);
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
      );
      if (image != null) return await _acceptImage(image);
    } catch (error) {
      _showImageError(error);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
    return null;
  }

  Future<XFile?> _acceptImage(XFile image) async {
    if (!mounted) return null;
    final extension = image.path.split('.').last.toLowerCase();
    if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
      _showMessage('La imagen debe ser JPG, PNG o WebP.');
      return null;
    }
    if (await image.length() > 5 * 1024 * 1024) {
      _showMessage('La imagen no debe superar los 5 MB.');
      return null;
    }
    final imageBytes = await image.readAsBytes();
    if (!mounted) return null;
    final stagedImage = await SelectedDonationImage.fromBytes(
      imageBytes,
      extension,
    );
    if (!mounted) {
      await stagedImage.delete();
      return null;
    }
    String? validationError;
    try {
      validationError = await widget.validateImage?.call(stagedImage.file);
    } catch (error, stackTrace) {
      await stagedImage.delete();
      Error.throwWithStackTrace(error, stackTrace);
    }
    if (!mounted) {
      await stagedImage.delete();
      return null;
    }
    if (validationError != null) {
      await stagedImage.delete();
      _showMessage(validationError);
      return null;
    }
    final previousStagedImage = _stagedImage;
    setState(() {
      _stagedImage = stagedImage;
      _image = stagedImage.file;
      _imageBytes = imageBytes;
    });
    widget.onChanged(stagedImage.file);
    if (previousStagedImage != null) {
      previousStagedImage.delete().catchError((Object error) {
        debugPrint('No se pudo limpiar la imagen temporal anterior: $error');
      });
    }
    return stagedImage.file;
  }

  void _showImageError(Object error) {
    if (mounted) {
      _showMessage('No se pudo seleccionar la imagen: $error');
    }
  }

  void _showMessage(String message) {
    AppDialog.message(context, message);
  }

  void _remove() {
    final stagedImage = _stagedImage;
    setState(() {
      _stagedImage = null;
      _image = null;
      _imageBytes = null;
    });
    widget.onChanged(null);
    if (stagedImage != null) {
      stagedImage.delete().catchError((Object error) {
        debugPrint('No se pudo limpiar la copia temporal de la imagen: $error');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final imageBytes = _imageBytes;
    final preview = imageBytes != null
        ? Image.memory(
            imageBytes,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          )
        : widget.initialImageUrl.trim().isNotEmpty
        ? RemoteImage(
            url: widget.initialImageUrl,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
            placeholder: const Center(
              child: Icon(Icons.broken_image_outlined, size: 36),
            ),
          )
        : const ColoredBox(
            color: Color(0xFFF7FAFC),
            child: Center(child: Icon(Icons.add_a_photo_outlined, size: 32)),
          );

    return DonationDefaultPhotoField(
      title: widget.title,
      readOnly: !widget.enabled,
      image: Stack(
        fit: StackFit.expand,
        children: [
          preview,
          if (_picking)
            const ColoredBox(
              color: Color(0x66000000),
              child: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
      actions: SizedBox(
        key: const ValueKey('image-picker-actions'),
        width: double.infinity,
        child: Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            runAlignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('image-picker-camera-button'),
                onPressed: widget.enabled && !_picking
                    ? () => _pick(ImageSource.camera)
                    : null,
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Tomar foto'),
              ),
              OutlinedButton.icon(
                key: const ValueKey('image-picker-gallery-button'),
                onPressed: widget.enabled && !_picking
                    ? () => _pick(ImageSource.gallery)
                    : null,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: Text(widget.galleryButtonLabel),
              ),
              if (image != null)
                IconButton(
                  tooltip: 'Quitar imagen',
                  onPressed: widget.enabled ? _remove : null,
                  icon: const Icon(Icons.delete_outline),
                ),
              if (_picking)
                const Padding(
                  padding: EdgeInsets.all(10),
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
            ],
          ),
        ),
      ),
      helperText: 'La imagen seleccionada se cargará al guardar.',
    );
  }
}
