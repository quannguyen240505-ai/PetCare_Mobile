import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/widgets/petcare_brand.dart';
import 'package:petcare_mobile/shared/widgets/design_components.dart';

import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/core/errors/app_failure.dart';

class ScreenBody extends StatelessWidget {
  const ScreenBody({super.key, required this.child, this.maxWidth = 480});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth < 392
            ? AppSpacing.medium
            : AppSpacing.large;
        return ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.symmetric(
            horizontal: horizontal,
            vertical: AppSpacing.medium,
          ),
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: child,
              ),
            ),
          ],
        );
      },
    ),
  );
}

class FailureNotice extends StatelessWidget {
  const FailureNotice(this.failure, {super.key, this.informational = false});
  final AppFailure failure;
  final bool informational;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: informational
              ? colors.primaryContainer
              : colors.errorContainer,
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                informational
                    ? Icons.check_circle_outline_rounded
                    : Icons.error_outline_rounded,
                size: 20,
                color: informational
                    ? colors.onPrimaryContainer
                    : colors.onErrorContainer,
              ),
              const SizedBox(width: AppSpacing.small),
              Expanded(
                child: Text(
                  failure.message,
                  style: TextStyle(
                    color: informational
                        ? colors.onPrimaryContainer
                        : colors.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatusScreen extends StatelessWidget {
  const StatusScreen({
    super.key,
    required this.title,
    this.loading = false,
    this.failure,
    this.actionLabel,
    this.onAction,
    this.onLogout,
  });
  final String title;
  final bool loading;
  final AppFailure? failure;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ScreenBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.extraLarge),
          const Center(child: PetCareLogo(size: 56)),
          const SizedBox(height: AppSpacing.large),
          SectionHeader(
            title,
            center: true,
            subtitle: loading && title == 'PetCare'
                ? 'Đang khôi phục phiên đăng nhập'
                : null,
          ),
          if (loading) ...[
            const SizedBox(height: AppSpacing.large),
            const LinearProgressIndicator(semanticsLabel: 'Đang tải'),
          ],
          if (failure != null) ...[
            const SizedBox(height: AppSpacing.large),
            FailureNotice(failure!),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: AppSpacing.large),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
          if (onLogout != null)
            TextButton(
              onPressed: onLogout,
              child: const Text('Xóa phiên trên thiết bị'),
            ),
        ],
      ),
    ),
  );
}
