#!/usr/bin/env python3
"""Upload a build diagnostics snapshot to the ci-logs branch.

Runs from the heartbeat loop, so the last snapshot survives even when the
runner dies. Needs GITHUB_TOKEN, GITHUB_REPOSITORY and GITHUB_RUN_ID.
"""
import base64
import datetime
import json
import os
import subprocess
import sys
import urllib.request


def run(cmd):
    try:
        return subprocess.run(cmd, shell=True, capture_output=True, text=True,
                              timeout=20).stdout.strip()
    except Exception as exc:  # noqa: BLE001
        return f"error: {exc}"


def main():
    token = os.environ.get("GITHUB_TOKEN")
    repo = os.environ.get("GITHUB_REPOSITORY")
    run_id = os.environ.get("GITHUB_RUN_ID", "unknown")
    stage = sys.argv[1] if len(sys.argv) > 1 else "step"
    if not token or not repo:
        print("ci_diag: missing token or repo")
        return 0

    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    parts = [
        f"stage={stage} time={now}",
        "--- uptime\n" + run("uptime"),
        "--- free\n" + run("free -h"),
        "--- swap\n" + run("swapon --show"),
        "--- systemd-oomd\n" + run("systemctl is-active systemd-oomd 2>/dev/null || true"),
        "--- top processes (rss kB)\n" +
        run("ps -eo pid,ppid,rss,comm --sort=-rss | head -n 15"),
        "--- oom messages\n" +
        run("sudo dmesg 2>/dev/null | grep -iE 'oom|killed process|out of memory' | tail -n 20"),
    ]
    if os.path.exists("build.log"):
        with open("build.log", errors="replace") as fh:
            lines = fh.read().splitlines()
        parts.append(f"--- build.log ({len(lines)} lines), last 150:\n" +
                     "\n".join(lines[-150:]))

    content = "\n".join(parts) + "\n"
    path = f"ci-logs/run-{run_id}.log"
    url = f"https://api.github.com/repos/{repo}/contents/{path}"
    headers = {
        "Authorization": f"Bearer {token}",
        "Accept": "application/vnd.github+json",
        "Content-Type": "application/json",
    }

    sha = None
    try:
        req = urllib.request.Request(f"{url}?ref=ci-logs", headers=headers)
        with urllib.request.urlopen(req, timeout=20) as resp:
            sha = json.load(resp).get("sha")
    except Exception:  # noqa: BLE001
        sha = None

    data = {
        "message": f"ci diag {stage} run {run_id}",
        "content": base64.b64encode(content.encode()).decode(),
        "branch": "ci-logs",
    }
    if sha:
        data["sha"] = sha
    try:
        req = urllib.request.Request(url, data=json.dumps(data).encode(),
                                     headers=headers, method="PUT")
        with urllib.request.urlopen(req, timeout=20) as resp:
            print("ci_diag: uploaded", resp.status)
    except Exception as exc:  # noqa: BLE001
        print("ci_diag: upload failed:", exc)
    return 0


if __name__ == "__main__":
    sys.exit(main())
