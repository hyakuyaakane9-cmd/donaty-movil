import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/collector_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_donation_detail_page.dart';
import 'package:donaty_movil/features/qr_scan/presentation/bloc/qr_scan_bloc.dart';
import 'package:donaty_movil/features/qr_scan/presentation/pages/scanned_donation_page.dart';

enum _CameraAccess { checking, granted, denied, permanentlyDenied }

class QrScanPage extends StatefulWidget {
  final String role;
  final Set<String>? allowedDonationIds;
  final CollectorDonationsBloc? collectorDonationsBloc;

  const QrScanPage({
    super.key,
    this.role = '',
    this.allowedDonationIds,
    this.collectorDonationsBloc,
  });

  @override
  State<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<QrScanPage> with WidgetsBindingObserver {
  _CameraAccess _access = _CameraAccess.checking;
  MobileScannerController? _controller;
  final TextEditingController _manualCodeController = TextEditingController();
  bool _busy = false;
  bool _analyzingImage = false;
  final ImagePicker _imagePicker = ImagePicker();

  bool get _isDonor => AppRoles.normalize(widget.role) == AppRoles.donante;
  bool get _isCollector =>
      AppRoles.normalize(widget.role) == AppRoles.recolector;

  MobileScannerController get _scanner =>
      _controller ??= MobileScannerController(
        formats: const [BarcodeFormat.qrCode],
        detectionSpeed: DetectionSpeed.noDuplicates,
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkCameraAccess();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _manualCodeController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Al volver de los ajustes del sistema, revisa si ya dio el permiso.
    if (state == AppLifecycleState.resumed &&
        (_access == _CameraAccess.denied ||
            _access == _CameraAccess.permanentlyDenied)) {
      _checkCameraAccess();
    }
  }

  Future<void> _checkCameraAccess({bool requestPermission = false}) async {
    if (mounted) setState(() => _access = _CameraAccess.checking);
    try {
      var status = await Permission.camera.status;
      if (requestPermission && !status.isGranted) {
        status = await Permission.camera.request();
      }
      if (!mounted) return;
      setState(() {
        _access = status.isGranted
            ? _CameraAccess.granted
            : status.isPermanentlyDenied
            ? _CameraAccess.permanentlyDenied
            : _CameraAccess.denied;
      });
    } catch (error, stackTrace) {
      debugPrint('No se pudo consultar el permiso de cámara: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) setState(() => _access = _CameraAccess.denied);
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_busy) return;

    String raw = '';
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim() ?? '';
      if (value.isNotEmpty) {
        raw = value;
        break;
      }
    }
    if (raw.isEmpty) return;

    _submitCode(raw);
  }

  void _submitCode(String code) {
    if (_busy) return;
    if (_isDonor) {
      final match = RegExp(
        r'^DONATY:(.+)$',
        caseSensitive: false,
      ).firstMatch(code.trim());
      final id = match?.group(1)?.toLowerCase();
      final allowedIds = widget.allowedDonationIds
          ?.map((value) => value.toLowerCase())
          .toSet();
      if (id == null || allowedIds == null || !allowedIds.contains(id)) {
        unawaited(_rejectDonorCode());
        return;
      }
    }

    _busy = true;
    _controller?.stop();
    context.read<QrScanBloc>().add(QrCodeScanned(code));
  }

  Future<void> _rejectDonorCode() async {
    _busy = true;
    await _controller?.stop();
    if (!mounted) return;
    await AppDialog.error(
      context,
      'Solo puedes consultar mediante QR tus propias donaciones.',
      title: 'Acceso no autorizado',
    );
    if (mounted) await _resume();
  }

  Future<void> _scanFromGallery() async {
    if (_busy || _analyzingImage) return;

    XFile? image;
    try {
      image = await _imagePicker.pickImage(source: ImageSource.gallery);
    } catch (error, stackTrace) {
      debugPrint('No se pudo abrir la galería para escanear un QR: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        await AppDialog.info(
          context,
          'No se pudo abrir la galería. Inténtalo nuevamente.',
          title: 'Galería no disponible',
        );
      }
      return;
    }
    if (!mounted || image == null) return;

    setState(() => _analyzingImage = true);
    final scanner =
        _controller ??
        MobileScannerController(
          autoStart: false,
          formats: const [BarcodeFormat.qrCode],
        );
    final temporaryScanner = _controller == null;

    try {
      if (!temporaryScanner) await scanner.stop();
      final capture = await scanner.analyzeImage(
        image.path,
        formats: const [BarcodeFormat.qrCode],
      );
      if (!mounted) return;
      final raw = capture?.barcodes
          .map((barcode) => barcode.rawValue?.trim() ?? '')
          .firstWhere((value) => value.isNotEmpty, orElse: () => '');

      if (raw == null || raw.isEmpty) {
        await AppDialog.info(
          context,
          'No se encontró un código QR en la imagen seleccionada.',
          title: 'QR no encontrado',
        );
        return;
      }

      _submitCode(raw);
    } on UnsupportedError {
      if (!mounted) return;
      await AppDialog.info(
        context,
        'Este dispositivo no permite analizar códigos QR desde imágenes.',
        title: 'Función no disponible',
      );
    } catch (_) {
      if (!mounted) return;
      await AppDialog.info(
        context,
        'No se pudo analizar la imagen seleccionada.',
        title: 'Error al leer el QR',
      );
    } finally {
      if (temporaryScanner) await scanner.dispose();
      if (mounted) {
        setState(() => _analyzingImage = false);
        if (!_busy && _access == _CameraAccess.granted) await _resume();
      }
    }
  }

