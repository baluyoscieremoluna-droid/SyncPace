import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class ForestScenePainter extends CustomPainter {
  const ForestScenePainter({required this.scene});

  final int scene;

  static const Color deep = Color(0xFF121A16);
  static const Color forest = Color(0xFF1C3027);
  static const Color mid = Color(0xFF294637);
  static const Color leaf = Color(0xFF426D53);
  static const Color mint = Color(0xFF5DBB96);
  static const Color softMint = Color(0xFF9BCDB0);
  static const Color muted = Color(0xFF789986);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    _drawAtmosphere(canvas, size);

    if (scene == 0) {
      _drawRhythmScene(canvas, size);
    } else {
      _drawBloomScene(canvas, size);
    }

    _drawFireflies(canvas, size);
    canvas.restore();
  }

  void _drawAtmosphere(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF263D31),
          Color(0xFF1B2B23),
          Color(0xFF121A16),
        ],
      ).createShader(rect);

    canvas.drawRect(rect, paint);

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          mint.withValues(alpha: .20),
          mint.withValues(alpha: .055),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * .52, size.height * .39),
          radius: size.width * .57,
        ),
      );

    canvas.drawRect(rect, glow);
  }

  void _drawRhythmScene(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Moon and distant atmospheric glow.
    canvas.drawCircle(
      Offset(w * .72, h * .23),
      math.min(w, h) * .105,
      Paint()..color = const Color(0xFFB5D8BE).withValues(alpha: .07),
    );

    canvas.drawCircle(
      Offset(w * .72, h * .23),
      math.min(w, h) * .068,
      Paint()..color = const Color(0xFFD5E8D8),
    );

    canvas.drawCircle(
      Offset(w * .70, h * .205),
      math.min(w, h) * .068,
      Paint()..color = const Color(0xFFB5D8BE),
    );

    // Distant hills.
    _hill(
      canvas,
      size,
      [
        Offset(0, h * .62),
        Offset(w * .22, h * .46),
        Offset(w * .47, h * .60),
        Offset(w * .75, h * .43),
        Offset(w, h * .59),
      ],
      const Color(0xFF263F32),
    );

    _hill(
      canvas,
      size,
      [
        Offset(0, h * .70),
        Offset(w * .25, h * .59),
        Offset(w * .52, h * .70),
        Offset(w * .79, h * .55),
        Offset(w, h * .67),
      ],
      const Color(0xFF1D3428),
    );

    // The winding path represents finding a personal rhythm.
    final path = Path()
      ..moveTo(w * .43, h)
      ..cubicTo(
        w * .45,
        h * .83,
        w * .66,
        h * .77,
        w * .58,
        h * .65,
      )
      ..cubicTo(
        w * .49,
        h * .53,
        w * .59,
        h * .47,
        w * .66,
        h * .43,
      );

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF8EB69A).withValues(alpha: .10)
        ..strokeWidth = w * .25
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 17),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF9AC7A5).withValues(alpha: .22)
        ..strokeWidth = w * .095
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Framing trees.
    _tree(canvas, Offset(w * .10, h * .79), h * .76, .92);
    _tree(canvas, Offset(w * .91, h * .83), h * .88, 1.02);

    // Small foreground plants.
    _plant(canvas, Offset(w * .25, h * .86), .78);
    _plant(canvas, Offset(w * .78, h * .88), .68);

    // A soft glowing point along the path.
    canvas.drawCircle(
      Offset(w * .59, h * .63),
      13,
      Paint()
        ..color = mint.withValues(alpha: .13)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    canvas.drawCircle(
      Offset(w * .59, h * .63),
      3,
      Paint()..color = const Color(0xFFB8E6C7),
    );

    _ground(canvas, size);
  }

  void _drawBloomScene(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // A warm, soft clearing instead of the first slide's night path.
    final center = Offset(w * .50, h * .43);

    canvas.drawCircle(
      center,
      math.min(w, h) * .32,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF77B991).withValues(alpha: .20),
            const Color(0xFF77B991).withValues(alpha: .04),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: center, radius: math.min(w, h) * .32),
        ),
    );

    // Layered forest silhouettes.
    _hill(
      canvas,
      size,
      [
        Offset(0, h * .62),
        Offset(w * .20, h * .48),
        Offset(w * .43, h * .59),
        Offset(w * .72, h * .47),
        Offset(w, h * .61),
      ],
      const Color(0xFF263F32),
    );

    _hill(
      canvas,
      size,
      [
        Offset(0, h * .75),
        Offset(w * .25, h * .62),
        Offset(w * .50, h * .69),
        Offset(w * .76, h * .58),
        Offset(w, h * .72),
      ],
      const Color(0xFF1B3025),
    );

    // A small growing plant as the central symbol.
    final stem = Paint()
      ..color = const Color(0xFF83BE98)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(w * .50, h * .79),
      Offset(w * .50, h * .40),
      stem,
    );

    _largeLeaf(
      canvas,
      Offset(w * .39, h * .51),
      1,
      const Color(0xFF5D9B70),
    );
    _largeLeaf(
      canvas,
      Offset(w * .61, h * .43),
      -1,
      const Color(0xFF79B98A),
    );
    _largeLeaf(
      canvas,
      Offset(w * .42, h * .35),
      1,
      const Color(0xFF8CC99C),
    );
    _largeLeaf(
      canvas,
      Offset(w * .58, h * .58),
      -1,
      const Color(0xFF4D8B65),
    );

    // Two subtle foreground tree silhouettes frame the clearing.
    _tree(canvas, Offset(w * .07, h * .87), h * .61, .76);
    _tree(canvas, Offset(w * .94, h * .87), h * .68, .80);

    // A small stack of books, representing learning and progress.
    _drawBooks(canvas, Offset(w * .50, h * .83), w);

    // Ground and tiny plants.
    _ground(canvas, size);
    _plant(canvas, Offset(w * .25, h * .88), .60);
    _plant(canvas, Offset(w * .76, h * .88), .65);
  }

  void _hill(
    Canvas canvas,
    Size size,
    List<Offset> points,
    Color color,
  ) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);

    for (int i = 1; i < points.length; i++) {
      final previous = points[i - 1];
      final current = points[i];
      final middle = Offset(
        (previous.dx + current.dx) / 2,
        (previous.dy + current.dy) / 2,
      );

      path.quadraticBezierTo(
        previous.dx,
        previous.dy,
        middle.dx,
        middle.dy,
      );
    }

    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }

  void _tree(Canvas canvas, Offset base, double height, double scale) {
    final trunkWidth = height * .075 * scale;
    final top = base.dy - height;

    final trunk = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        base.dx - trunkWidth / 2,
        top + height * .30,
        trunkWidth,
        height * .70,
      ),
      Radius.circular(trunkWidth / 2),
    );

    canvas.drawRRect(
      trunk,
      Paint()..color = const Color(0xFF17271F),
    );

    final foliage = Paint()..color = const Color(0xFF20392B);

    for (int i = 0; i < 4; i++) {
      final y = top + height * (.10 + i * .16);
      final width = height * (.27 - i * .035);

      final triangle = Path()
        ..moveTo(base.dx, y - height * .14)
        ..lineTo(base.dx - width, y + height * .17)
        ..lineTo(base.dx + width, y + height * .17)
        ..close();

      canvas.drawPath(triangle, foliage);
    }

    canvas.drawCircle(
      Offset(base.dx - height * .08, top + height * .18),
      height * .035,
      Paint()..color = leaf.withValues(alpha: .55),
    );
  }

  void _plant(Canvas canvas, Offset base, double scale) {
    final stemPaint = Paint()
      ..color = const Color(0xFF6DA77C)
      ..strokeWidth = 2.1 * scale
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      base,
      Offset(base.dx, base.dy - 26 * scale),
      stemPaint,
    );

    _smallLeaf(
      canvas,
      Offset(base.dx - 9 * scale, base.dy - 15 * scale),
      -1,
      scale,
    );
    _smallLeaf(
      canvas,
      Offset(base.dx + 9 * scale, base.dy - 23 * scale),
      1,
      scale,
    );
    _smallLeaf(
      canvas,
      Offset(base.dx - 5 * scale, base.dy - 28 * scale),
      -1,
      scale * .75,
    );
  }

  void _smallLeaf(
    Canvas canvas,
    Offset center,
    int direction,
    double scale,
  ) {
    final rect = Rect.fromCenter(
      center: center,
      width: 16 * scale,
      height: 8 * scale,
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(direction * -.45);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: rect.width,
        height: rect.height,
      ),
      Paint()..color = const Color(0xFF6DA77C),
    );

    canvas.restore();
  }

  void _largeLeaf(
    Canvas canvas,
    Offset base,
    int direction,
    Color color,
  ) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(direction * -.55);

    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(12, -28, 38, -23)
      ..quadraticBezierTo(35, 0, 0, 0)
      ..close();

    canvas.drawPath(path, Paint()..color = color);

    canvas.drawLine(
      Offset.zero,
      const Offset(31, -19),
      Paint()
        ..color = const Color(0xFFC5E4CB).withValues(alpha: .48)
        ..strokeWidth = 1.2,
    );

    canvas.restore();
  }

  void _drawBooks(Canvas canvas, Offset center, double width) {
    final bookWidth = width * .19;
    final bookHeight = width * .035;

    final books = [
      (center.dy, const Color(0xFF476F59)),
      (center.dy - bookHeight - 3, const Color(0xFF759B78)),
      (center.dy - (bookHeight + 3) * 2, const Color(0xFF345744)),
    ];

    for (int i = 0; i < books.length; i++) {
      final book = books[i];

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, book.$1),
          width: bookWidth - i * 5,
          height: bookHeight,
        ),
        const Radius.circular(4),
      );

      canvas.drawRRect(
        rect,
        Paint()..color = book.$2,
      );

      canvas.drawLine(
        Offset(center.dx - bookWidth * .32, book.$1),
        Offset(center.dx + bookWidth * .32, book.$1),
        Paint()
          ..color = const Color(0xFFB5D5BA).withValues(alpha: .55)
          ..strokeWidth = 1,
      );
    }
  }

  void _ground(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final ground = Path()
      ..moveTo(0, h * .88)
      ..quadraticBezierTo(w * .48, h * .80, w, h * .87)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      ground,
      Paint()..color = const Color(0xFF17271F),
    );

    final edge = Paint()
      ..color = const Color(0xFF6C9C78).withValues(alpha: .32)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    canvas.drawPath(
      Path()
        ..moveTo(0, h * .88)
        ..quadraticBezierTo(w * .48, h * .80, w, h * .87),
      edge,
    );
  }

  void _drawFireflies(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final points = [
      Offset(w * .18, h * .28),
      Offset(w * .34, h * .18),
      Offset(w * .84, h * .36),
      Offset(w * .77, h * .17),
      Offset(w * .30, h * .65),
      Offset(w * .68, h * .72),
      Offset(w * .54, h * .27),
    ];

    for (int i = 0; i < points.length; i++) {
      final point = points[i];
      final radius = i.isEven ? 2.2 : 1.5;

      canvas.drawCircle(
        point,
        radius * 3.5,
        Paint()
          ..color = mint.withValues(alpha: .12)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );

      canvas.drawCircle(
        point,
        radius,
        Paint()..color = const Color(0xFFB5E4C1),
      );
    }
  }

  @override
  bool shouldRepaint(covariant ForestScenePainter oldDelegate) {
    return oldDelegate.scene != scene;
  }
}
