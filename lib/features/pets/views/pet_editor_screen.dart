import 'package:petcare_mobile/features/pets/views/pet_photo_avatar.dart';
import 'package:petcare_mobile/features/pets/views/pet_photo_picker.dart';
import 'package:flutter/material.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/features/pets/models/pet_models.dart';
import 'package:petcare_mobile/features/pets/services/pet_actions.dart';
import 'package:petcare_mobile/features/pets/views/pet_records_screen.dart';
import 'package:petcare_mobile/features/pets/views/pet_presentation.dart';
import 'package:petcare_mobile/features/pets/views/pet_species_picker.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/widgets/confirmation_dialog.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';

enum _AgeMode {
  unknown('Chưa rõ độ tuổi'),
  birthDate('Biết ngày sinh'),
  estimated('Biết tuổi ước lượng');

  const _AgeMode(this.label);
  final String label;
}

class PetEditorScreen extends StatefulWidget {
  const PetEditorScreen({super.key, required this.actions, this.id});
  final PetActions actions;
  final String? id;

  @override
  State<PetEditorScreen> createState() => _PetEditorScreenState();
}

class _PetEditorScreenState extends State<PetEditorScreen> {
  final _form = GlobalKey<FormState>();
  final _fields = <String, TextEditingController>{};
  PetSpecies? _species;
  _AgeMode _ageMode = _AgeMode.unknown;
  String? _sex;
  bool? _neutered;
  String? _birthDate;
  bool _loading = false;
  bool _saving = false;
  AppFailure? _failure;
  Pet? _pet;
  final _photoPicker = PetPhotoPicker();
  SelectedPetPhoto? _selectedPhoto;
  String? _createdPetId;
  bool _removePhoto = false;
  bool _pickingPhoto = false;

  String? get _effectiveId => widget.id ?? _createdPetId;

  TextEditingController _controller(String key) =>
      _fields.putIfAbsent(key, TextEditingController.new);
  String? _value(String key) {
    final value = _controller(key).text.trim();
    return value.isEmpty ? null : value;
  }

