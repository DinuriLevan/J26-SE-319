import 'dart:math' as math;
import 'dart:ui';

import '../widgets/handwriting_guideline_painter.dart';

enum GuidelineIssue { higher, lower, bigger, smaller, upper, tail, dot, lines }

class GuidelineResult {
  const GuidelineResult({required this.diagnostics, this.issue});
  final GuidelineIssue? issue;
  final String diagnostics;
  bool get isValid => issue == null;

  String? feedback(HandwritingGuidelineLayout layout) => switch (issue) {
        null => null,
        _ when layout == HandwritingGuidelineLayout.sinhala =>
          'ආයෙත් උත්සාහ කරමු. රේඛා අනුව අකුර ලියමු.',
        GuidelineIssue.higher => 'Try writing a little higher.',
        GuidelineIssue.lower => 'Try writing a little lower.',
        GuidelineIssue.bigger => 'Try making your letter a little bigger.',
        GuidelineIssue.smaller => 'Try making your letter a little smaller.',
        GuidelineIssue.upper => 'Let the tall part reach above the line.',
        GuidelineIssue.tail => 'Let the tail go below the line.',
        GuidelineIssue.dot =>
          'Leave a little space above the letter for the dot.',
        GuidelineIssue.lines => 'Try following the writing lines.',
      };
}

// Coordinates use 0 and 1 for the main-body boundaries. For lowercase,
// -1 and 2 correspond to the actual ascender and descender lines.
class _Rule {
  const _Rule({
    this.top = 0,
    this.bottom = 1,
    this.topTolerance = .23,
    this.bottomTolerance = .22,
    this.upper = 0,
    this.lower = 0,
    this.dot = false,
    this.enforce = true,
  });

  final double top, bottom, topTolerance, bottomTolerance, upper, lower;
  final bool dot, enforce;
}

const _capital = _Rule();
const _round = _Rule(topTolerance: .26, bottomTolerance: .25);
const _ascender = _Rule(top: -.83, topTolerance: .34, upper: .36);
const _descender = _Rule(bottom: 1.78, bottomTolerance: .46, lower: .26);
const _sinhalaBody = _Rule();
const _sinhalaUpper = _Rule(top: -.42, topTolerance: .35, upper: .11);
const _sinhalaLower = _Rule(bottom: 1.55, bottomTolerance: .38, lower: .15);
const _sinhalaBoth = _Rule(
    top: -.42,
    bottom: 1.55,
    topTolerance: .35,
    bottomTolerance: .38,
    upper: .11,
    lower: .15);
const _review = _Rule(enforce: false);

const _uppercase = {
  'A': _capital,
  'B': _capital,
  'C': _round,
  'D': _capital,
  'E': _capital,
  'F': _capital,
  'G': _round,
  'H': _capital,
  'I': _capital,
  'J': _round,
  'K': _capital,
  'L': _capital,
  'M': _capital,
  'N': _capital,
  'O': _round,
  'P': _capital,
  'Q': _Rule(bottom: 1.10, bottomTolerance: .32),
  'R': _capital,
  'S': _round,
  'T': _capital,
  'U': _round,
  'V': _capital,
  'W': _capital,
  'X': _capital,
  'Y': _capital,
  'Z': _capital,
};

const _lowercase = {
  'a': _round,
  'b': _ascender,
  'c': _round,
  'd': _ascender,
  'e': _round,
  'f': _Rule(
      top: -.78,
      topTolerance: .42,
      bottom: 1.12,
      bottomTolerance: .31,
      upper: .28),
  'g': _descender,
  'h': _ascender,
  'i': _Rule(dot: true),
  'j': _Rule(bottom: 1.78, bottomTolerance: .46, lower: .26, dot: true),
  'k': _ascender,
  'l': _ascender,
  'm': _capital,
  'n': _capital,
  'o': _round,
  'p': _descender,
  'q': _descender,
  'r': _capital,
  's': _round,
  't': _Rule(top: -.54, topTolerance: .44, upper: .15),
  'u': _round,
  'v': _capital,
  'w': _capital,
  'x': _capital,
  'y': _descender,
  'z': _capital,
};

