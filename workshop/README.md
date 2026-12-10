# Build PaperTok live — workshop kit

Everything you need to rebuild the PaperTok Flutter app in about 90 minutes with **one free AI agent**
(Google Antigravity). The backend is already live; you build the app.

## Setup (≈10 min)
```bash
flutter doctor
curl -fsSL https://antigravity.google/cli/install.sh | bash   # Windows PowerShell: irm https://antigravity.google/cli/install.ps1 | iex
agy                                   # first run: colour scheme, rendering mode, workspace trust, then Google sign-in (personal account; Workspace plans have no Antigravity)
agy plugin install flutter@antigravity-plugins-official
git clone https://github.com/dev-ahmedhany/papertok
flutter create papertok_live && cd papertok_live
flutter pub add http flutter_animate url_launcher
cp ../papertok/workshop/{SPEC.md,AGENTS.md,sample-feed.json} .
flutter run -d chrome                 # the counter app = you're ready
```
Windows (PowerShell): `copy ..\papertok\workshop\SPEC.md, ..\papertok\workshop\AGENTS.md, ..\papertok\workshop\sample-feed.json .`

## The five turns
Start a **new chat for every turn** and paste the prompt from `prompts/`. After each turn: check it, then `git commit -am "…"`.

| Turn | Prompt | Check |
|---|---|---|
| 1 | `prompts/1-plan.md` (switch to plan mode first: Shift+Tab in the prompt box, or `/plan`) | Read the plan and edit it yourself |
| 2 | `prompts/2-feed.md` | Swipe: real paper titles from the API |
| 3 | `prompts/3-player.md` | A reel plays by itself; tap skips; hold pauses |
| 4 | `prompts/4-scenes.md` | Every scene type animates in the reel's colour |
| 5 | `prompts/5-polish.md` | Keyboard works on web; a screen reader reads each scene |

## Rules that save your free quota
1. Commands before AI: `flutter create`, `pub add`, `run`, git — never spend a turn on them.
2. Write the spec once.  3. Plan once, edit the plan yourself.
4. One whole feature per turn, with the check inside the prompt.
5. Paste the exact error.  6. New chat per feature.
7. Colours and text: change them yourself (hot reload).  8. Check `/usage` (credits used and quota left).

Sources: https://docs.flutter.dev/ai/antigravity-cli · https://antigravity.google/docs/install

The finished reference app (built overnight by six Claude Code agents) is in `../app/`.
