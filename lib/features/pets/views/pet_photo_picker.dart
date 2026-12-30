import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';

class SelectedPetPhoto {
  const SelectedPetPhoto(this.bytes, this.filename);

  final Uint8List bytes;
  final String filename;
}

class PetPhotoPicker {
  PetPhotoPicker({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<SelectedPetPhoto?> pick(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Chọn ảnh thú cưng',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Chụp ảnh'),
              subtitle: const Text('Sử dụng camera điện thoại'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn từ thư viện'),
              subtitle: const Text('Sử dụng ảnh có sẵn'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            TextButton(
              onPressed: () => Navigator.pop(sheetContext),
              child: const Text('Hủy'),
            ),
          ],
        ),
      ),
    );

    if (source == null || !context.mounted) return null;

    final file = await _picker.pickImage(
      source: source,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 85,
      requestFullMetadata: false,
    );

    if (file == null) return null;

    const maxBytes = 5 * 1024 * 1024;
    final length = await file.length();

    if (length <= 0 || length > maxBytes) {
      throw const AppFailure('INVALID_PET_PHOTO_SIZE');
    }

    final bytes = await file.readAsBytes();

    if (bytes.isEmpty || bytes.length > maxBytes) {
      throw const AppFailure('INVALID_PET_PHOTO_SIZE');
    }

    return SelectedPetPhoto(bytes, file.name);
  }
}
