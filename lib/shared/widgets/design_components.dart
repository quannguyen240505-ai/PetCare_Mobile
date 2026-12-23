import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/widgets/petcare_brand.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.subtitle,
    this.center = false,
  });
  final String title;
  final String? subtitle;
  final bool center;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    children: [
      Semantics(
        header: true,
        child: Text(
          title,
          textAlign: center ? TextAlign.center : null,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ),
      if (subtitle case final description?) ...[
        const SizedBox(height: AppSpacing.small),
        Text(
          description,
          textAlign: center ? TextAlign.center : null,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ],
  );
}

class FeatureIllustration extends StatelessWidget {
  const FeatureIllustration({
    super.key,
    required this.icon,
    this.accent,
    this.large = false,
  });
  final IconData icon;
  final IconData? accent;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Center(
        child: SizedBox(
          width: large ? 150 : 96,
          height: large ? 108 : 76,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 9,
                bottom: 7,
                right: 12,
                height: large ? 62 : 42,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(60),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                left: 26,
                width: large ? 72 : 52,
                height: large ? 72 : 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Icon(icon, color: colors.primary, size: large ? 50 : 33),
              if (accent case final marker?)
                Positioned(
                  right: 9,
                  top: 8,
                  child: CircleAvatar(
                    radius: large ? 15 : 12,
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    child: Icon(marker, size: large ? 17 : 14),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, this.radius = 42});
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
        child: Icon(Icons.person_rounded, size: radius * 1.15),
      ),
    );
  }
}

class SettingsMenuItem extends StatelessWidget {
  const SettingsMenuItem({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: 60,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.tiny,
        ),
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
          child: Icon(icon, size: 21),
        ),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key, required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: dark ? const Color(0xff131314) : Colors.white,
        foregroundColor: dark
            ? const Color(0xffe3e3e3)
            : const Color(0xff1f1f1f),
        side: BorderSide(
          color: dark ? const Color(0xff8e918f) : const Color(0xff747775),
        ),
        textStyle: const TextStyle(
          fontFamily: 'GoogleSans',
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      icon: const Image(
        image: AssetImage(PetCareAssets.google),
        width: 20,
        height: 20,
        excludeFromSemantics: true,
      ),
      label: const Text('Đăng nhập bằng Google', textAlign: TextAlign.center),
    );
  }
}