  @override
  void initState() {
    super.initState();
    if (widget.id != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
  }

  Future<void> _load() async {
    if (_loading || widget.id == null) return;
    setState(() {
      _loading = true;
      _failure = null;
    });
    final result = await widget.actions.get(widget.id!);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failure = result.failure;
      _pet = result.data;
      if (result.data case final pet?) _fill(pet);
    });
  }

  void _fill(Pet pet) {
    _species = PetSpecies.fromCode(pet.species);
    _sex = pet.sex;
    _birthDate = pet.dateOfBirth;
    _ageMode = _birthDate != null
        ? _AgeMode.birthDate
        : pet.estimatedAgeMonths != null
        ? _AgeMode.estimated
        : _AgeMode.unknown;
    _neutered = pet.isNeutered;
    final values = <String, String?>{
      'name': pet.name,
      'customSpecies': pet.customSpecies,
      'breed': pet.breed,
      'age': pet.estimatedAgeMonths?.toString(),
      'weight': pet.weightKg == null ? null : petWeightInput(pet.weightKg!),
      'photoUrl': pet.photoUrl,
      'color': pet.color,
      'identifyingMarks': pet.identifyingMarks,
      'microchipNumber': pet.microchipNumber,
      'dietaryRequirements': pet.dietaryRequirements,
      'allergies': pet.allergies,
      'vaccinationNotes': pet.vaccinationNotes,
      'documentUrl': pet.documentUrl,
      'healthNotes': pet.healthNotes,
      'behaviorNotes': pet.behaviorNotes,
      'medications': pet.medications,
      'parasitePrevention': pet.parasitePrevention,
      'veterinaryContact': pet.veterinaryContact,
      'careInstructions': pet.careInstructions,
    };
    for (final entry in values.entries) {
      _controller(entry.key).text = entry.value ?? '';
    }
  }

  Future<void> _pickSpecies(FormFieldState<PetSpecies> field) async {
    final species = await Navigator.of(context).push<PetSpecies>(
      MaterialPageRoute(builder: (_) => PetSpeciesPicker(selected: _species)),
    );
    if (!mounted || species == null) return;
    field.didChange(species);
    setState(() {
      _species = species;
      if (species != PetSpecies.other) _controller('customSpecies').clear();
    });
  }

  Future<void> _pickBirthDate(FormFieldState<String> field) async {
    final vietnamNow = DateTime.now().toUtc().add(const Duration(hours: 7));
    final today = DateTime(vietnamNow.year, vietnamNow.month, vietnamNow.day);
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(1),
      lastDate: today,
      initialDate: _birthDate == null ? today : DateTime.parse(_birthDate!),
      helpText: 'Ngày sinh',
    );
    if (date != null && mounted) {
      final isoDate =
          '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      field.didChange(isoDate);
      setState(() => _birthDate = isoDate);
    }
  }

  void _chooseAgeMode(_AgeMode? mode) {
    if (mode == null || mode == _ageMode) return;
    setState(() {
      _ageMode = mode;
      if (mode != _AgeMode.birthDate) _birthDate = null;
      if (mode != _AgeMode.estimated) _controller('age').clear();
    });
  }

  Future<void> _pickPhoto() async {
    if (_saving || _pickingPhoto) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _pickingPhoto = true;
      _failure = null;
    });

    try {
      final selected = await _photoPicker.pick(context);

      if (!mounted || selected == null) return;

      setState(() {
        _selectedPhoto = selected;
        _removePhoto = false;
      });
    } on AppFailure catch (failure) {
      if (mounted) setState(() => _failure = failure);
    } catch (_) {
      if (mounted) {
        setState(() {
          _failure = const AppFailure('PET_PHOTO_PICK_FAILED');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _pickingPhoto = false);
      }
    }
  }

  Widget _photoSection() {
    final hasPhoto = _pet?.hasUploadedPhoto == true || _pet?.photoUrl != null;

    final busy = _saving || _pickingPhoto;

    return Column(
      children: [
        PetPhotoAvatar(
          pet: _removePhoto ? null : _pet,
          actions: widget.actions,
          size: 116,
          preview: _selectedPhoto?.bytes,
          fallback: ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Center(
              child: Icon(_species?.icon ?? Icons.pets_outlined, size: 48),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _selectedPhoto != null
              ? 'Ảnh mới sẽ được lưu cùng hồ sơ'
              : _removePhoto
              ? 'Ảnh sẽ được xóa khi lưu'
              : 'Ảnh đại diện thú cưng',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: busy ? null : _pickPhoto,
          icon: const Icon(Icons.add_a_photo_outlined),
          label: Text(
            hasPhoto || _selectedPhoto != null ? 'Đổi ảnh' : 'Thêm ảnh',
          ),
        ),
        if (_selectedPhoto != null)
          TextButton(
            onPressed: busy
                ? null
                : () => setState(() => _selectedPhoto = null),
            child: const Text('Hủy ảnh vừa chọn'),
          ),
        if (hasPhoto && !_removePhoto)
          TextButton.icon(
            onPressed: busy
                ? null
                : () => setState(() {
                    _selectedPhoto = null;
                    _removePhoto = true;
                  }),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Xóa ảnh hiện tại'),
          ),
        if (_removePhoto)
          TextButton(
            onPressed: busy ? null : () => setState(() => _removePhoto = false),
            child: const Text('Hoàn tác xóa ảnh'),
          ),
        const Text('JPG, PNG, WebP - Tối đa 5 MB', textAlign: TextAlign.center),
        if (_pickingPhoto) const LinearProgressIndicator(),
        const SizedBox(height: AppSpacing.large),
      ],
    );
  }

  Future<void> _save() async {
    if (_saving || _pickingPhoto) return;
    FocusScope.of(context).unfocus();
    final invalidFields = _form.currentState!.validateGranularly();
    if (invalidFields.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final first = invalidFields.first;
        if (mounted && first.mounted) {
          Scrollable.ensureVisible(first.context, alignment: 0.15);
        }
      });
      return;
    }
    setState(() {
      _saving = true;
      _failure = null;
    });
    final input = PetInput(
      name: _controller('name').text,
      species: _species!.code,
      customSpecies: _species == PetSpecies.other
          ? _value('customSpecies')
          : null,
      breed: _value('breed'),
      sex: _sex,
      dateOfBirth: _ageMode == _AgeMode.birthDate ? _birthDate : null,
      estimatedAgeMonths: _ageMode == _AgeMode.estimated
          ? int.parse(_value('age')!)
          : null,
      weightKg: parsePetWeight(_value('weight') ?? ''),
      photoUrl: _value('photoUrl'),
      color: _value('color'),
      identifyingMarks: _value('identifyingMarks'),
      microchipNumber: _value('microchipNumber'),
      isNeutered: _neutered,
      dietaryRequirements: _value('dietaryRequirements'),
      allergies: _value('allergies'),
      vaccinationNotes: _value('vaccinationNotes'),
      documentUrl: _value('documentUrl'),
      healthNotes: _value('healthNotes'),
      behaviorNotes: _value('behaviorNotes'),
      medications: _value('medications'),
      parasitePrevention: _value('parasitePrevention'),
      veterinaryContact: _value('veterinaryContact'),
      careInstructions: _value('careInstructions'),
    );
    final id = _effectiveId;

    final result = id == null
        ? await widget.actions.create(input)
        : await widget.actions.update(id, input);

    if (!mounted) return;

    final saved = result.data;

    if (saved == null) {
      setState(() {
        _saving = false;
        _failure = result.failure;
      });
      return;
    }

    setState(() {
      _pet = saved;
      if (widget.id == null) {
        _createdPetId = saved.id;
      }
    });

    final selected = _selectedPhoto;

    if (selected != null || _removePhoto) {
      final photoResult = selected != null
          ? await widget.actions.uploadPhoto(
              saved.id,
              selected.bytes,
              selected.filename,
            )
          : await widget.actions.deletePhoto(saved.id);

      if (!mounted) return;

      if (photoResult.data == null) {
        setState(() {
          _saving = false;
          _failure =
              photoResult.failure ?? const AppFailure('INVALID_RESPONSE');
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Đã lưu hồ sơ nhưng chưa cập nhật ảnh. '
              'Bạn có thể bấm lưu để thử lại.',
            ),
          ),
        );
        return;
      }

      _pet = photoResult.data;
      _selectedPhoto = null;
      _removePhoto = false;
    }

    Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    if (_saving || _pickingPhoto || _effectiveId == null) return;
    final approved = await showDialog<bool>(
      context: context,
      builder: (_) => ConfirmationDialog(
        title: 'Xóa hồ sơ thú cưng?',
        message: 'Hồ sơ sẽ không còn xuất hiện trong danh sách của bạn.',
        icon: Icons.delete_outline,
        confirmLabel: 'Xóa hồ sơ',
        destructive: true,
      ),
    );
    if (approved != true || !mounted || _saving) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    final result = await widget.actions.delete(_effectiveId!);
    if (!mounted) return;
    if (result.data == true) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _failure = result.failure;
      });
    }
  }

  Widget _text(
    String key,
    String label, {
    int maxLength = 100,
    int lines = 1,
    String? helperText,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.medium),
    child: TextFormField(
      controller: _controller(key),
      enabled: !_saving,
      maxLength: maxLength,
      maxLines: lines,
      keyboardType: keyboardType,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: label,
        alignLabelWithHint: lines > 1,
        counterText: '',
        helperText: helperText,
        helperMaxLines: 3,
        errorMaxLines: 3,
      ),
      validator: validator,
    ),
  );

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.medium),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _pickerButton({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onPressed,
    String? error,
  }) => Semantics(
    button: true,
    enabled: !_saving,
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadius.control),
      onTap: _saving ? null : onPressed,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          prefixIcon: Icon(icon),
          suffixIcon: const Icon(Icons.expand_more_rounded),
          errorText: error,
          errorMaxLines: 3,
        ),
        child: Text(value, softWrap: true),
      ),
    ),
  );

  String? _https(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    return uri?.scheme == 'https' &&
            uri?.hasAuthority == true &&
            uri!.userInfo.isEmpty
        ? null
        : 'Cần đường dẫn HTTPS hợp lệ';
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope<bool>(
    canPop: !_saving && !_pickingPhoto,
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.id == null ? 'Thêm thú cưng' : 'Hồ sơ thú cưng'),
        actions: [
          if (_effectiveId != null &&
              _pet != null &&
              widget.actions.records != null)
            IconButton(
              tooltip: 'Giấy tờ và tiêm phòng',
              onPressed: _saving || _pickingPhoto
                  ? null
                  : () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => PetRecordsScreen(
                          petId: _effectiveId!,
                          actions: widget.actions.records!,
                        ),
                      ),
                    ),
              icon: const Icon(Icons.folder_shared_outlined),
            ),
        ],
      ),
      body: ScreenBody(
        maxWidth: 600,
        child: _loading
            ? const LinearProgressIndicator(semanticsLabel: 'Đang tải hồ sơ')
            : widget.id != null && _pet == null
            ? Column(
                children: [
                  if (_failure case final failure?) FailureNotice(failure),
                  OutlinedButton(
                    onPressed: _load,
                    child: const Text('Thử lại'),
                  ),
                ],
              )
            : Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.actions.supportsPhotos) _photoSection(),
                    _text(
                      'name',
                      'Tên thú cưng *',
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Nhập tên thú cưng'
                          : null,
                    ),
                    FormField<PetSpecies>(
                      initialValue: _species,
                      validator: (value) =>
                          value == null ? 'Chọn loài thú cưng' : null,
                      builder: (field) => _pickerButton(
                        label: 'Loài thú cưng *',
                        value: field.value?.label ?? 'Chọn loài',
                        icon: field.value?.icon ?? Icons.pets_outlined,
                        error: field.errorText,
                        onPressed: () => _pickSpecies(field),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.medium),
                    if (_species == PetSpecies.other)
                      _text(
                        'customSpecies',
                        'Tên loài khác *',
                        maxLength: 80,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Nhập tên loài'
                            : null,
                      ),
                    _text('breed', 'Giống'),
                    DropdownButtonFormField<String?>(
                      initialValue: _sex,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Giới tính'),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('Chưa rõ')),
                        DropdownMenuItem(value: 'Male', child: Text('Đực')),
                        DropdownMenuItem(value: 'Female', child: Text('Cái')),
                        DropdownMenuItem(
                          value: 'Unknown',
                          child: Text('Không xác định'),
                        ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _sex = value),
                    ),
                    const SizedBox(height: AppSpacing.large),
                    _section('Độ tuổi và cân nặng'),
                    DropdownButtonFormField<_AgeMode>(
                      key: const ValueKey('pet-age-mode'),
                      initialValue: _ageMode,
                      isExpanded: true,
                      itemHeight: null,
                      decoration: const InputDecoration(
                        labelText: 'Thông tin độ tuổi',
                      ),
                      items: [
                        for (final mode in _AgeMode.values)
                          DropdownMenuItem(
                            value: mode,
                            child: Text(mode.label),
                          ),
                      ],
                      onChanged: _saving ? null : _chooseAgeMode,
                    ),
                    const SizedBox(height: AppSpacing.medium),
                    if (_ageMode == _AgeMode.birthDate) ...[
                      FormField<String>(
                        initialValue: _birthDate,
                        validator: (value) =>
                            value == null ? 'Chọn ngày sinh' : null,
                        builder: (field) => _pickerButton(
                          label: 'Ngày sinh *',
                          value: field.value == null
                              ? 'Chọn ngày sinh'
                              : vietnamesePetDate(field.value!),
                          icon: Icons.calendar_month_outlined,
                          error: field.errorText,
                          onPressed: () => _pickBirthDate(field),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.medium),
                    ],
                    if (_ageMode == _AgeMode.estimated)
                      _text(
                        'age',
                        'Tuổi ước lượng (tháng) *',
                        maxLength: 3,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          final age = int.tryParse(value?.trim() ?? '');
                          return age == null || age < 0 || age > 360
                              ? 'Nhập từ 0 đến 360 tháng'
                              : null;
                        },
                      ),
                    _text(
                      'weight',
                      'Cân nặng (kg)',
                      maxLength: 7,
                      helperText: 'Tối đa 3 số lẻ. Ví dụ 0,025 kg.',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        return parsePetWeight(value) == null
                            ? 'Nhập từ 0,001 đến 250 kg với tối đa 3 số lẻ'
                            : null;
                      },
                    ),
                    _section('Đặc điểm nhận dạng'),
                    _text('color', 'Màu sắc'),
                    _text(
                      'identifyingMarks',
                      'Dấu hiệu nhận dạng',
                      maxLength: 500,
                      lines: 2,
                    ),
                    _text('microchipNumber', 'Mã microchip'),
                    DropdownButtonFormField<bool?>(
                      initialValue: _neutered,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Đã triệt sản',
                      ),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('Chưa rõ')),
                        DropdownMenuItem(value: true, child: Text('Có')),
                        DropdownMenuItem(value: false, child: Text('Không')),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _neutered = value),
                    ),
                    const SizedBox(height: AppSpacing.large),
                    _section('Chăm sóc và sức khỏe'),
                    _text(
                      'dietaryRequirements',
                      'Chế độ ăn',
                      maxLength: 1000,
                      lines: 2,
                    ),
                    _text('allergies', 'Dị ứng', maxLength: 1000, lines: 2),
                    _text(
                      'vaccinationNotes',
                      'Thông tin tiêm phòng',
                      maxLength: 2000,
                      lines: 3,
                    ),
                    _text(
                      'healthNotes',
                      'Lưu ý sức khỏe',
                      maxLength: 2000,
                      lines: 3,
                    ),
                    _text(
                      'behaviorNotes',
                      'Hành vi',
                      maxLength: 1000,
                      lines: 2,
                    ),
                    _text(
                      'medications',
                      'Thuốc đang dùng',
                      maxLength: 1000,
                      lines: 2,
                    ),
                    _text(
                      'parasitePrevention',
                      'Tẩy giun / phòng ký sinh',
                      maxLength: 1000,
                      lines: 2,
                    ),
                    _text(
                      'veterinaryContact',
                      'Phòng khám liên hệ',
                      maxLength: 500,
                    ),
                    _text(
                      'careInstructions',
                      'Hướng dẫn chăm sóc',
                      maxLength: 2000,
                      lines: 3,
                    ),
                    if (_effectiveId != null &&
                        widget.actions.records != null) ...[
                      _section('Hồ sơ sức khỏe'),
                      OutlinedButton.icon(
                        onPressed: _saving || _pickingPhoto
                            ? null
                            : () => Navigator.of(context).push<void>(
                                MaterialPageRoute(
                                  builder: (_) => PetRecordsScreen(
                                    petId: _effectiveId!,
                                    actions: widget.actions.records!,
                                  ),
                                ),
                              ),
                        icon: const Icon(Icons.folder_shared_outlined),
                        label: const Text('Giấy tờ và tiêm phòng'),
                      ),
                      const SizedBox(height: AppSpacing.large),
                    ],
                    _section('Liên kết ảnh và giấy tờ'),
                    _text(
                      'photoUrl',
                      'Đường dẫn ảnh HTTPS',
                      maxLength: 500,
                      validator: _https,
                    ),
                    _text(
                      'documentUrl',
                      'Đường dẫn giấy tờ HTTPS',
                      maxLength: 500,
                      validator: _https,
                    ),
                    if (_failure case final failure?) ...[
                      FailureNotice(failure),
                      const SizedBox(height: AppSpacing.medium),
                    ],
                    FilledButton(
                      onPressed: _saving || _pickingPhoto ? null : _save,
                      child: Text(_saving ? 'Đang lưu...' : 'Lưu hồ sơ'),
                    ),
                    if (_effectiveId != null) ...[
                      const SizedBox(height: AppSpacing.small),
                      OutlinedButton.icon(
                        onPressed: _saving || _pickingPhoto ? null : _delete,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Xóa hồ sơ'),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    ),
  );
}
