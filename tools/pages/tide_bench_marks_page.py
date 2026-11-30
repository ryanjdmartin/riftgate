#!/usr/bin/env python3
"""The graded tide's and the tier-one bench's open marks as one page Ryan marks on (30 November:
"Can you make me a marking artifact?", of what waits on his marks on the formation pass's line).

Reads docs/briefs/graded_tide.md, its section 2 (the built numbers and whose each is: his dials
as picks, the session's numbers Agree or Change) and its section 3 (the Meadow's packs, each
Agree, Change with a rating, a pace and a gate, Cut or Ask); content/factions.json (each pack's
grid, matched to the table's rows in order, and the Meadow's earlier tier-one formations and
patrols that no battle deals, each Retire or Place); and docs/briefs/numbers_pass.md, its
section 6 (the bench, a find a row, beside the find as built). Prints the page. The marks live in
the page's database, collection `marks`, a document an item keyed by its id (`value-sends`,
`pack-two-mandragoras`, `old-goblin-horde`, `bench-slugthrower`): `title`, `group`, `mark`,
`note` and `at`, and on a pack marked Change or an earlier one marked Place the `rating`, `pace`
and `from` he picked. A session reads them back with ArtifactData before it folds them into the
briefs and content.

    python3 tools/pages/tide_bench_marks_page.py > build/tide_bench_marks.html

The page's link is in docs/status.md, Pages. Publish with capabilities {"db": {}, "user": {}}.
An item's id is its row's name as a slug, so a row renamed in a brief loses its mark's key: move
the document with it.
"""

import html
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TIDE = os.path.join(ROOT, "docs", "briefs", "graded_tide.md")
NUMBERS = os.path.join(ROOT, "docs", "briefs", "numbers_pass.md")
FACTIONS = os.path.join(ROOT, "content", "factions.json")
FOES = os.path.join(ROOT, "content", "foes.json")
DOMAIN = "meadow"

AGREE = ["agree", "Agree", "solid"]
CHANGE = ["change", "Change", "dashed"]
CUT = ["cut", "Cut", "solid"]
ASK = ["ask", "Ask", "dotted"]


def slug(s: str) -> str:
    s = re.sub(r"['\u2019]", "", s.lower())
    s = re.sub(r"[^a-z0-9]+", "-", s).strip("-")
    return re.sub(r"^(the|a|an)-", "", s)


def section(lines: list, n: int, doc: str) -> list:
    """The lines of a document's section `n`, its heading left out."""
    start = next((i for i, l in enumerate(lines) if l.startswith("## %d. " % n)), None)
    if start is None:
        raise SystemExit("no section %d in %s" % (n, doc))
    end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith("## ")), len(lines))
    return lines[start + 1:end]


def blocks(lines: list) -> list:
    """A section's lines as blocks: ("p", text), ("ul", [items]), ("table", [rows]) or ("code", text)."""
    out, i = [], 0
    while i < len(lines):
        line = lines[i]
        if not line.strip():
            i += 1
        elif line.startswith("```"):
            j = next(k for k in range(i + 1, len(lines)) if lines[k].startswith("```"))
            out.append(("code", "\n".join(lines[i + 1:j])))
            i = j + 1
        elif line.startswith("|"):
            rows = []
            while i < len(lines) and lines[i].startswith("|"):
                cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
                if not all(re.fullmatch(r":?-+:?", c) for c in cells):
                    rows.append(cells)
                i += 1
            out.append(("table", rows))
        elif re.match(r"(- |\d+\. )", line):
            items = []
            while i < len(lines) and lines[i].strip() and not lines[i].startswith("|"):
                if re.match(r"(- |\d+\. )", lines[i]):
                    items.append(re.sub(r"^(- |\d+\. )", "", lines[i]).strip())
                else:
                    items[-1] += " " + lines[i].strip()
                i += 1
            out.append(("ul", items))
        else:
            text = []
            while i < len(lines) and lines[i].strip() and not re.match(r"(- |\d+\. |\||```)", lines[i]):
                text.append(lines[i].strip())
                i += 1
            out.append(("p", " ".join(text)))
    return out


def para(bs: list, start: str) -> str:
    found = next((t for k, t in bs if k == "p" and t.startswith(start)), None)
    if found is None:
        raise SystemExit("no paragraph opening %r" % start)
    return found


def table(bs: list, head: str) -> list:
    """The rows of the first table whose second header cell is `head`, its header left out."""
    found = next((t for k, t in bs if k == "table" and len(t[0]) > 1 and t[0][1] == head), None)
    if found is None:
        raise SystemExit("no table headed %r" % head)
    return found[1:]


def inline(t: str) -> str:
    """One line of a brief's markdown as HTML: bold, italics, code, and its quotes curled."""
    t = html.escape(t, quote=False)
    t = re.sub(r"`([^`]+)`", r"<code>\1</code>", t)
    t = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", t)
    t = re.sub(r"(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])", r"<em>\1</em>", t)
    t = re.sub(r'(^|[\s(\[>/])"', "\\1\u201c", t)
    return t.replace('"', "\u201d").replace("'", "\u2019")


def curl(t: str) -> str:
    """A title set as text: its quotes curled as inline() curls them."""
    t = re.sub(r'(^|[\s(\[/])"', "\\1\u201c", t)
    return t.replace('"', "\u201d").replace("'", "\u2019")


