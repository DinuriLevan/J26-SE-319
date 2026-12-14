import 'dart:math' as math;
import 'dart:ui';

typedef Paths = List<List<Offset>>;

/// Measurements use the ink's own width and height, independent of canvas size.
class LetterStructure {
  const LetterStructure(this.parts,
      {this.failure,
      this.mirrored = false,
      this.extra = false,
      this.ambiguous = false});
  final int parts;
  final String? failure;
  final bool mirrored, extra, ambiguous;

  static LetterStructure? evaluate(String letter, Paths strokes) {
    if (!const {'Q', 'S', 'X', 'x', 'n'}.contains(letter)) return null;
    final ink = strokes.where((s) => _length(s) > .055).toList();
    if (ink.isEmpty) {
      return const LetterStructure(0, failure: 'insufficient-ink');
    }
    final bounds = _bounds(ink.expand((s) => s));
    if (bounds.shortestSide < .15) {
      return const LetterStructure(0, failure: 'degenerate-shape');
    }
    final paths = <List<Offset>>[
      for (final stroke in ink)
        [
          for (final p in stroke)
            Offset((p.dx - bounds.left) / bounds.width,
                (p.dy - bounds.top) / bounds.height)
        ]
    ];
    return switch (letter) {
      'X' || 'x' => _cross(paths),
      'S' => _ess(paths),
      'Q' => _ovalTail(paths),
      _ => _arch(paths),
    };
  }

  static Rect _bounds(Iterable<Offset> points) => points
      .map((p) => Rect.fromPoints(p, p))
      .reduce((a, b) => a.expandToInclude(b));
  static double _length(List<Offset> path) {
    var length = 0.0;
    for (var i = 1; i < path.length; i++) {
      length += (path[i] - path[i - 1]).distance;
    }
    return length;
  }

  // Cover both diagonals in sections. A pen lift doesn't add a branch, and
  // retracing a section doesn't increase its coverage.
  static LetterStructure _cross(Paths paths) {
    final coverage = [<int>{}, <int>{}];
    var offPath = 0.0;
    for (final stroke in paths) {
      var axial = 0.0;
      for (var i = 1; i < stroke.length; i++) {
        final p = stroke[i], delta = p - stroke[i - 1];
        final dx = delta.dx.abs(), dy = delta.dy.abs();
        final axialSegment = math.min(dx, dy) < .32 * math.max(dx, dy);
        axial = axialSegment ? axial + delta.distance : 0;
        // A continuous x can join its two diagonals at the baseline.
        final connector = paths.length == 1 &&
            ((p.dy > .93 && dy < dx * .32) || (p.dx > .93 && dx < dy * .32));
        if (connector) continue;
        if (axial > .31) {
          return const LetterStructure(3,
              failure: 'extra-axis-stroke', extra: true);
        }
        final distances = [(p.dx - p.dy).abs(), (p.dx + p.dy - 1).abs()];
        if (distances.reduce(math.min) > .22) offPath += delta.distance;
        if (axialSegment) continue;
        final diagonal = delta.dx * delta.dy > 0 ? 0 : 1;
        if (distances[diagonal] < .22) {
          coverage[diagonal].add((p.dy * 7).floor().clamp(0, 6));
        }
      }
    }
    final count =
        coverage.where((bins) => bins.length >= 6 && bins.contains(3)).length;
    if (offPath > .11) {
      return LetterStructure(count + 1, failure: 'extra-branch', extra: true);
    }
    return LetterStructure(count,
        failure: count == 2 ? null : 'missing-crossing-diagonals');
  }

