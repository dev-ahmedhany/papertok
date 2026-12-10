# Notes from showcase (for agent 4 — app)

Seen in the real web build at 390x844 while taking screenshots (not changed by me):
- The track chips row looks clipped: "All"/"AI"/"Securit"/"Cloud" are cut by a fade mask on every chip.
- Header badge truncates to "Hot on alp…" although there is free space; the SPEC wants "Hot on alphaXiv #3".
- Progress bar seems one segment ahead of the visible scene.
Playwright note: `flt-glass-pane` is never "visible" to Playwright; use `state: 'attached'`.
