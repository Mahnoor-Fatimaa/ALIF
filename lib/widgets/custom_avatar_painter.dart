import 'package:flutter/material.dart';

import '../core/theme/alif_colors.dart';
import '../models/custom_avatar.dart';

/// Draws a [CustomAvatar] exactly as the Stitch avatar builder's SVG
/// (viewBox 120×120): sky circle, back hair, neck, clothes, ears, face,
/// cheeks, front hair and expression, in that order.
class CustomAvatarPainter extends CustomPainter {
  CustomAvatarPainter(this.avatar);

  final CustomAvatar avatar;

  static const _hair = Color(0xFF3B2314);
  static const _skin = Color(0xFFFAD4B8);
  static const _skinShade = Color(0xFFF5C6A5);
  static const _sky = Color(0xFFD8F0FA);
  static const _ink = AlifColors.eyeInk;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);

    final hair = Paint()..color = _hair;

    // Soft sky circle backdrop
    canvas.drawCircle(const Offset(60, 60), 58, Paint()..color = _sky);

    // Back hair
    if (avatar.gender == AvatarGender.girl) {
      switch (avatar.hair) {
        case AvatarHair.curly:
          for (final (x, y, r) in const [
            (30.0, 48.0, 14.0),
            (90.0, 48.0, 14.0),
            (32.0, 68.0, 12.0),
            (88.0, 68.0, 12.0),
          ]) {
            canvas.drawCircle(Offset(x, y), r, hair);
          }
        case AvatarHair.straight:
          canvas.drawPath(
            svgPath('M30 44 Q30 22 60 22 Q90 22 90 44 L92 84 L28 84 Z'),
            hair,
          );
        case AvatarHair.wavy:
          canvas.drawPath(
            svgPath(
              'M28 48 Q22 64 30 82 L90 82 Q98 64 92 48 Q90 22 60 22 Q30 22 28 48 Z',
            ),
            hair,
          );
        case AvatarHair.short:
          canvas.drawCircle(const Offset(60, 44), 30, hair);
      }
    } else {
      canvas.drawCircle(const Offset(60, 42), 29, hair);
    }

    // Neck
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(52, 74, 16, 14),
        const Radius.circular(6),
      ),
      Paint()..color = _skinShade,
    );

    _paintClothes(canvas);

    // Ears
    final shade = Paint()..color = _skinShade;
    canvas.drawCircle(const Offset(33, 56), 6, shade);
    canvas.drawCircle(const Offset(87, 56), 6, shade);

    // Face
    final face = Rect.fromCenter(center: const Offset(60, 54), width: 52, height: 54);
    canvas.drawOval(face, Paint()..color = _skin);
    canvas.drawOval(face, _stroke(2.5));

    // Rosy cheeks
    final cheek = Paint()
      ..color = AlifColors.peachOrange.withValues(alpha: 0.45);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(43, 60), width: 9, height: 5.6),
      cheek,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(77, 60), width: 9, height: 5.6),
      cheek,
    );

    // Front hair
    switch (avatar.hair) {
      case AvatarHair.curly:
        canvas.drawCircle(const Offset(42, 30), 10, hair);
        canvas.drawCircle(const Offset(60, 26), 11, hair);
        canvas.drawCircle(const Offset(78, 30), 10, hair);
      case AvatarHair.straight:
        canvas.drawPath(
          svgPath('M34 44 Q38 24 60 24 Q82 24 86 44 Q70 36 60 39 Q50 36 34 44 Z'),
          hair,
        );
      case AvatarHair.wavy:
        canvas.drawPath(
          svgPath('M34 42 Q45 24 60 26 Q75 24 86 42 Q74 34 62 40 Q48 34 34 42 Z'),
          hair,
        );
      case AvatarHair.short:
        canvas.drawPath(
          svgPath('M36 40 Q44 24 60 24 Q76 24 84 40 Q68 32 60 34 Q52 32 36 40 Z'),
          hair,
        );
    }

    _paintExpression(canvas);
    canvas.restore();
  }

  void _paintClothes(Canvas canvas) {
    const body = 'M26 118 Q28 84 60 84 Q92 84 94 118 Z';
    switch (avatar.clothes) {
      case AvatarClothes.kurta:
        _fillStroke(canvas, svgPath(body), AlifColors.primary);
        canvas.drawLine(
          const Offset(60, 84),
          const Offset(60, 104),
          _stroke(3, AlifColors.sunnyYellow),
        );
      case AvatarClothes.tee:
        _fillStroke(canvas, svgPath(body), AlifColors.sunnyYellow);
        canvas.drawCircle(
          const Offset(60, 102),
          6,
          Paint()..color = AlifColors.coralRed,
        );
      case AvatarClothes.hoodie:
        _fillStroke(
          canvas,
          svgPath('M24 118 Q28 82 60 82 Q92 82 96 118 Z'),
          AlifColors.ceruleanBlue,
        );
        canvas.drawPath(
          svgPath('M44 85 Q60 95 76 85'),
          _stroke(3, Colors.white),
        );
      case AvatarClothes.tunic:
        _fillStroke(canvas, svgPath(body), AlifColors.coralRed);
        final dot = Paint()..color = AlifColors.sunnyYellow;
        canvas.drawCircle(const Offset(52, 96), 2.5, dot);
        canvas.drawCircle(const Offset(68, 96), 2.5, dot);
        canvas.drawCircle(const Offset(60, 104), 2.5, dot);
    }
  }

  void _paintExpression(Canvas canvas) {
    final ink = Paint()..color = _ink;
    final white = Paint()..color = Colors.white;
    final girl = avatar.gender == AvatarGender.girl;

    void lashes() {
      if (!girl) return;
      canvas.drawLine(const Offset(42, 47), const Offset(39, 44), _stroke(2));
      canvas.drawLine(const Offset(78, 47), const Offset(81, 44), _stroke(2));
    }

    switch (avatar.expression) {
      case AvatarExpression.happy:
        lashes();
        canvas.drawCircle(const Offset(48, 52), 4, ink);
        canvas.drawCircle(const Offset(72, 52), 4, ink);
        canvas.drawCircle(const Offset(49.5, 50.5), 1.4, white);
        canvas.drawCircle(const Offset(73.5, 50.5), 1.4, white);
        canvas.drawPath(svgPath('M50 64 Q60 73 70 64'), _stroke(3));
      case AvatarExpression.excited:
        lashes();
        canvas.drawPath(svgPath('M44 53 Q48 47 52 53'), _stroke(3));
        canvas.drawPath(svgPath('M68 53 Q72 47 76 53'), _stroke(3));
        _fillStroke(
          canvas,
          svgPath('M49 62 Q60 76 71 62 Z'),
          AlifColors.error,
          strokeWidth: 2,
        );
      case AvatarExpression.cool:
        for (final x in const [39.0, 63.0]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, 47, 18, 10),
              const Radius.circular(4),
            ),
            ink,
          );
        }
        canvas.drawLine(
          const Offset(57, 51),
          const Offset(63, 51),
          _stroke(2.5)..strokeCap = StrokeCap.butt,
        );
        canvas.drawPath(svgPath('M52 65 Q62 70 70 63'), _stroke(3));
      case AvatarExpression.silly:
        lashes();
        canvas.drawCircle(const Offset(48, 52), 4, ink);
        canvas.drawCircle(const Offset(49.5, 50.5), 1.4, white);
        canvas.drawPath(svgPath('M68 52 Q72 48 76 52'), _stroke(3));
        canvas.drawPath(svgPath('M50 63 Q60 70 70 63'), _stroke(3));
        _fillStroke(
          canvas,
          svgPath('M56 67 Q60 75 64 67'),
          AlifColors.coralRed,
          strokeWidth: 1.5,
        );
    }
  }

  static Paint _stroke(double width, [Color color = _ink]) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  static void _fillStroke(
    Canvas canvas,
    Path path,
    Color fill, {
    double strokeWidth = 2.5,
  }) {
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(path, _stroke(strokeWidth)..strokeCap = StrokeCap.butt);
  }

  @override
  bool shouldRepaint(CustomAvatarPainter old) => old.avatar != avatar;
}

