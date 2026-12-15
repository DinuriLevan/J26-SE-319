import 'package:flutter/material.dart';
import 'handwriting_progress.dart';

/// Presentation tokens scoped to the handwriting dashboard. Typography inherits
/// the application fonts; dark palettes derive from the active color scheme.
class DashboardPalette {
  DashboardPalette(BuildContext context)
      : scheme = Theme.of(context).colorScheme;
  final ColorScheme scheme;
  bool get dark => scheme.brightness == Brightness.dark;
  Color get background => dark ? scheme.surface : const Color(0xFFF5F7FB);
  Color get card => dark ? scheme.surfaceContainerLow : Colors.white;
  Color get blue => dark ? scheme.primary : const Color(0xFF3D5F94);
  Color get ink => dark ? scheme.onSurface : const Color(0xFF19283F);
  Color get muted => dark ? scheme.onSurfaceVariant : const Color(0xFF66758A);
  Color get track =>
      dark ? scheme.surfaceContainerHighest : const Color(0xFFEDF1F6);
  Color get border => dark ? scheme.outlineVariant : const Color(0xFFE6EBF2);
  Color get softBlue =>
      dark ? scheme.primaryContainer : const Color(0xFFE9EFFB);
  Color get green => dark ? const Color(0xFF8CD5B0) : const Color(0xFF287D56);
  Color get amber => dark ? const Color(0xFFF1C286) : const Color(0xFF996025);
}

String dashboardPercent(double? value) =>
    value == null ? 'Not enough data yet' : '${(value * 100).round()}%';
String categoryLabel(String value) => switch (value) {
      'englishUppercase' => 'English uppercase',
      'englishLowercase' => 'English lowercase',
      _ => 'Sinhala',
    };
String skillLabel(String value) => switch (value) {
      'Recognition' => 'Letter recognition',
      'Formation' => 'Letter formation',
      'Orientation' => 'Mirroring and orientation',
      'Guidelines' => 'Guideline placement',
      _ => value,
    };
IconData skillIcon(String value) => switch (value) {
      'Recognition' => Icons.text_fields_rounded,
      'Formation' => Icons.gesture_rounded,
      'Orientation' => Icons.flip_rounded,
      'Guidelines' => Icons.format_align_left_rounded,
      'Stroke count' => Icons.format_list_numbered_rounded,
      _ => Icons.route_rounded,
    };

class DashboardCard extends StatelessWidget {
  const DashboardCard(
      {super.key,
      required this.title,
      this.subtitle,
      required this.children,
      this.icon,
      this.collapsible = false});
  final String title;
  final String? subtitle;
  final IconData? icon;
  final List<Widget> children;
  final bool collapsible;
  @override
  Widget build(BuildContext context) {
    final p = DashboardPalette(context);
    final heading = Text(title,
        style:
            TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.ink));
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: Material(
          color: p.card,
          child: collapsible
              ? Theme(
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                    childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                    leading: icon == null
                        ? null
                        : Icon(icon, color: p.blue, size: 22),
                    title: heading,
                    subtitle: subtitle == null
                        ? null
                        : Text(subtitle!,
                            style: TextStyle(color: p.muted, fontSize: 12)),
                    children: [
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children)
                    ],
                  ))
              : Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        heading,
                        if (subtitle != null) ...[
                          const SizedBox(height: 5),
                          Text(subtitle!,
                              style: TextStyle(fontSize: 13, color: p.muted))
                        ],
                        const SizedBox(height: 18),
                        ...children,
                      ]))),
    );
  }
}

class DashboardCategorySelector extends StatelessWidget {
  const DashboardCategorySelector(
      {super.key, required this.value, required this.onChanged});
  final String? value;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) {
    final p = DashboardPalette(context);
    return LayoutBuilder(builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final width = constraints.maxWidth < 310 * scale
          ? 310 * scale
          : constraints.maxWidth;
      return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            width: width,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
                color: p.track, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              for (final item in <(String, String?, String)>[
                ('All', null, 'All handwriting categories'),
                ('A–Z', 'englishUppercase', 'English uppercase'),
                ('a–z', 'englishLowercase', 'English lowercase'),
                ('සිංහල', 'sinhala', 'Sinhala')
              ])
                Expanded(
                    child: Semantics(
                        selected: value == item.$2,
                        label: item.$3,
                        button: true,
                        excludeSemantics: true,
                        child: AnimatedContainer(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                              color: value == item.$2
                                  ? p.blue
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12)),
                          child: TextButton(
                              style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  foregroundColor: value == item.$2
                                      ? p.scheme.onPrimary
                                      : p.muted),
                              onPressed: () => onChanged(item.$2),
                              child: Text(item.$1,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600))),
                        ))),
            ]),
          ));
    });
  }
}

