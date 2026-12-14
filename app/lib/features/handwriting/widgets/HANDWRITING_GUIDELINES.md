# Practice pad guidelines

The background painter wraps the existing transparent stroke RepaintBoundary.
Touch handlers and local coordinate mapping remain on the original GestureDetector.
Submission calls preprocessStrokes with the captured points and canvas size.
It never captures the background widget. The stroke boundary also excludes the
guides if an image export is added later.

Uppercase uses top, dashed middle and baseline at 25%, 50% and 75% of height.
Lowercase uses ascender, dashed x-height, baseline and descender at 20%, 40%,
60% and 80%. All lowercase letters share these visual lines. Space above the
x-height allows i/j dots and varying f/t heights.

Sinhala uses two solid boundaries at 35% and 65%, a 30% main-body band with
35% free space above and below for extensions. These are design parameters,
not official educational measurements. The reference image was unavailable
during this revision, so the user's described two-line principle was used. Existing paths
include hooks, loops and extensions, and no project resource established a formal
Sinhala ruled-pad convention. A Sinhala handwriting educator should review these
positions. They are configurable in HandwritingGuidelineConfig. Writing outside
the suggested band remains possible and does not affect scoring.

Primary lines are opaque medium blue (#527BA8), 2.5 logical pixels wide.
The baseline is dark blue (#345E91), 3 logical pixels wide. Both exceed 3:1
contrast against the white background. Dashes are 8 pixels with 5-pixel gaps.
There is no background tint, label or animation in the pad.
Clearing strokes preserves the background. Rebuilding for another letter selects
the layout from the existing model category without changing recognition.
