# PaperTok API — deploy

The API runs as a **systemd user service** on `127.0.0.1:8787`; Caddy (root) puts HTTPS in front.

## Files
| File | What |
|---|---|
| `papertok-api.service` | uvicorn, 2 workers, `Restart=always` |
| `papertok-ingest.service` / `.timer` | hourly `python -m backend.ingest run` (loads `~/.papertok.env`) |
| `Caddyfile` | `reverse_proxy 127.0.0.1:8787` for host `{$PAPERTOK_API_HOST}` |

## Install the user services (no sudo)
```bash
mkdir -p ~/.config/systemd/user
cp backend/deploy/papertok-* ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now papertok-api.service papertok-ingest.timer
curl -s 127.0.0.1:8787/v1/healthz
```
Lingering must be on (`loginctl enable-linger $USER`) so they survive logout.
Logs: `journalctl --user -u papertok-api -f`. After a code change: `systemctl --user restart papertok-api`.

## Public HTTPS (coordinator, as root)
1. Point a DNS A/AAAA record (for example `api.<your-domain>`) at this server; open ports 80 and 443.
2. Install Caddy, then:
   ```bash
   sudo cp backend/deploy/Caddyfile /etc/caddy/Caddyfile
   echo 'PAPERTOK_API_HOST=api.<your-domain>' | sudo tee -a /etc/caddy/caddy.env
   # systemd: add EnvironmentFile=/etc/caddy/caddy.env via `systemctl edit caddy`
   sudo systemctl reload caddy
   ```
3. Check: `curl -s https://api.<your-domain>/v1/healthz`
4. The app is built with `--dart-define=API_BASE=https://api.<your-domain>/v1`.

Uvicorn trusts `X-Forwarded-For` only from 127.0.0.1 (Caddy), so the per-IP rate limit sees real visitors.

## Chaos switch (the live bug)
```bash
backend/.venv/bin/python -m backend.api.chaos on      # every reel gets a `quote` scene before `why`
backend/.venv/bin/python -m backend.api.chaos off
backend/.venv/bin/python -m backend.api.chaos status
```
Clients may cache for 60 s (`Cache-Control: max-age=60`), so the effect shows within a minute. `healthz` shows `"chaos"`.
