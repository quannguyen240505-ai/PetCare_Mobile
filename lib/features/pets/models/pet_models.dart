class Pet {
  final bool hasUploadedPhoto;
  const Pet({
    this.hasUploadedPhoto = false,
    required this.id,
    required this.ownerUserId,
    required this.name,
    required this.species,
    required this.createdAt,
    required this.updatedAt,
    this.customSpecies,
    this.breed,
    this.sex,
    this.dateOfBirth,
    this.estimatedAgeMonths,
    this.weightKg,
    this.photoUrl,
    this.color,
    this.identifyingMarks,
    this.microchipNumber,
    this.isNeutered,
    this.dietaryRequirements,
    this.allergies,
    this.vaccinationNotes,
    this.documentUrl,
    this.healthNotes,
    this.behaviorNotes,
    this.medications,
    this.parasitePrevention,
    this.veterinaryContact,
    this.careInstructions,
  });

  final String id;
  final String ownerUserId;
  final String name;
  final String species;
  final String? customSpecies;
  final String? breed;
  final String? sex;
  final String? dateOfBirth;
  final int? estimatedAgeMonths;
  final num? weightKg;
  final String? photoUrl;
  final String? color;
  final String? identifyingMarks;
  final String? microchipNumber;
  final bool? isNeutered;
  final String? dietaryRequirements;
  final String? allergies;
  final String? vaccinationNotes;
  final String? documentUrl;
  final String? healthNotes;
  final String? behaviorNotes;
  final String? medications;
  final String? parasitePrevention;
  final String? veterinaryContact;
  final String? careInstructions;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Pet.fromJson(Object? value) {
    final json = value as Map<String, dynamic>;
    return Pet(
      id: json['id'] as String,
      ownerUserId: json['ownerUserId'] as String,
      name: json['name'] as String,
      species: json['species'] as String,
      customSpecies: json['customSpecies'] as String?,
      breed: json['breed'] as String?,
      sex: json['sex'] as String?,
      dateOfBirth: json['dateOfBirth'] as String?,
      estimatedAgeMonths: json['estimatedAgeMonths'] as int?,
      weightKg: json['weightKg'] as num?,
      hasUploadedPhoto: json['hasUploadedPhoto'] == true,
      photoUrl: json['photoUrl'] as String?,
      color: json['color'] as String?,
      identifyingMarks: json['identifyingMarks'] as String?,
      microchipNumber: json['microchipNumber'] as String?,
      isNeutered: json['isNeutered'] as bool?,
      dietaryRequirements: json['dietaryRequirements'] as String?,
      allergies: json['allergies'] as String?,
      vaccinationNotes: json['vaccinationNotes'] as String?,
      documentUrl: json['documentUrl'] as String?,
      healthNotes: json['healthNotes'] as String?,
      behaviorNotes: json['behaviorNotes'] as String?,
      medications: json['medications'] as String?,
      parasitePrevention: json['parasitePrevention'] as String?,
      veterinaryContact: json['veterinaryContact'] as String?,
      careInstructions: json['careInstructions'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}

class PetInput {
  const PetInput({
    required this.name,
    required this.species,
    this.customSpecies,
    this.breed,
    this.sex,
    this.dateOfBirth,
    this.estimatedAgeMonths,
    this.weightKg,
    this.photoUrl,
    this.color,
    this.identifyingMarks,
    this.microchipNumber,
    this.isNeutered,
    this.dietaryRequirements,
    this.allergies,
    this.vaccinationNotes,
    this.documentUrl,
    this.healthNotes,
    this.behaviorNotes,
    this.medications,
    this.parasitePrevention,
    this.veterinaryContact,
    this.careInstructions,
  });

  final String name;
  final String species;
  final String? customSpecies;
  final String? breed;
  final String? sex;
  final String? dateOfBirth;
  final int? estimatedAgeMonths;
  final num? weightKg;
  final String? photoUrl;
  final String? color;
  final String? identifyingMarks;
  final String? microchipNumber;
  final bool? isNeutered;
  final String? dietaryRequirements;
  final String? allergies;
  final String? vaccinationNotes;
  final String? documentUrl;
  final String? healthNotes;
  final String? behaviorNotes;
  final String? medications;
  final String? parasitePrevention;
  final String? veterinaryContact;
  final String? careInstructions;

  Map<String, Object?> toJson() => {
    'name': name.trim(),
    'species': species,
    'customSpecies': customSpecies,
    'breed': breed,
    'sex': sex,
    'dateOfBirth': dateOfBirth,
    'estimatedAgeMonths': estimatedAgeMonths,
    'weightKg': weightKg,
    'photoUrl': photoUrl,
    'color': color,
    'identifyingMarks': identifyingMarks,
    'microchipNumber': microchipNumber,
    'isNeutered': isNeutered,
    'dietaryRequirements': dietaryRequirements,
    'allergies': allergies,
    'vaccinationNotes': vaccinationNotes,
    'documentUrl': documentUrl,
    'healthNotes': healthNotes,
    'behaviorNotes': behaviorNotes,
    'medications': medications,
    'parasitePrevention': parasitePrevention,
    'veterinaryContact': veterinaryContact,
    'careInstructions': careInstructions,
  };
}
