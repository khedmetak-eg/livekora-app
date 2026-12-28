import 'package:flutter/material.dart';

import '../core/brand.dart';
import '../core/format.dart';

/// شريط التنقل بين أيام المباريات: سهمين وشريط بحث بالتاريخ.
///
/// الاتجاه في الواجهة العربية (من اليمين للشمال): اليوم السابق على اليمين،
/// واليوم التالي على الشمال — وكل زرار مكتوب عليه اسمه، فمش معتمدين على
/// إن المستخدم يخمّن ناحية السهم.
class DayBar extends StatelessWidget {
  const DayBar({
    super.key,
    required this.day,
    required this.todayIso,
    required this.coverageFrom,
    required this.coverageTo,
    required this.onShift,
    required this.onPick,
  });

  final String day;
  final String todayIso;
  final String coverageFrom;
  final String coverageTo;

  /// -1 لليوم السابق، +1 لليوم التالي.
  final ValueChanged<int> onShift;
  final ValueChanged<String> onPick;

  bool get _canGoBack => coverageFrom.isEmpty || day.compareTo(coverageFrom) > 0;
  bool get _canGoForward => coverageTo.isEmpty || day.compareTo(coverageTo) < 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final relative = relativeDayLabel(day, todayIso);
    final muted = theme.colorScheme.onSurface.withOpacity(0.6);

    return Column(
      children: [
        DateSearchField(
          todayIso: todayIso,
          coverageFrom: coverageFrom,
          coverageTo: coverageTo,
          onPick: onPick,
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              _ArrowButton(
                icon: Icons.chevron_right,
                label: 'السابق',
                tooltip: 'اليوم السابق',
                onPressed: _canGoBack ? () => onShift(-1) : null,
              ),
              Expanded(
                child: InkWell(
                  onTap: () => _pickDate(context),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        Text(
                          arFullDate(day),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Brand.t(14.5, weight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.calendar_month, size: 13, color: muted),
                            const SizedBox(width: 4),
                            Text(
                              relative ?? 'اختار يوم',
                              style: Brand.t(11.5, weight: FontWeight.w600, color: muted),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _ArrowButton(
                icon: Icons.chevron_left,
                label: 'التالي',
                tooltip: 'اليوم التالي',
                onPressed: _canGoForward ? () => onShift(1) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    // اختيار اليوم من تقويم عربي، محدود بالأيام اللي عندنا فيها بيانات فعلاً.
    final first = parseIsoDay(coverageFrom);
    final last = parseIsoDay(coverageTo);
    final initial = parseIsoDay(day) ?? first;
    if (first == null || last == null || initial == null) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : (initial.isAfter(last) ? last : initial),
      firstDate: first,
      lastDate: last,
      helpText: 'اختار يوم',
      cancelText: 'إلغاء',
      confirmText: 'تمام',
    );
    if (picked != null) onPick(isoDay(picked));
  }
}

/// شريط كتابة التاريخ: بيكتب 28/12/2026 ويشوف مباريات اليوم ده.
class DateSearchField extends StatefulWidget {
  const DateSearchField({
    super.key,
    required this.todayIso,
    required this.coverageFrom,
    required this.coverageTo,
    required this.onPick,
  });

  final String todayIso;
  final String coverageFrom;
  final String coverageTo;
  final ValueChanged<String> onPick;

  @override
  State<DateSearchField> createState() => _DateSearchFieldState();
}

class _DateSearchFieldState extends State<DateSearchField> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      setState(() => _error = null);
      return;
    }
    final parsed = parseTypedDate(raw, todayIso: widget.todayIso);
    if (parsed == null) {
      setState(() => _error = 'التاريخ مش مفهوم. اكتبه زي 28/12/2026');
      return;
    }
    final outside = (widget.coverageFrom.isNotEmpty && parsed.compareTo(widget.coverageFrom) < 0) ||
        (widget.coverageTo.isNotEmpty && parsed.compareTo(widget.coverageTo) > 0);
    if (outside) {
      setState(() => _error =
          'مفيش بيانات عندنا لليوم ده. بنغطي من ${arFullDate(widget.coverageFrom)} لـ ${arFullDate(widget.coverageTo)}.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    _controller.clear();
    widget.onPick(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          textInputAction: TextInputAction.search,
          keyboardType: TextInputType.datetime,
          onSubmitted: (_) => _submit(),
          style: Brand.t(13.5),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'اكتب تاريخ: 28/12/2026',
            hintStyle: Brand.t(12.5, color: theme.colorScheme.onSurface.withOpacity(0.45)),
            prefixIcon: const Icon(Icons.search, size: 18),
            suffixIcon: IconButton(
              tooltip: 'روح للتاريخ',
              icon: const Icon(Icons.arrow_circle_left_outlined, size: 20),
              onPressed: _submit,
            ),
            filled: true,
            fillColor: theme.colorScheme.surfaceContainerHighest,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            errorText: _error,
            errorMaxLines: 3,
            errorStyle: Brand.t(11.5),
          ),
        ),
      ],
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onPressed != null;
    final color = enabled
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurface.withOpacity(0.28);
    return Tooltip(
      message: tooltip,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: color,
          disabledForegroundColor: color,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          minimumSize: const Size(64, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 2),
            Text(label, style: Brand.t(12.5, weight: FontWeight.w700, color: color)),
          ],
        ),
      ),
    );
  }
}
