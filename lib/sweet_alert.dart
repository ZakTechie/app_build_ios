import 'dart:math' as math;

import 'package:flutter/material.dart';

enum SweetType { confirm, success, error, warning }

/// نافذة تأكيد شبه SweetAlert: "Are you sure?"
/// بترجّع true لو ضغط تأكيد، و false لو إلغاء.
Future<bool?> sweetConfirm(
  BuildContext context, {
  required String title,
  required String text,
  required String confirmText,
  Color color = const Color(0xFF1A237E),
}) {
  return _show<bool>(
    context,
    (ctx) => _SweetCard(
      type: SweetType.confirm,
      color: color,
      title: title,
      text: text,
      buttons: [
        _btn('Cancel', Colors.grey.shade600, () => Navigator.pop(ctx, false)),
        _btn(confirmText, color, () => Navigator.pop(ctx, true)),
      ],
    ),
  );
}

/// نافذة النتيجة: Done! + علامة صح متحركة (أو X / تحذير)
Future<void> sweetResult(
  BuildContext context, {
  required SweetType type,
  required String title,
  required String text,
}) {
  final color = switch (type) {
    SweetType.success => const Color(0xFF2E7D32),
    SweetType.error => const Color(0xFFC62828),
    _ => const Color(0xFFEF6C00),
  };
  return _show<void>(
    context,
    (ctx) => _SweetCard(
      type: type,
      color: color,
      title: title,
      text: text,
      buttons: [_btn('OK', color, () => Navigator.pop(ctx))],
    ),
  );
}

Widget _btn(String label, Color color, VoidCallback onTap) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            minimumSize: const Size.fromHeight(46),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: onTap,
          child: Text(label, textAlign: TextAlign.center),
        ),
      ),
    );

Future<T?> _show<T>(BuildContext context, WidgetBuilder builder) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'sweet',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (ctx, _, __) => Center(child: builder(ctx)),
    transitionBuilder: (ctx, anim, _, child) => FadeTransition(
      opacity: anim,
      child: ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
        child: child,
      ),
    ),
  );
}

class _SweetCard extends StatefulWidget {
  const _SweetCard({
    required this.type,
    required this.color,
    required this.title,
    required this.text,
    required this.buttons,
  });

  final SweetType type;
  final Color color;
  final String title;
  final String text;
  final List<Widget> buttons;

  @override
  State<_SweetCard> createState() => _SweetCardState();
}

class _SweetCardState extends State<_SweetCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 800))
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _icon() {
    if (widget.type == SweetType.success || widget.type == SweetType.error) {
      return AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(
          size: const Size(96, 96),
          painter: _IconPainter(
            Curves.easeOut.transform(_c.value),
            widget.color,
            widget.type == SweetType.error,
          ),
        ),
      );
    }
    // confirm / warning: دايرة بعلامة ? أو !
    return ScaleTransition(
      scale: CurvedAnimation(parent: _c, curve: Curves.elasticOut),
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: widget.color.withOpacity(0.55), width: 4),
        ),
        alignment: Alignment.center,
        child: Text(
          widget.type == SweetType.confirm ? '?' : '!',
          style: TextStyle(
              fontSize: 54, fontWeight: FontWeight.w300, color: widget.color),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 12,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: math.min(MediaQuery.of(context).size.width - 56, 380),
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _icon(),
            const SizedBox(height: 18),
            Text(widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF3A3A4A))),
            const SizedBox(height: 10),
            Text(widget.text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 16, height: 1.5, color: Colors.black54)),
            const SizedBox(height: 24),
            Row(children: widget.buttons),
          ],
        ),
      ),
    );
  }
}

/// بيرسم دايرة بتتكمّل ثم علامة صح (أو X) بتترسم تدريجياً
class _IconPainter extends CustomPainter {
  _IconPainter(this.t, this.color, this.cross);
  final double t;
  final Color color;
  final bool cross;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final circleT = (t / 0.55).clamp(0.0, 1.0);
    canvas.drawArc((Offset.zero & s).deflate(3), -math.pi / 2,
        2 * math.pi * circleT, false, p);

    final markT = ((t - 0.5) / 0.5).clamp(0.0, 1.0);
    if (markT <= 0) return;

    final path = Path();
    if (cross) {
      path
        ..moveTo(s.width * 0.33, s.height * 0.33)
        ..lineTo(s.width * 0.67, s.height * 0.67)
        ..moveTo(s.width * 0.67, s.height * 0.33)
        ..lineTo(s.width * 0.33, s.height * 0.67);
    } else {
      path
        ..moveTo(s.width * 0.27, s.height * 0.53)
        ..lineTo(s.width * 0.43, s.height * 0.69)
        ..lineTo(s.width * 0.74, s.height * 0.36);
    }
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * markT), p);
    }
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.t != t;
}
