// PANTALLA: Escáner QR de donaciones.
// FUNCIÓN: Leer el código de una donación para consultar su trazabilidad.
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';

class DonationQrScannerPage extends StatefulWidget {
  const DonationQrScannerPage({super.key});

  @override
  State<DonationQrScannerPage> createState() => _DonationQrScannerPageState();
}

class _DonationQrScannerPageState extends State<DonationQrScannerPage> {
  final MobileScannerController _controller = MobileScannerController();
  final ImagePicker _imagePicker = ImagePicker();
  bool _handled = false;
  bool _analyzingImage = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    final rawValue = _firstCode(capture);
    if (rawValue != null) _returnCode(rawValue);
  }

  String? _firstCode(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue?.trim();
      if (rawValue != null && rawValue.isNotEmpty) return rawValue;
    }
    return null;
  }

  void _returnCode(String rawValue) {
    final donationId = rawValue.startsWith('DONATY:')
        ? rawValue.substring('DONATY:'.length).trim()
        : rawValue.trim();
    if (donationId.isEmpty || !mounted) return;
    _handled = true;
    Navigator.of(context).pop(donationId);
  }

  Future<void> _scanFromGallery() async {
    if (_handled || _analyzingImage) return;
    final image = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (!mounted || image == null) return;

    setState(() => _analyzingImage = true);
    try {
      final capture = await _controller.analyzeImage(
        image.path,
        formats: const [BarcodeFormat.qrCode],
      );
      final rawValue = capture == null ? null : _firstCode(capture);
      if (rawValue == null) {
        AppDialog.message(context, 'No se encontró un código QR en la imagen.');
      } else {
        _returnCode(rawValue);
      }
    } on UnsupportedError {
      AppDialog.message(
        context,
        'No se admite analizar imágenes en este dispositivo.',
      );
    } catch (_) {
      AppDialog.message(context, 'No se pudo analizar la imagen seleccionada.');
    } finally {
      if (mounted) setState(() => _analyzingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: DonatyAppBar(
        title: 'Escaneo de QR',
        subtitle: 'Lee el código QR de una donación',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Seleccionar imagen',
            onPressed: _analyzingImage ? null : _scanFromGallery,
            icon: _analyzingImage
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.photo_library_outlined, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Cambiar cámara',
            onPressed: _controller.switchCamera,
            icon: const Icon(Icons.cameraswitch_outlined, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Linterna',
            onPressed: _controller.toggleTorch,
            icon: const Icon(Icons.flash_on_outlined, color: Colors.white),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F4F7).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'No se pudo abrir la cámara: ${error.errorCode.name}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: CampaignColors.secondaryContainer,
                    width: 3.5,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 48,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Centra el código QR de la donación dentro del recuadro.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