  static LetterStructure _ess(Paths paths) {
    // Join adjacent pieces only. Normalize travel by height, keeping x intact.
    final path = paths.first.toList();
    for (final piece in paths.skip(1)) {
      final forward = (path.last - piece.first).distance <
          (path.last - piece.last).distance;
      final next = forward ? piece : piece.reversed.toList();
      if ((path.last - next.first).distance > .18) {
        return const LetterStructure(3, failure: 'extra-S-stroke', extra: true);
      }
      path.addAll(next);
    }
    final points = path.first.dy < path.last.dy ? path : path.reversed.toList();
    final upper = points.where((p) => p.dy > .09 && p.dy < .44);
    final lower = points.where((p) => p.dy > .56 && p.dy < .91);
    if (upper.isEmpty ||
        lower.isEmpty ||
        points.first.dy > .34 ||
        points.last.dy < .66) {
      return const LetterStructure(0, failure: 'missing-S-curves');
    }
    final top = _bounds(upper), bottom = _bounds(lower);
    final mirrored = points.first.dx < .42 && points.last.dx > .58;
    // Both bends must turn away from the end bars, excluding a backwards Z.
    final curved = upper.any((p) => p.dx < .23 && p.dy > .25) &&
        lower.any((p) => p.dx > .77 && p.dy < .75) &&
        points.first.dx - top.left > .37 &&
        bottom.right - points.last.dx > .37 &&
        top.left < .35 &&
        bottom.right > .65;
    final extra = _length(points) > 4.15;
    return LetterStructure(curved ? 2 : 1,
        mirrored: mirrored,
        extra: extra,
        failure: extra
            ? 'extra-S-ink'
            : curved
                ? null
                : 'missing-S-curves');
  }

  static LetterStructure _arch(Paths paths) {
    final ink = paths.expand((s) => s);
    final left = _bounds(ink.where((p) => p.dx < .21));
    final right = _bounds(ink.where((p) => p.dx > .79));
    final middle = ink.where((p) => p.dx > .32 && p.dx < .68);
    if (middle.isEmpty ||
        left.bottom < .67 ||
        right.bottom < .67 ||
        _bounds(middle).top > .43) {
      return const LetterStructure(0, failure: 'missing-n-arch');
    }
    // A raised stem reaches above the crown or attaches below its own tip.
    final crown = _bounds(middle).top;
    final difference = left.top - right.top;
    final rightStem =
        difference > .09 || (right.top + .10 < crown && difference > .045);
    final leftStem =
        difference < -.09 || (left.top + .10 < crown && difference < -.045);
    return LetterStructure(2,
        mirrored: rightStem, ambiguous: !rightStem && !leftStem);
  }

  static LetterStructure _ovalTail(Paths paths) {
    if (paths.length > 2) {
      return const LetterStructure(3, failure: 'extra-Q-stroke', extra: true);
    }
    paths.sort((a, b) => _length(b).compareTo(_length(a)));
    var loop = paths.first;
    List<Offset>? tail;
    if (paths.length == 2) {
      tail = paths.last;
    } else {
      // Locate a return to the starting point before a connected tail.
      for (final candidate in [loop, loop.reversed.toList()]) {
        var gap = .17;
        for (var i = (candidate.length * .58).round();
            i < candidate.length - 2;
            i++) {
          final distance = (candidate[i] - candidate.first).distance;
          if (distance < gap &&
              (candidate.last - candidate[i]).distance > .12) {
            gap = distance;
            loop = candidate.sublist(0, i + 1);
            tail = candidate.sublist(i);
          }
        }
        if (tail != null) break;
      }
    }
    if (tail == null) {
      return const LetterStructure(1, failure: 'missing-Q-tail');
    }
    final box = _bounds(loop);
    final center = box.center;
    final start = tail.first.dy < tail.last.dy ? tail.first : tail.last;
    final end = start == tail.first ? tail.last : tail.first;
    final delta = end - start;
    final wrong = end.dx < center.dx || end.dy < center.dy;
    final attached = loop.any((p) => tail!.any((t) => (p - t).distance < .13));
    final hasTail = delta.dx > .07 &&
        delta.dy > .07 &&
        end.dx > center.dx + .16 * box.width &&
        end.dy > center.dy + .22 * box.height &&
        start.dy > center.dy - .12 &&
        delta.distance > .14 &&
        delta.distance < .85 &&
        attached;
    final extra = _length(tail) > delta.distance * 1.45 || _length(loop) > 4.25;
    final closed = (loop.first - loop.last).distance < .30 &&
        box.shortestSide > .53 &&
        loop
                .where((p) =>
                    Offset((p.dx - center.dx) / box.width,
                            (p.dy - center.dy) / box.height)
                        .distance <
                    .31)
                .length <
            loop.length * .12;
    return LetterStructure(2,
        mirrored: wrong,
        extra: extra,
        failure: extra
            ? 'extra-Q-ink'
            : !closed
                ? 'open-or-malformed-Q-loop'
                : !hasTail
                    ? 'invalid-Q-tail'
                    : null);
  }
}
