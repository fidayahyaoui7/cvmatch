import 'package:flutter/material.dart';

import '../theme.dart';

/// Un CV stylise avec une pastille (envoi ou validation).
class CvIllustration extends StatelessWidget {
  final double size;
  final IconData badge;
  const CvIllustration({
    super.key,
    this.size = 150,
    this.badge = Icons.cloud_upload,
  });

  @override
  Widget build(BuildContext context) {
    Widget line(double width, [Color color = const Color(0xFFD9CCFF)]) =>
        Container(
          width: width,
          height: size * 0.045,
          margin: EdgeInsets.only(bottom: size * 0.055),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
        );
    Widget sheet(Color color, double angle, {Widget? child}) =>
        Transform.rotate(
          angle: angle,
          child: Container(
            width: size * 0.6,
            height: size * 0.76,
            padding: EdgeInsets.all(size * 0.08),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(size * 0.09),
              boxShadow: [
                BoxShadow(
                  color: brandStart.withValues(alpha: 0.18),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: child,
          ),
        );
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            sheet(const Color(0xFFE6DCFF), -0.18),
            sheet(
              Colors.white,
              0.08,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  line(size * 0.2, brandEnd),
                  line(size * 0.44),
                  line(size * 0.36),
                  line(size * 0.44),
                  line(size * 0.28),
                ],
              ),
            ),
            Positioned(
              right: size * 0.04,
              bottom: size * 0.06,
              child: Container(
                width: size * 0.34,
                height: size * 0.34,
                decoration: const BoxDecoration(
                  gradient: brandGradient,
                  shape: BoxShape.circle,
                ),
                child: Icon(badge, color: Colors.white, size: size * 0.19),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
