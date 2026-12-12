#!/bin/zsh
# gemini-review.sh <slice> <out.md> <image>...  Gemini Neon, headless, compares artifact and app shots.
# Neutral brief: the goal and the pictures, none of the builder's reasoning. Never edits anything.
SLICE=$1; OUT=$2; shift 2
SPEC=/Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/index.html
PROMPT="You are reviewing a port for visual fidelity. Do not edit or create any files; only read.
Goal: a Mac app must match an HTML prototype one to one in look and motion. The prototype is $SPEC
(CSS at the top gives exact sizes, colors, radii, fonts, durations). The part under review: $SLICE.
Images to compare (each name says artifact or app):
$(for i in "$@"; do echo "- $i"; done)
Owner's rule: features the app has and the prototype lacks are kept on purpose (restyled to match), so don't list
extra app elements as differences; review only how shared elements look. App shots may carry a Display P3
profile: compare colors in sRGB. Open every image. List every visible difference between the artifact and the app for this part:
spacing, alignment, sizes, colors, weights, radii, borders, icons, text, missing or extra elements.
For each: severity (high/medium/low), where, what the artifact has, what the app has, the exact fix
(values from the prototype's CSS). Most serious first. Then one line: overall, how close (percent).
Reply in markdown only."
agy -p "$PROMPT" --effort high > $OUT 2>$OUT.err
echo "exit $? → $OUT"
