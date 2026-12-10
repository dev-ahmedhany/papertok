#!/usr/bin/env python3
"""Shorten waiting in an install recording: cap every pause at CAP s and speed up named steps.
compress.py in.cast in.steps.json out.cast out.steps.json"""
import json, sys
src, steps_in, dst, steps_out = sys.argv[1:5]
CAP = 1.2
SPEED = {"download": 3, "create": 6, "agy": 2}   # long, boring waits (applied to pauses only, never to typing)
lines = open(src).read().splitlines()
header = json.loads(lines[0])
events = [json.loads(l) for l in lines[1:] if l.startswith('[')]
steps = [s for s in json.load(open(steps_in)) if 't' in s]
starts = [(s['t'], s['key']) for s in steps]
def key_at(t):
    k = None
    for st, kk in starts:
        if t >= st: k = kk
    return k
def is_typing(data):
    return len(data) == 1 and data.isprintable()
def transform(times, typing):
    out, prev, acc = [], 0.0, 0.0
    for t, ty in zip(times, typing):
        hold = any(t <= st <= t + 0.8 for st, _ in starts) and t - prev > 0.5   # gap before the screen clears: let people read the result
        dt = min(t - prev, 3.0 if hold else CAP)
        sp = 1 if hold else SPEED.get(key_at(prev), 1)
        if not ty and sp > 1:          # waiting / spinner output: speed it up; typing stays human
            dt = dt / sp if dt <= 0.25 else 0.25 / sp + (dt - 0.25) / sp
        acc += dt; prev = t; out.append(acc)
    return out
ev_times = [e[0] for e in events]
ev_typing = [e[1] == 'o' and is_typing(e[2]) for e in events]
ev_t = transform(ev_times, ev_typing)
import bisect
def mapped(st):
    """A step starts when its screen clears: the last event at or before the logged start time."""
    i = bisect.bisect_right(ev_times, st) - 1
    return ev_t[max(i, 0)]
mp = {s['t']: mapped(s['t']) for s in steps}
with open(dst, 'w') as f:
    header.pop('idle_time_limit', None)
    f.write(json.dumps(header) + '\n')
    for e, t in zip(events, ev_t):
        f.write(json.dumps([round(t, 4), e[1], e[2]]) + '\n')
json.dump([{**s, 't': round(mp[s['t']], 2)} for s in steps], open(steps_out, 'w'), indent=1)
print('duration', round(ev_t[-1], 1), 's')