# The briefs speak of Ryan in the third person; the page speaks to him.
def to_him(text: str) -> str:
    text = re.sub(r"\b[Hh]is to\b", lambda m: ("Yours" if m.group(0)[0] == "H" else "yours") + " to", text)
    text = re.sub(r"\bis his\b", "is yours", text)
    text = re.sub(r"^His$", "Yours", text)
    text = re.sub(r"\bHis\b", "Your", text)
    text = re.sub(r"\bhis\b", "your", text)
    text = re.sub(r"\bhe has\b", "you have", text)
    text = re.sub(r"\bhe is\b", "you are", text)
    text = re.sub(r"\bhim\b", "you", text)
    text = re.sub(r"\bHe\b", "You", text)
    return re.sub(r"\bhe\b", "you", text)


def grid_html(front: list, back: list, foes: dict) -> str:
    """A pack's two ranks, four cells each as content writes them, a massive foe filling its column."""
    def name(fid):
        return foes[fid].get("name", fid) if fid in foes else fid
    cells = ['<span class="rank" style="grid-row:1">Front</span>', '<span class="rank" style="grid-row:2">Back</span>']
    said = []
    for i in range(4):
        f = front[i] if i < len(front) else None
        b = back[i] if i < len(back) else None
        col = i + 2
        if f and foes.get(f, {}).get("size") == 2:
            cells.append('<span class="cell massive" style="grid-column:%d;grid-row:1 / span 2">%s</span>' % (col, html.escape(name(f))))
            said.append(name(f) + " filling its column")
            continue
        for row, fid in ((1, f), (2, b)):
            if fid:
                cells.append('<span class="cell" style="grid-column:%d;grid-row:%d">%s</span>' % (col, row, html.escape(name(fid))))
            else:
                cells.append('<span class="cell empty" style="grid-column:%d;grid-row:%d"></span>' % (col, row))
        said += [name(x) for x in (f, b) if x]
    label = "The pack's ranks: " + ", ".join(said)
    return '<div class="ranks" role="img" aria-label="%s">%s</div>' % (html.escape(label), "".join(cells))


def facts_html(pairs: list) -> str:
    return '<dl class="facts">%s</dl>' % "".join(
        "<div><dt>%s</dt><dd>%s</dd></div>" % (html.escape(k), inline(v)) for k, v in pairs if v)


KILLS = ["Plain 4", "3 behind plate", "Thin 3", "Thick 6", "4 behind plate"]


def spends_html(text: str) -> str:
    """The bench's spends to kill its five marks, a cell a mark, and what it adds after them."""
    parts = [p.strip() for p in text.split(",")]
    if len(parts) < 5 or not all(re.fullmatch(r"\d+|never", p) for p in parts[:5]):
        return '<p class="spends-text"><b>Spends to kill</b> %s</p>' % inline(text) if text else ""
    cells = "".join('<div class="kill"><span>%s</span><b%s>%s</b></div>' % (
        html.escape(k), ' class="never"' if v == "never" else "", html.escape(v)) for k, v in zip(KILLS, parts[:5]))
    rest = ", ".join(parts[5:])
    rest = re.sub(r"^and ", "", rest)
    extra = '<p class="kill-extra">And %s</p>' % inline(rest) if rest else ""
    return '<div class="spends" role="group" aria-label="Spends to kill each mark">%s</div>%s' % (cells, extra)


def tide_items(bs2: list) -> list:
    rows = table(bs2, "The game's own")
    items = []
    for name, own, whose in rows:
        dial = re.search(r"a dial, (.+)$", own)
        iid = "value-" + slug(name.split(",")[0])
        now_text = own.split(";")[0].strip()
        whose_text = to_him(whose)
        if dial:
            options = [o.strip() for o in re.split(r",\s*|\s+or\s+", dial.group(1)) if o.strip()]
            low = now_text.lower()
            now = next((o for o in options if low == o.lower() or low.startswith(o.lower() + " ")
                        or low.split(",")[0].strip() == o.lower()), "")
            items.append({"id": iid, "sec": "tide", "group": "Your dials", "title": name,
                          "html": facts_html([("Now", now_text), ("Whose", whose_text)]),
                          "marks": [["pick:" + o, o, "solid"] for o in options] + [ASK],
                          "now": "pick:" + now if now else ""})
        else:
            items.append({"id": iid, "sec": "tide", "group": "The session\u2019s numbers, yours to mark", "title": name,
                          "html": facts_html([("Now", own), ("Whose", whose_text)]),
                          "marks": [AGREE, CHANGE, ASK]})
    order = {"Your dials": 0}
    items.sort(key=lambda it: order.get(it["group"], 1))
    return items


