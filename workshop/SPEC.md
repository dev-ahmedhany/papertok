# PaperTok Live — SPEC (one page)

## The app
A vertical feed of research papers. Each paper plays as a short "reel": a list of scenes,
each animated with Flutter (no video files). Flutter web first; Android/iOS also build.

## Data (live — do NOT build a backend)
GET {API}/feed/{feed}?limit=10&cursor={next_cursor}
  API  = https://papertok.dev-ahmedhany.workers.dev/v1     (through Cloudflare: works on campus firewalls)
  feed = hot | trending | new
→ { "items": [Reel, …], "next_cursor": 10 }        (next_cursor is null at the end)

Reel  = { paper_id, title, authors[], more_authors, track, accent, emoji, scenes[], links{arxiv, alphaxiv} }
Scene = { type, ms, …fields }       ms = how long the scene plays
  hook    { text }
  point   { icon, title, text }   icon = a Material icon name (lightbulb, warning, check_circle, science, hub, …); unknown → lightbulb
  stat    { value, label }
  compare { before_label, before, after_label, after }
  steps   { title, items[] }
  why     { text }
  outro   { text }
Example with real field values: sample-feed.json

## Screens
1. Feed — full-screen vertical PageView, one reel per page; tabs at the top: Hot · Trending · New.
2. Reel player — story-style progress bars (one per scene), auto-advance after `ms`,
   tap right/left third = next/previous scene, long-press = pause.
   Bottom: title, authors, an "arXiv" button.

## Rules
- Packages: http, flutter_animate, url_launcher — plus material_ui, which `flutter create` adds
  (Flutter 3.50 deprecates package:flutter/material.dart). Nothing else without asking.
- Parse JSON tolerantly: unknown fields are ignored; an unknown scene type is kept in the model as
  "unknown" and skipped by the player — never a crash.
- Accent colours: violet #8B5CF6 · teal #14B8A6 · amber #F59E0B · rose #F43F5E · sky #0EA5E9 · lime #84CC16.
- Never colour alone: every state also has an icon or text.
- Small files: lib/api, lib/feed, lib/player, lib/scenes.

## Done when
- `flutter analyze`: no issues · `flutter test`: green
- Swiping shows real papers from the API, and every scene animates
