Step 4: one widget per scene type in lib/scenes/, using flutter_animate, in the reel's accent colour:
hook — words pop in one by one, ~120 ms apart · point — icon pops (map SPEC's icon names), title slides, text fades
stat — the number counts up (TweenAnimationBuilder is fine; keep "%" and "x") · steps — numbered dots appear one by one, joined by a vertical line
compare — "before" slides in from the left with ✗, "after" from the right with ✓ (icon + label, never colour alone)
why — big quote-style text · outro — a pulsing "Read the paper" pill
Use these widgets in the player instead of the placeholder text.
Write one helper in lib/scenes/motion.dart, motionEffects(context, effects), that returns the effects unchanged for now, and send every effect through it — turn 5 will switch it to fades.
A widget smoke test per scene type (follow the test rule in AGENTS.md).
flutter analyze + flutter test, fix everything.