def pack_items(bs3: list, open5: str, comps: list, foes: dict) -> list:
    rows = table(bs3, "For")
    graded = [c for c in comps if c.get("tide") == "graded"]
    old = [c for c in comps if c.get("size") in ("patrol", "formation") and not c.get("tide")
           and not c.get("hunts") and 1 in c.get("tiers", [])]
    items, at, name_of = [], 0, {}
    lanes = {"Ends": "The wall\u2019s ends: packs for one machine", "Between": "Between: packs for two",
             "Middle": "The middle: packs for three"}
    for name, rating, lane_pace, hp, read, short, gate in rows:
        lane, _, pace = lane_pace.partition(", ")
        take = 2 if "then" in rating else 1
        mine = graded[at:at + take]
        at += take
        if len(mine) < take or sorted(int(x) for x in re.findall(r"\d", rating)) != sorted(c.get("squad") for c in mine):
            raise SystemExit("the Meadow's graded packs in content and the brief's table part at %r" % name)
        for c in mine:
            name_of[c["id"]] = name
        simple = re.fullmatch(r"\d", rating) and re.fullmatch(r"\d", pace) and re.fullmatch(r"C\d+", gate)
        items.append({"id": "pack-" + slug(name.split(":")[0]), "sec": "packs", "group": lanes.get(lane, lane),
                      "title": name,
                      "html": facts_html([("For", rating), ("Lane", lane), ("Pace", pace), ("Hit points", hp),
                                          ("From", gate)])
                              + grid_html(mine[0]["front"], mine[0]["back"], foes)
                              + facts_html([("At its rating", read), ("A machine short", short)]),
                      "ids": [c["id"] for c in mine],
                      "marks": [AGREE, CHANGE, CUT, ASK],
                      "picks": {"rating": rating, "pace": pace, "from": gate} if simple else None})
    if at != len(graded):
        raise SystemExit("content holds %d graded packs for the Meadow and the table reads %d" % (len(graded), at))

    def grid(c):
        return (tuple(c.get("front", [])), tuple(c.get("back", [])))
    for c in old:
        twin = next((g for g in graded if grid(g) == grid(c)), None)
        twin_row = next((it for it in items if twin and twin["id"] in it.get("ids", [])), None)
        same = ("Same grid as the table\u2019s %s." % name_of[twin["id"]]) if twin else "No pack in the table has its grid."
        q = c.get("design", {}).get("question", "")
        items.append({"id": "old-" + c["id"].replace("_", "-"), "sec": "packs",
                      "group": "Earlier formations and patrols, dealt by no battle",
                      "title": c["id"].replace("_", " ").capitalize(),
                      "html": '<p class="same">%s</p>' % inline(same) + grid_html(c["front"], c["back"], foes)
                              + ('<p>%s</p>' % inline(q) if q else ""),
                      "ids": [c["id"]],
                      "marks": [["retire", "Retire", "solid"], ["place", "Place", "dashed"], ASK],
                      "picks": twin_row["picks"] if twin_row and twin_row.get("picks") else {"rating": "", "pace": "", "from": ""}})
    items.append({"id": "packs-missing", "sec": "packs", "group": "The table as a whole",
                  "title": "What the table is missing", "html": "<p>%s</p>" % inline(to_him(open5)),
                  "marks": [["none", "None missing", "solid"], ["missing", "Missing", "dashed"], ASK]})
    return items


def bench_items(bs6: list) -> list:
    built = {r[0]: r for r in table(bs6, "As built")}
    items = []
    for gun, bench, trade, spends, use in table(bs6, "On the bench"):
        b = built.get(gun)
        before = ('<div class="ex"><span class="was"><b>As built</b>%s</span><span class="to" aria-hidden="true">\u2192</span>'
                  '<span class="after"><b>On the bench</b>%s</span></div>') % (inline(b[1]) if b else "", inline(bench))
        under = facts_html([("Reads as", b[2]), ("Under the ladder by", b[4])]) if b else ""
        marks = [["cut", "Cut", "solid"], ["trade", "Own trade", "dashed"], ASK] if bench.lower().startswith("cut, or") \
            else [AGREE, CHANGE, CUT, ASK]
        items.append({"id": "bench-" + slug(gun), "sec": "bench", "group": "The fourteen finds", "title": gun,
                      "html": before + under + facts_html([("The trade", trade)]) + spends_html(spends)
                              + facts_html([("What it is for", use)]),
                      "marks": marks})
    items.append({"id": "bench-equipment", "sec": "bench", "group": "The equipment", "title": "The Blast Door and the Shoring Jack",
                  "html": "<p>%s</p>" % inline(to_him(para(bs6, "The equipment is no part of the grid"))),
                  "marks": [["noted", "Noted", "solid"], CHANGE, ASK]})
    return items


