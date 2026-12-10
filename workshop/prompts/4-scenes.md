Step 4: one widget per scene type in lib/scenes/, using flutter_animate, in the reel's accent colour:
hook — words pop in one by one · point — icon pops, title slides, text fades
stat — the number counts up (keep "%" and "x") · steps — items appear one by one along a line
compare — "before" slides in from the left with ✗, "after" from the right with ✓ (icon + label, never colour alone)
why — big quote-style text · outro — a pulsing "Read the paper" button
An unknown scene type is skipped, never a crash. A widget smoke test per scene type.
flutter analyze + flutter test, fix everything.
