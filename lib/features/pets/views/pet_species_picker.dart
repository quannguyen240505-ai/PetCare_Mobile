import 'package:flutter/material.dart';
import 'package:petcare_mobile/features/pets/views/pet_presentation.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';

class PetSpeciesPicker extends StatefulWidget {
  const PetSpeciesPicker({super.key, required this.selected});
  final PetSpecies? selected;

  @override
  State<PetSpeciesPicker> createState() => _PetSpeciesPickerState();
}

class _PetSpeciesPickerState extends State<PetSpeciesPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final choices = PetSpecies.values
        .where((species) => species.matches(_query))
        .toList();
    if (!choices.contains(PetSpecies.other)) choices.add(PetSpecies.other);
    return Scaffold(
      appBar: AppBar(title: const Text('Chọn loài thú cưng')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.medium),
                  child: TextField(
                    onChanged: (value) => setState(() => _query = value),
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded),
                      labelText: 'Tìm loài',
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.medium,
                    ),
                    itemCount: choices.length,
                    itemBuilder: (context, index) {
                      final species = choices[index];
                      final selected = species == widget.selected;
                      return ListTile(
                        leading: PetSpeciesAvatar(species),
                        title: Text(species.label),
                        subtitle:
                            species == PetSpecies.other && choices.length == 1
                            ? const Text(
                                'Không tìm thấy loài phù hợp. Bạn có thể nhập tên riêng.',
                              )
                            : null,
                        selected: selected,
                        trailing: selected
                            ? const Icon(Icons.check_rounded)
                            : null,
                        onTap: () => Navigator.of(context).pop(species),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
