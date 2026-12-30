import 'dart:typed_data';

enum PetDocumentKind {
  certificate('VaccinationCertificate', 'Chứng nhận tiêm phòng'),
  health('HealthRecord', 'Hồ sơ sức khỏe'),
  other('Other', 'Giấy tờ khác');

  const PetDocumentKind(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

class PetDocument {
  const PetDocument(
    this.id,
    this.title,
    this.kind,
    this.fileName,
    this.contentType,
    this.sizeBytes,
    this.uploadedAt,
    this.version,
    this.vaccinationId,
  );

  final String id, title, fileName, contentType, version;
  final String? vaccinationId;
  final PetDocumentKind kind;
  final int sizeBytes;
  final DateTime uploadedAt;

  factory PetDocument.fromJson(Object? value) {
    final json = value as Map<String, dynamic>;
    final kind = PetDocumentKind.values
        .where((kind) => kind.apiValue == json['kind'])
        .firstOrNull;
    if (kind == null) throw const FormatException('Invalid document kind');
    return PetDocument(
      json['id'] as String,
      json['title'] as String,
      kind,
      json['fileName'] as String,
      json['contentType'] as String,
      json['sizeBytes'] as int,
      DateTime.parse(json['uploadedAt'] as String),
      json['version'] as String,
      json['vaccinationId'] as String?,
    );
  }
}

class Vaccination {
  const Vaccination(
    this.id,
    this.name,
    this.administeredOn,
    this.nextDueOn,
    this.provider,
    this.notes,
    this.version,
  );
  final String id, name, administeredOn, version;
  final String? nextDueOn, provider, notes;

  factory Vaccination.fromJson(Object? value) {
    final json = value as Map<String, dynamic>;
    return Vaccination(
      json['id'] as String,
      json['vaccineName'] as String,
      json['administeredOn'] as String,
      json['nextDueOn'] as String?,
      json['provider'] as String?,
      json['notes'] as String?,
      json['version'] as String,
    );
  }
}

class SelectedPetDocument {
  const SelectedPetDocument(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

typedef PetRecords = ({
  List<PetDocument> documents,
  List<Vaccination> vaccinations,
});
