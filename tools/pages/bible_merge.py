#!/usr/bin/env python3
"""Three-way merge of the design bible, row by row.

    python3 tools/pages/bible_merge.py BASE OURS THEIRS > merged.html
    python3 tools/pages/bible_merge.py --self-test      # the cases that once lost a row

BASE is the file both sides started from (the last publish this branch made, or main's copy),
OURS this branch's docs/design-bible.html, THEIRS the live page's saved source with the tool's
wrapper line and its trailing newline and </body></html> stripped (or another branch's file, for
a branch merge). The bible is one row a line, so a line
merge of the whole file conflicts on every neighbouring row two sessions touched; this merges by
row instead: a row is keyed by its lead (a table row by its first cell, any other line by its
text), every row either side added or removed is added or removed, and a row both sides changed
is merged word by word with `git merge-file`. A row THEIRS changed is never dropped: where OURS
rewrote a run of rows round it (a row split in two, rows added beside it), it merges into OURS's
row of the same lead, and where OURS has no row of that lead it stays as THEIRS left it and is
named. A row OURS added goes after the row before it, or before the row after it where THEIRS
reworded the one before. A section-12 list is merged item by item the same
way. A line that occurs many times (a blank line, a closing tag) is found where the change stands,
never at its first occurrence. The briefing's stamp is set, not merged: the version bumped past
the higher of the two, the date the later. A row the merge cannot settle keeps git's conflict
markers inline, is named on stderr, and the exit code is 1.
"""
import difflib
import os
from datetime import datetime
import re
import subprocess
import sys
import tempfile


def key(line: str) -> str:
    m = re.search(r'<p class="lead">(.*?)</p>', line)
    if m:
        return 'lead:' + m.group(1)[:90]
    m = re.search(r'<tr><td>(.*?)</td>', line)
    if m:
        return 'row:' + m.group(1)
    m = re.match(r'\s*<li>(.*?)(?:[.:(]|</li>)', line)
    if m:
        return 'item:' + m.group(1)[:80]
    return 'txt:' + line.strip()[:80]


def word_merge(old: str, new: str, other: str):
    """One line merged at the word level: old the base, new ours, other theirs."""
    names = []
    for text in (new, old, other):
        f = tempfile.NamedTemporaryFile('w', delete=False, suffix='.txt')
        f.write('\n'.join(text.split()) + '\n')
        f.close()
        names.append(f.name)
    p = subprocess.run(['git', 'merge-file', '-p', '-L', 'ours', '-L', 'base', '-L', 'theirs',
                        names[0], names[1], names[2]], capture_output=True, text=True)
    for n in names:
        os.unlink(n)
    indent = other[:len(other) - len(other.lstrip())]
    return indent + ' '.join(p.stdout.split()), '<<<<<<<' in p.stdout


ITEMS = re.compile(r'(<li>.*?</li>)')


def split_items(line: str):
    """A plain list on one line as its items, or None."""
    s = line.strip()
    if not (s.startswith('<ul') and s.endswith('</ul>')):
        return None
    head = s[:s.index('>') + 1]
    items = ITEMS.findall(s)
    if ''.join(items) != s[len(head):-len('</ul>')]:
        return None
    return head, items


def merge_row(old: str, new: str, cur: str, conflicts, label: str) -> str:
    """A row both sides changed: old the base's, new ours, cur theirs. A plain list merges item
    by item; any other row word by word, a clash keeping git's markers inline and named."""
    parts = split_items(old), split_items(new), split_items(cur)
    if all(parts) and parts[0][0] == parts[1][0] == parts[2][0]:
        items = merge_seq(parts[0][1], parts[1][1], parts[2][1], conflicts, key(old))
        indent = cur[:len(cur) - len(cur.lstrip())]
        return indent + parts[2][0] + ''.join(items) + '</ul>'
    text, clash = word_merge(old, new, cur)
    if clash:
        conflicts.append(f'{label}: both sides changed the words of {key(old)}')
    return text


STAMP = re.compile(r'<span class="eyebrow">(Version|Date)</span>([^<]*)<')


def stamp_date(text: str):
    try:
        return datetime.strptime(text.strip(), '%d %B %Y')
    except ValueError:
        return None


