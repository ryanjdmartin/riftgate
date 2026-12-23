#!/usr/bin/env python3
"""The stamp a phone build carries, and the feed that names the newest one (game/updater.gd reads both).

The stamp, build_stamp.json at the project's root, is packed in the APK: which build it is, and where
its feed stands. The feed, build.json, stands on GitHub beside the newest APK and says what that one
is. .github/workflows/phone.yml writes both; tools/android.sh writes the stamp alone, so a build put on
over USB takes its next one from GitHub.

    python3 tools/build_stamp.py stamp                   # build_stamp.json for the next export; prints the build's code
    python3 tools/build_stamp.py feed build/<name>.apk   # build/build.json, for that APK exported on that stamp
    python3 tools/build_stamp.py stamp --feed http://<address>/build.json   # a feed of one's own, to try the updater on

Android's own number for a build stays 1 (version/code in export_presets.cfg), so that any build goes
over any other, forward or back. Android refuses a lower number over a higher one, and a refused `adb
install` took the game off an emulated phone, its saves with it (Android 16 and 17, 23 December).
"""
import argparse
import json
import os
import subprocess
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STAMP = os.path.join(ROOT, "build_stamp.json")
FEED = "https://github.com/ryanjdmartin/riftgate/releases/download/phone/build.json"
SHA = 10      # a commit's name, cut to one length everywhere so two compare whole
LOG = 200     # how many commits back the feed says what changed


def git(*args):
    return subprocess.run(["git", "-C", ROOT, *args], check=True, capture_output=True, text=True, encoding="utf-8").stdout.strip()


def write(path, data):
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))


def stamp(feed):
    """A build's code is the minute it was made: the later of two is the newer."""
    made = {"code": int(time.time()) // 60, "commit": git("rev-parse", "HEAD")[:SHA], "branch": git("rev-parse", "--abbrev-ref", "HEAD"), "feed": feed}
    write(STAMP, made)
    print(made["code"])


def feed(apk):
    """The build itself, its APK beside the feed, and the commits behind it, newest first, each with
    its parents: a build finds what is new to it by what it stands on."""
    with open(STAMP, encoding="utf-8") as f:
        made = json.load(f)
    at = made.pop("feed")
    log = []
    for line in git("log", "-%d" % LOG, "--format=%H%x09%P%x09%s").splitlines():
        sha, parents, subject = line.split("\t", 2)
        log.append([sha[:SHA], [p[:SHA] for p in parents.split()], subject])
    made.update(apk="%s/%s" % (at.rsplit("/", 1)[0], os.path.basename(apk)), size=os.path.getsize(apk), log=log)
    write(os.path.join(os.path.dirname(apk), "build.json"), made)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="do", required=True)
    s = sub.add_parser("stamp")
    s.add_argument("--feed", default=FEED)
    f = sub.add_parser("feed")
    f.add_argument("apk")
    a = p.parse_args()
    stamp(a.feed) if a.do == "stamp" else feed(a.apk)


if __name__ == "__main__":
    main()
