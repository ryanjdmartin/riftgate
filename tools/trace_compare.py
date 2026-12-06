#!/usr/bin/env python3
"""Compare two behaviour traces (tools/behaviour_trace.gd), the proof a pass changed nothing played.

    python3 tools/trace_compare.py build/trace_a build/trace_b [--strip key,key]
        the two traces' .log and .hash files, by their --out bases: whether every fight's log is the
        same byte for byte, every fight has the same number of events, and which records part, by
        policy, with the first differing event. A log the same and every event count the same means
        nothing the engine or the bot plays moved; records parting at the first event means the
        saved state's shape changed (a key cut or added), which the whole record of one fight tells.
    python3 tools/trace_compare.py --records build/fight_a.hash build/fight_b.hash [--strip key,key]
        two whole records of one fight (the trace's --fight), line by line, with the keys named in
        --strip taken out of both before comparing (a key cut from the first, a key added to the
        second): every line agreeing once they are stripped means the record differs in those keys
        and nothing else. A key is stripped wherever it stands, so name one that another object
        carries too (a foe's own "committed" beside the fight's) only where both are meant.
"""
import collections
import re
import sys


def fights(path):
    """Fight id -> its event lines, from a .hash file ("<fight> #<n> <label> <hash>")."""
    out = collections.OrderedDict()
    for line in open(path):
        line = line.rstrip("\n")
        if " #" not in line:
            continue
        fid, rest = line.split(" #", 1)
        out.setdefault(fid, []).append(rest)
    return out


def log_fights(path):
    """Fight id -> its log lines, from a .log file ("### <fight>" heads each fight)."""
    out = collections.OrderedDict()
    fid = None
    for line in open(path):
        line = line.rstrip("\n")
        if line.startswith("### "):
            fid = line[4:]
            out[fid] = []
        elif fid is not None:
            out[fid].append(line)
    return out


def strip_keys(line, keys):
    """A record line with the named keys and their values taken out, wherever they stand."""
    for key in keys:
        value = r'(true|false|-?\d+(?:\.\d+)?|"[^"]*"|\[[^\]]*\]|\{[^{}]*\})'
        line = re.sub(r'"%s": ?%s, ?' % (re.escape(key), value), '', line)
        line = re.sub(r', ?"%s": ?%s' % (re.escape(key), value), '', line)
    return line


def compare_traces(a_base, b_base, keys):
    la, lb = log_fights(a_base + ".log"), log_fights(b_base + ".log")
    same_log = sum(1 for f in la if lb.get(f) == la[f])
    moved = [f for f in la if f in lb and lb[f] != la[f]]
    print("logs: %d fights in base, %d in change; %d the same, %d differ" % (len(la), len(lb), same_log, len(moved)))
    for f in moved[:12]:
        first = next((i for i, (x, y) in enumerate(zip(la[f], lb[f])) if x != y), min(len(la[f]), len(lb[f])))
        print("   %s  line %d: %s | %s" % (f, first + 1, la[f][first] if first < len(la[f]) else "(end)", lb[f][first] if first < len(lb[f]) else "(end)"))
    a, b = fights(a_base + ".hash"), fights(b_base + ".hash")
    same_count = sum(1 for f in a if f in b and len(a[f]) == len(b[f]))
    print("events: the same count in %d of %d fights (%d and %d events in all)" % (same_count, len(a), sum(map(len, a.values())), sum(map(len, b.values()))))
    by_policy = collections.Counter()
    total = collections.Counter(f.split("|")[2] if f.count("|") >= 2 else "?" for f in a)
    firsts = collections.Counter()
    identical = 0
    for f in a:
        if f not in b:
            continue
        if a[f] == b[f]:
            identical += 1
            continue
        pol = f.split("|")[2] if f.count("|") >= 2 else "?"
        by_policy[pol] += 1
        first = next((i for i, (x, y) in enumerate(zip(a[f], b[f])) if x != y), min(len(a[f]), len(b[f])))
        firsts[a[f][first].split(" ")[1] if first < len(a[f]) else "(length)"] += 1
    print("records: %d identical, %d differing; " % (identical, sum(by_policy.values())) + ", ".join("%s %d of %d" % (p, by_policy[p], total[p]) for p in sorted(total)))
    if firsts:
        print("records part first at:", dict(firsts))
    if keys:
        print("(--strip applies to --records; a trace's .hash holds hashes, so read one fight whole with --fight to account for cut keys)")


def compare_records(a_path, b_path, keys):
    a, b = open(a_path).read().splitlines(), open(b_path).read().splitlines()
    equal = sum(1 for x, y in zip(a, b) if x == y)
    left = [(i, strip_keys(x, keys), strip_keys(y, keys)) for i, (x, y) in enumerate(zip(a, b)) if strip_keys(x, keys) != strip_keys(y, keys)]
    print("records: %d and %d lines; %d equal as written; %d equal once %s are stripped from both" % (len(a), len(b), equal, len(a) - len(left), ", ".join(keys) if keys else "no keys"))
    for i, x, y in left[:6]:
        j = next((k for k in range(min(len(x), len(y))) if x[k] != y[k]), min(len(x), len(y)))
        print("   line %d, at %d: %s | %s" % (i + 1, j, x[max(0, j - 50):j + 70], y[max(0, j - 50):j + 70]))


def main(argv):
    keys = []
    if "--strip" in argv:
        at = argv.index("--strip")
        keys = [k for k in argv[at + 1].split(",") if k]
        argv = argv[:at] + argv[at + 2:]
    if "--records" in argv:
        argv.remove("--records")
        if len(argv) != 2:
            sys.exit(__doc__)
        compare_records(argv[0], argv[1], keys)
        return
    if len(argv) != 2:
        sys.exit(__doc__)
    compare_traces(argv[0], argv[1], keys)


if __name__ == "__main__":
    main(sys.argv[1:])
