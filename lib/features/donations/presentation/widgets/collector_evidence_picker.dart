import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/features/donations/presentation/services/selected_donation_image.dart';

class CollectorEvidencePicker extends StatefulWidget {
  final List<XFile> images;
  final ValueChanged<List<XFile>> onChanged;
  final bool enabled;
  final String stageLabel;
  final bool requiredEvidence;
  final int? maxImages;

  const CollectorEvidencePicker({
    super.key,
    required this.images,
    required this.onChanged,
    required this.stageLabel,
    this.enabled = true,
    this.requiredEvidence = false,
    this.maxImages,
  });

  @override
  State<CollectorEvidencePicker> createState() =>
      _CollectorEvidencePickerState();
}

class _CollectorEvidencePickerState extends State<CollectorEvidencePicker>
    with WidgetsBindingObserver {
  static const int _maxImageBytes = 5 * 1024 * 1024;
  static const Set<String> _allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  final ImagePicker _picker = ImagePicker();
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_recoverLostImages());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _picking) {
      unawaited(_recoverLostImages());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _recoverLostImages() async {
    try {
      final response = await _picker.retrieveLostData();
      final files = response.files;
      if (files != null && files.isNotEmpty) {
        await _acceptImages(files);
      } else if (response.exception != null && mounted) {
        _showMessage('No se pudo recuperar la foto: ${response.exception}');
      }
    } catch (error) {
      if (mounted) _showMessage('No se pudo recuperar la foto: $error');
    }
  }

  String _fingerprint(Uint8List bytes) {
    var hash = 0x811c9dc5;
    for (final byte in bytes) {
      hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16);
  }

  Future<void> _select(ImageSource source) async {
    if (!widget.enabled || _picking) return;
    setState(() => _picking = true);
    try {
      if (source == ImageSource.camera) {
        final permission = await Permission.camera.request();
        if (!permission.isGranted) {
          if (mounted) {
            _showMessage('Se necesita permiso de cámara para tomar fotos.');
          }
          return;
        }
      }

      final selected = source == ImageSource.camera
          ? await _pickCamera()
          : await _pickGallery();
      await _acceptImages(selected);
    } catch (error) {
      if (mounted) {
        _showMessage('No se pudieron seleccionar las imágenes: $error');
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<List<XFile>> _pickCamera() async {
    final image = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      maxWidth: 1920,
    );
    return image == null ? const [] : [image];
  }

  Future<List<XFile>> _pickGallery() =>
      _picker.pickMultiImage(imageQuality: 85, maxWidth: 1920);

  Future<void> _acceptImages(List<XFile> selected) async {
    if (selected.isEmpty || !mounted) return;

    final existing = <String>{};
    for (final image in widget.images) {
      existing.add(_fingerprint(await image.readAsBytes()));
    }

    final next = [...widget.images];
    for (final image in selected) {
      if (widget.maxImages != null && next.length >= widget.maxImages!) break;
      final extension = image.path.split('.').last.toLowerCase();
      if (!_allowedExtensions.contains(extension)) {
        _showMessage('La imagen debe ser JPG, PNG o WebP.');
        continue;
      }
      if (await image.length() > _maxImageBytes) {
        _showMessage('Cada imagen debe pesar como máximo 5 MB.');
        continue;
      }
      final bytes = await image.readAsBytes();
      if (existing.add(_fingerprint(bytes))) {
        final stagedImage = await SelectedDonationImage.fromBytes(
          bytes,
          extension,
        );
        if (!mounted) {
          await stagedImage.delete();
          return;
        }
        next.add(stagedImage.file);
      }
    }

    if (mounted && next.length != widget.images.length) {
      widget.onChanged(next);
    }
  }

  void _showMessage(String message) {
    AppDialog.message(context, message);
  }

  void _remove(XFile image) {
    widget.onChanged(
      widget.images.where((selected) => selected.path != image.path).toList(),
    );
    unawaited(SelectedDonationImage.deletePath(image.path));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CampaignColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Evidencias de ${widget.stageLabel}',
            style: const TextStyle(
              color: CampaignColors.primary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.images.isNotEmpty
                ? '${widget.images.length} fotografía${widget.images.length == 1 ? '' : 's'} lista${widget.images.length == 1 ? '' : 's'} para adjuntar.'
                : widget.requiredEvidence
                ? 'Obligatoria para completar esta operación.'
                : 'Opcional. Puedes continuar sin agregar fotografías.',
            style: const TextStyle(color: CampaignColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: !widget.enabled || _picking
                      ? null
                      : () => _select(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Cámara'),
                ),
                OutlinedButton.icon(
                  onPressed: !widget.enabled || _picking
                      ? null
                      : () => _select(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galería'),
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
          if (widget.images.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 94,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.images.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final image = widget.images[index];
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(image.path),
                          width: 94,
                          height: 94,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox(
                            width: 94,
                            height: 94,
                            child: ColoredBox(
                              color: CampaignColors.surfaceContainer,
                              child: Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Material(
                          color: Colors.black54,
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: widget.enabled ? () => _remove(image) : null,
                            customBorder: const CircleBorder(),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.close,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
