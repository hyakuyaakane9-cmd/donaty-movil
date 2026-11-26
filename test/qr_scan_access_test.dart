import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:donaty_movil/features/qr_scan/domain/entities/scanned_donation.dart';
import 'package:donaty_movil/features/qr_scan/domain/repositories/qr_repository.dart';
import 'package:donaty_movil/features/qr_scan/domain/usecases/scan_donation_qr_usecase.dart';
import 'package:donaty_movil/features/qr_scan/presentation/bloc/qr_scan_bloc.dart';
import 'package:donaty_movil/features/qr_scan/presentation/pages/qr_scan_page.dart';

void main() {
  const permissionsChannel = MethodChannel(
    'flutter.baseflow.com/permissions/methods',
  );
  var permissionRequests = 0;
  late QrScanBloc bloc;

  setUp(() {
    permissionRequests = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionsChannel, (call) async {
          if (call.method == 'checkPermissionStatus') return 0;
          if (call.method == 'requestPermissions') {
            permissionRequests++;
            return {Permission.camera.value: 0};
          }
          return null;
        });
    bloc = QrScanBloc(ScanDonationQrUseCase(_QrRepositoryFake()));
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionsChannel, null);
    await bloc.close();
  });

  testWidgets(
    'denied camera leaves gallery, manual lookup and app navigation available',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => BlocProvider.value(
                        value: bloc,
                        child: const QrScanPage(role: 'admin'),
                      ),
                    ),
                  ),
                  child: const Text('Donaty home'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Donaty home'));
      await tester.pumpAndSettle();

      expect(find.text('Elegir imagen'), findsOneWidget);
      expect(find.text('Volver a Donaty'), findsOneWidget);
      expect(find.text('ID de la donación'), findsOneWidget);
      expect(permissionRequests, 0);

      await tester.ensureVisible(find.text('Volver a Donaty'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Volver a Donaty'));
      await tester.pumpAndSettle();

      expect(find.text('Donaty home'), findsOneWidget);
    },
  );
}

class _QrRepositoryFake implements QrRepository {
  @override
  Future<ScannedDonation> lookup(String code) async =>
      ScannedDonation(id: code);
}
