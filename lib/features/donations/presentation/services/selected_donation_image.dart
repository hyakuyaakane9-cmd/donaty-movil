import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class SelectedDonationImage {
  final XFile file;

  const SelectedDonationImage._(this.file);

  String get path => file.path;

  static Future<SelectedDonationImage> fromBytes(
    List<int> bytes,
    String extension,
  ) async {
    if (bytes.isEmpty) {
      throw const FileSystemException('La imagen seleccionada está vacía.');
    }

    final supportDirectory = await getApplicationSupportDirectory();
    final directory = Directory(
      '${supportDirectory.path}/donaty_movil_selected_image_'
      '${DateTime.now().microsecondsSinceEpoch}',
    );
    try {
      await directory.create(recursive: true);
      final filename =
          'donation_${DateTime.now().microsecondsSinceEpoch}.$extension';
      final file = File('${directory.path}/$filename');
      await file.writeAsBytes(bytes, flush: true);
      return SelectedDonationImage._(XFile(file.path));
    } catch (_) {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
      rethrow;
    }
  }

  static Future<void> deletePath(String path) async {
    final file = File(path);
    final supportDirectory = await getApplicationSupportDirectory();
    final ownedPrefix = '${supportDirectory.path}/donaty_movil_selected_image_';
    final directory = file.parent;
    if (!directory.path.startsWith(ownedPrefix) ||
        directory.parent.path != supportDirectory.path) {
      return;
    }
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  Future<void> delete() async {
    await deletePath(file.path);
  }
}
