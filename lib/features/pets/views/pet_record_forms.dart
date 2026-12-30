import 'package:flutter/material.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/session/session_access.dart';
import 'package:petcare_mobile/features/pets/models/pet_records.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_record_repository.dart';
import 'package:petcare_mobile/features/pets/services/pet_document_device.dart';
import 'package:petcare_mobile/features/pets/views/pet_presentation.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';

abstract class _RecordFormState<T extends StatefulWidget> extends State<T> {
  final form = GlobalKey<FormState>();
  bool busy = false;
  AppFailure? failure;

  Future<void> submit(
    Future<AuthenticatedResult<bool>> Function() action,
  ) async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      failure = null;
    });
    final result = await action();
    if (!mounted) return;
    if (result.data == true) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        busy = false;
        failure = result.failure;
      });
    }
  }

  Widget layout(
    String title,
    List<Widget> fields,
    VoidCallback save,
    String busyLabel,
  ) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ScreenBody(
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final field in fields) ...[
              field,
              const SizedBox(height: AppSpacing.medium),
            ],
            if (busy) ...[
              LinearProgressIndicator(semanticsLabel: busyLabel),
              const SizedBox(height: AppSpacing.medium),
            ],
            if (failure case final error?) ...[
              FailureNotice(error),
              const SizedBox(height: AppSpacing.medium),
            ],
            FilledButton(
              onPressed: busy ? null : save,
              child: Text(busy ? busyLabel : 'Lưu'),
            ),
          ],
        ),
      ),
    ),
  );

  String? requiredText(String? value) => value == null || value.trim().isEmpty
      ? 'Vui lòng nhập thông tin này'
      : null;
}

class PetDocumentForm extends StatefulWidget {
  const PetDocumentForm({
    super.key,
    required this.petId,
    required this.actions,
    required this.device,
    required this.vaccinations,
    this.previous,
  });
  final String petId;
  final PetRecordActions actions;
  final PetDocumentDevice device;
  final List<Vaccination> vaccinations;
  final PetDocument? previous;

  @override
  State<PetDocumentForm> createState() => _PetDocumentFormState();
}

class _PetDocumentFormState extends _RecordFormState<PetDocumentForm> {
  late final _title = TextEditingController(text: widget.previous?.title);
  late PetDocumentKind _kind =
      widget.previous?.kind ?? PetDocumentKind.certificate;
  late String? _vaccination = widget.previous?.vaccinationId;
  SelectedPetDocument? _file;
  bool _picking = false;