  /// Vuelve a dejar el escáner listo para otro código.
  Future<void> _resume() async {
    if (!mounted) return;
    context.read<QrScanBloc>().add(const QrScanReset());
    _busy = false;
    try {
      await _controller?.start();
    } catch (_) {
      // Si la cámara ya estaba activa no hace falta hacer nada.
    }
  }

  Future<void> _showRejected(QrScanRejected state) {
    switch (state.issue) {
      case QrIssue.forbidden:
        return AppDialog.error(
          context,
          state.message,
          title: 'Acceso no autorizado',
        );
      case QrIssue.invalid:
        return AppDialog.info(
          context,
          state.message,
          title: 'Código QR no válido',
        );
      case QrIssue.notFound:
        return AppDialog.info(
          context,
          state.message,
          title: 'Donación no encontrada',
        );
      case QrIssue.service:
        return AppDialog.info(
          context,
          state.message,
          title: 'No se pudo consultar la donación',
        );
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller?.toggleTorch();
    } catch (_) {
      // Algunas cámaras (como la frontal) no tienen linterna.
    }
  }

  Future<void> _switchCamera() async {
    try {
      await _controller?.switchCamera();
    } catch (_) {}
  }

  void _submitManualCode() {
    if (_busy) return;
    final value = _manualCodeController.text.trim();
    if (value.isEmpty) return;

    FocusScope.of(context).unfocus();
    _submitCode(
      value.toUpperCase().startsWith('DONATY:') ? value : 'DONATY:$value',
    );
  }

