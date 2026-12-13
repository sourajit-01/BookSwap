import 'package:material_ui/material_ui.dart';

/// BookSwap’s library-card mark.
class AppLogo extends StatelessWidget {
  const AppLogo(
      {super.key,
      this.size = 72,
      this.inverted = false,
      this.artworkOnly = false});

  static const emerald = Color(0xff16493c);
  static const parchment = Color(0xfffbf4db);
  final double size;
  final bool inverted;
  final bool artworkOnly;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: artworkOnly
                ? Colors.transparent
                : (inverted
                    ? const Color(0xff2b3e34)
                    : const Color(0xfff1ede4)),
            borderRadius: BorderRadius.circular(size * .25),
            border: artworkOnly
                ? null
                : Border.all(
                    color: inverted
                        ? const Color(0xff4c6153)
                        : const Color(0xffe1d9cb)),
          ),
          child: Image.asset(
            'assets/images/bookswap-mark-master.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, error, trace) => CustomPaint(
              painter: _BookSwapMark(inverted ? parchment : emerald),
            ),
          ),
        ),
      );
}

class _BookSwapMark extends CustomPainter {
  const _BookSwapMark(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 48;
    canvas.save();
    canvas.scale(scale);
    final pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.05
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(24, 18)
        ..cubicTo(19, 13, 13, 12.5, 9, 14)
        ..lineTo(9, 28.5)
        ..cubicTo(14, 27, 19.5, 28.2, 24, 32)
        ..cubicTo(28.5, 28.2, 34, 27, 39, 28.5)
        ..lineTo(39, 20)
        ..moveTo(24, 31.5)
        ..lineTo(24, 18)
        ..cubicTo(27, 15, 31, 13.6, 38.5, 13.6)
        ..moveTo(35, 10)
        ..lineTo(38.6, 13.6)
        ..lineTo(35, 17.3)
        ..moveTo(13, 37)
        ..lineTo(9.2, 33.2)
        ..lineTo(13, 29.5)
        ..moveTo(9.2, 33.2)
        ..cubicTo(14.7, 32.7, 18.5, 33.6, 24, 37.3)
        ..cubicTo(29.5, 33.6, 34.6, 32.4, 39, 33.5),
      pen,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BookSwapMark oldDelegate) =>
      ink != oldDelegate.ink;
}