class LearningJourneyCard extends StatelessWidget {
  const LearningJourneyCard(
      {super.key, required this.completed, required this.total});
  final int completed, total;
  @override
  Widget build(BuildContext context) {
    final p = DashboardPalette(context);
    // Keep this card consistently blue in both modes, with explicit white contrast.
    return Container(
        padding: const EdgeInsets.all(22),
        margin: const EdgeInsets.only(bottom: 22),
        decoration: BoxDecoration(
            color: p.dark ? const Color(0xFF294773) : p.blue,
            borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Expanded(
                child: Text('Learning Journey',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600))),
            Icon(Icons.school_outlined, color: Colors.white)
          ]),
          const SizedBox(height: 18),
          Text('$completed',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  height: 1.15)),
          Text('/ $total letters completed',
              style: const TextStyle(color: Colors.white, fontSize: 14)),
          const SizedBox(height: 6),
          const Text('Lifetime progress',
              style: TextStyle(color: Color(0xFFDDE7F6), fontSize: 12)),
          const SizedBox(height: 18),
          LinearProgressIndicator(
              value: completed / total,
              minHeight: 12,
              borderRadius: BorderRadius.circular(8),
              color: Colors.white,
              backgroundColor: const Color(0xFF718BB2),
              semanticsLabel: 'Lifetime letters completed',
              semanticsValue: '${(completed / total * 100).round()}%'),
          const SizedBox(height: 14),
          const Text('Small steps make great progress!',
              style: TextStyle(color: Colors.white, fontSize: 13)),
        ]));
  }
}

class DashboardMetrics extends StatelessWidget {
  const DashboardMetrics({super.key, required this.stats});
  final HandwritingStats stats;
  @override
  Widget build(BuildContext context) {
    final p = DashboardPalette(context);
    final values = [
      ('${stats.practised}', 'Letters practised', Icons.edit_outlined, p.blue),
      (
        '${stats.attempts.length}',
        'Total attempts',
        Icons.layers_outlined,
        p.blue
      ),
      (
        stats.rate(stats.attempts) == null
            ? '—'
            : dashboardPercent(stats.rate(stats.attempts)),
        'Overall success',
        Icons.check_circle_outline,
        p.green
      ),
      (
        '${stats.streak()} days',
        'Practice streak',
        Icons.local_fire_department_outlined,
        p.amber
      )
    ];
    return LayoutBuilder(builder: (context, c) {
      final columns = c.maxWidth > 650 ? 4 : 2;
      final width = (c.maxWidth - 12 * (columns - 1)) / columns;
      // Rows use their tallest intrinsic card rather than fixed grid heights.
      Widget tile(int i) => Container(
          width: width,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: p.card,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(20)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                    color: values[i].$4.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(values[i].$3, color: values[i].$4, size: 22)),
            const SizedBox(height: 14),
            Text(values[i].$1,
                style: TextStyle(
                    fontSize: 30, fontWeight: FontWeight.w700, color: p.ink)),
            const SizedBox(height: 4),
            Text(values[i].$2, style: TextStyle(fontSize: 13, color: p.muted)),
            if (i == 3)
              Text('Current · lifetime',
                  style: TextStyle(fontSize: 11, color: p.muted)),
            if (i == 2 && stats.attempts.isEmpty)
              Text('No attempts yet',
                  style: TextStyle(fontSize: 11, color: p.muted)),
          ]));
      return Column(children: [
        for (var row = 0; row < values.length; row += columns)
          Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: IntrinsicHeight(
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    for (var j = row;
                        j < (row + columns).clamp(0, values.length);
                        j++) ...[
                      if (j > row) const SizedBox(width: 12),
                      tile(j)
                    ]
                  ])))
      ]);
    });
  }
}

