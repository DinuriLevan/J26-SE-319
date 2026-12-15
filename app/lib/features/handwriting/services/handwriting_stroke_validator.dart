import 'dart:math' as math;
import 'dart:ui';

import '../data/character_stroke_repository.dart';
import '../models/character_stroke_definition.dart';

enum StrokeCheckStatus { passed, failed, notApplicable, uncertain, unverified }

enum StrokeIssue { count, order, missing, extra }

class StrokeRule {
  const StrokeRule(
      this.definition, this.countEnforced, this.orderEnforced, this.sequences);

  final CharacterStrokeDefinition definition;
  final bool countEnforced, orderEnforced;

  /// Zero-based indexes into the existing demonstration. A group of multiple
  /// indexes may be drawn as one joined mark.
  final List<List<List<int>>> sequences;

  Set<int> get expectedCounts =>
      sequences.map((sequence) => sequence.length).toSet();

  static StrokeRule? find(String target, HandwritingLanguage language) {
    final definition =
        CharacterStrokeRepository.find(character: target, language: language);
    if (definition == null || definition.strokes.isEmpty) return null;
    final english = language == HandwritingLanguage.english;
    final canonical =
        List.generate(definition.strokes.length, (index) => [index]);
    final alternatives = <List<List<int>>>[];
    if (english) {
      switch (target) {
        case 'A':
          alternatives.add([
            [0, 1],
            [2]
          ]);
        case 'D':
          alternatives.addAll([
            [
              [1],
              [0]
            ],
            [
              [0, 1]
            ]
          ]);
        case 'T':
          alternatives.add([
            [1],
            [0]
          ]);
        case 'V':
          alternatives.add([
            [0, 1]
          ]);
      }
    }
    // App teaching patterns with distinct components. Ambiguous styles and
    // Sinhala sequences without independent confirmation remain advisory.
    const englishOrder = {'A', 'E', 'F', 'H', 'f', 'i', 'j', 't'};
    const approvedSinhala = {'අ', 'ක', 'ග', 'ෂ'};
    final order = english && englishOrder.contains(target);
    final count = english
        ? order ||
            const {'C', 'O', 'S', 'V', 'l', 'o', 's', 'v'}.contains(target)
        : approvedSinhala.contains(target) && canonical.length == 1;
    return StrokeRule(definition, count, order, [canonical, ...alternatives]);
  }
}

class StrokeValidationResult {
  const StrokeValidationResult({
    required this.physicalCount,
    required this.countStatus,
    required this.orderStatus,
    this.rule,
    this.detected = const [],
    this.logicalCount,
    this.issue,
  });

  final StrokeRule? rule;
  final int physicalCount;
  final int? logicalCount;
  final List<List<int>> detected;
  final StrokeCheckStatus countStatus, orderStatus;
  final StrokeIssue? issue;

  bool get isValid => issue == null;
  String get diagnostics => 'physical=$physicalCount logical=$logicalCount '
      'acceptedCounts=${rule?.expectedCounts} expected=${rule?.sequences} '
      'detected=$detected count=${countStatus.name} order=${orderStatus.name} '
      'reference=app-demonstration countEnforced=${rule?.countEnforced} '
      'orderEnforced=${rule?.orderEnforced} issue=${issue?.name}';
}

class HandwritingStrokeValidator {
  const HandwritingStrokeValidator();

