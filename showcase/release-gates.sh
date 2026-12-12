#!/usr/bin/env bash
# Prints the state of every release gate (PASS / FAIL / MANUAL) with the evidence. Read-only.
#   bash showcase/release-gates.sh            all gates except the slow E2E run
#   RUN_E2E=1 bash showcase/release-gates.sh  also runs the full E2E suite against live (about 4 minutes)
# Run from ~/papertok-store.  Exit code 1 if any gate FAILs.
API=${API:-https://paperreels.zadcode.com/v1}
REPO=${REPO:-dev-ahmedhany/papertok}
fail=0
say() { printf '%-5s %-26s %s\n' "$1" "$2" "$3"; if [ "$1" = FAIL ]; then fail=1; fi; return 0; }

# 1. CI green on main
read -r ci_status ci_sha < <(curl -s "https://api.github.com/repos/$REPO/actions/runs?branch=main&per_page=1" |
  python3 -c "import json,sys; r=json.load(sys.stdin)['workflow_runs'][0]; print(r['conclusion'] or r['status'], r['head_sha'][:7])" 2>/dev/null)
case "$ci_status" in
  success) say PASS "CI on main" "$ci_sha success";;
  in_progress|queued|waiting) say PEND "CI on main" "$ci_sha $ci_status (run again in a few minutes)"; fail=1;;
  *) say FAIL "CI on main" "$ci_sha ${ci_status:-unknown}";;
esac

# 2. E2E green on live
if [ -n "$RUN_E2E" ]; then
  out=$(cd e2e && node run.mjs 2>&1 | tail -1)
  n=$(echo "$out" | sed -n 's#.*: \([0-9]*\)/\([0-9]*\) passed#\1 \2#p')
  set -- $n
  [ -n "$1" ] && [ "$1" = "$2" ] && say PASS "E2E on live" "$out" || say FAIL "E2E on live" "$out"
else say MANUAL "E2E on live" "run: RUN_E2E=1 bash showcase/release-gates.sh   (last result in ~/coord/wave8/release-checklist.md)"; fi

# 3. fact-check complete: every reel has a log line, none stale/invalid
python3 - <<'PY' || fail=1
import os, glob, sys
ids = sorted(f[:-5] for f in os.listdir(os.path.expanduser('~/papertok/backend/data/reels')) if f.endswith('.json'))
last = {}
for f in sorted(glob.glob(os.path.expanduser('~/coord/wave8/factcheck/*.log'))):
    for ln in open(f):
        q = ln.split()
        if len(q) >= 2 and (q[0] not in last or q[1] in ('fixed', 'ok') or last[q[0]] not in ('fixed', 'ok')): last[q[0]] = q[1]
missing = [i for i in ids if i not in last]
bad = [i for i in ids if last.get(i) in ('stale', 'invalid')]
ok = not missing and not bad
print('%-5s %-26s %s' % ('PASS' if ok else 'FAIL', 'Fact-check complete', f'{len(ids)} reels, {len(missing)} without a log line, {len(bad)} stale/invalid'))
sys.exit(0 if ok else 1)
PY

# 4. voice: 0 unvoiced
h=$(curl -s "$API/healthz")
unv=$(echo "$h" | python3 -c "import json,sys; d=json.load(sys.stdin); print(d.get('unvoiced_reels','?'), d.get('voiced_reels','?'), d.get('reels','?'))")
set -- $unv
[ "$1" = 0 ] && say PASS "Voice: 0 unvoiced" "$2 voiced of $3" || say FAIL "Voice: 0 unvoiced" "$1 unvoiced, $2 voiced, of $3 reels"

# 5. visual QA: agent 4's final report (known leftovers are listed inside it; whether they block is a product call)
VQ=~/coord/wave8/visual-qa/FINAL.md
if [ -f "$VQ" ]; then say PASS "Visual QA" "report $VQ ($(grep -c . "$VQ") lines; read its 'Known leftovers')"; else say MANUAL "Visual QA" "no report at $VQ yet (agent 4 audit)"; fi

# 6. screenshots final: size rules + Play 2-8
if (cd showcase/screenshots && node check.mjs >/tmp/gates-shots.txt 2>&1); then say PASS "Store screenshots" "$(tail -1 /tmp/gates-shots.txt)"; else say FAIL "Store screenshots" "$(grep -c '^BAD' /tmp/gates-shots.txt) problem(s): $(grep '^BAD' /tmp/gates-shots.txt | head -2 | tr '\n' ';')"; fi

# 7. store-forms.md reviewed: a human sign-off line
if grep -qi '^reviewed-by:' docs/store-forms.md 2>/dev/null; then say PASS "store-forms.md reviewed" "$(grep -i '^reviewed-by:' docs/store-forms.md | head -1)"; else say MANUAL "store-forms.md reviewed" "no 'Reviewed-by:' line in docs/store-forms.md yet"; fi

# 8. app-config latest_build back at 1 until the store release
st=""
for p in android ios web; do
  c=$(curl -s "$API/app-config?platform=$p&build=1&sv=2" | python3 -c "import json,sys; d=json.load(sys.stdin); print(d['min_build'], d['latest_build'])")
  st="$st $p=$c"
done
case "$st" in *"=1 1"*"=1 1"*"=1 1"*) say PASS "app-config at 1" "(min latest)$st";; *) say FAIL "app-config at 1" "(min latest)$st";; esac
# 9. accounts lock-down: the accounts origin answers 403 without the edge secret, the site still works
ACC=${ACC:-https://papertok-accounts.91-98-12-214.sslip.io}
d1=$(curl -s -o /dev/null -m 10 -w '%{http_code}' "$ACC/v1/auth/providers")
d2=$(curl -s -o /dev/null -m 10 -w '%{http_code}' -H 'x-edge-secret: guess' -H 'x-client-ip: 1.2.3.4' "$ACC/v1/auth/providers")
s1=$(curl -s -o /dev/null -m 10 -w '%{http_code}' "$API/auth/providers?sv=2")
s2=$(curl -s -o /dev/null -m 10 -w '%{http_code}' "$API/me?sv=2")
if [ "$d1" = 403 ] && [ "$d2" = 403 ] && [ "$s1" = 200 ] && [ "$s2" = 401 ]; then
  say PASS "Accounts lock-down" "direct $d1 (forged secret $d2); via site providers $s1, /me signed-out $s2"
else say FAIL "Accounts lock-down" "direct $d1 (forged secret $d2) want 403; via site providers $s1 want 200, /me $s2 want 401"; fi
exit $fail