class PracticeActivityCalendar extends StatelessWidget {
  const PracticeActivityCalendar(
      {super.key, required this.stats, required this.onDay});
  final HandwritingStats stats;
  final void Function(DateTime, List<HandwritingAttempt>) onDay;
  @override
  Widget build(BuildContext context) {
    final p = DashboardPalette(context);
    final today = DateTime(stats.now.year, stats.now.month, stats.now.day);
    final dates = [
      for (var i = 13; i >= 0; i--) today.subtract(Duration(days: i))
    ];
    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return DashboardCard(
        title: 'Practice Activity',
        subtitle: 'Last 14 days · selected category',
        children: [
          for (var week = 0; week < 2; week++) ...[
            Row(children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                    child: Center(
                        child: Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                                weekdays[dates[week * 7 + col].weekday - 1],
                                style:
                                    TextStyle(fontSize: 11, color: p.muted)))))
            ]),
            Row(children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                    child: Padding(
                        padding: EdgeInsets.only(left: col == 0 ? 0 : 4),
                        child: Builder(builder: (context) {
                          final date = dates[week * 7 + col];
                          final attempts = stats.onDay(date);
                          final active = attempts.isNotEmpty;
                          return Semantics(
                              label:
                                  '${date.toIso8601String().substring(0, 10)}, ${attempts.length} attempts',
                              button: true,
                              child: Material(
                                  color: !active
                                      ? p.track
                                      : attempts.length < 5
                                          ? p.softBlue
                                          : p.blue,
                                  borderRadius: BorderRadius.circular(10),
                                  child: InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () => onDay(date, attempts),
                                      child: Container(
                                        constraints:
                                            const BoxConstraints(minHeight: 48),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                            border: date == today
                                                ? Border.all(
                                                    color: p.blue, width: 2)
                                                : null,
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                        child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                            child: Text('${date.day}',
                                                style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: date == today
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                    color: active &&
                                                            attempts.length >= 5
                                                        ? p.scheme.onPrimary
                                                        : p.ink))),
                                      ))));
                        })))
            ]),
            const SizedBox(height: 8),
          ],
          Wrap(spacing: 12, runSpacing: 8, children: [
            for (final entry in [
              ('None', p.track),
              ('Some', p.softBlue),
              ('More', p.blue)
            ])
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                        color: entry.$2,
                        borderRadius: BorderRadius.circular(3))),
                const SizedBox(width: 5),
                Text(entry.$1, style: TextStyle(fontSize: 11, color: p.muted))
              ])
          ]),
          const SizedBox(height: 14),
          Text(
              'Current streak: ${stats.streak()} days\nLongest streak: ${stats.streak(longest: true)} days',
              style: TextStyle(fontSize: 12, color: p.muted)),
        ]);
  }
}

class SkillProgressRow extends StatelessWidget {
  const SkillProgressRow(
      {super.key,
      required this.skill,
      required this.rate,
      required this.evaluated,
      required this.onDetails});
  final String skill;
  final double? rate;
  final int evaluated;
  final VoidCallback onDetails;
  @override
  Widget build(BuildContext context) {
    final p = DashboardPalette(context);
    return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                    color: p.softBlue, borderRadius: BorderRadius.circular(9)),
                child: Icon(skillIcon(skill), size: 18, color: p.blue)),
            const SizedBox(width: 10),
            Expanded(
                child: Text(skillLabel(skill),
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.ink))),
            const SizedBox(width: 8),
            if (rate != null)
              Text(dashboardPercent(rate),
                  style: TextStyle(fontWeight: FontWeight.w700, color: p.blue)),
          ]),
          const SizedBox(height: 9),
          if (rate != null)
            LinearProgressIndicator(
                value: rate,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
                color: p.blue,
                backgroundColor: p.track),
          Row(children: [
            Expanded(
                child: Text(
                    rate == null
                        ? 'Not enough data yet'
                        : '$evaluated evaluated attempts',
                    style: TextStyle(fontSize: 12, color: p.muted))),
            IconButton(
                tooltip: 'About ${skillLabel(skill).toLowerCase()}',
                onPressed: onDetails,
                icon: Icon(Icons.info_outline, size: 18, color: p.muted))
          ]),
        ]));
  }
}