PAGE = r"""<title>Tide and Bench Marks</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Barlow:ital,wght@0,400;0,500;0,600;1,400&family=Barlow+Semi+Condensed:wght@600&family=Share+Tech+Mono&display=swap">
<style>
/* layout: a sticky strip (the three tables as tabs, the filters) over one ruled list a table; a
   row's words and its pack's ranks on the left and its marks on the right on a desk, its marks
   under it on a phone. The look is the terminology page's, so his marking pages read as one set. */
:root {
  --ground: #f2f4f6; --panel: #ffffff; --ink: #18202a; --muted: #5b6876; --rule: #cfd6dd;
  --accent: #1d5fc4; --accent-ink: #ffffff; --tint: #e3ecf9; --was: #6b4f2a;
  --body: "Barlow", "Segoe UI", system-ui, sans-serif;
  --head: "Barlow Semi Condensed", "Barlow", "Segoe UI", system-ui, sans-serif;
  --mono: "Share Tech Mono", ui-monospace, "SFMono-Regular", Menlo, Consolas, monospace;
}
@media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) {
  --ground: #11161c; --panel: #19212a; --ink: #e6ebf0; --muted: #9aa7b4; --rule: #33404d;
  --accent: #8ab8ff; --accent-ink: #0c1420; --tint: #1f2f45; --was: #d8b98c; color-scheme: dark } }
:root[data-theme="dark"] {
  --ground: #11161c; --panel: #19212a; --ink: #e6ebf0; --muted: #9aa7b4; --rule: #33404d;
  --accent: #8ab8ff; --accent-ink: #0c1420; --tint: #1f2f45; --was: #d8b98c; color-scheme: dark }
body { background: var(--ground); color: var(--ink); font: 400 16px/1.5 var(--body); }
body::before { content: ""; position: fixed; inset: 0 0 auto; height: env(safe-area-inset-top, 0px); z-index: 10; background: var(--ground); }
.wrap { max-width: 1120px; margin: 0 auto; padding-block: 20px 64px; padding-left: max(16px, env(safe-area-inset-left, 0px)); padding-right: max(16px, env(safe-area-inset-right, 0px)); display: flex; flex-direction: column; gap: 14px; }
h1 { font: 600 32px/1.1 var(--head); margin: 0; text-wrap: balance; letter-spacing: .01em; }
.lede { margin: 0; max-width: 68ch; }
.meta { margin: 0; font: 13px/1.5 var(--mono); color: var(--muted); letter-spacing: .02em; }
.strip { position: sticky; top: env(safe-area-inset-top, 0px); z-index: 5; background: var(--ground); padding-block: 8px 6px; display: flex; flex-direction: column; gap: 6px; border-bottom: 2px solid var(--ink); }
.tabs { display: flex; gap: 6px; overflow-x: auto; }
.tools { display: flex; flex-wrap: wrap; gap: 8px 12px; align-items: center; }
.filters { display: flex; flex-wrap: wrap; gap: 6px; }
.count { font: 14px var(--mono); color: var(--muted); margin-left: auto; font-variant-numeric: tabular-nums; }
.state { font: 13px/1.35 var(--mono); color: var(--muted); min-height: 1.35em; }
.state[data-kind="warn"] { color: var(--ink); font-weight: 600; }
button { font: inherit; color: inherit; }
.tab, .chip, .mark, .copy, .seg { font: 13px var(--mono); letter-spacing: .05em; text-transform: uppercase; background: var(--panel); border: 1.5px solid var(--rule); padding: 7px 10px; min-height: 38px; cursor: pointer; display: inline-flex; align-items: center; justify-content: center; gap: 6px; }
.tab { font: 600 17px/1.1 var(--head); text-transform: none; letter-spacing: .01em; border-width: 2px; padding: 8px 14px; flex: 0 0 auto; }
.tab span, .chip span { font: 13px var(--mono); color: var(--muted); }
.tab[aria-selected="true"] { background: var(--ink); color: var(--ground); border-color: var(--ink); }
.chip[aria-pressed="true"] { background: var(--ink); color: var(--ground); border-color: var(--ink); }
.tab[aria-selected="true"] span, .chip[aria-pressed="true"] span { color: inherit; }
.copy { border-color: var(--ink); }
:is(.tab, .chip, .mark, .copy, .seg, textarea, summary):focus-visible { outline: 3px solid var(--accent); outline-offset: 2px; }
.clip { width: 100%; font: 13px/1.4 var(--mono); }
.sechead { display: flex; flex-direction: column; gap: 10px; padding-top: 10px; }
h2 { font: 600 26px/1.15 var(--head); margin: 0; text-wrap: balance; }
.more { max-width: 76ch; border-left: 3px solid var(--rule); padding-left: 12px; }
.more summary { font: 13px var(--mono); text-transform: uppercase; letter-spacing: .05em; color: var(--muted); cursor: pointer; padding-block: 4px; }
.more-body { display: flex; flex-direction: column; gap: 8px; padding-block: 6px; }
.more-body p, .more-body ul { margin: 0; }
.more-body ul { padding-left: 1.2em; display: flex; flex-direction: column; gap: 3px; }
.bulk { display: flex; flex-wrap: wrap; gap: 6px; align-items: center; }
.bulk .ask-sure { font: 14px var(--mono); }
h3.group { font: 600 20px/1.2 var(--head); margin: 22px 0 0; padding-bottom: 6px; border-bottom: 1.5px solid var(--ink); display: flex; flex-wrap: wrap; gap: 4px 12px; align-items: baseline; }
h3.group span { font: 13px var(--mono); color: var(--muted); letter-spacing: .03em; }
.item { display: grid; grid-template-columns: minmax(0, 1fr) 260px; gap: 10px 28px; padding-block: 16px; border-bottom: 1px solid var(--rule); scroll-margin-top: 96px; }
.item[data-mark]:not([data-mark=""]) { background: linear-gradient(90deg, var(--tint), transparent 70%); }
.words { min-width: 0; display: flex; flex-direction: column; gap: 9px; }
.title { font: 600 19px/1.25 var(--head); margin: 0; text-wrap: balance; }
.ids { font: 12px/1.3 var(--mono); color: var(--muted); letter-spacing: .03em; overflow-wrap: anywhere; }
.words p { margin: 0; max-width: 68ch; }
code { font: 14px var(--mono); }
.facts { margin: 0; display: flex; flex-wrap: wrap; gap: 6px 18px; max-width: 76ch; }
.facts div { display: flex; flex-direction: column; min-width: 0; }
.facts dt { font: 11px/1.4 var(--mono); text-transform: uppercase; letter-spacing: .08em; color: var(--muted); }
.facts dd { margin: 0; font-variant-numeric: tabular-nums; overflow-wrap: anywhere; }
.ranks { display: grid; grid-template-columns: auto repeat(4, minmax(0, 1fr)); grid-template-rows: auto auto; gap: 3px; max-width: 400px; }
.rank { grid-column: 1; font: 11px/1 var(--mono); text-transform: uppercase; letter-spacing: .08em; color: var(--muted); align-self: center; padding-right: 6px; }
.cell { font: 12px/1.2 var(--mono); background: var(--tint); border: 1.5px solid var(--accent); padding: 6px 4px; min-height: 30px; box-sizing: border-box; text-align: center; min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.cell.massive { display: flex; align-items: center; justify-content: center; border-width: 3px; font-weight: 600; }
.cell.empty { background: transparent; border: 1.5px dotted var(--rule); }
.same { font-weight: 500; }
.ex { display: grid; grid-template-columns: minmax(0, 1fr) 20px minmax(0, 1fr); gap: 4px 8px; align-items: start; padding: 7px 10px; border-left: 3px solid var(--rule); background: var(--panel); max-width: 76ch; }
.ex b, .kill span { display: block; font: 11px/1.4 var(--mono); font-weight: 400; text-transform: uppercase; letter-spacing: .08em; color: var(--muted); }
.ex .was { color: var(--was); overflow-wrap: anywhere; }
.ex .after { font-weight: 500; overflow-wrap: anywhere; }
.ex .to { color: var(--accent); font-weight: 600; padding-top: 1.1em; text-align: center; }
.spends { display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 3px; max-width: 520px; }
.kill { background: var(--panel); border: 1.5px solid var(--rule); padding: 5px 6px; min-width: 0; }
.kill span { overflow-wrap: anywhere; }
.kill b { font: 600 20px/1.1 var(--head); font-variant-numeric: tabular-nums; }
.kill b.never { font: 14px/1.6 var(--mono); text-transform: uppercase; color: var(--was); }
.kill-extra, .spends-text { font-size: 15px; }
.spends-text b { font: 11px/1.4 var(--mono); font-weight: 400; text-transform: uppercase; letter-spacing: .08em; color: var(--muted); margin-right: 6px; }
.act { display: flex; flex-direction: column; gap: 8px; min-width: 0; }
.marks { display: grid; grid-template-columns: repeat(auto-fit, minmax(72px, 1fr)); gap: 4px; }
.mark { padding: 7px 4px; text-align: center; flex-direction: column; gap: 2px; }
.mark .now { font: 10px/1 var(--mono); letter-spacing: .08em; color: var(--muted); }
.mark[data-style="dashed"] { border-style: dashed; }
.mark[data-style="dotted"] { border-style: dotted; }
.mark[aria-pressed="true"] { background: var(--accent); color: var(--accent-ink); border-color: var(--accent); border-style: solid; }
.mark[aria-pressed="true"] .now { color: inherit; }
.mark:disabled, .seg:disabled { cursor: default; opacity: .6; }
.pickers { display: flex; flex-direction: column; gap: 6px; padding: 8px; border: 1.5px dashed var(--accent); background: var(--panel); }
.pickers p { margin: 0; font: 13px/1.35 var(--mono); color: var(--muted); }
.pick { display: grid; grid-template-columns: 52px minmax(0, 1fr); gap: 6px; align-items: center; }
.pick-name { font: 11px/1.2 var(--mono); text-transform: uppercase; letter-spacing: .08em; color: var(--muted); }
.pick-opts { display: grid; grid-template-columns: repeat(auto-fit, minmax(34px, 1fr)); gap: 3px; }
.seg { min-height: 34px; padding: 5px 2px; text-transform: none; }
.seg[data-now="true"] { border-color: var(--ink); border-style: dashed; }
.seg[aria-pressed="true"] { background: var(--accent); color: var(--accent-ink); border-color: var(--accent); border-style: solid; }
textarea { font: 15px/1.35 var(--body); color: var(--ink); background: var(--panel); border: 1.5px solid var(--rule); padding: 7px 8px; width: 100%; min-height: 38px; resize: vertical; box-sizing: border-box; }
.empty-note { padding-block: 28px; color: var(--muted); }
@media (max-width: 760px) {
  .item { grid-template-columns: minmax(0, 1fr); }
  .count { margin-left: 0; }
  .ex { grid-template-columns: minmax(0, 1fr); }
  .ex .to { display: none; }
  .ex .after { border-top: 1px dashed var(--rule); padding-top: 4px; }
}
@media (max-width: 420px) { .spends { grid-template-columns: repeat(3, minmax(0, 1fr)); } }
@media (prefers-reduced-motion: no-preference) { .mark, .chip, .tab, .seg { transition: background-color .12s, color .12s; } }
</style>
<div class="wrap">
  <h1>Tide and Bench Marks</h1>
  <p class="lede">What waits on your marks from the formation pass: the Meadow&rsquo;s packs for the graded tide, the tide&rsquo;s numbers, and the tier-one bench. Tap a mark on each row. Change and Ask want a note; Change on a pack also opens its rating, pace and gate to pick. Marks save as you go and Claude reads them back.</p>
  <p class="meta">__META__</p>
  <div class="tools">
    <div class="filters" id="filters" role="group" aria-label="Show"></div>
    <button class="copy" type="button" id="copy">Copy for chat</button>
    <div class="count" id="count"></div>
    <textarea class="clip" id="clip" rows="4" readonly hidden aria-label="Your marks as text"></textarea>
  </div>
  <div class="strip">
    <div class="tabs" id="tabs" role="tablist" aria-label="Tables"></div>
    <div class="state" id="state" role="status">Loading the marks.</div>
  </div>
  <div id="list"></div>
</div>
<script>
const SECTIONS = __SECTIONS__;
const ITEMS = __ITEMS__;
const PICKS = {rating: ["1", "2", "3"], pace: ["1", "2", "3", "4"], from: ["C1", "C2", "C3", "C4", "C5", "C6"]};
const PICK_NAMES = {rating: "Rating", pace: "Pace", from: "From"};
const FILTERS = [["all", "All"], ["none", "Unmarked"], ["marked", "Marked"], ["noted", "Noted"]];
const OPENS = ["change", "place"];
let marks = {};          // id -> {mark, note, rating, pace, from}
let db = null, local = false, readOnly = false, filter = "all", tab = SECTIONS[0].id, sure = "";
const queues = {}, timers = {};
const $ = id => document.getElementById(id);
function el(tag, attrs, kids) {
  const n = document.createElement(tag);
  for (const k in attrs || {}) { if (k === "text") n.textContent = attrs[k]; else if (k === "html") n.innerHTML = attrs[k]; else n.setAttribute(k, attrs[k]); }
  for (const c of kids || []) n.appendChild(c);
  return n;
}
function said(text, kind) { const s = $("state"); s.textContent = text; s.dataset.kind = kind || ""; }
function of(id) { return marks[id] || {mark: "", note: "", rating: "", pace: "", from: ""}; }
function blank(m) { return !m.mark && !m.note; }
function safe(s) { return s.replace(/[^a-z0-9]+/gi, "-"); }
function changes(m) { return ["rating", "pace", "from"].filter(k => m[k]).map(k => PICK_NAMES[k].toLowerCase() + " " + m[k]).join(", "); }
function markText(it, m) { const found = it.marks.find(x => x[0] === m.mark); return found ? found[1] : ""; }
function shows(it) {
  if (it.sec !== tab) return false;
  const m = of(it.id);
  if (filter === "none") return blank(m);
  if (filter === "marked") return !!m.mark;
  if (filter === "noted") return !!m.note;
  return true;
}
function card(it) {
  const words = el("div", {class: "words"}, [el("h4", {class: "title", text: it.title})]);
  if (it.html) words.appendChild(el("div", {class: "body words", html: it.html}));
  if (it.ids) words.appendChild(el("div", {class: "ids", text: it.ids.join(" \u00b7 ")}));
  const bar = el("div", {class: "marks", role: "group", "aria-label": "Mark " + it.title});
  for (const [key, text, style] of it.marks) {
    const b = el("button", {class: "mark", type: "button", "data-style": style, "aria-pressed": "false", id: "m-" + it.id + "-" + safe(key)}, [el("span", {text: text})]);
    if (it.now === key) b.appendChild(el("span", {class: "now", text: "now"}));
    b.addEventListener("click", () => {
      if (readOnly) return;
      const cur = of(it.id), mark = cur.mark === key ? "" : key, open = OPENS.includes(mark);
      put(it, {mark: mark, note: cur.note, rating: open ? cur.rating : "", pace: open ? cur.pace : "", from: open ? cur.from : ""});
    });
    bar.appendChild(b);
  }
  const act = el("div", {class: "act"}, [bar]);
  if (it.picks) {
    const pk = el("div", {class: "pickers", id: "p-" + it.id, hidden: ""});
    pk.appendChild(el("p", {text: "Pick only what changes; a dashed edge is what it is now."}));
    for (const k of ["rating", "pace", "from"]) {
      const opts = el("div", {class: "pick-opts"});
      for (const v of PICKS[k]) {
        const b = el("button", {class: "seg", type: "button", "aria-pressed": "false", "data-now": String(it.picks[k] === v), id: "p-" + it.id + "-" + k + "-" + v, "aria-label": PICK_NAMES[k] + " " + v}, [document.createTextNode(v)]);
        b.addEventListener("click", () => { if (readOnly) return; const cur = Object.assign({}, of(it.id)); cur[k] = cur[k] === v ? "" : v; put(it, cur); });
        opts.appendChild(b);
      }
      pk.appendChild(el("div", {class: "pick", role: "group", "aria-label": PICK_NAMES[k]}, [el("span", {class: "pick-name", text: PICK_NAMES[k]}), opts]));
    }
    act.appendChild(pk);
  }
  const note = el("textarea", {id: "n-" + it.id, rows: "1", placeholder: "Note", "aria-label": "Note on " + it.title});
  note.addEventListener("input", () => { clearTimeout(timers[it.id]); timers[it.id] = setTimeout(() => keep(it, note), 900); });
  note.addEventListener("blur", () => { clearTimeout(timers[it.id]); keep(it, note); });
  act.appendChild(note);
  return el("article", {class: "item", id: it.id, "data-mark": ""}, [words, act]);
}
function build() {
  const list = $("list"), tabs = $("tabs");
  for (const s of SECTIONS) {
    const t = el("button", {class: "tab", type: "button", role: "tab", id: "t-" + s.id, title: s.name, "aria-selected": "false", "aria-controls": "s-" + s.id}, [document.createTextNode(s.tab), el("span", {})]);
    t.addEventListener("click", () => { location.hash = s.id; });
    tabs.appendChild(t);
    const head = el("div", {class: "sechead"}, [el("h2", {text: s.name}), el("p", {class: "lede", html: s.lede})]);
    if (s.more) head.appendChild(el("details", {class: "more"}, [el("summary", {text: s.moreTitle}), el("div", {class: "more-body", html: s.more})]));
    const bulk = el("div", {class: "bulk", id: "b-" + s.id});
    head.appendChild(bulk);
    const sec = el("section", {id: "s-" + s.id, role: "tabpanel", "aria-labelledby": "t-" + s.id}, [head]);
    let box = null, name = null;
    for (const it of ITEMS.filter(x => x.sec === s.id)) {
      if (it.group !== name) {
        name = it.group;
        box = el("div", {class: "groupbox"}, [el("h3", {class: "group"}, [document.createTextNode(name), el("span", {class: "gcount"})])]);
        sec.appendChild(box);
      }
      box.appendChild(card(it));
    }
    list.appendChild(sec);
  }
  list.appendChild(el("div", {class: "empty-note", id: "empty", hidden: ""}, [document.createTextNode("Nothing in this table carries that yet.")]));
  const f = $("filters");
  for (const [id, text] of FILTERS) {
    const b = el("button", {class: "chip", type: "button", id: "f-" + id, "aria-pressed": String(id === filter)}, [document.createTextNode(text), el("span", {})]);
    b.addEventListener("click", () => { filter = id; try { localStorage.setItem("tidebench-filter", id); } catch (e) {} paint(); });
    f.appendChild(b);
  }
  $("copy").addEventListener("click", copy);
}
function keep(it, note) { if (readOnly) return; const cur = of(it.id); const text = note.value.trim(); if (text !== cur.note) put(it, Object.assign({}, cur, {note: text})); }
function agreeable(s) { return ITEMS.filter(it => it.sec === s && it.marks.some(x => x[0] === "agree") && blank(of(it.id))); }
function paintBulk(s) {
  const box = $("b-" + s.id), left = agreeable(s.id);
  box.textContent = "";
  if (readOnly || !left.length) return;
  if (sure === s.id) {
    box.appendChild(el("span", {class: "ask-sure", text: "Agree to the " + left.length + " still unmarked?"}));
    const yes = el("button", {class: "copy", type: "button", id: "b-" + s.id + "-yes"}, [document.createTextNode("Yes, agree")]);
    yes.addEventListener("click", () => { sure = ""; for (const it of left) put(it, {mark: "agree", note: "", rating: "", pace: "", from: ""}); paint(); });
    const no = el("button", {class: "chip", type: "button", id: "b-" + s.id + "-no"}, [document.createTextNode("Not yet")]);
    no.addEventListener("click", () => { sure = ""; paint(); });
    box.appendChild(yes); box.appendChild(no);
    return;
  }
  const go = el("button", {class: "chip", type: "button", id: "b-" + s.id + "-go"}, [document.createTextNode("Agree to the rest"), el("span", {text: String(left.length)})]);
  go.addEventListener("click", () => { sure = s.id; paint(); });
  box.appendChild(go);
}
function paint() {
  let shown = 0;
  const per = {};
  for (const s of SECTIONS) per[s.id] = {all: 0, none: 0, marked: 0, noted: 0};
  for (const it of ITEMS) {
    const m = of(it.id), row = $(it.id), t = per[it.sec];
    row.dataset.mark = m.mark;
    for (const [key] of it.marks) {
      const b = $("m-" + it.id + "-" + safe(key));
      b.setAttribute("aria-pressed", String(m.mark === key));
      b.disabled = readOnly;
    }
    if (it.picks) {
      $("p-" + it.id).hidden = !OPENS.includes(m.mark);
      for (const k of ["rating", "pace", "from"]) for (const v of PICKS[k]) {
        const b = $("p-" + it.id + "-" + k + "-" + v);
        b.setAttribute("aria-pressed", String(m[k] === v));
        b.disabled = readOnly;
      }
    }
    const note = $("n-" + it.id);
    note.readOnly = readOnly;
    if (document.activeElement !== note && note.value.trim() !== m.note) note.value = m.note;
    t.all++;
    if (blank(m)) t.none++;
    if (m.mark) t.marked++;
    if (m.note) t.noted++;
    const on = shows(it);
    row.hidden = !on;
    if (on) shown++;
  }
  for (const s of SECTIONS) {
    const sec = $("s-" + s.id), cur = s.id === tab;
    sec.hidden = !cur;
    const t = $("t-" + s.id);
    t.setAttribute("aria-selected", String(cur));
    t.querySelector("span").textContent = (per[s.id].all - per[s.id].none) + "/" + per[s.id].all;
    for (const box of sec.querySelectorAll(".groupbox")) {
      const rows = [...box.querySelectorAll(".item")], live = rows.filter(x => !x.hidden).length;
      box.hidden = live === 0;
      box.querySelector(".gcount").textContent = live === rows.length ? rows.length + (rows.length === 1 ? " row" : " rows") : live + " of " + rows.length;
    }
    paintBulk(s);
  }
  const here = per[tab];
  for (const [id] of FILTERS) { const b = $("f-" + id); b.setAttribute("aria-pressed", String(id === filter)); b.querySelector("span").textContent = here[id]; }
  $("empty").hidden = shown > 0;
  const total = ITEMS.length, done = ITEMS.filter(it => !blank(of(it.id))).length;
  $("count").textContent = "Marked " + done + " of " + total;
}
function summary() {
  const out = [];
  for (const s of SECTIONS) {
    const lines = [];
    for (const it of ITEMS.filter(x => x.sec === s.id)) {
      const m = of(it.id);
      if (blank(m)) continue;
      const c = changes(m);
      lines.push("- " + it.title + ": " + (markText(it, m) || "note") + (c ? " (" + c + ")" : "") + (m.note ? ": " + m.note : ""));
    }
    if (lines.length) out.push(s.name + "\n" + lines.join("\n"));
  }
  return out.length ? out.join("\n\n") : "No marks yet.";
}
function copy() {
  const text = summary(), clip = $("clip");
  const fallback = () => { clip.hidden = false; clip.value = text; clip.focus(); clip.select(); said("Select the text below and copy it.", "warn"); };
  try {
    navigator.clipboard.writeText(text).then(() => { clip.hidden = true; said("Copied your marks as text, ready to paste in chat."); }, fallback);
  } catch (e) { fallback(); }
}
function put(it, next) {
  next = {mark: next.mark || "", note: next.note || "", rating: next.rating || "", pace: next.pace || "", from: next.from || ""};
  marks[it.id] = next;
  paint();
  if (local || !db) {
    try { localStorage.setItem("tidebench-marks", JSON.stringify(marks)); } catch (e) {}
    return;
  }
  said("Saving.");
  const ref = db.doc("marks/" + it.id);
  const sec = SECTIONS.find(s => s.id === it.sec);
  const body = {title: it.title, group: sec ? sec.name : it.sec, mark: next.mark, note: next.note, at: new Date().toISOString()};
  for (const k of ["rating", "pace", "from"]) if (next[k]) body[k] = next[k];
  const write = () => (blank(next) && !changes(next) ? ref.delete() : ref.set(body));
  const again = e => (e && e.code === "unavailable" ? new Promise(r => setTimeout(r, 400 + Math.random() * 800)).then(write) : Promise.reject(e));
  queues[it.id] = (queues[it.id] || Promise.resolve()).then(() => write().catch(again)).then(
    () => said("Saved."),
    e => {
      if (e && (e.code === "invalid_argument" || e.code === "transform_error")) { readOnly = true; paint(); said("This view reads only, so marks can't be saved here.", "warn"); }
      else if (e && e.code === "quota_exceeded") said("The page's store is full, so this mark did not save.", "warn");
      else said("A mark did not save. Tap it again in a moment.", "warn");
    });
}
function route() {
  const h = (location.hash || "").slice(1);
  const sec = SECTIONS.find(s => s.id === h);
  const item = ITEMS.find(it => it.id === h);
  if (sec) tab = sec.id;
  else if (item) tab = item.sec;
  sure = "";
  paint();
  if (item) { const row = $(item.id); if (row && !row.hidden) row.scrollIntoView({block: "start"}); }
}
function start() {
  try { const f = localStorage.getItem("tidebench-filter"); if (FILTERS.some(x => x[0] === f)) filter = f; } catch (e) {}
  build();
  route();
  window.addEventListener("hashchange", route);
  const use = window.claude && window.claude.use ? window.claude.use.bind(window.claude) : null;
  const offline = () => {
    local = true;
    try { marks = JSON.parse(localStorage.getItem("tidebench-marks") || "{}") || {}; } catch (e) { marks = {}; }
    said("Marks are kept on this device only: this view can't reach the page's store.", "warn");
    paint();
  };
  if (!use) return offline();
  use("user").then(u => {
    if (!u) return;
    u.can("data.write").then(ok => { if (ok === false) { readOnly = true; paint(); said("This view reads only, so marks can't be saved here."); } }, () => {});
  }, () => {});
  use("db").then(got => {
    if (!got) return offline();
    db = got;
    const slow = setTimeout(() => said("The marks can't be reached yet. Still trying.", "warn"), 10000);
    db.collection("marks").onSnapshot(snap => {
      const next = {};
      for (const d of snap.docs) {
        const b = d.data() || {};
        next[d.id] = {mark: String(b.mark || ""), note: String(b.note || ""), rating: String(b.rating || ""), pace: String(b.pace || ""), from: String(b.from || "")};
      }
      marks = next;
      if (!snap.metadata.fromCache) {
        clearTimeout(slow);
        if (!readOnly && $("state").textContent !== "Saving.") said(snap.size ? "Saved." : "No marks yet. Tap one to begin.");
      }
      paint();
    }, () => { clearTimeout(slow); said("The marks can't be reached in this view.", "warn"); });
  }, offline);
}
start();
</script>
"""


