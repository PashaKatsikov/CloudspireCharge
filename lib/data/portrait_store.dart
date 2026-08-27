import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

enum PortraitSource { camera, gallery }

/// Local sanctum portrait. Never uploaded; one file in documents is enough.
class PortraitStore {
  PortraitStore(this._directory);

  static const String fileName = 'sanctum_portrait.jpg';

  final Directory _directory;
  final ImagePicker _picker = ImagePicker();

  static Future<PortraitStore> open() async {
    final Directory docs = await getApplicationDocumentsDirectory();
    return PortraitStore(docs);
  }

  File get file => File('${_directory.path}/$fileName');

  bool get exists => file.existsSync();

  String? get pathOrNull => exists ? file.path : null;

  Future<String?> capture(PortraitSource source) async {
    final XFile? picked = await _picker.pickImage(
      source: source == PortraitSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 88,
    );
    if (picked == null) return pathOrNull;
    await file.writeAsBytes(await picked.readAsBytes(), flush: true);
    return file.path;
  }

  Future<void> clear() async {
    if (exists) await file.delete();
  }
}
