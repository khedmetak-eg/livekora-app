import 'package:flutter/material.dart';

import '../core/brand.dart';
import '../core/format.dart';
import '../core/models.dart';

/// بديل الشعار: دايرة بحرف الفريق، بنفس أسلوب الموقع لما الشعار مش موجود.
class Monogram extends StatelessWidget {
  const Monogram(this.text, {super.key, this.size = 30});

  final String text;
  final double size;

  static const List<Color> _palette = [
    Color(0xFF0F7A3D), Color(0xFF125A8A), Color(0xFF7A3B12), Color(0xFF2C3E50),
    Color(0xFF8A1F1F), Color(0xFF4A4A1F), Color(0xFF0B6B6B), Color(0xFF5B3A8A),
  ];

  @override
  Widget build(BuildContext context) {
    final trimmed = text.trim();
    final letter = trimmed.isEmpty ? '؟' : trimmed.substring(0, 1);
    final color = _palette[text.hashCode.abs() % _palette.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
      child: Text(
        letter,
        style: Brand.t(size * 0.46, weight: FontWeight.w800, color: color),
      ),
    );
  }
}

/// شعار النادي الحقيقي من صور الموقع المضمّنة في التطبيق، والدايرة بالحرف لو مش موجود.
class Crest extends StatelessWidget {
  const Crest({super.key, required this.url, required this.name, this.size = 30});

  final String url;
  final String name;
  final double size;

  /// اسم ملف الشعار من آخر جزء في الرابط، مثال: .../crests/arsenal.png -> arsenal
  static String slugOf(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return '';
    final last = trimmed.split('/').last.trim();
    if (last.isEmpty) return '';
    return last.endsWith('.png') ? last.substring(0, last.length - 4) : last;
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Monogram(name, size: size);
    final slug = slugOf(url);
    if (slug.isEmpty) return fallback;
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/crests/$slug.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}

class SectionHead extends StatelessWidget {
  const SectionHead({super.key, required this.title, this.trailing, this.note});

  final String title;
  final Widget? trailing;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface.withOpacity(0.6);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
      child: Row(
        children: [
          Text(title, style: Brand.t(17, weight: FontWeight.w800)),
          if (note != null) ...[
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                note!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Brand.t(12, color: muted),
              ),
            ),
          ] else
            const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Brand.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: Brand.t(11, weight: FontWeight.w700, color: c)),
    );
  }
}

/// رقم نتيجة واحد في عنصر لوحده. كل فريق بياخد رقمه في صفّه، فترتيب الأرقام
/// جاي من التصميم (يمين/شمال) ومش معتمد على إعادة ترتيب الحروف في نص عربي.
class ScoreBox extends StatelessWidget {
  const ScoreBox({super.key, required this.score, this.size = 14});

  final int score;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$score',
        textDirection: TextDirection.ltr,
        style: Brand.t(size, weight: FontWeight.w800),
      ),
    );
  }
}

/// كارت مباراة واحد — نفس معلومة الموقع: الدوري، الفريقين، الوقت أو النتيجة.
class MatchCard extends StatelessWidget {
  const MatchCard({
    super.key,
    required this.match,
    this.onTap,
    this.watchChannel,
    this.showDay = true,
  });

  final MatchItem match;
  final VoidCallback? onTap;

  /// اسم القناة الناقلة — معلومة بس، مفيش أي رابط أو زرار مشاهدة في التطبيق.
  final String? watchChannel;

  /// شريحة اليوم على الكارت. بتتقفل في شاشة يوم واحد (التاريخ مكتوب فوق).
  final bool showDay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacity(0.6);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      match.league,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Brand.t(12, weight: FontWeight.w600, color: muted),
                    ),
                  ),
                  if (match.live)
                    const StatusChip(label: 'مباشر', color: Brand.live)
                  else if (match.played) ...[
                    if (showDay) ...[
                      StatusChip(label: arShortDate(match.date), color: Brand.amber),
                      const SizedBox(width: 6),
                    ],
                    const StatusChip(label: 'انتهت'),
                  ] else if (!showDay)
                    const SizedBox.shrink()
                  else if (match.isToday)
                    const StatusChip(label: 'اليوم', color: Brand.amber)
                  else
                    StatusChip(label: arShortDate(match.date), color: Brand.amber),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Crest(url: match.homeCrest, name: match.homeAr, size: 28),
                        const SizedBox(width: 8),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              match.homeAr,
                              maxLines: 1,
                              style: Brand.t(14.5, weight: FontWeight.w700),
                            ),
                          ),
                        ),
                        // نتيجة البيت جوّه صفّ فريق البيت: رقم مستقل، ومكانه جاي
                        // من التصميم مش من إعادة ترتيب الحروف في سطر عربي.
                        if (match.played) ...[
                          const SizedBox(width: 6),
                          ScoreBox(score: match.hg!),
                        ],
                      ],
                    ),
                  ),
                  if (!match.played)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        arTime(match.time),
                        style: Brand.t(14, weight: FontWeight.w800),
                      ),
                    )
                  else
                    const SizedBox(width: 10),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (match.played) ...[
                          ScoreBox(score: match.ag!),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              match.awayAr,
                              maxLines: 1,
                              style: Brand.t(14.5, weight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Crest(url: match.awayCrest, name: match.awayAr, size: 28),
                      ],
                    ),
                  ),
                ],
              ),
              if (watchChannel != null && watchChannel!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.tv_outlined, size: 16, color: Brand.green),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'القناة الناقلة: $watchChannel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Brand.t(12, weight: FontWeight.w700, color: Brand.green),
                      ),
                    ),
                  ],
                ),
              ] else if (!match.played) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 15, color: Brand.amber),
                    const SizedBox(width: 5),
                    Text(
                      'سيتم الإعلان عن القناة',
                      style: Brand.t(11.5, weight: FontWeight.w600, color: Brand.amber),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyCard extends StatelessWidget {
  const EmptyCard({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
        child: Row(
          children: [
            Icon(Icons.info_outline, size: 18, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: Brand.t(13.5, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شريط صغير بيقول البيانات محدّثة امتى، ومن غير مبالغة.
class FreshnessBar extends StatelessWidget {
  const FreshnessBar({super.key, required this.text, this.error, this.busy = false});

  final String text;
  final String? error;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacity(0.55);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          if (busy)
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 1.6),
            )
          else
            Icon(Icons.schedule, size: 14, color: muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              error ?? 'آخر تحديث للبيانات: $text',
              style: Brand.t(11.5, color: error == null ? muted : Brand.amber),
            ),
          ),
        ],
      ),
    );
  }
}