/// Parses the small subset of SVG path data used by the design
/// (absolute `M`, `L`, `Q` and `Z`).
Path svgPath(String d) {
  final tokens = RegExp(r'[MLQZ]|-?\d*\.?\d+')
      .allMatches(d)
      .map((m) => m.group(0)!)
      .toList();
  final path = Path();
  var i = 0;
  double next() => double.parse(tokens[i++]);
  String command = 'M';
  while (i < tokens.length) {
    final t = tokens[i];
    if (RegExp(r'[MLQZ]').hasMatch(t)) {
      command = t;
      i++;
      if (command == 'Z') {
        path.close();
        continue;
      }
    }
    switch (command) {
      case 'M':
        path.moveTo(next(), next());
        command = 'L'; // implicit lineto after moveto, per the SVG spec
      case 'L':
        path.lineTo(next(), next());
      case 'Q':
        path.quadraticBezierTo(next(), next(), next(), next());
    }
  }
  return path;
}

/// Shows a [CustomAvatar] at any size.
class CustomAvatarView extends StatelessWidget {
  const CustomAvatarView({super.key, required this.avatar, this.size});

  final CustomAvatar avatar;

  /// Defaults to filling the parent.
  final double? size;

  @override
  Widget build(BuildContext context) {
    final view = Semantics(
      image: true,
      label: 'Custom avatar: ${avatar.summary}',
      child: CustomPaint(
        painter: CustomAvatarPainter(avatar),
        child: const SizedBox.expand(),
      ),
    );
    return size == null ? view : SizedBox.square(dimension: size, child: view);
  }
}
