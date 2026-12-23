import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/theme/petcare_colors.dart';

abstract final class PetCareAssets {
  static const pets = 'assets/images/petcare-hero.webp';
  static const sleepingCat = 'assets/images/sleeping-cat.webp';
  static const google = 'assets/images/google-g.png';
}

class PetCareLogo extends StatelessWidget {
  const PetCareLogo({super.key, this.size = 44, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _PawPainter(color ?? Theme.of(context).colorScheme.primary),
    ),
  );
}

class _PawPainter extends CustomPainter {
  const _PawPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 48, size.height / 48);
    final fill = Paint()..color = color;
    for (final (x, y, w, h) in [
      (8.0, 20.0, 8.0, 11.0),
      (17.0, 11.5, 9.0, 13.0),
      (30.5, 11.5, 9.0, 13.0),
      (40.0, 20.0, 8.0, 11.0),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: h),
        fill,
      );
    }
    final heart = Path()
      ..moveTo(24, 43)
      ..cubicTo(9, 37, 7, 27, 16, 24)
      ..cubicTo(20, 23, 23, 25, 24, 28)
      ..cubicTo(26, 25, 29, 23, 33, 24)
      ..cubicTo(41, 27, 39, 37, 24, 43)
      ..close();
    canvas.drawPath(heart, fill);
    final inlay = Path()
      ..moveTo(24, 39)
      ..cubicTo(17, 36, 15, 31, 19, 30)
      ..cubicTo(21, 29, 23, 31, 24, 32)
      ..cubicTo(26, 30, 28, 29, 30, 30)
      ..cubicTo(34, 32, 30, 36, 24, 39)
      ..close();
    canvas.drawPath(
      inlay,
      Paint()
        ..color = color.computeLuminance() > 0.35
            ? PetCareColors.forest
            : PetCareColors.lime,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PawPainter oldDelegate) => oldDelegate.color != color;
}

class PetCareHero extends StatelessWidget {
  const PetCareHero({super.key, this.compact = false, required this.child});
  final bool compact;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.panel),
    child: LayoutBuilder(
      builder: (context, constraints) {
        const image = Image(
          image: AssetImage(PetCareAssets.pets),
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
          excludeFromSemantics: true,
        );
        if (constraints.maxWidth < 300 ||
            MediaQuery.textScalerOf(context).scale(16) > 24) {
          return ColoredBox(
            color: PetCareColors.photoSurface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.medium),
                  child: child,
                ),
                const AspectRatio(aspectRatio: 2.2, child: image),
              ],
            ),
          );
        }
        return Stack(
          fit: StackFit.passthrough,
          children: [
            const Positioned.fill(
              child: ColoredBox(
                color: PetCareColors.photoSurface,
                child: image,
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      PetCareColors.photoSurface,
                      Color(0xeafff2e2),
                      Color(0x00fff2e2),
                    ],
                    stops: [0, 0.38, 0.61],
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: compact ? 132 : 156),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.medium),
                    child: Align(alignment: Alignment.centerLeft, child: child),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