def merge_seq(base, ours, theirs, conflicts, label):
    """Theirs with every change base->ours applied to it, by identity, then by key. A line theirs
    changed is never dropped: where ours changed it too the two are merged, else it is named."""
    merged = list(theirs)
    # Where each base line stands in theirs, so a line that occurs many times (a blank line, a
    # closing tag) is found where the change is, never at its first occurrence in the file.
    pos = [None] * (len(base) + 1)
    for a, b, size in difflib.SequenceMatcher(None, base, theirs, autojunk=False).get_matching_blocks():
        for k in range(size):
            pos[a + k] = b + k
    last = -1
    for i in range(len(base) + 1):
        if pos[i] is None:
            pos[i] = last + 1
        else:
            last = pos[i]
    near = 0

    def find(line, at=None):
        hits = [i for i, l in enumerate(merged) if l == line]
        if not hits:
            return -1
        want = near if at is None else at
        return min(hits, key=lambda i: abs(i - want))

    def find_key(k):
        hits = [i for i, l in enumerate(merged) if key(l) == k]
        return hits[0] if len(hits) == 1 else -1

    def locate(line, at):
        """Where a line of ours stands in merged: itself nearest `at`, else its key's one row."""
        i = find(line, at)
        return i if i >= 0 else find_key(key(line))

    def place(prev, nxt, at):
        """Where a line of ours goes in merged: after the line before it, else before the line
        after it (theirs may have reworded the one before), else None."""
        if prev is not None and (i := locate(prev, at - 1)) >= 0:
            return i + 1
        if nxt is not None and (i := locate(nxt, at)) >= 0:
            return i
        return None

    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, base, ours, autojunk=False).get_opcodes():
        if tag == 'equal':
            continue
        olds, news = base[i1:i2], ours[j1:j2]
        near = pos[i1] + len(merged) - len(theirs)   # the changes so far all stand above this one
        if tag == 'replace' and len(olds) == len(news):
            for n_old, (old, new) in enumerate(zip(olds, news)):
                so, sn = STAMP.search(old), STAMP.search(new)
                if so and sn and so.group(1) == sn.group(1):
                    # The briefing's stamp: both sides move it every publish, so its line never
                    # keys alike. main() sets the version past both; the date is the later one.
                    hits = [i for i, l in enumerate(merged) if (m := STAMP.search(l)) and m.group(1) == so.group(1)]
                    if len(hits) == 1 and so.group(1) == 'Date':
                        mine, theirs_at = stamp_date(sn.group(2)), stamp_date(STAMP.search(merged[hits[0]]).group(2))
                        if mine and (theirs_at is None or mine > theirs_at):
                            merged[hits[0]] = new
                    if len(hits) == 1:
                        continue
                at = find(old, near + n_old)
                if at >= 0:
                    merged[at] = new
                    continue
                at = find_key(key(old))
                if at < 0:
                    at = find_key(key(new))
                if at < 0:
                    # Theirs removed the row or reworded its lead: ours's change stands by its
                    # neighbours, and is named.
                    j = j1 + n_old
                    where = place(ours[j - 1] if j > 0 else None, ours[j + 1] if j + 1 < len(ours) else None,
                                  near + n_old)
                    merged.insert(len(merged) if where is None else where, new)
                    conflicts.append(f'{label}: no home for the changed row, '
                                     f'{"appended" if where is None else "set by its neighbours"}: {key(old)}')
                    continue
                merged[at] = merge_row(old, new, merged[at], conflicts, label)
            continue
        paired = set()
        for old in olds:
            at = find(old)
            if at >= 0:
                del merged[at]   # theirs left it as it was, so ours's run stands in its place
                continue
            at = find_key(key(old))
            if at < 0:
                conflicts.append(f'{label}: a row ours removed is not in theirs: {key(old)}')
                continue
            # Theirs changed this row, so its words are never dropped: they merge into ours's row of
            # the same lead (a row split in two keeps its lead on one half), or the row stays as
            # theirs left it and is named.
            mine = [n for n, l in enumerate(news) if n not in paired and key(l) == key(old)]
            if len(mine) == 1:
                paired.add(mine[0])
                news[mine[0]] = merge_row(old, news[mine[0]], merged[at], conflicts, label)
                del merged[at]
            else:
                conflicts.append(f'{label}: a row theirs changed has no row of its lead in ours, '
                                 f'kept as theirs: {key(old)}')
        if news:
            prev = ours[j1 - 1] if j1 > 0 else None
            where = place(prev, ours[j2] if j2 < len(ours) else None, near)
            if where is None:
                conflicts.append(f'{label}: no anchor for the rows ours added after {key(prev or "")}; appended')
                where = len(merged)
            for n, line in enumerate(news):
                merged.insert(where + n, line)
    return merged


