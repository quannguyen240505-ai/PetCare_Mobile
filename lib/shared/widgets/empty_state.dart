import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/widgets/design_components.dart';

import 'package:petcare_mobile/shared/theme/layout_tokens.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.large),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FeatureIllustration(icon: Icons.search_off_outlined),
          const SizedBox(height: AppSpacing.small),
          SectionHeader(title, subtitle: message, center: true),
        ],
      ),
    ),
  );
}