  StrokeValidationResult validate({
    required String target,
    required HandwritingLanguage language,
    required List<List<Offset>> strokes,
  }) {
    final rule = StrokeRule.find(target, language);
    final physical = strokes.where((stroke) => stroke.isNotEmpty).toList();
    StrokeValidationResult uncertain() => StrokeValidationResult(
          rule: rule,
          physicalCount: physical.length,
          countStatus: rule?.countEnforced == true
              ? StrokeCheckStatus.uncertain
              : StrokeCheckStatus.unverified,
          orderStatus: rule?.definition.strokes.length == 1
              ? StrokeCheckStatus.notApplicable
              : rule?.orderEnforced == true
                  ? StrokeCheckStatus.uncertain
                  : StrokeCheckStatus.unverified,
        );
    if (rule == null || physical.isEmpty || physical.length > 12) {
      return uncertain();
    }
    final expected = rule.definition.strokes.map((stroke) {
      final metrics =
          stroke.buildPath(const Size.square(300)).computeMetrics().toList();
      return metrics.isEmpty
          ? [stroke.start * 300]
          : [
              for (var i = 0; i <= 32; i++)
                metrics.first
                    .getTangentForOffset(metrics.first.length * i / 32)!
                    .position,
            ];
    }).toList();
    final actual = _normalize(physical);
    final reference = _normalize(expected);
    const maxDistance = .12;
    const margin = .035;
    bool close(List<Offset> a, List<Offset> b) => [a.first, a.last]
        .any((p) => [b.first, b.last].any((q) => (p - q).distance <= .065));

    final options = <({List<int> ids, List<Offset> points})>[];
    for (final group in rule.sequences.expand((s) => s)) {
      if (options.any((item) => _same(item.ids, group))) continue;
      options.add(
          (ids: group, points: group.expand((id) => reference[id]).toList()));
    }

    // Use resampled point clouds to identify components. Traversal direction
    // and touch sampling density do not determine which component was drawn.
    final matches = <(double, List<List<int>>, int)>[];
    void match(int index, Set<int> used, List<List<int>> sequence, double cost,
        int extras) {
      if (index == actual.length) {
        if (used.length == expected.length) {
          matches.add((cost, sequence, extras));
        }
        return;
      }
      for (var end = index; end < math.min(index + 3, actual.length); end++) {
        if (end > index &&
            (!close(actual[end - 1], actual[end]) ||
                actual[end - 1].length == 1 ||
                actual[end].length == 1)) {
          break;
        }
        final cloud = actual.sublist(index, end + 1).expand((s) => s).toList();
        for (final option in options) {
          if (option.ids.any(used.contains)) continue;
          if (end > index && option.ids.length > 1) continue;
          final distance = _distance(cloud, option.points);
          if (distance > maxDistance) continue;
          match(end + 1, {...used, ...option.ids}, [...sequence, option.ids],
              cost + distance + (end - index) * .015, extras);
        }
      }
      // Diagnose one unneeded, substantial pen mark only when the other marks
      // still identify every taught component. Tiny taps are left uncertain.
      if (extras == 0 &&
          actual.length > rule.expectedCounts.reduce(math.max) &&
          _extent(actual[index]) >= .15 &&
          options.every((candidate) =>
              _distance(actual[index], candidate.points) >
              maxDistance + margin)) {
        match(index + 1, used, sequence, cost + .15, 1);
      }
    }

    match(0, {}, [], 0, 0);
    matches.sort((a, b) => a.$1.compareTo(b.$1));
    if (matches.isEmpty) {
      // The dot in i/j is a genuinely detached component. A body spanning
      // the letter with no second mark cannot provide that component.
      if (rule.countEnforced &&
          (target == 'i' || target == 'j') &&
          physical.length == 1 &&
          _extent(actual.single) >= .8 &&
          _distance(actual.single, _normalize([expected.first]).single) <=
              maxDistance) {
        return StrokeValidationResult(
            rule: rule,
            physicalCount: 1,
            logicalCount: 1,
            countStatus: StrokeCheckStatus.failed,
            orderStatus: StrokeCheckStatus.notApplicable,
            issue: StrokeIssue.missing);
      }
      return uncertain();
    }
    final best = matches.first;
    final ambiguous = matches.skip(1).any((other) =>
        other.$1 - best.$1 < margin &&
        (other.$3 != best.$3 || !_sameSequence(other.$2, best.$2)));
    if (ambiguous) return uncertain();
    final expectedOrder = rule.sequences.any((s) => _sameSequence(s, best.$2));
    final extra = best.$3 > 0;
    return StrokeValidationResult(
      rule: rule,
      physicalCount: physical.length,
      logicalCount: expected.length + best.$3,
      detected: best.$2,
      countStatus: !rule.countEnforced
          ? StrokeCheckStatus.unverified
          : extra
              ? StrokeCheckStatus.failed
              : StrokeCheckStatus.passed,
      orderStatus: expected.length == 1
          ? StrokeCheckStatus.notApplicable
          : !rule.orderEnforced
              ? StrokeCheckStatus.unverified
              : extra
                  ? StrokeCheckStatus.notApplicable
                  : expectedOrder
                      ? StrokeCheckStatus.passed
                      : StrokeCheckStatus.failed,
      issue: extra && rule.countEnforced
          ? StrokeIssue.extra
          : !extra && !expectedOrder && rule.orderEnforced
              ? StrokeIssue.order
              : null,
    );
  }

  static bool _same(List<int> a, List<int> b) =>
      a.length == b.length &&
      Iterable<int>.generate(a.length).every((i) => a[i] == b[i]);

  static bool _sameSequence(List<List<int>> a, List<List<int>> b) =>
      a.length == b.length &&
      Iterable<int>.generate(a.length).every((i) => _same(a[i], b[i]));

  static Rect _bounds(Iterable<Offset> points) => points.fold(
      Rect.fromPoints(points.first, points.first),
      (rect, p) => rect.expandToInclude(Rect.fromPoints(p, p)));

  static double _extent(List<Offset> points) =>
      _bounds(points).size.longestSide;

  static List<List<Offset>> _normalize(List<List<Offset>> strokes) {
    final bounds = _bounds(strokes.expand((s) => s));
    final minimumScale = math.max(bounds.size.longestSide * .22, .0001);
    final scaleX = math.max(bounds.width, minimumScale);
    final scaleY = math.max(bounds.height, minimumScale);
    return strokes.map((stroke) {
      final normalized = stroke.map((p) {
        final local = p - bounds.center;
        return Offset(local.dx / scaleX, local.dy / scaleY);
      }).toList();
      if (_extent(normalized) < .035) return [_bounds(normalized).center];
      final path = Path()..moveTo(normalized.first.dx, normalized.first.dy);
      for (final point in normalized.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      final metric = path.computeMetrics().first;
      return [
        for (var i = 0; i <= 24; i++)
          metric.getTangentForOffset(metric.length * i / 24)!.position
      ];
    }).toList();
  }

  static double _distance(List<Offset> a, List<Offset> b) {
    double directed(List<Offset> from, List<Offset> to) =>
        from.fold(
            0.0,
            (sum, p) =>
                sum + to.map((q) => (p - q).distance).reduce(math.min)) /
        from.length;
    return math.max(directed(a, b), directed(b, a));
  }
}