def self_test() -> int:
    """The cases that once lost a row or set one astray, each on a few made-up rows."""
    def row(lead, body):
        return (f'    <div class="row"><div class="tagcol"><span class="tag decided">Decided</span></div>'
                f'<div class="body"><p class="lead">{lead}</p><p>{body}</p></div></div>')
    head, foot = '  <div class="rows">', '  </div>'
    failures = []

    def run(name, base, ours, theirs, check):
        conflicts = []
        out = merge_seq([head, *base, foot], [head, *ours, foot], [head, *theirs, foot], conflicts, 'test')
        text = '\n'.join(out)
        if ('<<<<<<<' in text) and not conflicts:
            failures.append(f'{name}: conflict markers with no conflict named')
        problem = check(out, text, conflicts)
        if problem:
            failures.append(f'{name}: {problem}')

    def order(out, *leads):
        at = [next((i for i, l in enumerate(out) if f'class="lead">{x}</p>' in l), -1) for x in leads]
        return -1 not in at and at == sorted(at)

    # Ours splits a row in two and theirs edits a word of it: theirs's word survives, ours's split stands.
    run('a split row theirs edited', [row('A.', 'one two three four five six')],
        [row('A.', 'one two three'), row('A2.', 'four five six')],
        [row('A.', 'uno two three four five six')],
        lambda out, text, c: None if (not c and row('A.', 'uno two three') in out and order(out, 'A.', 'A2.'))
        else 'theirs\'s word or ours\'s split lost')
    # Ours cuts the words theirs grew: a conflict, named, with theirs's words in it.
    run('a cut row theirs grew', [row('A.', 'one two three four five six')],
        [row('A.', 'one two three'), row('A2.', 'four five six')],
        [row('A.', 'one two three four five six seven')],
        lambda out, text, c: None if ('seven' in text and c) else 'theirs\'s words dropped without a conflict')
    # Theirs rewords the row before ours's new rows: they still land after it, not at the file's end.
    run('a reworded anchor', [row('P.', 'p'), row('Q.', 'q q q'), row('S.', 's')],
        [row('P.', 'p'), row('Q.', 'q'), row('Q2.', 'q q'), row('S.', 's')],
        [row('P, reworded.', 'p'), row('Q.', 'q q q'), row('S.', 's')],
        lambda out, text, c: None if (not c and order(out, 'P, reworded.', 'Q.', 'Q2.', 'S.'))
        else 'the new rows misplaced')
    # Ours edits a row and adds one after it while theirs cut the row short: theirs's cut is not undone silently.
    run('a summary theirs made', [row('X.', 'long long long long')],
        [row('X.', 'long long long long more'), row('Z.', 'new')],
        [row('X.', 'short')],
        lambda out, text, c: None if ('short' in text and c and order(out, 'Z.')) else 'theirs\'s summary undone')
    # Ours removes a row theirs changed: theirs's row stays, named.
    run('a removed row theirs changed', [row('D.', 'd'), row('E.', 'e')], [row('E.', 'e')],
        [row('D.', 'd changed'), row('E.', 'e')],
        lambda out, text, c: None if ('d changed' in text and c) else 'theirs\'s change dropped')
    # Theirs untouched: the merge is ours.
    run('theirs untouched', [row('A.', 'a')], [row('A.', 'a2'), row('N.', 'n')], [row('A.', 'a')],
        lambda out, text, c: None if (not c and out == [head, row('A.', 'a2'), row('N.', 'n'), foot])
        else 'ours not taken whole')
    for f in failures:
        print(f, file=sys.stderr)
    print(f'self-test: {6 - len(failures)} of 6 cases pass')
    return 1 if failures else 0


VERSION = re.compile(r'(<span class="eyebrow">Version</span>)(\d+\.\d+)')


def main():
    if sys.argv[1:] == ['--self-test']:
        sys.exit(self_test())
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    base, ours, theirs = (open(p, encoding='utf-8').read().split('\n') for p in sys.argv[1:4])
    conflicts = []
    merged = merge_seq(base, ours, theirs, conflicts, 'bible')
    text = '\n'.join(merged)
    versions = [float(m.group(2)) for m in (VERSION.search('\n'.join(ours)), VERSION.search('\n'.join(theirs))) if m]
    if versions:
        text = VERSION.sub(lambda m: m.group(1) + f'{max(versions) + 0.001:.3f}', text, count=1)
    sys.stdout.write(text)
    for c in conflicts:
        print(c, file=sys.stderr)
    sys.exit(1 if conflicts else 0)


if __name__ == '__main__':
    main()
