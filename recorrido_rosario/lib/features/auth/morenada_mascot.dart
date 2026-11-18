import 'package:flutter/material.dart';

class MorenadaMascot extends StatefulWidget {
  const MorenadaMascot({
    super.key,
    required this.lookAtEmail,
    required this.coverEyes,
  });

  final bool lookAtEmail;
  final bool coverEyes;

  @override
  State<MorenadaMascot> createState() => _MorenadaMascotState();
}

class _MorenadaMascotState extends State<MorenadaMascot>
    with SingleTickerProviderStateMixin {
  static const _canvasSize = 249.2307692;

  late final AnimationController _controller;
  late Animation<Offset> _gazeAnimation;
  Offset _pointerGaze = Offset.zero;
  bool _isPointerInside = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _gazeAnimation = AlwaysStoppedAnimation(Offset.zero);
  }

  @override
  void didUpdateWidget(covariant MorenadaMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lookAtEmail != widget.lookAtEmail ||
        oldWidget.coverEyes != widget.coverEyes) {
      _syncGaze();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updatePointer(PointerEvent event, Size size) {
    _isPointerInside = true;
    _pointerGaze = Offset(
      ((event.localPosition.dx / size.width) - 0.5) * 7,
      ((event.localPosition.dy / size.height) - 0.5) * 6,
    );
    _syncGaze();
  }

  void _syncGaze() {
    final target = widget.coverEyes
        ? Offset.zero
        : widget.lookAtEmail
        ? const Offset(0, 2.5)
        : _isPointerInside
        ? _pointerGaze
        : Offset.zero;
    if ((_gazeAnimation.value - target).distance < 0.1) return;

    _gazeAnimation = Tween<Offset>(
      begin: _gazeAnimation.value,
      end: target,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward(from: 0);
  }

  void _onPointerExit(PointerEvent event) {
    _isPointerInside = false;
    _syncGaze();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return MouseRegion(
            onHover: (event) => _updatePointer(event, size),
            onExit: _onPointerExit,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) => Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/morenada_mask.png',
                    fit: BoxFit.contain,
                  ),
                  CustomPaint(
                    painter: _MorenadaEyesPainter(
                      gaze: _gazeAnimation.value,
                      canvasSize: _canvasSize,
                    ),
                  ),
                  AnimatedOpacity(
                    opacity: widget.coverEyes ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const CustomPaint(
                      painter: _MorenadaHandsPainter(canvasSize: _canvasSize),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MorenadaEyesPainter extends CustomPainter {
  const _MorenadaEyesPainter({required this.gaze, required this.canvasSize});

  final Offset gaze;
  final double canvasSize;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / canvasSize, size.height / canvasSize);

    final irisPaint = Paint()..color = const Color(0xFF248934);
    final pupilPaint = Paint()..color = const Color(0xFF130A0C);
    final highlightPaint = Paint()..color = Colors.white;

    for (final center in const [Offset(76, 164), Offset(173.1, 164)]) {
      final movingCenter = center + gaze;
      canvas.drawCircle(movingCenter, 4.15, irisPaint);
      canvas.drawCircle(movingCenter, 2.1, pupilPaint);
      canvas.drawCircle(
        movingCenter + const Offset(-0.75, -0.85),
        0.65,
        highlightPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MorenadaEyesPainter oldDelegate) {
    return oldDelegate.gaze != gaze || oldDelegate.canvasSize != canvasSize;
  }
}

class _MorenadaHandsPainter extends CustomPainter {
  const _MorenadaHandsPainter({required this.canvasSize});

  final double canvasSize;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / canvasSize, size.height / canvasSize);

    final glovePaint = Paint()
      ..color = const Color(0xFFFFE8B8)
      ..style = PaintingStyle.fill;
    final outlinePaint = Paint()
      ..color = const Color(0xFF130A0C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final cuffPaint = Paint()
      ..color = const Color(0xFFC32B17)
      ..style = PaintingStyle.fill;
    final cuffTrimPaint = Paint()
      ..color = const Color(0xFFDBA232)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final glove = Path()
      ..moveTo(47, 169)
      ..cubicTo(45, 165, 47, 159, 51, 157)
      ..lineTo(53, 148)
      ..cubicTo(54, 142, 61, 142, 63, 148)
      ..lineTo(64, 144)
      ..cubicTo(66, 138, 73, 140, 74, 146)
      ..lineTo(75, 151)
      ..cubicTo(78, 145, 85, 148, 84, 154)
      ..lineTo(83, 158)
      ..cubicTo(87, 152, 94, 155, 92, 162)
      ..cubicTo(90, 171, 82, 176, 72, 177)
      ..cubicTo(61, 178, 51, 175, 47, 169)
      ..close();
    final cuff = Path()
      ..moveTo(51, 170)
      ..cubicTo(55, 173, 60, 175, 65, 175)
      ..lineTo(61, 184)
      ..cubicTo(56, 184, 51, 182, 47, 179)
      ..close();
    final fingerLines = Path()
      ..moveTo(61, 149)
      ..lineTo(60, 157)
      ..moveTo(72, 147)
      ..lineTo(71, 155)
      ..moveTo(82, 153)
      ..lineTo(79, 159);

    void drawHand() {
      canvas.drawPath(glove, glovePaint);
      canvas.drawPath(glove, outlinePaint);
      canvas.drawPath(fingerLines, outlinePaint);
      canvas.drawPath(cuff, cuffPaint);
      canvas.drawPath(cuff, outlinePaint);
      canvas.drawLine(
        const Offset(50, 176),
        const Offset(62, 181),
        cuffTrimPaint,
      );
    }

    drawHand();
    canvas.save();
    canvas.translate(canvasSize, 0);
    canvas.scale(-1, 1);
    drawHand();
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MorenadaHandsPainter oldDelegate) => false;
}
