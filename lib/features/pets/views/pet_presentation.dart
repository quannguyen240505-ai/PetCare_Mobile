import 'package:flutter/material.dart';
import 'package:petcare_mobile/features/pets/models/pet_models.dart';

enum PetSpecies {
  dog('Dog', 'Chó', Icons.pets_rounded, 'dog cun puppy'),
  cat('Cat', 'Mèo', Icons.pets_outlined, 'cat meo kitten'),
  rabbit('Rabbit', 'Thỏ', Icons.cruelty_free_rounded, 'rabbit tho bunny'),
  hamster('Hamster', 'Hamster', Icons.savings_outlined, 'chuot hamster'),
  bird('Bird', 'Chim', Icons.flutter_dash_rounded, 'bird chim vet'),
  turtle('Turtle', 'Rùa', Icons.eco_rounded, 'turtle rua'),
  fish('Fish', 'Cá', Icons.water_rounded, 'fish ca'),
  guineaPig(
    'GuineaPig',
    'Bọ ú',
    Icons.grass_rounded,
    'guinea pig bo u chuot lang',
  ),
  ferret('Ferret', 'Chồn sương', Icons.park_outlined, 'ferret chon suong'),
  other(
    'Other',
    'Loài khác',
    Icons.more_horiz_rounded,
    'other loai khac tuy chinh',
  );

  const PetSpecies(this.code, this.label, this.icon, this.keywords);
  final String code;
  final String label;
  final IconData icon;
  final String keywords;

  String get symbol => switch (this) {
    dog => '🐶',
    cat => '🐱',
    rabbit => '🐰',
    hamster => '🐹',
    bird => '🐦',
    turtle => '🐢',
    fish => '🐟',
    guineaPig => '🐾',
    ferret => '🦦',
    other => '🐾',
  };

  static PetSpecies fromCode(String code) =>
      values.firstWhere((item) => item.code == code, orElse: () => other);

  bool matches(String query) =>
      _normalize('$label $code $keywords').contains(_normalize(query));
}

class PetSpeciesAvatar extends StatelessWidget {
  const PetSpeciesAvatar(this.species, {super.key});
  final PetSpecies species;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: Text(
            species.symbol,
            textScaler: TextScaler.noScaling,
            style: const TextStyle(fontSize: 24),
          ),
        ),
      ),
    ),
  );
}

String _normalize(String input) {
  var text = input.toLowerCase().trim();
  const accents = {
    'a': 'àáảãạăằắẳẵặâầấẩẫậ',
    'e': 'èéẻẽẹêềếểễệ',
    'i': 'ìíỉĩị',
    'o': 'òóỏõọôồốổỗộơờớởỡợ',
    'u': 'ùúủũụưừứửữự',
    'y': 'ỳýỷỹỵ',
    'd': 'đ',
  };
  for (final entry in accents.entries) {
    text = text.replaceAll(RegExp('[${entry.value}]'), entry.key);
  }
  return text.replaceAll(RegExp(r'[\u0300-\u036f]'), '');
}

String petSpeciesLabel(Pet pet) =>
    pet.customSpecies ?? PetSpecies.fromCode(pet.species).label;

String vietnamesePetDate(String isoDate) =>
    isoDate.split('-').reversed.join('/');

String petWeightLabel(num weightKg) => '${petWeightInput(weightKg)} kg';

String petWeightInput(num weightKg) => weightKg
    .toStringAsFixed(3)
    .replaceFirst(RegExp(r'\.?0+$'), '')
    .replaceAll('.', ',');

num? parsePetWeight(String value) {
  final normalized = value.trim().replaceAll(',', '.');
  if (!RegExp(r'^(?:\d+(?:\.\d{1,3})?|\.\d{1,3})$').hasMatch(normalized)) {
    return null;
  }
  final weight = num.tryParse(normalized);
  return weight != null && weight >= 0.001 && weight <= 250 ? weight : null;
}
