#!/usr/bin/env python3
"""Install-video driver (runs as the clean `student` user on cx53).

Starts a 100x28 tmux session whose only program is `asciinema rec` around a bash shell, then types each
step's commands like a person would (one character at a time), waits for the shell to come back, and
logs when every step starts (seconds since the recording started) to <name>.steps.json, so the render
can place step titles, Windows notes and YouTube chapters exactly.

  python3 drive.py part1      # Flutter + test app + Antigravity CLI installer (no sign-in needed)
  python3 drive.py part2      # sign-in + Flutter plugin (needs a human for the Google sign-in)
"""
import json, os, subprocess, sys, time

PART = sys.argv[1] if len(sys.argv) > 1 else "part1"
HOME = os.path.expanduser("~")
CAST = f"{HOME}/install-{PART}.cast"
SESSION = f"install-{PART}"
FLUTTER_URL = "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.2-stable.tar.xz"

STEPS = {
    "part1": [
        ("check", "Check the basics", ["git --version", "google-chrome --version"]),
        ("download", "Download Flutter", ["mkdir -p ~/development && cd ~/development",
                                          f"curl -O {FLUTTER_URL}",
                                          "tar -xf flutter_linux_3.50.2-stable.tar.xz && rm flutter_linux_3.50.2-stable.tar.xz"]),
        ("path", "Add Flutter to your PATH", ["echo 'export PATH=\"$HOME/development/flutter/bin:$PATH\"' >> ~/.bashrc",
                                              "source ~/.bashrc",
                                              "flutter --version"]),
        ("doctor", "Check everything with flutter doctor", ["flutter doctor"]),
        ("create", "Create a test app", ["cd ~ && flutter create hello_flutter",
                                                 "cd hello_flutter && flutter build web --release",
                                                 "ls build/web"]),
        ("agy", "Install the Antigravity CLI", ["curl -fsSL https://antigravity.google/cli/install.sh | bash",
                                                "source ~/.bashrc",
                                                "agy --version"]),
    ],
    "part2": [
        ("signin", "Sign in to Antigravity", ["agy"]),
        ("plugin", "Add the Flutter plugin", ["agy plugin install flutter@antigravity-plugins-official",
                                              "agy plugin list"]),
    ],
}


def tmux(*args, capture=False):
    r = subprocess.run(["tmux", *args], capture_output=True, text=True)
    return r.stdout if capture else r.returncode


def idle():
    """True when the recorded interactive bash is waiting for input (it has no child process)."""
    pids = subprocess.run(["pgrep", "-u", str(os.getuid()), "-f", "^bash --rcfile"], capture_output=True, text=True).stdout.split()
    if not pids:
        return False
    kids = subprocess.run(["pgrep", "-P", pids[0]], capture_output=True, text=True).stdout.split()
    return not kids


def type_line(text, cps=28):
    for ch in text:
        tmux("send-keys", "-t", SESSION, "-l", ch)
        time.sleep(1 / cps)
    time.sleep(0.7)
    tmux("send-keys", "-t", SESSION, "Enter")


def wait_idle(timeout=900):
    time.sleep(1.0)
    t0 = time.time()
    while time.time() - t0 < timeout:
        if idle():
            return True
        time.sleep(0.5)
    return False


def main():
    tmux("kill-session", "-t", SESSION)
    tmux("new-session", "-d", "-s", SESSION, "-x", "100", "-y", "28",
         f"asciinema rec --overwrite -q --cols 100 --rows 28 -c 'bash --rcfile {HOME}/.video_bashrc -i' {CAST}")
    t_start = time.time()
    time.sleep(3)
    log = []
    for key, title, cmds in STEPS[PART]:
        tmux("send-keys", "-t", SESSION, "C-l")   # a clean screen for every step (invisible keystroke)
        time.sleep(0.3)
        log.append({"key": key, "title": title, "t": round(time.time() - t_start, 2)})
        time.sleep(1.5)
        for c in cmds:
            type_line(c)
            if not wait_idle():
                log.append({"key": key, "error": f"timeout: {c}"})
            time.sleep(1.2)
        time.sleep(1.5)
    log.append({"key": "end", "t": round(time.time() - t_start, 2)})
    time.sleep(1)
    type_line("exit")
    time.sleep(2)
    json.dump(log, open(f"{HOME}/install-{PART}.steps.json", "w"), indent=1)
    print(json.dumps(log, indent=1))


if __name__ == "__main__":
    main()