const _sinhala = {
  'අ': _sinhalaLower,
  'ආ': _sinhalaLower,
  'ඇ': _sinhalaLower,
  'ඈ': _sinhalaLower,
  'ඉ': _sinhalaLower,
  'ඊ': _sinhalaBoth,
  'උ': _sinhalaLower,
  'ඌ': _sinhalaLower,
  'එ': _sinhalaUpper,
  'ඒ': _sinhalaUpper,
  'ඔ': _sinhalaUpper,
  'ඕ': _sinhalaUpper,
  'ක': _sinhalaBody,
  'ග': _sinhalaBody,
  'ච': _sinhalaUpper,
  'ජ': _sinhalaUpper,
  'ට': _sinhalaUpper,
  'ඩ': _sinhalaUpper,
  'ණ': _review,
  'ත': _sinhalaBody,
  'ථ': _sinhalaUpper,
  'ද': _sinhalaLower,
  'ධ': _sinhalaUpper,
  'න': _sinhalaBody,
  'ප': _sinhalaBody,
  'බ': _sinhalaUpper,
  'ම': _sinhalaBody,
  'ය': _sinhalaBody,
  'ර': _sinhalaUpper,
  'ල': _sinhalaLower,
  'ව': _sinhalaUpper,
  'ශ': _sinhalaBody,
  'ෂ': _sinhalaBody,
  'ස': _sinhalaBody,
  'හ': _sinhalaBody,
  'ළ': _sinhalaLower,
};

class HandwritingGuidelineValidator {
  const HandwritingGuidelineValidator();