class HandwritingProgressChart extends StatefulWidget {
  const HandwritingProgressChart(
      {super.key,
      required this.dates,
      required this.values,
      required this.onDetails});
  final List<DateTime> dates;
  final List<double?> values;
  final ValueChanged<int> onDetails;
  @override
  State<HandwritingProgressChart> createState() =>
      _HandwritingProgressChartState();
}

class _HandwritingProgressChartState extends State<HandwritingProgressChart> {
  int? selected;
  @override
  void didUpdateWidget(covariant HandwritingProgressChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final p = DashboardPalette(context);
    final selectedIndex = selected;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.values.whereType<double>().length < 3)
        Text('More practice is needed to identify a learning trend.',
            style: TextStyle(fontSize: 13, color: p.muted)),
      const SizedBox(height: 12),
      SizedBox(
          height: 190,
          child: Row(children: [
            Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final label in ['100%', '50%', '0%'])
                    Text(label, style: TextStyle(fontSize: 11, color: p.muted))
                ]),
            const SizedBox(width: 10),
            Expanded(
                child: LayoutBuilder(
                    builder: (context, c) => GestureDetector(
                        onTapUp: (event) {
                          final index = widget.values.length == 1
                              ? 0
                              : (event.localPosition.dx /
                                      c.maxWidth *
                                      (widget.values.length - 1))
                                  .round()
                                  .clamp(0, widget.values.length - 1);
                          setState(() => selected = index);
                        },
                        child: Semantics(
                            label:
                                'Daily handwriting performance. Use date buttons below for details.',
                            child: CustomPaint(
                                size: Size.infinite,
                                painter:
                                    _Trend(widget.values, p.blue, p.border))))))
          ])),
      const SizedBox(height: 8),
      if (selectedIndex != null)
        TextButton(
            onPressed: () => widget.onDetails(selectedIndex),
            child: Text(
                '${widget.dates[selectedIndex].month}/${widget.dates[selectedIndex].day} · ${dashboardPercent(widget.values[selectedIndex])} · View details')),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (final i in {0, widget.dates.length ~/ 2, widget.dates.length - 1})
          Flexible(
              child: TextButton(
                  onPressed: () => widget.onDetails(i),
                  child: Text('${widget.dates[i].month}/${widget.dates[i].day}',
                      style: const TextStyle(fontSize: 11))))
      ]),
      Text('Daily observations · days without practice omitted',
          style: TextStyle(fontSize: 11, color: p.muted)),
    ]);
  }
}

class _Trend extends CustomPainter {
  _Trend(this.values, this.color, this.grid);
  final List<double?> values;
  final Color color, grid;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final y in [4.0, size.height / 2, size.height - 4]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    final points = <Offset>[];
    void flush() {
      if (points.isEmpty) return;
      if (points.length > 1) {
        final fill = Path()..moveTo(points.first.dx, size.height - 4);
        for (final point in points) {
          fill.lineTo(point.dx, point.dy);
        }
        fill
          ..lineTo(points.last.dx, size.height - 4)
          ..close();
        canvas.drawPath(fill, Paint()..color = color.withValues(alpha: .09));
        final line = Path()..moveTo(points.first.dx, points.first.dy);
        for (final point in points.skip(1)) {
          line.lineTo(point.dx, point.dy);
        }
        canvas.drawPath(
            line,
            Paint()
              ..color = color
              ..strokeWidth = 2.5
              ..style = PaintingStyle.stroke);
      }
      for (final point in points) {
        canvas.drawCircle(point, 3.5, Paint()..color = color);
      }
      points.clear();
    }

    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      if (v == null) {
        flush();
        continue;
      }
      points.add(Offset(
          values.length == 1
              ? size.width / 2
              : 4 + i * (size.width - 8) / (values.length - 1),
          4 + (size.height - 8) * (1 - v)));
    }
    flush();
  }

  @override
  bool shouldRepaint(covariant _Trend oldDelegate) => true;
}