def main() -> None:
    tide = open(TIDE, encoding="utf-8").read().splitlines()
    numbers = open(NUMBERS, encoding="utf-8").read().splitlines()
    foes = {e["id"]: e for e in json.load(open(FOES, encoding="utf-8"))["entries"]}
    domain = next(e for e in json.load(open(FACTIONS, encoding="utf-8"))["entries"] if e["id"] == DOMAIN)

    bs2, bs3 = blocks(section(tide, 2, TIDE)), blocks(section(tide, 3, TIDE))
    open5 = next(t for k, t in blocks(section(tide, 5, TIDE)) if k == "ul")[1]
    bs6 = blocks(section(numbers, 6, NUMBERS))

    open5 = re.sub(r"^\*\*.+?\*\*\s*(\(section \d+\))?:?\s*", "", open5)
    items = pack_items(bs3, open5[:1].upper() + open5[1:], domain["compositions"], foes) \
        + tide_items(bs2) + bench_items(bs6)
    for it in items:
        it["title"] = curl(it["title"])
    ids = [i["id"] for i in items]
    if len(ids) != len(set(ids)):
        raise SystemExit("two items share an id: %s" % sorted({i for i in ids if ids.count(i) > 1}))

    five = next(t for k, t in bs6 if k == "ul")
    more6 = "".join([
        "<p>%s</p>" % inline(to_him(para(bs6, "Five things keep it small"))),
        "<ul>%s</ul>" % "".join("<li>%s</li>" % inline(to_him(t)) for t in five),
        "<p>%s</p>" % inline(to_him(para(bs6, "**The ladder the basics set.**"))),
        "<p>%s</p>" % inline(to_him(para(bs6, "After it three finds"))),
        "<p>%s</p>" % inline(to_him(para(bs6, "Two bench finds a die"))),
    ])
    sections = [
        {"id": "packs", "name": "The Meadow\u2019s packs", "tab": "Packs",
         "lede": inline(to_him(next(t for k, t in bs3 if k == "p")))
                 + " " + inline(to_him(para(bs3, "A pack whose rating falls"))),
         "more": "", "moreTitle": ""},
        {"id": "tide", "name": "The tide\u2019s numbers", "tab": "Tide",
         "lede": inline(to_him(next(t for k, t in bs2 if k == "p")))
                 + " Your dials are picks, the one in play marked now; the session\u2019s numbers take Agree or Change.",
         "more": "", "moreTitle": ""},
        {"id": "bench", "name": "The tier-one bench", "tab": "Bench",
         "lede": inline(to_him(next(t for k, t in bs6 if k == "p"))),
         "more": more6, "moreTitle": "How the bench is priced"},
    ]
    packs = sum(1 for i in items if i["id"].startswith("pack-"))
    meta = ("%d rows \u00b7 %d packs, %d of the tide\u2019s numbers, %d finds \u00b7 from docs/briefs/graded_tide.md (sections 2 and 3), "
            "docs/briefs/numbers_pass.md (section 6) and content"
            % (len(items), packs, sum(1 for i in items if i["sec"] == "tide"), sum(1 for i in items if i["id"].startswith("bench-") and i["id"] != "bench-equipment")))
    def js(v):
        return json.dumps(v, ensure_ascii=False).replace("<", "\\u003c")
    page = PAGE.replace("__META__", html.escape(meta)).replace("__SECTIONS__", js(sections)).replace("__ITEMS__", js(items))
    sys.stdout.write(page)


if __name__ == "__main__":
    main()
