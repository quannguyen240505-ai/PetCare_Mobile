import 'package:flutter/services.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/features/pets/models/pet_records.dart';

class PetDocumentDevice {
  const PetDocumentDevice();
  static const _channel = MethodChannel('petcare/pet_documents');

  Future<SelectedPetDocument?> pick() async {
    try {
      final value = await _channel.invokeMapMethod<String, Object?>('pick');
      if (value == null) return null;
      return SelectedPetDocument(
        value['name'] as String,
        value['bytes'] as Uint8List,
      );
    } on PlatformException catch (error) {
      throw AppFailure(error.code);
    } on MissingPluginException {
      throw const AppFailure('PET_DOCUMENT_IO');
    }
  }

  Future<bool> save(PetDocument document, Uint8List bytes) async {
    try {
      return await _channel.invokeMethod<bool>('save', {
            'name': document.fileName,
            'mime': document.contentType,
            'bytes': bytes,
          }) ??
          false;
    } on PlatformException catch (error) {
      throw AppFailure(error.code);
    } on MissingPluginException {
      throw const AppFailure('PET_DOCUMENT_IO');
    }
  }
}
