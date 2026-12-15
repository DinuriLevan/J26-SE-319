import 'dart:math' as math;
import 'dart:ui';

import '../data/character_stroke_repository.dart';
import '../models/character_stroke_definition.dart';

enum StrokeCheckStatus { passed, failed, notApplicable, uncertain, unverified }

enum StrokeIssue { count, order, missing, extra }

class StrokeRule {
  const StrokeRule(
    this.definition,
    this.preferredPhysicalCount,
    this.logicalCount,
    this.countEnforced,
    this.orderEnforced,
    this.sequences,
    this.acceptedPhysicalCounts,
  );

  final CharacterStrokeDefinition definition;
  final int preferredPhysicalCount;
  final int logicalCount;
  final bool countEnforced, orderEnforced;

  /// Zero-based indexes into the existing demonstration. A group of multiple
  /// indexes may be drawn as one joined mark.
  final List<List<List<int>>> sequences;

  final Set<int> acceptedPhysicalCounts;
  Set<int> get expectedCounts => acceptedPhysicalCounts;

  static StrokeRule? find(String target, HandwritingLanguage language) {
    final definition =
        CharacterStrokeRepository.find(character: target, language: language);
    if (definition == null || definition.strokes.isEmpty) return null;
    final n = definition.strokes.length;
    final canonical = List<List<int>>.generate(n, (index) => [index]);

    if (language == HandwritingLanguage.english) {
      final upper = target.toUpperCase() == target;
      if (upper) {
        const count2 = {'D', 'G', 'J', 'L', 'P', 'Q', 'R', 'T', 'X'};
        const count3 = {'A', 'B', 'F', 'H', 'I', 'K', 'N', 'R', 'Y'};
        const count4 = {'E', 'M'};
        final preferred = count4.contains(target)
            ? 4
            : count3.contains(target)
                ? 3
                : count2.contains(target)
                    ? 2
                    : 1;
        final sequences = <List<List<int>>>[canonical];
        final counts = <int>{preferred};

        void oneCombined(List<List<int>> combined) {
          sequences.add(combined);
          counts.add(combined.length);
        }

        switch (target) {
          case 'A':
            oneCombined([
              [0, 1],
              [2]
            ]);
            counts.add(2);
          case 'B':
            oneCombined([
              [0],
              [1, 2]
            ]);
            counts.add(2);
          case 'D':
            oneCombined([
              [0, 1]
            ]);
          case 'G':
            oneCombined([
              [0, 1]
            ]);
            counts.add(1);
          case 'I':
            oneCombined([
              [0, 1, 2]
            ]);
            counts.add(1);
          case 'J':
            oneCombined([
              [0, 1]
            ]);
          case 'K':
            oneCombined([
              [0, 1],
              [2]
            ]);
            counts.add(2);
          case 'L':
            oneCombined([
              [0]
            ]);
            counts.add(1);
          case 'M':
            oneCombined([
              [0, 1, 2, 3]
            ]);
            oneCombined([
              [0, 1],
              [2],
              [3]
            ]);
            oneCombined([
              [0],
              [1, 2],
              [3]
            ]);
            counts.addAll({1, 2, 3});
          case 'N':
            oneCombined([
              [0, 1, 2]
            ]);
            oneCombined([
              [0],
              [1, 2]
            ]);
            counts.addAll({1, 2});
          case 'P':
            oneCombined([
              [0, 1]
            ]);
            counts.add(1);
          case 'R':
            oneCombined([
              [0, 1, 2]
            ]);
            oneCombined([
              [0],
              [1, 2]
            ]);
            counts.addAll({1, 2});
          case 'V':
            oneCombined([
              [0, 1]
            ]);
            counts.add(2);
          case 'W':
            for (var count = 2; count <= n; count++) {
              counts.add(count);
            }
            counts.addAll({1, 2, 3, 4});
          case 'Y':
            oneCombined([
              [0, 1],
              [2]
            ]);
            counts.add(2);
          case 'Z':
            if (n >= 3) {
              oneCombined([
                [0, 1, 2]
              ]);
            }
            counts.addAll({1, 2, 3});
        }
        final logical = preferred;
        return StrokeRule(definition, preferred, logical, true, logical > 1,
            sequences, counts);
      }

      const preferred1 = {
        'a',
        'b',
        'c',
        'd',
        'e',
        'g',
        'h',
        'l',
        'm',
        'n',
        'o',
        'p',
        'q',
        'r',
        's',
        'u',
        'v',
        'w',
        'z'
      };
      final preferred = target == 'k'
          ? 3
          : preferred1.contains(target)
              ? 1
              : 2;
      final sequences = <List<List<int>>>[];
      final counts = <int>{preferred};
      if (preferred == 1) {
        sequences.add([List<int>.generate(n, (index) => index)]);
        counts.add(n > 1 ? n : 1);
        if (const {
          'a',
          'b',
          'd',
          'g',
          'h',
          'n',
          'p',
          'q',
          'r',
          'u',
          'v',
          'w',
          'y',
          'z'
        }.contains(target)) {
          counts.add(n);
        }
        if (target == 'm') counts.addAll({1, 2, 3});
        if (target == 'u' || target == 'v') counts.add(2);
        if (target == 'w') counts.addAll({2, 3, 4});
        if (target == 'z') counts.addAll({2, 3});
      } else {
        sequences.add(canonical);
        counts.add(n);
        if (target == 'm') {
          counts.addAll({1, 2, 3});
        } else if (target == 'n') {
          counts.addAll({1, 2});
        } else if (target == 'y') {
          counts.add(1);
        } else if (target == 'z') {
          counts.addAll({2, 3});
        } else {
          counts.add(1);
        }
      }
      if (target == 'i' || target == 'j') {
        sequences
          ..clear()
          ..add(canonical);
        counts
          ..clear()
          ..addAll({2});
      }
      if (target == 'f' || target == 't') {
        sequences
          ..clear()
          ..add(canonical);
        counts
          ..clear()
          ..add(2);
      }
      if (target == 'm') {
        sequences.add([List<int>.generate(n, (index) => index)]);
      }
      if (target == 'n') {
        sequences.add([List<int>.generate(n, (index) => index)]);
      }
      if (target == 'y') {
        sequences.add([
          [0, 1]
        ]);
      }
      final logical = preferred == 1 ? 1 : canonical.length;
      return StrokeRule(
          definition, preferred, logical, true, logical > 1, sequences, counts);
    }

    const sinhalaPreferred2 = {
      'ආ',
      'ඇ',
      'ඈ',
      'ඌ',
      'එ',
      'ච',
      'ඩ',
      'ණ',
      'ල',
      'ස'
    };
    const sinhalaPreferred3 = {'ඊ', 'ඒ'};
    final preferred = sinhalaPreferred3.contains(target)
        ? 3
        : sinhalaPreferred2.contains(target)
            ? 2
            : 1;
    final counts = <int>{preferred};
    if (target == 'ඕ' || target == 'ෂ') counts.add(2);
    final sequences = <List<List<int>>>[];
    if (preferred == 1) {
      sequences.add([List<int>.generate(n, (index) => index)]);
    } else if (preferred == 2) {
      if (n >= 2) {
        sequences.add([
          [0],
          [1]
        ]);
      } else {
        sequences.add([
          [0]
        ]);
      }
    } else {
      if (n >= 3) {
        sequences.add([
          [0],
          [1],
          [2]
        ]);
      } else {
        sequences.add([
          [0]
        ]);
      }
    }
    final logical = preferred;
    return StrokeRule(
        definition, preferred, logical, true, logical > 1, sequences, counts);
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
          logicalCount: rule?.logicalCount,
          countStatus: rule?.countEnforced == true
              ? StrokeCheckStatus.uncertain
              : StrokeCheckStatus.unverified,
          orderStatus: rule?.logicalCount == 1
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
    const maxDistance = .18;
    const margin = .035;

    final matches = <(double, List<List<int>>, List<List<int>>, int)>[];
    for (final template in rule.sequences) {
      final canonicalTemplate = _sameSequence(template, rule.sequences.first);
      if (template.length != actual.length && !canonicalTemplate) continue;
      final exact = _matchTemplate(actual, reference, template);
      if (exact != null) {
        matches.add((exact.$1, template, exact.$2, 0));
      }
      for (var extraIndex = 0; extraIndex < actual.length; extraIndex++) {
        if (rule.acceptedPhysicalCounts.contains(actual.length)) continue;
        final withExtra = [
          ...actual.take(extraIndex),
          ...actual.skip(extraIndex + 1),
        ];
        if (_extent(actual[extraIndex]) < .15) continue;
        final reduced = _matchTemplate(withExtra, reference, template);
        if (reduced != null) {
          matches.add((reduced.$1 + .15, template, reduced.$2, 1));
        }
      }
    }
    matches.sort((a, b) => a.$1.compareTo(b.$1));
    if (matches.isEmpty) {
      if (physical.length == 1 && _extent(actual.single) < .035) {
        return uncertain();
      }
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
            logicalCount: rule.logicalCount,
            countStatus: StrokeCheckStatus.failed,
            orderStatus: StrokeCheckStatus.notApplicable,
            issue: StrokeIssue.missing);
      }
      if (rule.countEnforced &&
          physical.isNotEmpty &&
          !rule.acceptedPhysicalCounts.contains(physical.length)) {
        final partial = rule.acceptedPhysicalCounts.contains(physical.length)
            ? false
            : physical.length < rule.acceptedPhysicalCounts.reduce(math.min);
        if (partial) {
          return StrokeValidationResult(
            rule: rule,
            physicalCount: physical.length,
            logicalCount: rule.logicalCount,
            countStatus: StrokeCheckStatus.failed,
            orderStatus: rule.orderEnforced
                ? StrokeCheckStatus.uncertain
                : StrokeCheckStatus.notApplicable,
            issue: StrokeIssue.missing,
          );
        }
        if (physical.length > rule.acceptedPhysicalCounts.reduce(math.max)) {
          return StrokeValidationResult(
            rule: rule,
            physicalCount: physical.length,
            logicalCount: rule.logicalCount,
            countStatus: StrokeCheckStatus.failed,
            orderStatus: rule.orderEnforced
                ? StrokeCheckStatus.uncertain
                : StrokeCheckStatus.notApplicable,
            issue: StrokeIssue.extra,
          );
        }
      }
      return uncertain();
    }
    final best = matches.first;
    final ambiguous = matches.skip(1).any((other) =>
        other.$1 - best.$1 < margin &&
        (other.$4 != best.$4 ||
            !_sameSequence(other.$2, best.$2) ||
            !_sameSequence(other.$3, best.$3)));
    if (ambiguous) return uncertain();
    final detected = best.$3;
    final expectedOrder =
        rule.sequences.any((sequence) => _sameSequence(detected, sequence));
    final extra = best.$4 > 0;
    return StrokeValidationResult(
      rule: rule,
      physicalCount: physical.length,
      logicalCount: rule.logicalCount,
      detected: detected,
      countStatus: !rule.countEnforced
          ? StrokeCheckStatus.unverified
          : extra
              ? StrokeCheckStatus.failed
              : StrokeCheckStatus.passed,
      orderStatus: !rule.orderEnforced || detected.length == 1
          ? StrokeCheckStatus.notApplicable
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

  static (double, List<List<int>>)? _matchTemplate(
    List<List<Offset>> actual,
    List<List<Offset>> reference,
    List<List<int>> template,
  ) {
    const maxDistance = .18;

    bool close(List<Offset> a, List<Offset> b) => [a.first, a.last].any(
          (point) => [b.first, b.last]
              .any((other) => (point - other).distance <= .065),
        );

    List<Offset> combine(List<List<Offset>> strokes) =>
        strokes.expand((stroke) => stroke).toList(growable: false);

    List<Offset> referenceGroup(List<int> ids) =>
        ids.expand((id) => reference[id]).toList(growable: false);

    if (template.length == 1) {
      if (actual.length > 3) return null;
      for (var index = 1; index < actual.length; index++) {
        if (!close(actual[index - 1], actual[index])) return null;
      }
      final distance =
          _distance(combine(actual), referenceGroup(template.single));
      if (distance > maxDistance) return null;
      return (distance, [template.single]);
    }

    (double, List<List<int>>)? best;
    void partitions(
      int start,
      List<int> lengths,
    ) {
      if (lengths.length == template.length) {
        if (start != actual.length) return;
        final segments = <List<Offset>>[];
        var offset = 0;
        for (final length in lengths) {
          segments.add(combine(actual.sublist(offset, offset + length)));
          offset += length;
        }

        void assignments(
          int segmentIndex,
          List<bool> used,
          List<int> assigned,
          double cost,
        ) {
          if (segmentIndex == segments.length) {
            final detected = <List<int>>[];
            for (final componentIndex in assigned) {
              detected.add(template[componentIndex]);
            }
            if (best == null || cost < best!.$1) {
              best = (cost, detected);
            }
            return;
          }
          for (var componentIndex = 0;
              componentIndex < template.length;
              componentIndex++) {
            if (used[componentIndex]) continue;
            final distance = _distance(
              segments[segmentIndex],
              referenceGroup(template[componentIndex]),
            );
            if (distance > maxDistance) continue;
            final nextUsed = List<bool>.of(used);
            nextUsed[componentIndex] = true;
            assignments(
              segmentIndex + 1,
              nextUsed,
              [...assigned, componentIndex],
              cost + distance + ((lengths[segmentIndex] - 1) * .015),
            );
          }
        }

        assignments(0, List<bool>.filled(template.length, false), [], 0);
        return;
      }

      final remainingComponents = template.length - lengths.length - 1;
      final remainingStrokes = actual.length - start;
      for (var length = 1;
          length <= math.min(3, remainingStrokes - remainingComponents);
          length++) {
        var interrupted = false;
        for (var offset = 1; offset < length; offset++) {
          if (!close(actual[start + offset - 1], actual[start + offset])) {
            interrupted = true;
            break;
          }
        }
        if (interrupted) break;
        partitions(start + length, [...lengths, length]);
      }
    }

    partitions(0, []);
    return best;
  }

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
    if (a.isEmpty || b.isEmpty) return double.infinity;
    double directed(List<Offset> from, List<Offset> to) =>
        from.fold(
            0.0,
            (sum, p) =>
                sum + to.map((q) => (p - q).distance).reduce(math.min)) /
        from.length;
    return math.max(directed(a, b), directed(b, a));
  }
}
