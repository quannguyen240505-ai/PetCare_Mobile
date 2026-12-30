import 'package:petcare_mobile/features/pets/views/pet_photo_avatar.dart';
import 'package:flutter/material.dart';
import 'package:petcare_mobile/features/pets/models/pet_models.dart';
import 'package:petcare_mobile/features/pets/services/pet_actions.dart';
import 'package:petcare_mobile/features/pets/view_models/pet_list_view_model.dart';
import 'package:petcare_mobile/features/pets/views/pet_editor_screen.dart';
import 'package:petcare_mobile/features/pets/views/pet_presentation.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/widgets/empty_state.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';

class PetListScreen extends StatefulWidget {
  const PetListScreen({super.key, required this.actions});
  final PetActions actions;

  @override
  State<PetListScreen> createState() => _PetListScreenState();
}

class _PetListScreenState extends State<PetListScreen> {
  late final PetListViewModel _model = PetListViewModel(widget.actions);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _model.load();
    });
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _open([Pet? pet]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PetEditorScreen(actions: widget.actions, id: pet?.id),
      ),
    );
    if (mounted && (changed == true || widget.actions.supportsPhotos)) {
      await _model.load();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: const Text('Thú cưng của tôi'),
        actions: [
          IconButton(
            tooltip: 'Tải lại danh sách',
            onPressed: _model.busy ? null : _model.load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ScreenBody(
        maxWidth: 600,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _model.busy ? null : () => _open(),
              icon: const Icon(Icons.add),
              label: const Text('Thêm thú cưng'),
            ),
            const SizedBox(height: AppSpacing.large),
            if (_model.busy ||
                (_model.pets == null && _model.failure == null)) ...[
              const LinearProgressIndicator(
                semanticsLabel: 'Đang tải thú cưng',
              ),
              const SizedBox(height: AppSpacing.medium),
              const Text('Đang tải hồ sơ…'),
            ] else if (_model.failure case final failure?) ...[
              FailureNotice(failure),
              const SizedBox(height: AppSpacing.medium),
              OutlinedButton(
                onPressed: _model.load,
                child: const Text('Thử lại'),
              ),
            ] else if (_model.pets case final pets?)
              if (pets.isEmpty)
                const EmptyState(
                  title: 'Chưa có thú cưng',
                  message: 'Thêm hồ sơ để lưu thông tin chăm sóc của bé.',
                )
              else
                for (final pet in pets) ...[
                  _PetCard(
                    key: ValueKey(pet.id),
                    pet: pet,
                    actions: widget.actions,
                    onTap: () => _open(pet),
                  ),
                  const SizedBox(height: AppSpacing.small),
                ],
          ],
        ),
      ),
    ),
  );
}

class _PetCard extends StatelessWidget {
  const _PetCard({
    super.key,
    required this.pet,
    required this.actions,
    required this.onTap,
  });
  final Pet pet;
  final PetActions actions;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metadata = <String>[
      petSpeciesLabel(pet),
      if (pet.breed != null) pet.breed!,
      if (pet.dateOfBirth != null)
        'Sinh ${vietnamesePetDate(pet.dateOfBirth!)}'
      else if (pet.estimatedAgeMonths != null)
        '${pet.estimatedAgeMonths} tháng tuổi',
      if (pet.weightKg != null) petWeightLabel(pet.weightKg!),
    ];
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PetPhotoAvatar(
                pet: pet,
                actions: actions,
                fallback: PetSpeciesAvatar(PetSpecies.fromCode(pet.species)),
              ),
              const SizedBox(width: AppSpacing.medium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pet.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.tiny),
                    Text(
                      metadata.join(' · '),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.small),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
