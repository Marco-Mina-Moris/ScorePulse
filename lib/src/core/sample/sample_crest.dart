import 'package:flutter/material.dart';
import 'package:hexcolor/hexcolor.dart';

import '../utils/app_constants.dart';
import 'sample_data.dart';

/// Draws the logo of a sample club or league, so demo builds don't download any images.
class SampleCrest extends StatelessWidget {
  /// An address from [AppConstants.clubImage] or [AppConstants.competitionImage].
  final String logo;
  final double? width;
  final double? height;

  const SampleCrest({super.key, required this.logo, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    final id = int.parse(logo.split('/').last);
    return SizedBox(
      width: width,
      height: height,
      child: logo.startsWith(AppConstants.sampleLeagueLogo) ? _league(id) : _club(id),
    );
  }

  Widget _league(int id) {
    final league = SampleData.instance.leagues.firstWhere((league) => league.id == id);
    return DecoratedBox(
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      child: FractionallySizedBox(
        widthFactor: 0.7,
        heightFactor: 0.7,
        child: FittedBox(
          child: Icon(Icons.emoji_events, color: HexColor(league.color!)),
        ),
      ),
    );
  }

  Widget _club(int id) {
    final club = SampleData.club(id);
    return CustomPaint(
      painter: _ShieldPainter(
        color: HexColor(club.color),
        accent: HexColor(club.awayColor),
        pattern: id % 4,
      ),
    );
  }
}

class _ShieldPainter extends CustomPainter {
  final Color color;
  final Color accent;
  final int pattern;

  const _ShieldPainter({required this.color, required this.accent, required this.pattern});

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    canvas.scale(side);

    final shield =
        Path()
          ..moveTo(0.5, 0.04)
          ..cubicTo(0.4, 0.12, 0.25, 0.15, 0.12, 0.15)
          ..lineTo(0.12, 0.5)
          ..cubicTo(0.12, 0.74, 0.3, 0.88, 0.5, 0.97)
          ..cubicTo(0.7, 0.88, 0.88, 0.74, 0.88, 0.5)
          ..lineTo(0.88, 0.15)
          ..cubicTo(0.75, 0.15, 0.6, 0.12, 0.5, 0.04)
          ..close();

    canvas.save();
    canvas.clipPath(shield);
    canvas.drawPaint(Paint()..color = color);
    final paint = Paint()..color = accent;
    switch (pattern) {
      case 0: // Halves
        canvas.drawRect(const Rect.fromLTRB(0.5, 0, 1, 1), paint);
      case 1: // Centre stripe
        canvas.drawRect(const Rect.fromLTRB(0.38, 0, 0.62, 1), paint);
      case 2: // Sash
        canvas.drawPath(
          Path()
            ..moveTo(0, 0.05)
            ..lineTo(0.3, 0.05)
            ..lineTo(1, 0.75)
            ..lineTo(1, 1.05)
            ..close(),
          paint,
        );
      default: // Hoop
        canvas.drawRect(const Rect.fromLTRB(0, 0.36, 1, 0.6), paint);
    }
    canvas.restore();

    canvas.drawPath(
      shield,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.05
        ..color = const Color(0xFF8899AA),
    );
  }

  @override
  bool shouldRepaint(_ShieldPainter old) =>
      old.color != color || old.accent != accent || old.pattern != pattern;
}
