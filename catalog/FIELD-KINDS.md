# Catalog field kinds (wave 6)

A field in `catalog/scenes/<family>.json` is `{"kind": ..., ...}`. Add `"optional": true` to make it optional.
Implemented in `backend/reels/validate.py` (`check_value`), listed in `backend/reels/catalog.py` (`KINDS`).

| kind | parameters | accepts |
|---|---|---|
| `text` | `max` (required), `numeric` | plain text, 1..max chars, no LaTeX/markdown, never "this paper". `"numeric": true`: the text must contain a number and every number in it must be in the abstract (like `stat.value`); `"check_numbers": true`: numbers are optional but each one present must be in the abstract (captions, table cells) |
| `number` | `min`, `max`, `free` | a finite JSON number |
| `int` | `min`, `max`, `free` | an integer |
| `bool` | | true / false |
| `enum` | `values` | one of the listed strings |
| `url` | `max` (default 300) | an `https://` URL, no spaces |
| `emoji` | | exactly one emoji (one grapheme: ZWJ sequences, flags and skin tones count as one) |
| `icon` | | a name from the icon list below |
| `role` | | a colour ROLE: `accent`, `positive`, `negative`, `neutral`, `muted`. Never a raw colour. The app maps it to a theme colour **and** must show a label/sign/shape too: the owner is colour-blind |
| `paper_id` | | an arXiv id, `medrxiv-…` or `openalex-W…` |
| `list` | `min`, `max`, `item` | `item` is a field spec (any kind, also `object` or another `list`) or, as shorthand, a map of fields |
| `object` | `fields` | a map with exactly those fields (optional ones may be absent) |

## Numbers come from the abstract
When a reel is validated with its abstract, every `number`/`int` value (also inside lists and objects) must be a number that
appears in the abstract (compared by magnitude; `1,200` = 1200). Set `"free": true` on decoration that is not a claim, such as an
axis maximum. `text` fields opt in with `"numeric": true`.

## Icon list
auto_graph, bolt, bug_report, check_circle, cloud, code, eco, functions, groups, health_and_safety, hub, image, insights, lightbulb, lock, memory, mic, psychology, public, rocket_launch, savings, school, science, security, smart_toy, speed, translate, videocam, visibility, warning

## Scene levels
- level 0: the first app versions (hook, point, stat, compare, steps, why, outro).
- level 1: quote.
- level 2: the wave-6 families (charts, explain, science, story, meta, canvas).
- **level 3 = first public build 1.0.0+3: the 97 base types + `update_required`** (family `system`, built by the
  server, never written in reels; its fallback is `point`). Build +2 stays an internal test build.
