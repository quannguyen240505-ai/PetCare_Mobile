import 'package:flutter/material.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';
import 'package:petcare_mobile/core/session/session_access.dart';
import 'package:petcare_mobile/features/pets/models/pet_records.dart';
import 'package:petcare_mobile/features/pets/repositories/pet_record_repository.dart';
import 'package:petcare_mobile/features/pets/services/pet_document_device.dart';
import 'package:petcare_mobile/features/pets/views/pet_presentation.dart';
import 'package:petcare_mobile/features/pets/views/pet_record_forms.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/widgets/confirmation_dialog.dart';
import 'package:petcare_mobile/shared/widgets/empty_state.dart';
import 'package:petcare_mobile/shared/widgets/screen_body.dart';

enum _DocumentAction { edit, replace, download, delete }

class PetRecordsScreen extends StatefulWidget {
  const PetRecordsScreen({
    super.key,
    required this.petId,
    required this.actions,
    this.device = const PetDocumentDevice(),
  });
  final String petId;
  final PetRecordActions actions;
  final PetDocumentDevice device;

  @override
  State<PetRecordsScreen> createState() => _PetRecordsScreenState();
}

class _PetRecordsScreenState extends State<PetRecordsScreen> {
  PetRecords? _records;
  AppFailure? _failure;
  String? _busy;
  bool _vaccines = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    if (_busy != null) return;
    setState(() {
      _busy = 'Đang tải hồ sơ…';
      _failure = null;
    });
    final result = await widget.actions.run(
      (repo, token) => repo.load(token, widget.petId),
    );
    if (!mounted) return;
    setState(() {
      _busy = null;
      _records = result.data;
      _failure = result.failure;
    });
  }

  Future<void> _open(Widget page) async {
    final changed = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => page));
    if (!mounted) return;
    // Refresh after returning from an edit, including after a concurrent conflict.
    if (changed == true || _records != null) await _load();
  }

  Future<void> _delete(
    String title,
    String message,
    Future<AuthenticatedResult<bool>> Function() action,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => ConfirmationDialog(
        title: title,
        message: message,
        icon: Icons.delete_outline,
        confirmLabel: 'Xóa',
        destructive: true,
      ),
    );
    if (confirm != true || !mounted) return;
    await _mutate('Đang xóa…', action);
  }

  Future<void> _mutate(
    String label,
    Future<AuthenticatedResult<bool>> Function() task,
  ) async {
    if (_busy != null) return;
    setState(() {
      _busy = label;
      _failure = null;
    });
    try {
      final result = await task();
      if (!mounted) return;
      setState(() {
        _busy = null;
        _failure = result.failure;
      });
      if (result.data == true) await _load();
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() {
          _busy = null;
          _failure = failure;
        });
      }
    }
  }

  Future<void> _download(PetDocument document) async {
    if (_busy != null) return;
    setState(() {
      _busy = 'Đang tải tệp…';
      _failure = null;
    });
    try {
      final result = await widget.actions.run(
        (repo, token) => repo.download(token, widget.petId, document),
      );
      if (!mounted) return;
      if (result.data case final bytes?) {
        final saved = await widget.device.save(document, bytes);
        if (saved && mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Đã lưu tệp')));
        }
      } else {
        setState(() => _failure = result.failure);
      }
    } on AppFailure catch (failure) {
      if (mounted) setState(() => _failure = failure);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _documentAction(
    _DocumentAction action,
    PetDocument document,
  ) async {
    switch (action) {
      case _DocumentAction.edit:
        await _open(
          PetDocumentForm(
            petId: widget.petId,
            actions: widget.actions,
            device: widget.device,
            vaccinations: _records!.vaccinations,
            previous: document,
          ),
        );
      case _DocumentAction.replace:
        await _mutate('Đang thay tệp…', () async {
          final choice = await widget.device.pick();
          if (choice == null || !mounted) return (data: false, failure: null);
          return widget.actions.run(
            (repo, token) =>
                repo.replace(token, widget.petId, document, choice),
          );
        });
      case _DocumentAction.download:
        await _download(document);
      case _DocumentAction.delete:
        await _delete(
          'Xóa giấy tờ?',
          document.title,
          () => widget.actions.run(
            (repo, token) => repo.delete(
              token,
              widget.petId,
              'documents',
              document.id,
              document.version,
            ),
          ),
        );
    }
  }

  Widget _documentCard(PetDocument document) {
    final date = document.uploadedAt
        .toUtc()
        .add(const Duration(hours: 7))
        .toIso8601String()
        .split('T')
        .first;
    final linked = _records?.vaccinations
        .where((vaccine) => vaccine.id == document.vaccinationId)
        .firstOrNull;
    final size = document.sizeBytes < 1024
        ? '${document.sizeBytes} B'
        : '${(document.sizeBytes / 1024).ceil()} KB';
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(AppSpacing.medium),
        leading: Icon(
          document.contentType == 'application/pdf'
              ? Icons.picture_as_pdf_outlined
              : Icons.image_outlined,
        ),
        title: Text(document.title),
        subtitle: Text(
          '${document.kind.label}\n${document.fileName} · $size · ${vietnamesePetDate(date)}${linked == null ? '' : '\n${linked.name}'}',
        ),
        trailing: PopupMenuButton<_DocumentAction>(
          tooltip: 'Thao tác giấy tờ',
          enabled: _busy == null,
          onSelected: (value) => _documentAction(value, document),
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: _DocumentAction.download,
              child: Text('Tải xuống'),
            ),
            PopupMenuItem(
              value: _DocumentAction.edit,
              child: Text('Sửa thông tin'),
            ),
            PopupMenuItem(
              value: _DocumentAction.replace,
              child: Text('Thay tệp'),
            ),
            PopupMenuItem(
              value: _DocumentAction.delete,
              child: Text('Xóa giấy tờ'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vaccineCard(Vaccination vaccination) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.all(AppSpacing.medium),
      leading: const Icon(Icons.vaccines_outlined),
      title: Text(vaccination.name),
      subtitle: Text(
        [
          'Ngày tiêm ${vietnamesePetDate(vaccination.administeredOn)}',
          if (vaccination.nextDueOn case final date?)
            'Nhắc lại ${vietnamesePetDate(date)}',
          ?vaccination.provider,
          ?vaccination.notes,
        ].join('\n'),
      ),
      trailing: PopupMenuButton<bool>(
        tooltip: 'Thao tác lần tiêm',
        enabled: _busy == null,
        onSelected: (delete) => delete
            ? _delete(
                'Xóa lần tiêm?',
                'Giấy chứng nhận đã tải lên vẫn được giữ trong danh sách giấy tờ.',
                () => widget.actions.run(
                  (repo, token) => repo.delete(
                    token,
                    widget.petId,
                    'vaccinations',
                    vaccination.id,
                    vaccination.version,
                  ),
                ),
              )
            : _open(
                VaccinationForm(
                  petId: widget.petId,
                  actions: widget.actions,
                  previous: vaccination,
                ),
              ),
        itemBuilder: (_) => const [
          PopupMenuItem(value: false, child: Text('Sửa lần tiêm')),
          PopupMenuItem(value: true, child: Text('Xóa lần tiêm')),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final records = _records;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Giấy tờ và tiêm phòng'),
        actions: [
          IconButton(
            onPressed: _busy == null ? _load : null,
            tooltip: 'Tải lại',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ScreenBody(
        maxWidth: 600,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.small,
              runSpacing: AppSpacing.small,
              children: [
                ChoiceChip(
                  label: const Text('Giấy tờ'),
                  selected: !_vaccines,
                  onSelected: (_) => setState(() => _vaccines = false),
                ),
                ChoiceChip(
                  label: const Text('Tiêm phòng'),
                  selected: _vaccines,
                  onSelected: (_) => setState(() => _vaccines = true),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.medium),
            if (_busy case final label?) ...[
              LinearProgressIndicator(semanticsLabel: label),
              Text(label),
              const SizedBox(height: AppSpacing.medium),
            ],
            if (_failure case final failure?) ...[
              FailureNotice(failure),
              OutlinedButton(
                onPressed: _load,
                child: const Text('Thử tải lại'),
              ),
              const SizedBox(height: AppSpacing.medium),
            ],
            if (records != null) ...[
              FilledButton.icon(
                icon: const Icon(Icons.add),
                label: Text(_vaccines ? 'Thêm lần tiêm' : 'Thêm giấy tờ'),
                onPressed: _busy != null
                    ? null
                    : () => _open(
                        _vaccines
                            ? VaccinationForm(
                                petId: widget.petId,
                                actions: widget.actions,
                              )
                            : PetDocumentForm(
                                petId: widget.petId,
                                actions: widget.actions,
                                device: widget.device,
                                vaccinations: records.vaccinations,
                              ),
                      ),
              ),
              const SizedBox(height: AppSpacing.medium),
              if (!_vaccines && records.documents.isEmpty)
                const EmptyState(
                  title: 'Chưa có giấy tờ',
                  message:
                      'Thêm giấy chứng nhận hoặc hồ sơ sức khỏe của thú cưng.',
                )
              else if (_vaccines && records.vaccinations.isEmpty)
                const EmptyState(
                  title: 'Chưa ghi nhận lần tiêm',
                  message: 'Thêm lần tiêm và ngày nhắc lại nếu có.',
                )
              else if (_vaccines)
                ...records.vaccinations.map(_vaccineCard)
              else
                ...records.documents.map(_documentCard),
            ],
          ],
        ),
      ),
    );
  }
}