  Future<void> _pick() async {
    setState(() => _picking = true);
    try {
      final selected = await widget.device.pick();
      if (!mounted || selected == null) return;
      setState(() {
        _file = selected;
        failure = null;
      });
    } on AppFailure catch (error) {
      if (mounted) setState(() => failure = error);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _save() {
    if (_picking) return;
    if (widget.previous == null && _file == null) {
      setState(() => failure = const AppFailure('PET_DOCUMENT_SELECT_FILE'));
      return;
    }
    submit(
      () => widget.actions.run(
        (repo, token) => repo.document(
          token,
          widget.petId,
          {
            'title': _title.text.trim(),
            'kind': _kind.apiValue,
            if (_kind == PetDocumentKind.certificate && _vaccination != null)
              'vaccinationId': _vaccination!,
          },
          previous: widget.previous,
          file: _file,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => layout(
    widget.previous == null ? 'Thêm giấy tờ' : 'Sửa giấy tờ',
    [
      TextFormField(
        controller: _title,
        enabled: !busy,
        maxLength: 100,
        decoration: const InputDecoration(labelText: 'Tên giấy tờ *'),
        validator: requiredText,
      ),
      DropdownButtonFormField<PetDocumentKind>(
        initialValue: _kind,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Loại giấy tờ'),
        items: [
          for (final kind in PetDocumentKind.values)
            DropdownMenuItem(value: kind, child: Text(kind.label)),
        ],
        onChanged: busy ? null : (value) => setState(() => _kind = value!),
      ),
      if (_kind == PetDocumentKind.certificate &&
          widget.vaccinations.isNotEmpty)
        DropdownButtonFormField<String?>(
          initialValue:
              widget.vaccinations.any((item) => item.id == _vaccination)
              ? _vaccination
              : null,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Lần tiêm liên quan'),
          items: [
            const DropdownMenuItem(value: null, child: Text('Không liên kết')),
            for (final vaccination in widget.vaccinations)
              DropdownMenuItem(
                value: vaccination.id,
                child: Text(vaccination.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: busy
              ? null
              : (value) => setState(() => _vaccination = value),
        ),
      if (widget.previous == null) ...[
        OutlinedButton.icon(
          onPressed: busy || _picking ? null : _pick,
          icon: const Icon(Icons.attach_file),
          label: Text(_file == null ? 'Chọn tệp' : 'Đổi tệp đã chọn'),
        ),
        Text(_file?.name ?? 'PDF, JPEG, PNG hoặc WebP · Tối đa 5 MB'),
      ],
    ],
    _save,
    widget.previous == null ? 'Đang tải lên…' : 'Đang lưu…',
  );
}

class VaccinationForm extends StatefulWidget {
  const VaccinationForm({
    super.key,
    required this.petId,
    required this.actions,
    this.previous,
  });
  final String petId;
  final PetRecordActions actions;
  final Vaccination? previous;

  @override
  State<VaccinationForm> createState() => _VaccinationFormState();
}

class _VaccinationFormState extends _RecordFormState<VaccinationForm> {
  late final _name = TextEditingController(text: widget.previous?.name);
  late final _provider = TextEditingController(text: widget.previous?.provider);
  late final _notes = TextEditingController(text: widget.previous?.notes);
  late String? _administered = widget.previous?.administeredOn;
  late String? _due = widget.previous?.nextDueOn;

  Future<void> _date(bool due) async {
    final now = DateTime.now().toUtc().add(const Duration(hours: 7));
    final today = DateTime(now.year, now.month, now.day);
    final old = due ? _due : _administered;
    final selected = await showDatePicker(
      context: context,
      firstDate: DateTime(1),
      lastDate: due ? DateTime(9999, 12, 31) : today,
      initialDate: old == null ? today : DateTime.parse(old),
      helpText: due ? 'Ngày nhắc lại' : 'Ngày tiêm',
    );
    if (selected == null || !mounted) return;
    final date = selected.toIso8601String().split('T').first;
    setState(() {
      if (due) {
        _due = date;
      } else {
        _administered = date;
      }
    });
  }

  void _save() {
    if (_administered == null ||
        (_due != null && _due!.compareTo(_administered!) <= 0)) {
      setState(() => failure = const AppFailure('INVALID_PET_VACCINATION'));
      return;
    }
    submit(
      () => widget.actions.run(
        (repo, token) => repo.vaccination(token, widget.petId, {
          'vaccineName': _name.text.trim(),
          'administeredOn': _administered,
          'nextDueOn': _due,
          'provider': _provider.text.trim(),
          'notes': _notes.text.trim(),
        }, widget.previous),
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _provider.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => layout(
    widget.previous == null ? 'Thêm lần tiêm' : 'Sửa lần tiêm',
    [
      TextFormField(
        controller: _name,
        enabled: !busy,
        maxLength: 100,
        validator: requiredText,
        decoration: const InputDecoration(labelText: 'Tên vaccine *'),
      ),
      OutlinedButton.icon(
        onPressed: busy ? null : () => _date(false),
        icon: const Icon(Icons.event),
        label: Text(
          _administered == null
              ? 'Chọn ngày tiêm *'
              : 'Ngày tiêm ${vietnamesePetDate(_administered!)}',
        ),
      ),
      OutlinedButton.icon(
        onPressed: busy ? null : () => _date(true),
        icon: const Icon(Icons.event_repeat),
        label: Text(
          _due == null
              ? 'Chọn ngày nhắc lại'
              : 'Nhắc lại ${vietnamesePetDate(_due!)}',
        ),
      ),
      if (_due != null)
        TextButton(
          onPressed: busy ? null : () => setState(() => _due = null),
          child: const Text('Bỏ ngày nhắc lại'),
        ),
      TextFormField(
        controller: _provider,
        enabled: !busy,
        maxLength: 150,
        decoration: const InputDecoration(labelText: 'Cơ sở tiêm'),
      ),
      TextFormField(
        controller: _notes,
        enabled: !busy,
        maxLength: 1000,
        maxLines: 3,
        decoration: const InputDecoration(labelText: 'Ghi chú'),
      ),
    ],
    _save,
    'Đang lưu…',
  );
}
