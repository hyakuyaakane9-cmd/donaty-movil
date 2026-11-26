import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donations/data/datasources/donation_remote_datasource.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/presentation/services/selected_donation_image.dart';

const _pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

void _mockApplicationSupportDirectory(Directory directory) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        _pathProviderChannel,
        (call) async => call.method == 'getApplicationSupportDirectory'
            ? directory.path
            : null,
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'selected photo is copied and survives deletion of picker cache file',
    () async {
      final supportDirectory = await Directory.systemTemp.createTemp(
        'donaty-app-support-',
      );
      _mockApplicationSupportDirectory(supportDirectory);
      addTearDown(() => supportDirectory.delete(recursive: true));
      final directory = await Directory.systemTemp.createTemp(
        'donaty-picker-source-',
      );
      final source = File('${directory.path}/cache_scaled_123.jpg');
      final bytes = [1, 2, 3, 4];
      await source.writeAsBytes(bytes);
      addTearDown(() => directory.delete(recursive: true));

      final staged = await SelectedDonationImage.fromBytes(
        await XFile(source.path).readAsBytes(),
        'jpg',
      );
      addTearDown(staged.delete);
      await source.delete();

      expect(await File(staged.path).exists(), isTrue);
      expect(await File(staged.path).readAsBytes(), bytes);
      expect(staged.path, isNot(source.path));
    },
  );

  test('staged photo cleanup deletes only app-owned temporary files', () async {
    final supportDirectory = await Directory.systemTemp.createTemp(
      'donaty-app-support-',
    );
    _mockApplicationSupportDirectory(supportDirectory);
    addTearDown(() => supportDirectory.delete(recursive: true));
    final staged = await SelectedDonationImage.fromBytes([1, 2, 3], 'jpg');
    final path = staged.path;

    expect(await File(path).exists(), isTrue);
    await SelectedDonationImage.deletePath(path);
    expect(await File(path).exists(), isFalse);
  });

  test(
    'external donor retries create a fresh multipart file each time',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'donaty-upload-image-',
      );
      final file = File('${directory.path}/donation.jpg');
      await file.writeAsBytes([1, 2, 3, 4]);
      addTearDown(() => directory.delete(recursive: true));

      final requests = <RequestOptions>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://test.example'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(
              Response(
                requestOptions: options,
                data: {'msg': 'Donación registrada'},
              ),
            );
          },
        ),
      );
      addTearDown(() => dio.close(force: true));

      final source = DonationRemoteDataSource(dio);
      final donor = const ExternalDonorInput(
        nombre: 'Ana',
        apellido: 'Paz',
        telefono: '0999999999',
      );
      final donation = DonationInput(
        campanaId: 'campaign-1',
        categoriaId: 'category-1',
        categoria: 'Ropa',
        descripcion: 'Abrigo usado',
        nombreBien: 'Abrigo',
        cantidad: 1,
        direccionEntrega: '',
        telefonoContacto: '0999999999',
        imagePath: file.path,
      );

      await source.registerExternalDonation(donor: donor, donation: donation);
      await source.registerExternalDonation(donor: donor, donation: donation);

      expect(requests, hasLength(2));
      final first = (requests[0].data as FormData).files.single.value;
      final second = (requests[1].data as FormData).files.single.value;
      expect(first, isA<MultipartFile>());
      expect(second, isA<MultipartFile>());
      expect(identical(first, second), isFalse);
      final firstForm = requests[0].data as FormData;
      final fields = Map.fromEntries(firstForm.fields);
      expect(fields['donanteExterno'], jsonEncode(donor.toJson()));
    },
  );

  test('missing photo is reported before sending the request', () async {
    final directory = await Directory.systemTemp.createTemp(
      'donaty-missing-image-',
    );
    addTearDown(() => directory.delete(recursive: true));

    final requests = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://test.example'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          handler.resolve(
            Response(requestOptions: options, data: {'msg': 'Unexpected'}),
          );
        },
      ),
    );
    addTearDown(() => dio.close(force: true));

    final source = DonationRemoteDataSource(dio);
    final imagePath = '${directory.path}/cache_scaled_missing.jpg';
    await expectLater(
      source.registerExternalDonation(
        donor: const ExternalDonorInput(
          nombre: 'Ana',
          apellido: 'Paz',
          telefono: '0999999999',
        ),
        donation: DonationInput(
          campanaId: 'campaign-1',
          categoriaId: 'category-1',
          categoria: 'Ropa',
          descripcion: 'Abrigo usado',
          nombreBien: 'Abrigo',
          cantidad: 1,
          direccionEntrega: '',
          telefonoContacto: '0999999999',
          imagePath: imagePath,
        ),
      ),
      throwsA(
        isA<Failure>().having(
          (failure) => failure.message,
          'message',
          contains('La foto seleccionada ya no está disponible'),
        ),
      ),
    );
    expect(requests, isEmpty);
  });
}
