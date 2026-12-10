# Rules for every agent working on PaperTok

1. **Read `SPEC.md` first. It is the contract.** If something in it is impossible, write the problem to `NOTES-<your-folder>.md` in your own folder and choose the closest working option — never change another agent's interface silently.
2. **Stay in your folder** (table in SPEC §1). Never edit, format or delete files you do not own. Shared files (`SPEC.md`, `AGENTS.md`, `fixtures/`) are read-only for you.
3. **Commit often, only your own paths**: `git add <your paths> && git commit -m "<area>: <what>"` (`ingest:`, `reels:`, `api:`, `app:`, `pipeline:`, `showcase:`). Never `git add -A`, never `git add .` at the root, never rewrite history, never push (the coordinator pushes).
4. Other agents commit to the same repo at the same time: if `git commit` fails on the index lock, wait 2 s and retry.
5. **Prove it works before you say it works**: run your tests / the real command / a real request, and paste the evidence in your final message.
6. Secrets live in `~/.papertok.env` (`ALPHAXIV_API_KEY`). Load it with `set -a; . ~/.papertok.env; set +a`. Never print, log or commit a secret.
7. Be polite to public APIs: arXiv ≥ 3 s between requests; cache what you fetched; identify as `PaperTok/0.1 (workshop demo)` in User-Agent (no personal emails).
8. No new dependencies beyond what SPEC allows for your area without writing why in your NOTES file.
9. Keep code simple and readable — this repo is teaching material for a workshop tomorrow.
10. When you finish your list, write `DONE-<area>.md` in your folder (what works, how to run it, what is left), commit it, and stop.
