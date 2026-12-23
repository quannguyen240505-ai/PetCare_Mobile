import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';

class VerificationCodeField extends StatefulWidget {
  const VerificationCodeField({
    super.key,
    required this.controller,
    required this.enabled,
    required this.label,
    this.onSubmitted,
    this.onChanged,
    this.validate = true,
    this.errorText,
  });

  final TextEditingController controller;
  final bool enabled;
  final String label;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool validate;
  final String? errorText;

  static const length = 6;
  static final _digits = RegExp(r'^[0-9]*$');

  static String normalize(String value) => value.replaceAll(RegExp(r'\s+'), '');
  static bool isValid(String value) {
    final code = normalize(value);
    return code.length == length && _digits.hasMatch(code);
  }

  static TextEditingValue _format(
    TextEditingValue previous,
    TextEditingValue next,
  ) {
    final code = normalize(next.text);
    if (code.length > length || !_digits.hasMatch(code)) return previous;
    if (code == next.text) return next;
    return TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
  }

  @override
  State<VerificationCodeField> createState() => _VerificationCodeFieldState();
}

class _VerificationCodeFieldState extends State<VerificationCodeField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _paste(FormFieldState<String> field) async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (!mounted || !field.mounted || !widget.enabled || text == null) return;
    final code = VerificationCodeField.normalize(text);
    if (!VerificationCodeField.isValid(code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nội dung đã sao chép cần có 6 chữ số.')),
      );
      return;
    }
    widget.controller.value = TextEditingValue(
      text: code,
      selection: const TextSelection.collapsed(
        offset: VerificationCodeField.length,
      ),
    );
    field.didChange(code);
    widget.onChanged?.call(code);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) => FormField<String>(
    autovalidateMode: AutovalidateMode.onUserInteraction,
    validator: widget.validate
        ? (_) => VerificationCodeField.isValid(widget.controller.text)
              ? null
              : 'Nhập đủ 6 chữ số.'
        : null,
    builder: (field) {
      final theme = Theme.of(context);
      final error = widget.errorText ?? field.errorText;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: Text(widget.label, style: theme.textTheme.titleSmall),
                ),
              ),
              IconButton(
                tooltip: 'Dán mã',
                onPressed: widget.enabled ? () => _paste(field) : null,
                icon: const Icon(Icons.content_paste),
              ),
            ],
          ),
          Stack(
            children: [
              ExcludeSemantics(
                child: ListenableBuilder(
                  listenable: Listenable.merge([widget.controller, _focus]),
                  builder: (context, _) => _digits(theme, error != null),
                ),
              ),
              Positioned.fill(
                child: Semantics(
                  label: widget.label,
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focus,
                    enabled: widget.enabled,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    autocorrect: false,
                    enableSuggestions: false,
                    showCursor: false,
                    style: const TextStyle(color: Colors.transparent),
                    decoration: const InputDecoration(
                      isCollapsed: true,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      filled: false,
                    ),
                    textInputAction: widget.onSubmitted == null
                        ? TextInputAction.next
                        : TextInputAction.done,
                    inputFormatters: [
                      TextInputFormatter.withFunction(
                        VerificationCodeField._format,
                      ),
                    ],
                    onChanged: (value) {
                      field.didChange(value);
                      widget.onChanged?.call(value);
                    },
                    onSubmitted: widget.onSubmitted,
                  ),
                ),
              ),
            ],
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.small),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _digits(ThemeData theme, bool hasError) {
    final value = widget.controller.value;
    final cursor = value.selection.baseOffset.clamp(
      0,
      VerificationCodeField.length - 1,
    );
    final colors = theme.colorScheme;
    return Row(
      spacing: AppSpacing.tiny,
      children: List.generate(VerificationCodeField.length, (index) {
        final active = _focus.hasFocus && cursor == index;
        return Expanded(
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tiny),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? colors.primaryContainer : colors.surface,
              border: Border.all(
                color: hasError
                    ? colors.error
                    : active
                    ? colors.primary
                    : colors.outline,
                width: active ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                index < value.text.length ? value.text[index] : '',
                style: theme.textTheme.titleLarge,
              ),
            ),
          ),
        );
      }),
    );
  }
}
