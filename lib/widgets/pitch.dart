import 'package:flutter/material.dart';

import '../core/brand.dart';
import '../core/models.dart';

/// ملعب فريق واحد: الأساسيين في مراكزهم، وكل لاعب صورة في دايرة (أو رقمه لو
/// مفيش صورة)، واسمه العائلي تحتها، ورقمه على شارة فوق الدايرة لما الصورة ترسم.
///
/// الإحداثيات من الموقع: x من 0 عند مرمى الفريق نفسه لـ 1 عند مرمى الخصم،
/// وy عرض الملعب من 0 لـ 1. الفريق بيتحط وهو بيهجم لفوق.
class TeamPitch extends StatelessWidget {
  const TeamPitch({
    super.key,
    required this.starters,
    required this.formation,
  });

  final List<LineupPlayer> starters;
  final String formation;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = (width * 1.42).clamp(300.0, 560.0).toDouble();
        return SizedBox(
          width: width,
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _PitchPainter())),
              ..._players(width, height),
              if (formation.isNotEmpty)
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.92),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      formation,
                      textDirection: TextDirection.ltr,
                      style: Brand.t(12, weight: FontWeight.w800, color: Brand.ink2),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _players(double width, double height) {
    const pad = 26.0;
    final innerW = width - pad * 2;
    final innerH = height - pad * 2;
    const chipW = 62.0;
    const chipH = 74.0;

    return starters.where((p) => p.hasSpot).map((p) {
      // y عرض الملعب: 0 على خط التماس اليمين، 1 على الشمال.
      final cx = pad + (1 - p.y!.clamp(0.0, 1.0).toDouble()) * innerW;
      // x العمق: 0 عند مرمى الفريق (تحت)، 1 عند مرمى الخصم (فوق).
      final cy = height - pad - p.x!.clamp(0.0, 1.0).toDouble() * innerH;
      return Positioned(
        left: (cx - chipW / 2).clamp(0.0, width - chipW).toDouble(),
        top: (cy - chipH / 2).clamp(0.0, height - chipH).toDouble(),
        width: chipW,
        height: chipH,
        child: _PlayerChip(player: p),
      );
    }).toList();
  }
}

/// اللاعب على الملعب: صورة في دايرة ورقمه على شارة فوقها، والاسم تحتها.
///
/// الرقم بيظهر مرة واحدة بس: على الشارة لما الصورة ترسم، وجوه الدايرة لو
/// مفيش صورة أو الصورة مجابتش. مفيش وجه بديل ولا صورة مخترعة.
class _PlayerChip extends StatefulWidget {
  const _PlayerChip({required this.player});

  final LineupPlayer player;

  @override
  State<_PlayerChip> createState() => _PlayerChipState();
}

class _PlayerChipState extends State<_PlayerChip> {
  static const _size = 38.0;
  bool _photoReady = false;

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            _disc(),
            if (_photoReady)
              Positioned(
                top: -3,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: Brand.greenDark,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                  child: Text(
                    player.shirt,
                    textDirection: TextDirection.ltr,
                    style: Brand.t(9.5, weight: FontWeight.w800, color: Colors.white, height: 1.1),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            surname(player.name),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Brand.t(9, weight: FontWeight.w700, color: Brand.ink, height: 1.2),
          ),
        ),
      ],
    );
  }

  /// صورة اللاعب لو موجودة ورسمت، وإلا دايرة برقمه.
  Widget _disc() {
    final photo = widget.player.photo;
    if (photo.isEmpty) return _numberDisc();
    return ClipOval(
      child: Image.network(
        photo,
        width: _size,
        height: _size,
        fit: BoxFit.cover,
        frameBuilder: (context, child, frame, wasSync) {
          if (frame == null) return _numberDisc();
          _markReady(true);
          return child;
        },
        errorBuilder: (_, __, ___) {
          _markReady(false);
          return _numberDisc();
        },
      ),
    );
  }

  /// حالة الصورة بتتغير بعد الرسم، فبنأجل setState للفريم اللي بعده.
  void _markReady(bool ready) {
    if (_photoReady == ready) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _photoReady != ready) setState(() => _photoReady = ready);
    });
  }

  Widget _numberDisc() {
    return Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Brand.green, width: 1.4),
      ),
      child: Text(
        widget.player.shirt,
        textDirection: TextDirection.ltr,
        style: Brand.t(13, weight: FontWeight.w800, color: Brand.greenDark, height: 1),
      ),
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

/// رسم الملعب: خضرا، وخطوط بيضا. مفيش صور ولا أصول خارجية.
class _PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final field = Rect.fromLTWH(0, 0, size.width, size.height);
    final fill = Paint()..color = const Color(0xFF2E7D4F);
    final line = Paint()
      ..color = Colors.white.withOpacity(0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final rrect = RRect.fromRectAndRadius(field.deflate(0.6), const Radius.circular(10));
    canvas.drawRRect(rrect, fill);

    final w = size.width;
    final h = size.height;

    // خطوط عرضية خفيفة زي العشب.
    final grass = Paint()..color = Colors.white.withOpacity(0.04);
    for (var i = 1; i < 8; i += 2) {
      canvas.drawRect(Rect.fromLTWH(0, h * i / 8, w, h / 8), grass);
    }

    // خط المنتصف ودايرة المنتصف.
    canvas.drawLine(Offset(0, h / 2), Offset(w, h / 2), line);
    canvas.drawCircle(Offset(w / 2, h / 2), w * 0.12, line);

    // مناطق الجزاء والمرمى في النصين.
    final boxW = w * 0.58;
    final boxH = h * 0.15;
    final goalW = w * 0.26;
    final goalH = h * 0.055;
    for (final top in [true, false]) {
      canvas.drawRect(Rect.fromLTWH((w - boxW) / 2, top ? 0 : h - boxH, boxW, boxH), line);
      canvas.drawRect(Rect.fromLTWH((w - goalW) / 2, top ? 0 : h - goalH, goalW, goalH), line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