  GuidelineResult validate({
    required String target,
    required HandwritingGuidelineLayout layout,
    required Size canvasSize,
    required List<List<Offset>> strokes,
  }) {
    final rule = switch (layout) {
      HandwritingGuidelineLayout.uppercase => _uppercase[target],
      HandwritingGuidelineLayout.lowercase => _lowercase[target],
      HandwritingGuidelineLayout.sinhala => _sinhala[target],
    };
    if (rule == null || !rule.enforce) {
      return const GuidelineResult(
          diagnostics: 'verification=pending; placement not enforced');
    }

    final points = strokes.expand((stroke) => stroke);
    if (canvasSize.isEmpty || points.isEmpty) {
      return const GuidelineResult(
          diagnostics: 'empty geometry', issue: GuidelineIssue.lines);
    }
    final bounds = points.fold(Rect.fromPoints(points.first, points.first),
        (bounds, p) => bounds.expandToInclude(Rect.fromPoints(p, p)));
    final config = HandwritingGuidelineConfig.forLayout(layout);
    final lines = config.positions.map((p) => canvasSize.height * p).toList();
    final bodyTop =
        lines[layout == HandwritingGuidelineLayout.lowercase ? 1 : 0];
    final baseline = lines[config.baselineIndex];
    final gap = baseline - bodyTop;

    double relativeY(double y) {
      if (layout == HandwritingGuidelineLayout.lowercase) {
        if (y < bodyTop) return (y - bodyTop) / (bodyTop - lines.first);
        if (y > baseline) return 1 + (y - baseline) / (lines.last - baseline);
      }
      return (y - bodyTop) / gap;
    }

    // Weight by ink path length. Touch sampling frequency, stroke order and
    // traversal direction have no bearing on this measurement.
    final ink = <({double y, double weight})>[];
    var hasDot = false;
    for (final stroke in strokes.where((stroke) => stroke.isNotEmpty)) {
      if (rule.dot) {
        final ys = stroke.map((p) => relativeY(p.dy));
        final xs = stroke.map((p) => p.dx);
        final top = ys.reduce(math.min);
        final bottom = ys.reduce(math.max);
        if (top >= -1.35 &&
            bottom <= -.12 &&
            bottom - top <= .4 &&
            xs.reduce(math.max) - xs.reduce(math.min) <= gap * .4 &&
            stroke.any((dot) => points.any((stem) =>
                relativeY(stem.dy) >= -.1 &&
                relativeY(stem.dy) <= .35 &&
                (dot.dx - stem.dx).abs() <= gap * .35))) {
          hasDot = true;
          continue;
        }
      }
      for (var i = 1; i < stroke.length; i++) {
        final a = stroke[i - 1];
        final b = stroke[i];
        final length = (b - a).distance;
        if (length == 0) continue;
        final steps = (length / (gap * .025)).ceil();
        for (var step = 0; step < steps; step++) {
          final point = Offset.lerp(a, b, (step + .5) / steps)!;
          ink.add((y: relativeY(point.dy), weight: length / steps));
        }
      }
    }

    ink.sort((a, b) => a.y.compareTo(b.y));
    final length = ink.fold(0.0, (sum, sample) => sum + sample.weight);
    if (length == 0) {
      return GuidelineResult(
          diagnostics: 'no measurable ink; bounds=$bounds',
          issue: GuidelineIssue.lines);
    }

    double quantile(double fraction) {
      var distance = 0.0;
      for (final sample in ink) {
        distance += sample.weight;
        if (distance >= length * fraction) return sample.y;
      }
      return ink.last.y;
    }

    final top = quantile(.015);
    final bottom = quantile(.985);
    final height = bottom - top;
    final expectedHeight = rule.bottom - rule.top;
    final bodyShare = ink
            .where((p) => p.y >= -.10 && p.y <= 1.10)
            .fold(0.0, (sum, sample) => sum + sample.weight) /
        length;
    double inkShare(bool Function(double) inRegion) =>
        ink
            .where((sample) => inRegion(sample.y))
            .fold(0.0, (sum, sample) => sum + sample.weight) /
        length;
    final upper = top <= -rule.upper && inkShare((y) => y < -.06) >= .04;
    final lower = bottom >= 1 + rule.lower && inkShare((y) => y > 1.06) >= .04;
    final minHeight = expectedHeight * .66;
    final maxHeight = expectedHeight + rule.topTolerance + rule.bottomTolerance;
    final issue = switch (true) {
      _ when rule.dot && !hasDot => GuidelineIssue.dot,
      _ when rule.upper > 0 && !upper => GuidelineIssue.upper,
      _ when rule.lower > 0 && !lower => GuidelineIssue.tail,
      _ when height < minHeight => GuidelineIssue.bigger,
      _ when height > maxHeight => GuidelineIssue.smaller,
      _
          when top < rule.top - rule.topTolerance ||
              bottom < rule.bottom - rule.bottomTolerance =>
        GuidelineIssue.lower,
      _
          when top > rule.top + rule.topTolerance ||
              bottom > rule.bottom + rule.bottomTolerance =>
        GuidelineIssue.higher,
      _ when bodyShare < .43 => GuidelineIssue.lines,
      _ => null,
    };

    return GuidelineResult(
        issue: issue,
        diagnostics:
            'verification=visual-reference; canvas=$canvasSize; lines=$lines; bounds=$bounds; '
            'bodyShare=$bodyShare; top=$top; bottom=$bottom; height=$height; '
            'expectedTop=${rule.top}±${rule.topTolerance}; '
            'expectedBottom=${rule.bottom}±${rule.bottomTolerance}; '
            'heightRange=$minHeight..$maxHeight; '
            'upper=${rule.upper == 0 ? "optional" : upper}; '
            'lower=${rule.lower == 0 ? "optional" : lower}; '
            'dot=${rule.dot ? hasDot : "not evaluated"}; issue=${issue?.name ?? "none"}');
  }
}
