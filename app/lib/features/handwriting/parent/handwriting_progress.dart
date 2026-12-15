import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/db/app_database.dart';
import '../../profile/providers/profile_providers.dart';
import '../sinhala_handwriting_screen.dart';

const skills = [
  'Recognition',
  'Formation',
  'Orientation',
  'Guidelines',
  'Stroke count',
  'Stroke order'
];
List<String> learningLetters(String? category) => switch (category) {
      'englishUppercase' => 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split(''),
      'englishLowercase' => 'abcdefghijklmnopqrstuvwxyz'.split(''),
      'sinhala' => sinhalaLearningCharacters,
      _ => [
          ...learningLetters('englishUppercase'),
          ...learningLetters('englishLowercase'),
          ...sinhalaLearningCharacters
        ],
    };

class HandwritingAttempt {
  HandwritingAttempt(this.data);
  final Map<String, dynamic> data;
  String get id => data['id'] as String;
  String get target => data['target'] as String;
  String get category => data['category'] as String;
  String? get predicted => data['predicted'] as String?;
  DateTime get time => DateTime.parse(data['timestamp'] as String).toLocal();
  bool get correct => data['correct'] == true;
  String get reason => data['reason'] as String? ?? 'Not recorded';
  String status(String skill) =>
      (data['skills'] as Map?)?[skill] as String? ?? 'notRecorded';
}

class HandwritingProgressStore {
  HandwritingProgressStore(this.db);
  final AppDatabase db;
  Future<void> record(String childId, Map<String, dynamic> payload) async {
    await db.transaction(() async {
      final existing = await (db.select(db.pendingActivityResults)
            ..where((t) =>
                t.childId.equals(childId) &
                t.componentName.equals('handwriting') &
                t.activityId.equals('handwriting:${payload['id']}')))
          .get();
      if (existing.isEmpty) {
        await db.pendingActivityResultDao.enqueue(
            childId: childId,
            componentName: 'handwriting',
            activityId: 'handwriting:${payload['id']}',
            resultPayload: jsonEncode(payload));
      }
    });
  }

  Stream<List<HandwritingAttempt>> watch(String childId) =>
      (db.select(db.pendingActivityResults)
            ..where((t) =>
                t.childId.equals(childId) &
                t.componentName.equals('handwriting')))
          .watch()
          .map((rows) {
        final unique = <String, HandwritingAttempt>{};
        for (final row in rows) {
          try {
            final data = jsonDecode(row.resultPayload) as Map<String, dynamic>;
            final attempt = HandwritingAttempt(data);
            if (learningLetters(attempt.category).contains(attempt.target)) {
              attempt.time;
              unique[attempt.id] = attempt;
            }
          } catch (_) {
            /* Older unsupported payloads have no assessment fields. */
          }
        }
        return unique.values.toList()..sort((a, b) => b.time.compareTo(a.time));
      });
}

final handwritingProgressStoreProvider =
    Provider((ref) => HandwritingProgressStore(ref.watch(appDatabaseProvider)));
final handwritingAttemptsProvider = StreamProvider.autoDispose
    .family<List<HandwritingAttempt>, String>((ref, id) {
  if (ref.watch(activeChildIdProvider) != id) return Stream.value([]);
  return ref.watch(handwritingProgressStoreProvider).watch(id);
});

class HandwritingStats {
  HandwritingStats(List<HandwritingAttempt> all,
      {required this.now, this.category, int? days}) {
    lifetime = all
        .where((a) =>
            !a.time.isAfter(now) &&
            (category == null || a.category == category))
        .toList();
    final start = days == null
        ? null
        : DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: days - 1));
    attempts = lifetime
        .where((a) =>
            !a.time.isAfter(now) && (start == null || !a.time.isBefore(start)))
        .toList();
  }
  final DateTime now;
  final String? category;
  late final List<HandwritingAttempt> lifetime, attempts;
  int get completed =>
      lifetime.where((a) => a.correct).map((a) => a.target).toSet().length;
  int get practised => attempts.map((a) => a.target).toSet().length;
  double? rate(List<HandwritingAttempt> rows, [String? skill]) {
    final evaluated = skill == null
        ? rows
        : rows
            .where((a) => ['passed', 'failed'].contains(a.status(skill)))
            .toList();
    if (evaluated.isEmpty) return null;
    return evaluated
            .where(
                (a) => skill == null ? a.correct : a.status(skill) == 'passed')
            .length /
        evaluated.length;
  }

  List<HandwritingAttempt> forLetter(String letter) =>
      attempts.where((a) => a.target == letter).toList();
  String difficulty(String letter) {
    final counts = <String, int>{};
    for (final attempt in forLetter(letter).where((a) => !a.correct)) {
      counts.update(attempt.reason, (n) => n + 1, ifAbsent: () => 1);
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.isEmpty ? 'Keep practising' : sorted.first.key;
  }

  List<String> get difficult =>
      (attempts.map((a) => a.target).toSet().where((c) {
        final rows = forLetter(c);
        return rows.length >= 3 && rate(rows)! < .7;
      }).toList()
        ..sort((a, b) {
          final diff = rate(forLetter(a))!.compareTo(rate(forLetter(b))!);
          return diff != 0
              ? diff
              : forLetter(b).length.compareTo(forLetter(a).length);
        }));
  Map<String, int> get reasons {
    final counts = <String, int>{};
    for (final a in attempts.where((a) => !a.correct)) {
      counts.update(a.reason, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  Map<String, int> get confusions {
    final counts = <String, int>{};
    for (final a in attempts.where((a) =>
        !a.correct &&
        a.predicted != null &&
        a.predicted != a.target &&
        a.status('Recognition') == 'failed')) {
      counts.update('${a.target} → ${a.predicted}', (n) => n + 1,
          ifAbsent: () => 1);
    }
    return counts;
  }

  List<HandwritingAttempt> onDay(DateTime day) => lifetime
      .where((a) =>
          a.time.year == day.year &&
          a.time.month == day.month &&
          a.time.day == day.day)
      .toList();
  int streak({bool longest = false}) {
    final dates = lifetime
        .map((a) => DateTime(a.time.year, a.time.month, a.time.day))
        .toSet()
        .toList()
      ..sort();
    var best = 0, run = 0;
    DateTime? previous;
    for (final day in dates) {
      run = previous != null && day.difference(previous).inDays == 1
          ? run + 1
          : 1;
      if (run > best) best = run;
      previous = day;
    }
    if (longest) return best;
    var day = DateTime(now.year, now.month, now.day);
    if (!dates.contains(day)) day = day.subtract(const Duration(days: 1));
    run = 0;
    while (dates.contains(day)) {
      run++;
      day = day.subtract(const Duration(days: 1));
    }
    return run;
  }
}

String handwritingCsv(List<HandwritingAttempt> rows, {bool technical = false}) {
  final columns = [
    'id',
    'timestamp',
    'category',
    'target',
    'predicted',
    'correct',
    'reason',
    'physical',
    'logical',
    'expected',
    'ruleVersion',
    ...skills,
    if (technical) ...['confidence', 'targetConfidence']
  ];
  String cell(Object? value) {
    var text = value?.toString() ?? 'Not recorded';
    if (RegExp(r'^\s*[=+@-]').hasMatch(text)) text = "'$text";
    return '"${text.replaceAll('"', '""')}"';
  }

  final lines = [
    columns.map(cell).join(','),
    ...rows.map((a) => columns
        .map((c) => cell(skills.contains(c) ? a.status(c) : a.data[c]))
        .join(','))
  ].join('\r\n');
  return '\uFEFF$lines';
}
