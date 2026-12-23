import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';

class PasswordRequirements extends StatelessWidget {
  const PasswordRequirements({super.key, required this.controller});
  final TextEditingController controller;

  static final _upper = RegExp(r'\p{Lu}', unicode: true);
  static final _lower = RegExp(r'\p{Ll}', unicode: true);
  static final _digit = RegExp(r'\p{Nd}', unicode: true);
  static final _special = RegExp(r'[\p{P}\p{S}]', unicode: true);
  static final _supplementary = RegExp(
    r'[\u{10000}-\u{10ffff}]',
    unicode: true,
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) {
        // Backend checks each UTF-16 char for categories.
        final chars = value.text.replaceAll(_supplementary, '');
        final rules = [
          ('Ít nhất 8 ký tự', value.text.length >= 8),
          ('Chữ hoa', _upper.hasMatch(chars)),
          ('Chữ thường', _lower.hasMatch(chars)),
          ('Chữ số', _digit.hasMatch(chars)),
          ('Dấu câu hoặc ký hiệu', _special.hasMatch(chars)),
        ];
        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.medium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Yêu cầu mật khẩu',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: colors.onPrimaryContainer),
                ),
                const SizedBox(height: AppSpacing.small),
                for (final (label, met) in rules)
                  Semantics(
                    label: '$label, ${met ? 'đã đạt' : 'chưa đạt'}',
                    excludeSemantics: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.tiny,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            met
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            size: 16,
                            color: colors.onPrimaryContainer,
                          ),
                          const SizedBox(width: AppSpacing.small),
                          Expanded(
                            child: Text(
                              label,
                              style: TextStyle(
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
