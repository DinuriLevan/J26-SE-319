import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../profile/providers/profile_providers.dart';
import 'handwriting_progress.dart';
import 'handwriting_dashboard_widgets.dart';

class HandwritingParentSection extends ConsumerStatefulWidget {
  const HandwritingParentSection({super.key, required this.childId});
  final String childId;
  @override
  ConsumerState<HandwritingParentSection> createState() =>
      _HandwritingParentSectionState();
}

class _HandwritingParentSectionState
    extends ConsumerState<HandwritingParentSection> {
  String? category;
  int? days = 30;
  int historyLimit = 5;
  bool showAll = false;
  String? chartSkill;
  @override
  void didUpdateWidget(covariant HandwritingParentSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      historyLimit = 5;
      showAll = false;
    }
  }

  Widget card(String title, List<Widget> children) =>
      DashboardCard(title: title, children: children);
  String percent(double? value) => dashboardPercent(value);
  String recommend(String reason) => switch (reason) {
        'Stroke order' => 'Practise the demonstrated writing order together.',
        'Stroke count' => 'Follow the demonstrated number of strokes together.',
        'Guidelines' =>
          'Practise keeping the letter body along the writing lines.',
        'Orientation' =>
          'Watch the letter demonstration and compare its orientation.',
        'Recognition' =>
          'Practise distinguishing these letters using the demonstrations.',
        _ => 'Try a few short practice sessions together.',
      };
  void details(String title, List<HandwritingAttempt> rows) {
    final stats = HandwritingStats(rows, now: DateTime.now());
    showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
            child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(sheetContext).height * .85),
                child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(title,
                              style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 12),
                          Text(
                              '${rows.length} attempts · ${rows.where((a) => a.correct).length} correct'),
                          const SizedBox(height: 8),
                          Text('Success rate: ${percent(stats.rate(rows))}'),
                          if (rows.isNotEmpty)
                            Text(
                                'Last practice: ${MaterialLocalizations.of(context).formatShortDate(rows.first.time)}'),
                          const SizedBox(height: 20),
                          for (final skill in skills)
                            _value(
                                skillLabel(skill),
                                '${percent(stats.rate(rows, skill))}\n${rows.where((a) => [
                                      'passed',
                                      'failed'
                                    ].contains(a.status(skill))).length} evaluated'),
                          const SizedBox(height: 12),
                          TextButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              child: const Text('Close')),
                        ])))));
  }

  Future<void> export(
      List<HandwritingAttempt> filtered, List<HandwritingAttempt> all) async {
    final selection = await showDialog<int>(
        context: context,
        builder: (_) => SimpleDialog(
                title: const Text(
                    'This report contains private learning information.'),
                children: [
                  SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, 0),
                      child: const Text('Share filtered report')),
                  SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, 1),
                      child: const Text('Share all handwriting attempts')),
                  SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, 2),
                      child: const Text('Share filtered technical report')),
                ]));
    if (selection == null ||
        !mounted ||
        ref.read(activeChildIdProvider) != widget.childId) {
      return;
    }
    try {
      final directory = await getTemporaryDirectory();
      final file = File(
          '${directory.path}/akurin_handwriting_progress_${DateTime.now().toIso8601String().substring(0, 10)}.csv');
      await file.writeAsString(
          handwritingCsv(selection == 1 ? all : filtered,
              technical: selection == 2),
          flush: true);
      if (!mounted || ref.read(activeChildIdProvider) != widget.childId) return;
      final box = context.findRenderObject()! as RenderBox;
      final result = await SharePlus.instance.share(ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size));
      if (mounted && result.status == ShareResultStatus.success) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Report shared.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not export. Please try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = DashboardPalette(context);
    final result = ref.watch(handwritingAttemptsProvider(widget.childId));
    return ColoredBox(
        color: p.background,
        child: result.when(
          loading: () => ListView(padding: const EdgeInsets.all(16), children: [
            Semantics(
                label: 'Loading writing progress',
                child: const LinearProgressIndicator()),
            for (final height in [80.0, 56.0, 240.0, 180.0])
              Container(
                  height: height,
                  margin: const EdgeInsets.only(top: 16),
                  decoration: BoxDecoration(
                      color: p.track, borderRadius: BorderRadius.circular(22))),
          ]),
          error: (_, __) => Center(
              child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.cloud_off_outlined, size: 42, color: p.muted),
                    const SizedBox(height: 16),
                    const Text(
                        'We could not load writing progress. Please try again.',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                        onPressed: () => ref.invalidate(
                            handwritingAttemptsProvider(widget.childId)),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry')),
                  ]))),
          data: (all) {
            final stats = HandwritingStats(all,
                now: DateTime.now(), category: category, days: days);
            final rows = stats.attempts;
            final difficult = stats.difficult;
            final dates = rows
                .map((a) => DateTime(a.time.year, a.time.month, a.time.day))
                .toSet()
                .toList()
              ..sort();
            final reasons = stats.reasons.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));
            List<HandwritingAttempt> dayRows(DateTime day) => rows
                .where((a) =>
                    a.time.year == day.year &&
                    a.time.month == day.month &&
                    a.time.day == day.day)
                .toList();
            return RefreshIndicator(
                onRefresh: () async =>
                    ref.invalidate(handwritingAttemptsProvider(widget.childId)),
                child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                        16, 22, 16, 24 + MediaQuery.paddingOf(context).bottom),
                    children: [
                      Center(
                          child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 960),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                              child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                Text('Writing Progress',
                                                    style: TextStyle(
                                                        fontSize: 26,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: p.ink)),
                                                const SizedBox(height: 6),
                                                Text(
                                                    'Celebrate every step of their learning journey.',
                                                    style: TextStyle(
                                                        fontSize: 13,
                                                        color: p.muted)),
                                              ])),
                                          const SizedBox(width: 12),
                                          IconButton.filledTonal(
                                              tooltip: 'Export report',
                                              onPressed: () =>
                                                  export(rows, all),
                                              icon: const Icon(
                                                  Icons.ios_share_rounded))
                                        ]),
                                    const SizedBox(height: 22),
                                    DashboardCategorySelector(
                                        value: category,
                                        onChanged: (value) => setState(() {
                                              category = value;
                                              historyLimit = 5;
                                              showAll = false;
                                            })),
                                    const SizedBox(height: 14),
                                    Align(
                                        alignment: Alignment.centerRight,
                                        child: PopupMenuButton<int>(
                                            tooltip: 'Select date range',
                                            initialValue: days ?? 0,
                                            onSelected: (value) => setState(
                                                () => days =
                                                    value == 0 ? null : value),
                                            itemBuilder: (_) => [
                                                  for (final n in [
                                                    7,
                                                    14,
                                                    30,
                                                    0
                                                  ])
                                                    PopupMenuItem(
                                                        value: n,
                                                        child: Text(n == 0
                                                            ? 'All time'
                                                            : 'Last $n days'))
                                                ],
                                            child: Container(
                                                constraints:
                                                    const BoxConstraints(
                                                        minHeight: 48),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 14,
                                                        vertical: 12),
                                                decoration: BoxDecoration(
                                                    color: p.card,
                                                    border: Border.all(
                                                        color: p.border),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            14)),
                                                child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                          Icons
                                                              .calendar_today_outlined,
                                                          size: 18,
                                                          color: p.blue),
                                                      const SizedBox(width: 8),
                                                      Flexible(
                                                          child: Text(
                                                              days == null
                                                                  ? 'All time'
                                                                  : 'Last $days days',
                                                              style: TextStyle(
                                                                  fontSize: 13,
                                                                  color:
                                                                      p.ink))),
                                                      const SizedBox(width: 8),
                                                      Icon(
                                                          Icons
                                                              .keyboard_arrow_down,
                                                          size: 20,
                                                          color: p.muted)
                                                    ])))),
                                    const SizedBox(height: 18),
                                    if (all.isEmpty)
                                      card(
                                          'Every journey starts with a letter.',
                                          [
                                            Icon(Icons.auto_stories_outlined,
                                                size: 44, color: p.blue),
                                            const SizedBox(height: 16),
                                            const Text(
                                                "Your child's handwriting progress will appear here after their first practice activity.")
                                          ]),
                                    LearningJourneyCard(
                                        completed: stats.completed,
                                        total:
                                            learningLetters(category).length),
                                    Text('At a Glance',
                                        style: TextStyle(
                                            fontSize: 19,
                                            fontWeight: FontWeight.w700,
                                            color: p.ink)),
                                    const SizedBox(height: 4),
                                    Text(
                                        days == null
                                            ? 'All recorded practice · selected category'
                                            : 'Last $days days · selected category',
                                        style: TextStyle(
                                            fontSize: 12, color: p.muted)),
                                    const SizedBox(height: 14),
                                    DashboardMetrics(stats: stats),
                                    const SizedBox(height: 6),
                                    PracticeActivityCalendar(
                                        stats: stats,
                                        onDay: (day, attempts) => details(
                                            MaterialLocalizations.of(context)
                                                .formatFullDate(day),
                                            attempts)),
                                    DashboardCard(
                                        title: 'Handwriting Skills',
                                        subtitle:
                                            'See which skills are developing well.',
                                        children: [
                                          for (final skill in skills)
                                            SkillProgressRow(
                                                skill: skill,
                                                rate: stats.rate(rows, skill),
                                                evaluated: rows
                                                    .where((a) => [
                                                          'passed',
                                                          'failed'
                                                        ].contains(
                                                            a.status(skill)))
                                                    .length,
                                                onDetails: () => details(
                                                    skillLabel(skill), rows))
                                        ]),
                                    DashboardCard(
                                        title: "Let's Practise Together",
                                        subtitle:
                                            'Letters that could benefit from extra practice.',
                                        children: [
                                          if (difficult.isEmpty)
                                            Text(
                                                'Keep practising to discover useful patterns.',
                                                style:
                                                    TextStyle(color: p.muted)),
                                          for (final letter in difficult.take(
                                              showAll
                                                  ? difficult.length
                                                  : 4)) ...[
                                            InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                onTap: () => details(letter,
                                                    stats.forLetter(letter)),
                                                child: Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        vertical: 12),
                                                    child: Row(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Container(
                                                              width: 56,
                                                              constraints:
                                                                  const BoxConstraints(
                                                                      minHeight:
                                                                          60),
                                                              alignment:
                                                                  Alignment
                                                                      .center,
                                                              padding:
                                                                  const EdgeInsets
                                                                      .all(8),
                                                              decoration: BoxDecoration(
                                                                  color: p
                                                                      .softBlue,
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              16)),
                                                              child: Text(
                                                                  letter,
                                                                  style: TextStyle(
                                                                      fontSize:
                                                                          30,
                                                                      color: p
                                                                          .blue,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600))),
                                                          const SizedBox(
                                                              width: 12),
                                                          Expanded(
                                                              child: Column(
                                                                  crossAxisAlignment:
                                                                      CrossAxisAlignment
                                                                          .start,
                                                                  children: [
                                                                Text(
                                                                    skillLabel(
                                                                        stats.difficulty(
                                                                            letter)),
                                                                    style: TextStyle(
                                                                        fontSize:
                                                                            14,
                                                                        fontWeight:
                                                                            FontWeight
                                                                                .w600,
                                                                        color: p
                                                                            .ink)),
                                                                const SizedBox(
                                                                    height: 4),
                                                                Text(
                                                                    '${categoryLabel(stats.forLetter(letter).first.category)} · ${stats.forLetter(letter).length} attempts',
                                                                    style: TextStyle(
                                                                        fontSize:
                                                                            11,
                                                                        color: p
                                                                            .muted)),
                                                                const SizedBox(
                                                                    height: 6),
                                                                Text(
                                                                    recommend(
                                                                        stats.difficulty(
                                                                            letter)),
                                                                    style: TextStyle(
                                                                        fontSize:
                                                                            12,
                                                                        color: p
                                                                            .muted))
                                                              ])),
                                                          Icon(
                                                              Icons
                                                                  .chevron_right,
                                                              color: p.muted,
                                                              size: 20),
                                                        ]))),
                                            if (letter !=
                                                difficult
                                                    .take(showAll
                                                        ? difficult.length
                                                        : 4)
                                                    .last)
                                              Divider(color: p.border),
                                          ],
                                          if (difficult.length > 4)
                                            TextButton(
                                                onPressed: () => setState(
                                                    () => showAll = !showAll),
                                                child: Text(showAll
                                                    ? 'Show less'
                                                    : 'Show all (${difficult.length})')),
                                        ]),
                                    card('Parent Recommendations', [
                                      Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Icon(Icons.lightbulb_outline,
                                                color: p.amber),
                                            const SizedBox(width: 12),
                                            Expanded(
                                                child: Text(
                                                    reasons.isEmpty
                                                        ? 'Start with a few letters and check back after some practice.'
                                                        : recommend(
                                                            reasons.first.key),
                                                    style: TextStyle(
                                                        fontSize: 14,
                                                        color: p.ink)))
                                          ])
                                    ]),
                                    DashboardCard(
                                        title: 'Progress Over Time',
                                        subtitle: 'Handwriting success rate',
                                        children: [
                                          DropdownButtonFormField<String>(
                                              initialValue: chartSkill ??
                                                  'Overall success',
                                              isExpanded: true,
                                              decoration: InputDecoration(
                                                  contentPadding:
                                                      const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 12,
                                                          vertical: 10),
                                                  border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12))),
                                              items: [
                                                for (final value in [
                                                  'Overall success',
                                                  'Guidelines',
                                                  'Stroke count',
                                                  'Stroke order'
                                                ])
                                                  DropdownMenuItem(
                                                      value: value,
                                                      child: Text(value,
                                                          style:
                                                              const TextStyle(
                                                                  fontSize:
                                                                      13)))
                                              ],
                                              onChanged: (value) => setState(
                                                  () => chartSkill =
                                                      value == 'Overall success'
                                                          ? null
                                                          : value)),
                                          const SizedBox(height: 18),
                                          if (dates.isEmpty)
                                            const Text(
                                                'More practice is needed to identify a learning trend.')
                                          else
                                            HandwritingProgressChart(
                                                dates: dates,
                                                values: [
                                                  for (final day in dates)
                                                    stats.rate(dayRows(day),
                                                        chartSkill)
                                                ],
                                                onDetails: (index) => details(
                                                    MaterialLocalizations.of(
                                                            context)
                                                        .formatFullDate(
                                                            dates[index]),
                                                    dayRows(dates[index]))),
                                        ]),
                                    DashboardCard(
                                        title: 'Letter-by-Letter Progress',
                                        subtitle:
                                            'Lifetime learning · tap a letter for details',
                                        icon: Icons.grid_view_rounded,
                                        collapsible: true,
                                        children: [
                                          Wrap(
                                              spacing: 10,
                                              runSpacing: 8,
                                              children: [
                                                for (final state in [
                                                  'Not practised',
                                                  'In progress',
                                                  'Needs practice',
                                                  'Completed'
                                                ])
                                                  Text('● $state',
                                                      style: TextStyle(
                                                          fontSize: 11,
                                                          color: state ==
                                                                  'Completed'
                                                              ? p.green
                                                              : state ==
                                                                      'Needs practice'
                                                                  ? p.amber
                                                                  : p.muted))
                                              ]),
                                          const SizedBox(height: 16),
                                          LayoutBuilder(builder: (context, c) {
                                            final scale =
                                                MediaQuery.textScalerOf(context)
                                                        .scale(30) /
                                                    30;
                                            final columns =
                                                (c.maxWidth / (70 * scale))
                                                    .floor()
                                                    .clamp(2, 12);
                                            final width = (c.maxWidth -
                                                    8 * (columns - 1)) /
                                                columns;
                                            return Wrap(
                                                spacing: 8,
                                                runSpacing: 8,
                                                children: [
                                                  for (final letter
                                                      in learningLetters(
                                                          category))
                                                    Builder(builder: (context) {
                                                      final completed = stats
                                                          .lifetime
                                                          .any((a) =>
                                                              a.target ==
                                                                  letter &&
                                                              a.correct);
                                                      final state = completed
                                                          ? 'Completed'
                                                          : difficult.contains(
                                                                  letter)
                                                              ? 'Needs practice'
                                                              : stats
                                                                      .forLetter(
                                                                          letter)
                                                                      .isEmpty
                                                                  ? 'Not practised'
                                                                  : 'In progress';
                                                      final color = completed
                                                          ? p.green
                                                          : state ==
                                                                  'Needs practice'
                                                              ? p.amber
                                                              : state ==
                                                                      'In progress'
                                                                  ? p.blue
                                                                  : p.muted;
                                                      return SizedBox(
                                                          width: width,
                                                          child: Semantics(
                                                              label:
                                                                  '$letter, $state',
                                                              button: true,
                                                              excludeSemantics:
                                                                  true,
                                                              child: Material(
                                                                  color: color
                                                                      .withValues(
                                                                          alpha:
                                                                              .08),
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              14),
                                                                  child: InkWell(
                                                                      borderRadius: BorderRadius.circular(14),
                                                                      onTap: () => details(letter, stats.lifetime.where((a) => a.target == letter).toList()),
                                                                      child: Padding(
                                                                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                                                                          child: Column(children: [
                                                                            Text(letter,
                                                                                style: TextStyle(fontSize: 28, color: p.ink)),
                                                                            const SizedBox(height: 4),
                                                                            Icon(completed ? Icons.check_circle : Icons.circle,
                                                                                size: 8,
                                                                                color: color)
                                                                          ]))))));
                                                    })
                                                ]);
                                          }),
                                        ]),
                                    DashboardCard(
                                        title: 'Common Letter Confusions',
                                        subtitle:
                                            'Model predictions, not confirmed writing mistakes',
                                        icon: Icons.compare_arrows,
                                        collapsible: true,
                                        children: [
                                          if (stats.confusions.isEmpty)
                                            const Text(
                                                'No recorded character confusions.'),
                                          for (final entry
                                              in stats.confusions.entries)
                                            Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 10),
                                                child: Row(children: [
                                                  Expanded(
                                                      child: Text(entry.key,
                                                          style: TextStyle(
                                                              fontSize: 22,
                                                              color: p.ink))),
                                                  Text('${entry.value} times',
                                                      style: TextStyle(
                                                          color: p.muted,
                                                          fontSize: 13))
                                                ])),
                                        ]),
                                    DashboardCard(
                                        title:
                                            'Common Handwriting Difficulties',
                                        subtitle:
                                            'Primary correction · one reason per attempt',
                                        icon: Icons.insights_outlined,
                                        collapsible: true,
                                        children: [
                                          if (reasons.isEmpty)
                                            const Text(
                                                'No recorded correction patterns.'),
                                          for (final entry in reasons) ...[
                                            Row(children: [
                                              Expanded(
                                                  child: Text(
                                                      skillLabel(entry.key))),
                                              Text('${entry.value}')
                                            ]),
                                            const SizedBox(height: 8),
                                            LinearProgressIndicator(
                                                value:
                                                    entry.value / rows.length,
                                                minHeight: 8,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                color: p.blue,
                                                backgroundColor: p.track),
                                            const SizedBox(height: 18)
                                          ],
                                        ]),
                                    DashboardCard(
                                        title: 'Recent Practice',
                                        subtitle:
                                            'Submitted handwriting attempts',
                                        icon: Icons.history_rounded,
                                        collapsible: true,
                                        children: [
                                          if (rows.isEmpty)
                                            const Text(
                                                'No practice in this date range.'),
                                          for (final attempt
                                              in rows.take(historyLimit))
                                            ListTile(
                                                contentPadding: EdgeInsets.zero,
                                                leading: CircleAvatar(
                                                    backgroundColor: p.softBlue,
                                                    child: Text(attempt.target,
                                                        style: TextStyle(
                                                            color: p.blue,
                                                            fontSize: 22))),
                                                title: Text(
                                                    attempt.correct
                                                        ? 'Correct'
                                                        : 'Try again',
                                                    style: TextStyle(
                                                        fontSize: 14,
                                                        color: attempt.correct
                                                            ? p.green
                                                            : p.amber,
                                                        fontWeight:
                                                            FontWeight.w600)),
                                                subtitle: Text(
                                                    '${MaterialLocalizations.of(context).formatShortDate(attempt.time)} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(attempt.time))}\n${categoryLabel(attempt.category)} · ${attempt.reason}',
                                                    style: TextStyle(
                                                        fontSize: 12,
                                                        color: p.muted)),
                                                onTap: () =>
                                                    details('Attempt ${attempt.target}', [attempt])),
                                          if (rows.length > historyLimit)
                                            TextButton(
                                                onPressed: () => setState(
                                                    () => historyLimit += 20),
                                                child: const Text(
                                                    'View more attempts')),
                                        ]),
                                    DashboardCard(
                                        title: 'Technical Details',
                                        subtitle:
                                            'Advanced handwriting and research statistics',
                                        icon: Icons.tune_rounded,
                                        collapsible: true,
                                        children: [
                                          _value('Total attempts',
                                              '${rows.length}'),
                                          _value('Correct attempts',
                                              '${rows.where((a) => a.correct).length}'),
                                          _value(
                                              'Average top-1 confidence',
                                              rows.isEmpty
                                                  ? 'Not recorded'
                                                  : percent(rows
                                                          .map((a) =>
                                                              (a.data['confidence']
                                                                      as num?)
                                                                  ?.toDouble() ??
                                                              0)
                                                          .reduce(
                                                              (a, b) => a + b) /
                                                      rows.length)),
                                          _value(
                                              'Target confidence / target rescue / scribble labels',
                                              'Not recorded'),
                                          for (final skill in skills)
                                            _value(
                                                skill,
                                                {
                                                  for (final status in rows
                                                      .map((a) =>
                                                          a.status(skill))
                                                      .toSet())
                                                    status: rows
                                                        .where((a) =>
                                                            a.status(skill) ==
                                                            status)
                                                        .length
                                                }.toString()),
                                          _value(
                                              'Physical / logical counts',
                                              rows
                                                  .map((a) =>
                                                      '${a.data['physical']}/${a.data['logical']}')
                                                  .take(20)
                                                  .join(', ')),
                                        ]),
                                  ]))),
                    ]));
          },
        ));
  }

  Widget _value(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            flex: 3, child: Text(label, style: const TextStyle(fontSize: 13))),
        const SizedBox(width: 16),
        Expanded(
            flex: 2,
            child: Text(value,
                textAlign: TextAlign.right,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)))
      ]));
}
