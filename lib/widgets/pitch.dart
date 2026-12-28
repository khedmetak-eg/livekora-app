import 'package:flutter/material.dart';

import '../core/brand.dart';
import '../core/models.dart';

/// لاعب واحد على الرسم: إحداثياته داخل نصيب فريقه من الملعب.
///
/// across: عرض الملعب، 0 لأحد الخطين و1 للخط التاني (ده y في بيانات الموقع).
/// depth: من مرمى فريقه (0) لمرمى الخصم (1) (ده x في بيانات الموقع).
class PitchSpot {
  const PitchSpot({required this.player, required this.across, required this.depth});

  final LineupPlayer player;
  final double across;
  final double depth;
}

/// ملعب مرسوم جوه التطبيق، وفوقه اللاعبين في مراكزهم.
///
/// مفيش صورة ولا أصل خارجي: الملعب نفسه CustomPainter، واللاعبين Stack.
class PitchLineup extends StatelessWidget {
  const PitchLineup({
    super.key,
    required this.home,
    required this.away,
  });

  final List<PitchSpot> home;
  final List<PitchSpot> away;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // نسبة الملعب: عرض ثابت لكل الشاشات، والطول بيتحسب منه.
        final height = (width * 1.42).clamp(320.0, 560.0).toDouble();
        return SizedBox(
          width: width,
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _PitchPainter())),
              ..._spots(home, width, height, top: false),
              ..._spots(away, width, height, top: true),
            ],
          ),
        );
      },
    );
  }

  /// بيحوّل إحداثيات الفريق لنقط على الشاشة، ويحط شارة كل لاعب.
  List<Widget> _spots(List<PitchSpot> spots, double width, double height, {required bool top}) {
    const pad = 12.0;
    final innerW = width - pad * 2;
    // نصيب كل فريق: نص الملعب، ومعاه هامش صغير عند خط المنتصف.
    final halfH = height / 2 - pad;
    final chipW = (innerW / 4.9).clamp(52.0, 78.0).toDouble();
    final chipH = 44.0;

    return spots.map((spot) {
      // عرض الملعب: 0 على خط التماس اليمين، 1 على الشمال.
      final cx = pad + (1 - spot.across.clamp(0.0, 1.0).toDouble()) * innerW;
      // العمق: 0 عند مرمى الفريق نفسه، 1 عند خط المنتصف.
      final localY = spot.depth.clamp(0.0, 1.0).toDouble() * halfH;
      final cy = top ? (pad + localY) : (height - pad - localY);
      return Positioned(
        left: (cx - chipW / 2).clamp(0.0, width - chipW).toDouble(),
        top: (cy - chipH / 2).clamp(0.0, height - chipH).toDouble(),
        width: chipW,
        height: chipH,
        child: _PlayerChip(player: spot.player),
      );
    }).toList();
  }
}

/// يبني نقاط الرسم من تشكيل فريق. بيرجّع فاضي لو الإحداثيات ناقصة.
List<PitchSpot> spotsFor(LineupSide side) {
  if (!side.hasPitch) return const [];
  return side.starters
      .map((p) => PitchSpot(player: p, across: p.y!, depth: p.x!))
      .toList();
}

/// شارة اللاعب: رقمه في دايرة، وتحتها اسمه العائلي بحروف لاتينية.
class _PlayerChip extends StatelessWidget {
  const _PlayerChip({required this.player});

  final LineupPlayer player;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Brand.green,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.2),
          ),
          child: Text(
            player.shirt,
            textDirection: TextDirection.ltr,
            style: Brand.t(10, weight: FontWeight.w800, color: Colors.white, height: 1),
          ),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.86),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            surname(player.name),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Brand.t(8.5, weight: FontWeight.w700, color: Brand.ink, height: 1.2),
          ),
        ),
      ],
    );
  }
}

/// اسم عائلي قصير للشارة: آخر كلمة من الاسم، ومن غير أي تحويل للحروف.
String surname(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '';
  if (parts.length == 1) return parts.first;
  return parts.last;
}

/// رسم الملعب: خلفية خضرا فاتحة، وخطوط بيضا. مفيش صور.
class _PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final field = Rect.fromLTWH(0, 0, size.width, size.height);
    final fill = Paint()..color = const Color(0xFFE9F3EC);
    final line = Paint()
      ..color = const Color(0xFFBFD8C6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final rrect = RRect.fromRectAndRadius(field.deflate(0.6), const Radius.circular(10));
    canvas.drawRRect(rrect, fill);
    canvas.drawRRect(rrect, line);

    final w = size.width;
    final h = size.height;
    final mid = h / 2;

    // خط المنتصف ودايرة المنتصف.
    canvas.drawLine(Offset(0, mid), Offset(w, mid), line);
    canvas.drawCircle(Offset(w / 2, mid), w * 0.13, line);
    canvas.drawCircle(Offset(w / 2, mid), 2, Paint()..color = const Color(0xFFBFD8C6));

    // منطقة الجزاء والمرمى في النصين.
    final boxW = w * 0.58;
    final boxH = h * 0.14;
    final goalW = w * 0.26;
    final goalH = h * 0.055;
    for (final top in [true, false]) {
      final y = top ? 0.0 : h;
      final dir = top ? 1.0 : -1.0;
      canvas.drawRect(Rect.fromLTWH((w - boxW) / 2, top ? 0 : h - boxH, boxW, boxH), line);
      canvas.drawRect(Rect.fromLTWH((w - goalW) / 2, top ? 0 : h - goalH, goalW, goalH), line);
      canvas.drawCircle(Offset(w / 2, y + dir * h * 0.10), 1.6, Paint()..color = const Color(0xFFBFD8C6));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