  @override
  Widget build(BuildContext context) {
    final granted = _access == _CameraAccess.granted;

    return Scaffold(
      backgroundColor: CampaignColors.background,
      appBar: DonatyAppBar(
        title: 'Escaneo de QR',
        subtitle: 'Verificación de donaciones',
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (granted) ...[
            IconButton(
              tooltip: 'Linterna',
              icon: const Icon(Icons.flash_on_outlined),
              onPressed: _toggleTorch,
            ),
            IconButton(
              tooltip: 'Cambiar cámara',
              icon: const Icon(Icons.flip_camera_ios_outlined),
              onPressed: _switchCamera,
            ),
          ],
          const SizedBox(width: 8),
        ],
      ),
      body: BlocListener<QrScanBloc, QrScanState>(
        listener: (context, state) async {
          if (state is QrScanFound) {
            if (_isDonor &&
                !(widget.allowedDonationIds ?? const <String>{})
                    .map((id) => id.toLowerCase())
                    .contains(state.donation.id.toLowerCase())) {
              await AppDialog.error(
                context,
                'Solo puedes consultar mediante QR tus propias donaciones.',
                title: 'Acceso no autorizado',
              );
              await _resume();
              return;
            }
            if (_isCollector) {
              final collectorBloc = widget.collectorDonationsBloc;
              if (collectorBloc == null) {
                await AppDialog.error(
                  context,
                  'No se pudo abrir el detalle de las donaciones asignadas.',
                  title: 'Detalle no disponible',
                );
                await _resume();
                return;
              }
              final refresh = Completer<void>();
              collectorBloc.add(
                CollectorDonationsRequested(silent: true, completer: refresh),
              );
              await refresh.future;
              if (!context.mounted) return;
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BlocProvider.value(
                    value: collectorBloc,
                    child: CollectorDonationDetailPage(
                      donationId: state.donation.id,
                      traceDonation: state.donation,
                    ),
                  ),
                ),
              );
              await _resume();
              return;
            }
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ScannedDonationPage(
                  donation: state.donation,
                  viewerRole: widget.role,
                ),
              ),
            );
            await _resume();
          } else if (state is QrScanRejected) {
            await _showRejected(state);
            await _resume();
          }
        },
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              const _ScanContextBar(),
              Expanded(child: _cameraViewport(granted)),
              _scannerSupportSheet(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cameraViewport(bool granted) {
    if (_access == _CameraAccess.checking) {
      return const ColoredBox(
        color: CampaignColors.primary,
        child: Center(
          child: CircularProgressIndicator(color: CampaignColors.tertiaryFixed),
        ),
      );
    }
    if (!granted) {
      return ColoredBox(
        color: CampaignColors.primary,
        child: _PermissionView(
          permanent: _access == _CameraAccess.permanentlyDenied,
          onRetry: () => _checkCameraAccess(requestPermission: true),
          onGallery: _scanFromGallery,
          galleryBusy: _analyzingImage,
          onExit: () => Navigator.of(context).pop(),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(
          color: CampaignColors.primary,
          child: MobileScanner(controller: _scanner, onDetect: _onDetect),
        ),
        const IgnorePointer(child: _ScanFrame()),
        Positioned(
          top: 16,
          left: 20,
          right: 20,
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 340),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: CampaignColors.primary.withValues(alpha: 0.86),
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 12),
                ],
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.center_focus_weak,
                    color: CampaignColors.secondaryFixed,
                    size: 19,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Alinea el código QR dentro del marco',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 18,
          child: _CameraHud(
            onTorch: _toggleTorch,
            onSwitchCamera: _switchCamera,
            onGallery: _scanFromGallery,
            galleryBusy: _analyzingImage,
            busy: _busy,
          ),
        ),
        BlocBuilder<QrScanBloc, QrScanState>(
          builder: (context, state) {
            if (state is! QrScanLooking) return const SizedBox.shrink();
            return ColoredBox(
              color: CampaignColors.primary.withValues(alpha: 0.76),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: CampaignColors.tertiaryFixed,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Consultando donación...',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _scannerSupportSheet() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: CampaignColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x10001026),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.verified_outlined,
                  color: CampaignColors.primaryContainer,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verificación de donación',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: CampaignColors.primaryContainer,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Al leer el código consultarás los datos y la trazabilidad disponibles para tu perfil.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: CampaignColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: CampaignColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.pin_outlined,
                      size: 18,
                      color: CampaignColors.primaryContainer,
                    ),
                    SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        '¿Código ilegible o dañado?',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: CampaignColors.primary,
                        ),
                      ),
                    ),
                    Text(
                      'Manual',
                      style: TextStyle(
                        fontSize: 11,
                        color: CampaignColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                const Text(
                  'Ingresa el identificador de la donación.',
                  style: TextStyle(fontSize: 12, color: CampaignColors.muted),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _manualCodeController,
                        enabled: !_busy,
                        textCapitalization: TextCapitalization.characters,
                        onSubmitted: (_) => _submitManualCode(),
                        decoration: InputDecoration(
                          hintText: 'ID de la donación',
                          prefixIcon: const Icon(Icons.tag, size: 19),
                          filled: true,
                          fillColor: CampaignColors.surfaceContainerLowest,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: _busy ? null : _submitManualCode,
                        style: FilledButton.styleFrom(
                          backgroundColor: CampaignColors.primaryContainer,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Consultar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanFrame extends StatelessWidget {
  const _ScanFrame();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 260,
        height: 260,
        child: CustomPaint(
          painter: _ScanCornersPainter(),
          child: Center(
            child: Icon(
              Icons.qr_code_scanner,
              color: Colors.white.withValues(alpha: 0.22),
              size: 58,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanCornersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const color = CampaignColors.secondaryFixed;
    const length = 30.0;
    const stroke = 4.0;
    const radius = 16.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(2, length + radius)
      ..lineTo(2, radius)
      ..quadraticBezierTo(2, 2, radius, 2)
      ..lineTo(length + radius, 2)
      ..moveTo(size.width - length - radius, 2)
      ..lineTo(size.width - radius, 2)
      ..quadraticBezierTo(size.width - 2, 2, size.width - 2, radius)
      ..lineTo(size.width - 2, length + radius)
      ..moveTo(size.width - 2, size.height - length - radius)
      ..lineTo(size.width - 2, size.height - radius)
      ..quadraticBezierTo(
        size.width - 2,
        size.height - 2,
        size.width - radius,
        size.height - 2,
      )
      ..lineTo(size.width - length - radius, size.height - 2)
      ..moveTo(length + radius, size.height - 2)
      ..lineTo(radius, size.height - 2)
      ..quadraticBezierTo(2, size.height - 2, 2, size.height - radius)
      ..lineTo(2, size.height - length - radius);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ScanContextBar extends StatelessWidget {
  const _ScanContextBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: CampaignColors.primaryContainer,
      child: const Row(
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: CampaignColors.secondaryContainer,
            child: Icon(
              Icons.verified_user,
              size: 15,
              color: CampaignColors.onSecondaryFixed,
            ),
          ),
          SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LECTOR DE CÓDIGOS',
                  style: TextStyle(
                    color: CampaignColors.secondaryFixed,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Consulta de trazabilidad',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.circle, size: 8, color: CampaignColors.tertiaryFixed),
          SizedBox(width: 6),
          Text(
            'Listo',
            style: TextStyle(
              color: CampaignColors.tertiaryFixed,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraHud extends StatelessWidget {
  final bool galleryBusy;
  final bool busy;
  final VoidCallback onTorch;
  final VoidCallback onSwitchCamera;
  final VoidCallback onGallery;

  const _CameraHud({
    required this.onTorch,
    required this.onSwitchCamera,
    required this.onGallery,
    required this.galleryBusy,
    required this.busy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: CampaignColors.primary.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFF2F4F7).withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _HudButton(
            icon: Icons.flash_on_outlined,
            label: 'Linterna',
            onPressed: busy ? null : onTorch,
          ),
          _HudButton(
            icon: Icons.flip_camera_android_outlined,
            label: 'Cambiar',
            onPressed: busy ? null : onSwitchCamera,
          ),
          _HudButton(
            icon: galleryBusy
                ? Icons.hourglass_top
                : Icons.photo_library_outlined,
            label: 'Galería',
            onPressed: busy || galleryBusy ? null : onGallery,
            highlighted: true,
          ),
        ],
      ),
    );
  }
}

class _HudButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool highlighted;

  const _HudButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final background = highlighted
        ? CampaignColors.secondaryContainer
        : CampaignColors.primaryContainer;
    final foreground = highlighted
        ? CampaignColors.onSecondaryFixed
        : Colors.white;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: foreground, size: 22),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: highlighted
                      ? CampaignColors.secondaryFixed
                      : Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionView extends StatelessWidget {
  final bool permanent;
  final VoidCallback onRetry;
  final VoidCallback onGallery;
  final bool galleryBusy;
  final VoidCallback onExit;

  const _PermissionView({
    required this.permanent,
    required this.onRetry,
    required this.onGallery,
    required this.galleryBusy,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              size: 72,
              color: Colors.white70,
            ),
            const SizedBox(height: 16),
            const Text(
              'Escaneo con cámara no disponible',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              permanent
                  ? 'Para escanear códigos QR activa el permiso de la cámara en '
                        'los ajustes de la aplicación. También puedes leer un '
                        'QR desde una imagen o ingresar el identificador.'
                  : 'La cámara es opcional: puedes leer un QR desde una imagen '
                        'o ingresar el identificador manualmente.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF2F4F7),
                foregroundColor: CampaignColors.primary,
              ),
              onPressed: permanent ? openAppSettings : onRetry,
              icon: Icon(
                permanent ? Icons.settings : Icons.camera_alt_outlined,
              ),
              label: Text(permanent ? 'Abrir ajustes' : 'Activar cámara'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white70),
              ),
              onPressed: galleryBusy ? null : onGallery,
              icon: galleryBusy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.photo_library_outlined),
              label: Text(galleryBusy ? 'Leyendo imagen...' : 'Elegir imagen'),
            ),
            TextButton(
              onPressed: onExit,
              child: const Text(
                'Volver a Donaty',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
