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
    this.events = const [],
  });

  final List<LineupPlayer> starters;
  final String formation;

  /// أحداث الفريق ده بس (الجهة اللي بتترسم). اللاعب اللي ملوش حدث مالوش
  /// ماركر خالص — مفيش دايرة فاضية ولا نقطة بديلة.
  final List<MatchEvent> events;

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

    // الأحداث مربوطة بمعرّف اللاعب: الهدف والكارت على اللاعب نفسه، والتبديل
    // على اللاعب اللي خرج (السهم الطالع).
    final byPlayer = <String, List<MatchEvent>>{};
    for (final e in events) {
      final id = e.isSub ? e.offId : e.playerId;
      if (id.isEmpty) continue;
      (byPlayer[id] ??= <MatchEvent>[]).add(e);
    }

    final out = <Widget>[];
    for (final p in starters.where((p) => p.hasSpot)) {
      // y عرض الملعب: 0 على خط التماس اليمين، 1 على الشمال.
      final cx = pad + (1 - p.y!.clamp(0.0, 1.0).toDouble()) * innerW;
      // x العمق: 0 عند مرمى الفريق (تحت)، 1 عند مرمى الخصم (فوق).
      final cy = height - pad - p.x!.clamp(0.0, 1.0).toDouble() * innerH;
      out.add(Positioned(
        left: (cx - chipW / 2).clamp(0.0, width - chipW).toDouble(),
        top: (cy - chipH / 2).clamp(0.0, height - chipH).toDouble(),
        width: chipW,
        height: chipH,
        child: _PlayerChip(player: p),
      ));
      final pills = _pills(byPlayer[p.id] ?? const <MatchEvent>[]);
      if (pills.isEmpty) continue;
      // الماركرز جنب الدايرة، وعلى الشمال لو اللاعب قريب من حرف الملعب.
      const pillH = 14.0;
      const pillW = 34.0;
      final onRight = cx + 20 + pillW < width - 2;
      out.add(Positioned(
        left: (onRight ? cx + 19 : cx - 19 - pillW).clamp(0.0, width - pillW).toDouble(),
        top: (cy - (pills.length * pillH) / 2).clamp(0.0, height - pills.length * pillH).toDouble(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: onRight ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          children: pills,
        ),
      ));
    }
    return out;
  }

  /// ماركرات اللاعب: كل هدف ماركره بدقيقته، والكارت، والتبديل. أكتر من
  /// هدفين بيبقى ماركر واحد عليه العدد عشان يفضل مقروء على 360.
  List<Widget> _pills(List<MatchEvent> evs) {
    if (evs.isEmpty) return const [];
    final goals = evs.where((e) => e.isGoal).toList();
    final cards = evs.where((e) => e.isCard).toList();
    final subs = evs.where((e) => e.isSub).toList();
    final pills = <Widget>[];
    if (goals.length > 2) {
      pills.add(_Marker(kind: 'goal', minute: goals.last.minute, count: goals.length));
    } else {
      for (final g in goals) {
        pills.add(_Marker(kind: g.type, minute: g.minute));
      }
    }
    for (final c in cards) {
      pills.add(_Marker(kind: c.type, minute: c.minute));
    }
    for (final s in subs) {
      pills.add(_Marker(kind: 'sub', minute: s.minute));
    }
    return pills;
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

/// ماركر حدث واحد جنب اللاعب: أيقونة صغيرة والدقيقة.
///
/// هدف = كورة بيضا، ركلة جزاء = كورة بعلامة P، هدف عكسي = كورة حمرا،
/// إنذار = مربع أصفر، طرد = مربع أحمر، تبديل خارج = سهم أحمر لتحت.
class _Marker extends StatelessWidget {
  const _Marker({required this.kind, required this.minute, this.count = 0});

  final String kind;
  final String minute;
  final int count;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (kind) {
      'goal' => (Icons.sports_soccer, Colors.white),
      'penalty' => (Icons.sports_soccer, const Color(0xFFFFD54F)),
      'own' => (Icons.sports_soccer, const Color(0xFFFF6B6B)),
      'yellow' => (Icons.square_rounded, const Color(0xFFFFC107)),
      'red' => (Icons.square_rounded, const Color(0xFFE53935)),
      'subOn' => (Icons.arrow_upward, const Color(0xFF64B5F6)),
      _ => (Icons.arrow_downward, const Color(0xFFFF6B6B)),
    };
    final label = count > 1 ? '×$count' : (kind == 'penalty' ? 'P $minute' : minute);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 1),
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      decoration: BoxDecoration(
        color: const Color(0xE61F2A24),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        children: [
          Icon(icon, size: 9, color: color),
          if (label.isNotEmpty) ...[
            const SizedBox(width: 2),
            Text(
              label,
              textDirection: TextDirection.ltr,
              style: Brand.t(8, weight: FontWeight.w800, color: Colors.white, height: 1.1),
            ),
          ],
        ],
      ),
    );
  }
}
