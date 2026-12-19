#!/usr/bin/env python3
"""The tier-one bench as a page Ryan marks on (14 December: "Make me an artifact so it's cleaner
to evaluate", of docs/tier_one_bench_proposal.md).

Reads the proposal and nothing else: its components a card each by family, each pair of twins
side by side; the five from tier two; today's finds that leave the tier; the modules; the stock
dice, a card a Frame; the frame's leans and the map's holes; Claude's lean on a piece or a module on its card, and the chassis's own
piece a row names under Beside. A tally counts what stays at tier one by maker as he marks, and the
builder fails when the tables and the proposal's own counts part. Prints the page. The marks
live in the page's database, collection `marks`, a document an item keyed by its id
(`c-ion-carbine`, `t2-flak-cannon`, `f-arc-fault-cannon`, `m-reactive-plates`, `d-cassowary`,
`hole-strikes-carry-no-mark`): `title`, `group`, `mark`, `note` and `at`. A session reads them
back with the artifacts server's db_list before it folds them into the proposal and content.

    python3 tools/pages/tier_one_bench_page.py > build/tier_one_bench.html

The page's link is in docs/status.md, Pages. Publish it, then declare capabilities
{"db": {}, "user": {}}. An item's id is its name as a slug, so a piece renamed in the proposal
loses its mark's key: move the document with it.
"""

import html
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROPOSAL = os.path.join(ROOT, "docs", "tier_one_bench_proposal.md")

KEEP = ["keep", "Keep", "solid"]
AGREE = ["agree", "Agree", "solid"]
CHANGE = ["change", "Change", "dashed"]
CUT = ["cut", "Cut", "dashed"]
ASK = ["ask", "Ask", "dotted"]
OVERRULE = ["overrule", "Overrule", "dashed"]


def slug(s: str, words: int = 0) -> str:
    s = re.sub(r"['\u2019]", "", s.lower())
    s = re.sub(r"[^a-z0-9]+", "-", s).strip("-")
    s = re.sub(r"^(the|a|an)-", "", s)
    return "-".join(s.split("-")[:words]) if words else s


def section(lines: list, head: str) -> list:
    """The lines under the first `## ` heading that opens with `head`, the heading left out."""
    start = next((i for i, l in enumerate(lines) if l.startswith("## " + head)), None)
    if start is None:
        raise SystemExit("no section %r in the proposal" % head)
    end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith("## ")), len(lines))
    return lines[start + 1:end]


def blocks(lines: list) -> list:
    """Lines as blocks: ("p", text), ("ul", [items]) or ("table", [rows])."""
    out, i = [], 0
    while i < len(lines):
        line = lines[i]
        if not line.strip() or line.startswith("# "):
            i += 1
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
            while i < len(lines) and lines[i].strip() and not re.match(r"(- |\d+\. |\|)", lines[i]):
                text.append(lines[i].strip())
                i += 1
            out.append(("p", " ".join(text)))
    return out


def para(bs: list, start: str) -> str:
    found = next((t for k, t in bs if k == "p" and t.startswith(start)), None)
    if found is None:
        raise SystemExit("no paragraph opening %r" % start)
    return found


def tables(bs: list, head: str) -> list:
    """Every table whose first header cell is `head`, each as dicts keyed by its header."""
    return [[dict(zip(t[0], r)) for r in t[1:]] for k, t in bs if k == "table" and t[0][0] == head]


# The proposal speaks of Ryan in the third person; the page speaks to him.
def to_him(text: str) -> str:
    text = re.sub(r"\bRyan's\b", "Your", text)
    text = re.sub(r"\b([Hh])is(?=[,.:;]|$)", lambda m: ("Y" if m.group(1) == "H" else "y") + "ours", text)
    text = re.sub(r"\b[Hh]is to\b", lambda m: ("Yours" if m.group(0)[0] == "H" else "yours") + " to", text)
    text = re.sub(r"\bis his\b", "is yours", text)
    text = re.sub(r"\bHis\b", "Your", text)
    text = re.sub(r"\bhis\b", "your", text)
    text = re.sub(r"\bhim\b", "you", text)
    text = re.sub(r"\bHe\b", "You", text)
    return re.sub(r"\bhe\b", "you", text)


def inline(t: str) -> str:
    """One line of the proposal's markdown as HTML: bold, italics, code, and its quotes curled
    outside code."""
    out = []
    for part in re.split(r"(`[^`]+`)", to_him(t)):
        if len(part) > 1 and part[0] == part[-1] == "`":
            out.append("<code>%s</code>" % html.escape(part[1:-1], quote=False))
            continue
        s = html.escape(part, quote=False)
        s = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", s)
        s = re.sub(r"(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])", r"<em>\1</em>", s)
        s = re.sub(r'(^|[\s(\[>/])"', "\\1\u201c", s)
        out.append(s.replace('"', "\u201d").replace("'", "\u2019"))
    return "".join(out)


def plain(t: str) -> str:
    """A title as text: no markup, its quotes curled as inline() curls them."""
    t = re.sub(r"\*\*|`", "", to_him(t))
    t = re.sub(r'(^|[\s(\[/])"', "\\1\u201c", t)
    return t.replace('"', "\u201d").replace("'", "\u2019")


def cap(t: str) -> str:
    return t[:1].upper() + t[1:]


def facts(pairs: list) -> str:
    return '<dl class="facts">%s</dl>' % "".join(
        "<div><dt>%s</dt><dd>%s</dd></div>" % (html.escape(k), v) for k, v in pairs if v)


def lines_html(pairs: list) -> str:
    return "".join('<p class="line"><b>%s</b>%s</p>' % (html.escape(k), inline(v)) for k, v in pairs if v)


def gauge(heat: str, room: int) -> str:
    """The heat as cells of a tier-one gauge, a gap at its half, so a piece that fits twice shows."""
    m = re.match(r"\d+", heat)
    if not m:
        return inline(heat)
    n = int(m.group())
    cells = "".join('<i class="%s%s"></i>' % ("on" if k < n else "", " half" if k == room // 2 else "")
                    for k in range(room))
    return '<span class="heat"><span class="gauge" aria-hidden="true">%s</span>%s</span>' % (cells, inline(heat))


def split_title(item: str) -> tuple:
    """A bold-led bullet as a title and a body: the bold sentence, else the first clause."""
    m = re.match(r"\*\*(.+?)\*\*(.*)$", item)
    if m and m.group(1).endswith("."):
        return m.group(1)[:-1], m.group(2).strip()
    whole = item.replace("**", "")
    m = re.match(r"(.+?)(?:\. |; |: )(.+)$", whole)
    if m:
        return m.group(1), cap(m.group(2))
    return whole.rstrip("."), ""


def component_items(bs: list, room: int) -> list:
    items, family = [], None
    for kind, t in bs:
        if kind == "p" and re.fullmatch(r"\*\*(.+)\*\*", t):
            family = t.strip("*")
        elif kind == "table":
            for row in [dict(zip(t[0], r)) for r in t[1:]]:
                name, _, tag = row["Piece"].partition(", ")
                spec = [("Maker", inline(row["Maker"])), ("Shape", inline(row["Shape"])),
                        ("Heat", gauge(row["Heat"], room)),
                        ("Mark", inline(row.get("Mark", ""))), ("Cost", inline(row.get("Cost", "")))]
                items.append({"id": "c-" + slug(name), "sec": "components", "group": family, "name": name,
                              "title": plain(name), "tag": plain(tag), "kind": "comp", "maker": row["Maker"],
                              "spec": facts(spec), "lines": lines_html([("For", row["For"]), ("The trade", row["The trade"]), ("Beside", row.get("Beside", ""))]),
                              "marks": [KEEP, CHANGE, CUT, ASK]})
    return items


def tier_two_items(rows: list, room: int) -> list:
    items = []
    for row in rows:
        built = row["As built"]
        heat = re.search(r"(\d+) heat", built)
        items.append({"id": "t2-" + slug(row["Piece"]), "sec": "components", "group": "From tier two, by your frame",
                      "name": row["Piece"], "title": plain(row["Piece"]), "tag": "from tier two", "kind": "t2",
                      "maker": built.split(",")[0].strip(),
                      "spec": facts([("As built", inline(built)), ("Heat", gauge(heat.group(1), room) if heat else "")]),
                      "lines": lines_html([("At tier one", row["What it is at tier one"])]),
                      "marks": [["down", "Down to one", "solid"], ["stays", "Stays at two", "dashed"], ASK]})
    return items


def finds(rows: list, by_name: dict) -> list:
    """Today's finds: a row of pieces on the bench rides their cards; the rest are items, settled
    (no marks) where it is untouched or its reason is his call."""
    items = []
    for row in rows:
        names = [n.strip() for n in row["Find"].split(",")]
        if all(n in by_name for n in names):
            for n in names:
                by_name[n]["was"] = lines_html([("As built", row["As built"]), ("Here", row["Here"]), ("Why", row["Why"])])
            continue
        settled = row["Here"] == "untouched" or row["Why"].startswith("his")
        marks = [] if settled else (
            [["up", "Up, hot", "solid"], CUT, CHANGE, ASK] if row["Here"].endswith("or cut") else [AGREE, CHANGE, ASK])
        items.append({"id": "f-" + slug(names[0]), "sec": "finds",
                      "group": "Already settled" if settled else "Leaving tier one", "name": row["Find"],
                      "title": plain(row["Find"]), "tag": "", "kind": "find",
                      "spec": "", "lines": lines_html([("As built", row["As built"]), ("Here", row["Here"]), ("Why", row["Why"])]),
                      "marks": marks})
    items.sort(key=lambda it: it["group"] == "Already settled")
    return items


def module_items(rows: list, tail: str) -> tuple:
    items = []
    for row in rows:
        name, _, tag = row["Module"].partition(", ")
        rule = '<p class="rule">%s</p>' % inline(row["Rule"]) if row["Rule"] else ""
        items.append({"id": "m-" + slug(name), "sec": "modules", "group": row["Maker"], "name": name,
                      "title": plain(name), "tag": plain(tag), "kind": "mod", "maker": row["Maker"],
                      "spec": facts([("Stats", inline(row["Stats"]))]) + rule,
                      "lines": lines_html([("For", row["For"])]), "marks": [KEEP, CHANGE, CUT, ASK]})
    said = re.split(r"(?<=\.)\s+(?=[A-Z])", tail)
    up = next((s for s in said if s.startswith("The Susceptibility Tensor")), None)
    aside = next((s for s in said if s.startswith("Set aside: ")), None)
    if not up or not aside:
        raise SystemExit("the modules' closing paragraph no longer names the Tensor and what was set aside")
    m = re.match(r"The (Susceptibility Tensor) \((.+?), (.+?), (.+?)\) (.+)$", up)
    items.append({"id": "m-" + slug(m.group(1)), "sec": "modules", "group": "Going up", "name": m.group(1),
                  "title": m.group(1), "tag": "as built", "kind": "tensor", "maker": m.group(2),
                  "spec": facts([("Maker", inline(m.group(2))), ("Stats", inline(m.group(3)))])
                          + '<p class="rule">%s</p>' % inline(cap(m.group(4)) + "."),
                  "lines": "<p>%s</p>" % inline(cap(m.group(5))),
                  "marks": [["up", "Up to two", "solid"], ["stays", "Stays at one", "dashed"], ASK]})
    for piece in re.split(r"(?<=\)),\s+", aside[len("Set aside: "):].rstrip(".")):
        items.append({"id": "aside-" + slug(piece, 6), "sec": "modules", "group": "Set aside", "name": piece,
                      "title": plain(cap(piece)), "tag": "", "kind": "rule", "spec": "", "lines": "",
                      "marks": [AGREE, OVERRULE, ASK]})
    return items, " ".join(s for s in said if s not in (up, aside))


def dice_items(rows: list) -> list:
    """The stock dice: a card a Frame, the re-dealt ones first."""
    items = []
    for row in rows:
        same = row["Proposed"] == "no change"
        spec = [("Maker", inline(row["Maker"])), ("Heat maximum", inline(row["Heat maximum"])),
                ("Today", inline(row["Today"]))]
        if not same:
            spec.append(("Proposed", inline(row["Proposed"])))
        items.append({"id": "d-" + slug(row["Frame"]), "sec": "dice", "group": "As dealt" if same else "Re-dealt",
                      "name": row["Frame"], "title": plain(row["Frame"]), "tag": plain(row["Kind"]), "kind": "rule",
                      "spec": facts(spec), "lines": lines_html([("Why", cap(row["Why"]) + ".")]),
                      "marks": [KEEP if same else AGREE, CHANGE, ASK]})
    items.sort(key=lambda it: it["group"] == "As dealt")
    return items


def frame_items(leans: list, holes: list, names: str) -> list:
    items = []
    for group, prefix, bullets, marks in (("How the bench reads it", "lean-", leans, [AGREE, CHANGE, ASK]),
                                          ("The holes", "hole-", holes, [AGREE, OVERRULE, ASK])):
        for b in bullets:
            title, body = split_title(b)
            items.append({"id": prefix + slug(title, 6), "sec": "frame", "group": group, "name": title,
                          "title": plain(title), "tag": "", "kind": "rule", "spec": "",
                          "lines": "<p>%s</p>" % inline(body) if body else "", "marks": marks})
    title, body = split_title(names)
    items.append({"id": "names", "sec": "frame", "group": "The names", "name": title, "title": plain(cap(title)),
                  "tag": "", "kind": "rule", "spec": "", "lines": "<p>%s</p>" % inline(body),
                  "marks": [["fine", "Fine for now", "solid"], CHANGE, ASK]})
    return items


def map_html(rows: list) -> str:
    head = list(rows[0].keys())
    body = "".join("<tr>%s</tr>" % "".join('<td data-l="%s">%s</td>' % (html.escape(h), inline(r[h])) for h in head)
                   for r in rows)
    return ('<div class="scroll"><table class="map stack"><thead><tr>%s</tr></thead><tbody>%s</tbody></table></div>'
            % ("".join("<th>%s</th>" % html.escape(h) for h in head), body))


def tiers_html(quotes: list) -> str:
    out = []
    for q in quotes:
        m = re.fullmatch(r'"Tier (\d): (.+)"', q)
        if not m:
            raise SystemExit("a tier's quote no longer reads \"Tier N: ...\": %r" % q)
        out.append('<div class="tier%s"><h3>Tier %s</h3><p>%s</p></div>'
                   % (" here" if m.group(1) == "1" else "", m.group(1), inline('"%s"' % m.group(2))))
    return '<div class="tiers">%s</div>' % "".join(out)


def main() -> None:
    lines = open(PROPOSAL, encoding="utf-8").read().splitlines()
    top = blocks(lines[:next(i for i, l in enumerate(lines) if l.startswith("## "))])
    frame, mapb = blocks(section(lines, "The frame")), blocks(section(lines, "The map"))
    comps, up = blocks(section(lines, "The components")), blocks(section(lines, "From tier two"))
    found, mods = blocks(section(lines, "Today's tier-one finds")), blocks(section(lines, "The modules"))
    count, open_ = blocks(section(lines, "Counts")), blocks(section(lines, "Open, his"))
    over = blocks(section(lines, "Claude's leans"))
    deal = blocks(section(lines, "The stock dice"))

    room = int(re.search(r"tier-one maximum of (\d+)", para(frame, "How the bench") + " ".join(
        i for k, t in frame if k == "ul" for i in t)).group(1))
    drafted = component_items(comps, room)
    five = tier_two_items(tables(up, "Piece")[0], room)
    by_name = {it["name"]: it for it in drafted + five}
    leaving = finds(tables(found, "Find")[0], by_name)
    modules, engine = module_items(tables(mods, "Module")[0], next(t for k, t in mods if k == "p" and t.startswith("Of the")))
    uls = [t for k, t in frame if k == "ul"]
    opens = next(t for k, t in open_ if k == "ul")
    names = next(o for o in opens if o.startswith("The names"))
    then = next(o for o in opens if o.startswith("Then "))
    dice = dice_items(tables(deal, "Frame")[0])
    rules = frame_items(uls[1], next(t for k, t in mapb if k == "ul"), names)

    # The twins, from the counts: each pair's second card after its first, in the first's family.
    said = para(count, "Components:")
    pairs = [p.split(" and the ") for p in re.split(r",\s+(?=the )", re.search(r"one of each to cut: (.+?)\. ", said).group(1))]
    pairs = [[a.removeprefix("the "), b] for a, b in pairs]
    comp_items = drafted + five
    for n, (a, b) in enumerate(pairs):
        if a not in by_name or b not in by_name:
            raise SystemExit("a pair names a piece the tables lack: %s and %s" % (a, b))
        first, second = by_name[a], by_name[b]
        comp_items.remove(second)
        comp_items.insert(comp_items.index(first) + 1, second)
        second["group"] = first["group"]
        first["pair"] = second["pair"] = n

    # The tables against the proposal's own counts, so the tally never disagrees with it.
    c = said
    m = re.search(r"Components: (\d+) drafted, (\d+) with the five.*?: (.+?)\. Without them: (.+?)\.", c)
    makers = [re.match(r"(.+) (\d+)$", x.strip()).groups() for x in m.group(3).split(",")]
    without = [int(x) for x in re.findall(r"\d+", m.group(4))]
    order = [k for k, _ in makers]
    got_with = [sum(1 for it in drafted + five if it["maker"] == k) for k in order]
    got_without = [sum(1 for it in drafted if it["maker"] == k) for k in order]
    if (len(drafted), len(drafted) + len(five)) != (int(m.group(1)), int(m.group(2))) \
            or got_with != [int(v) for _, v in makers] or got_without != without:
        raise SystemExit("the tables give %d and %d, by maker %s and %s, where the counts read %s"
                         % (len(drafted), len(drafted) + len(five), got_with, got_without, c))

    # Claude's leans on the overlaps, each on its piece's card; never a mark.
    named = dict(by_name, **{it["name"]: it for it in leaving + modules if it.get("name")})
    for row in tables(over, "Piece")[0]:
        if row["Piece"] not in named:
            raise SystemExit("a lean names a piece the bench lacks: %s" % row["Piece"])
        named[row["Piece"]]["lean"] = lines_html([("Claude’s lean", cap(row["Lean"]) + ". " + cap(row["Why"]) + ".")])

    items = comp_items + modules + dice + leaving + rules
    ids = [i["id"] for i in items]
    if len(ids) != len(set(ids)):
        raise SystemExit("two items share an id: %s" % sorted({i for i in ids if ids.count(i) > 1}))
    for it in items:
        it.pop("name", None)

    intros = {
        "components|From tier two, by your frame": "<p>%s</p>" % inline(next(t for k, t in up if k == "p")),
        "frame|How the bench reads it": "<p>%s</p>" % inline(para(frame, "How the bench reads it")),
        "frame|The holes": map_html(tables(mapb, "Mark")[0]) + "<p>%s</p>" % inline(para(mapb, "The holes")),
    }
    sections = [
        {"id": "components", "name": "The components", "tab": "Components", "bulk": KEEP,
         "lede": "<p>%s</p><p>%s</p>%s" % (inline(para(comps, "Every mark feeds")), inline(para(comps, "Every component here")),
                                           '<div class="lean">%s</div>' % "".join("<p>%s</p>" % inline(t) for k, t in over if k == "p"))},
        {"id": "modules", "name": "The modules", "tab": "Modules", "bulk": KEEP,
         "lede": "<p>%s</p><p>%s</p>" % (inline(para(mods, "A tier-one module")), inline(engine))},
        {"id": "dice", "name": "The stock dice", "tab": "Dice", "bulk": KEEP,
         "lede": "".join("<p>%s</p>" % inline(t) for k, t in deal if k == "p")},
        {"id": "finds", "name": "Today\u2019s tier-one finds", "tab": "Finds", "bulk": AGREE,
         "lede": "<p>The finds the bench reshapes or keeps as built ride their cards on the Components tab. These are the rest.</p>"},
        {"id": "frame", "name": "The frame", "tab": "Frame", "bulk": AGREE,
         "lede": "<p>%s</p>%s<p>%s</p>" % (inline(frame[0][1]), tiers_html(uls[0]), inline(para(frame, "Beside it")))},
    ]
    head = {"lede": inline(next(t for k, t in top if k == "p").split(" Nothing here is content")[0]),
            "content": inline("Nothing here is content" + next(t for k, t in top if k == "p").split("Nothing here is content")[1].split(" It takes")[0]),
            "open": [inline(o) for o in opens if o is not then], "then": inline(then)}
    page = (PAGE.replace("__LEDE__", head["lede"]).replace("__CONTENT__", head["content"])
            .replace("__OPEN__", "".join("<li>%s</li>" % o for o in head["open"]))
            .replace("__THEN__", head["then"]))
    for key, value in (("__SECTIONS__", sections), ("__ITEMS__", items), ("__INTROS__", intros),
                       ("__MAKERS__", order), ("__PAIRS__", len(pairs))):
        page = page.replace(key, json.dumps(value, ensure_ascii=False).replace("<", "\\u003c"))
    sys.stdout.write(page)


PAGE = r"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Tier-one bench</title>
<meta name="claude:search" content="A marking sheet for a tactical game's draft bench of tier-one components and modules. Each piece is a card with its maker, shape, heat on a small gauge, the mark it lays and its trade-off, with Keep, Change, Cut and Ask marks and a note. Twin pieces sit side by side to pick one, and a tally counts what stays by maker as you mark. Like a draft board or a review checklist.">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Barlow:ital,wght@0,400;0,500;0,600;1,400&family=Barlow+Semi+Condensed:wght@600&family=Share+Tech+Mono&display=swap">
<style>
/* layout: the open calls and the tally over a sticky strip (five tabs, the filters), then one
   ruled list a tab; a card's words on the left and its marks on the right on a desk, its marks
   under it on a phone. The look is the other marks pages', so his marking pages read as one set. */
:root {
  --ground: #f2f4f6; --panel: #ffffff; --ink: #18202a; --muted: #56626f; --rule: #cfd6dd;
  --accent: #1d5fc4; --accent-ink: #ffffff; --tint: #e3ecf9; --was: #6b4f2a;
  --body: "Barlow", "Segoe UI", system-ui, sans-serif;
  --head: "Barlow Semi Condensed", "Barlow", "Segoe UI", system-ui, sans-serif;
  --mono: "Share Tech Mono", ui-monospace, "SFMono-Regular", Menlo, Consolas, monospace;
  color-scheme: light;
}
@media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) {
  --ground: #11161c; --panel: #19212a; --ink: #e6ebf0; --muted: #9aa7b4; --rule: #33404d;
  --accent: #8ab8ff; --accent-ink: #0c1420; --tint: #1f2f45; --was: #d8b98c; color-scheme: dark } }
:root[data-theme="dark"] {
  --ground: #11161c; --panel: #19212a; --ink: #e6ebf0; --muted: #9aa7b4; --rule: #33404d;
  --accent: #8ab8ff; --accent-ink: #0c1420; --tint: #1f2f45; --was: #d8b98c; color-scheme: dark }
* { box-sizing: border-box; min-width: 0; }
html { scroll-padding-top: 110px; }
body { margin: 0; background: var(--ground); color: var(--ink); font: 400 16px/1.5 var(--body); overflow-x: clip; }
.wrap { max-width: 1120px; margin: 0 auto; padding-block: 20px 64px; padding-left: max(16px, env(safe-area-inset-left, 0px)); padding-right: max(16px, env(safe-area-inset-right, 0px)); display: flex; flex-direction: column; gap: 14px; }
h1 { font: 600 36px/1.05 var(--head); margin: 0; text-wrap: balance; }
.lede { margin: 0; max-width: 70ch; }
.lede p { margin: 0 0 8px; }
.calls { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); gap: 14px; align-items: start; }
.box { background: var(--panel); border: 1.5px solid var(--rule); padding: 12px 14px; }
.box h2 { font: 600 20px/1.2 var(--head); margin: 0 0 6px; }
.box ol { margin: 0; padding-left: 1.3em; display: flex; flex-direction: column; gap: 4px; }
.box p { margin: 8px 0 0; color: var(--muted); }
.makers { display: grid; grid-template-columns: repeat(auto-fit, minmax(88px, 1fr)); gap: 4px; }
.mk { border: 1.5px solid var(--rule); padding: 6px 8px; display: flex; flex-direction: column; }
.mk.all { border-color: var(--ink); border-width: 2px; }
.mk-name { font: 600 15px/1.2 var(--head); }
.mk-n { font: 600 34px/1.05 var(--head); font-variant-numeric: tabular-nums; }
.mk-sub { font: 13px/1.3 var(--mono); color: var(--muted); }
.twins { margin-top: 8px; font: 14px/1.4 var(--mono); }
.strip { position: sticky; top: 0; z-index: 5; background: var(--ground); padding-block: 8px 6px; display: flex; flex-direction: column; gap: 6px; border-bottom: 2px solid var(--ink); }
.tabs { display: flex; gap: 6px; overflow-x: auto; }
.tools { display: flex; flex-wrap: wrap; gap: 8px 12px; align-items: center; }
.filters { display: flex; flex-wrap: wrap; gap: 6px; }
.count { font: 14px var(--mono); color: var(--muted); margin-left: auto; font-variant-numeric: tabular-nums; }
.state { font: 13px/1.35 var(--mono); color: var(--muted); min-height: 1.35em; }
.state[data-kind="warn"] { color: var(--ink); font-weight: 600; }
button { font: inherit; color: inherit; }
.tab, .chip, .mark, .copy { font: 13px var(--mono); letter-spacing: .05em; text-transform: uppercase; background: var(--panel); border: 1.5px solid var(--rule); padding: 7px 10px; min-height: 44px; cursor: pointer; display: inline-flex; align-items: center; justify-content: center; gap: 6px; }
.tab { font: 600 17px/1.1 var(--head); text-transform: none; letter-spacing: .01em; border-width: 2px; padding: 8px 14px; flex: 0 0 auto; }
.tab span, .chip span { font: 13px var(--mono); color: var(--muted); }
.tab[aria-selected="true"], .chip[aria-pressed="true"] { background: var(--ink); color: var(--ground); border-color: var(--ink); }
.tab[aria-selected="true"] span, .chip[aria-pressed="true"] span { color: inherit; }
.copy { border-color: var(--ink); }
:is(.tab, .chip, .mark, .copy, textarea):focus-visible { outline: 3px solid var(--accent); outline-offset: 2px; }
.clip { width: 100%; font: 13px/1.4 var(--mono); }
.sechead { display: flex; flex-direction: column; gap: 10px; padding-top: 10px; }
.sechead h2 { font: 600 28px/1.1 var(--head); margin: 0; }
.sechead .lede p { max-width: 76ch; }
.tiers { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 8px; margin: 4px 0 10px; }
.tier { background: var(--panel); border: 1.5px solid var(--rule); padding: 10px 12px; }
.tier.here { border: 3px solid var(--accent); }
.tier h3 { font: 600 20px/1.1 var(--head); margin: 0 0 4px; }
.tier p { margin: 0; }
.bulk { display: flex; flex-wrap: wrap; gap: 6px; align-items: center; }
.bulk .sure { font: 14px var(--mono); }
h3.group { font: 600 21px/1.2 var(--head); margin: 22px 0 0; padding-bottom: 6px; border-bottom: 1.5px solid var(--ink); display: flex; flex-wrap: wrap; gap: 4px 12px; align-items: baseline; }
h3.group span { font: 13px var(--mono); color: var(--muted); }
.intro { padding-top: 8px; max-width: 76ch; }
.intro p { margin: 0 0 8px; }
.intro .scroll { margin-bottom: 10px; }
.pair { border-left: 4px double var(--ink); padding-left: 12px; margin-top: 12px; }
.pair-head { display: flex; flex-wrap: wrap; gap: 4px 12px; align-items: baseline; padding-top: 6px; font: 14px/1.4 var(--mono); color: var(--muted); }
.pair-head b { font: 600 16px/1.2 var(--head); color: var(--ink); }
.pair-head .st[data-kind="warn"] { color: var(--ink); font-weight: 600; text-decoration: underline dashed; text-underline-offset: 3px; }
.item { display: grid; grid-template-columns: minmax(0, 1fr) 296px; gap: 10px 28px; padding-block: 16px; border-bottom: 1px solid var(--rule); scroll-margin-top: 110px; }
.item[data-mark]:not([data-mark=""]) { background: linear-gradient(90deg, var(--tint), transparent 70%); }
.item[data-out="true"] .title span:first-child { text-decoration: line-through; text-decoration-thickness: 2px; }
.item.settled { grid-template-columns: minmax(0, 1fr); }
.words { display: flex; flex-direction: column; gap: 8px; }
.title { font: 600 21px/1.2 var(--head); margin: 0; display: flex; flex-wrap: wrap; gap: 2px 10px; align-items: baseline; }
.tag { font: 13px var(--mono); color: var(--was); border: 1px solid currentColor; padding: 0 6px; }
.words p { margin: 0; max-width: 70ch; }
code { font: 14px var(--mono); overflow-wrap: anywhere; }
.facts { margin: 0; display: flex; flex-wrap: wrap; gap: 6px 20px; }
.facts div { display: flex; flex-direction: column; }
.facts dt, .line b { font: 13px/1.4 var(--mono); text-transform: uppercase; letter-spacing: .06em; color: var(--muted); }
.facts dd { margin: 0; font-weight: 500; font-variant-numeric: tabular-nums; overflow-wrap: anywhere; }
.line b { display: block; font-weight: 400; }
.was { border-left: 3px solid var(--rule); padding-left: 10px; display: flex; flex-direction: column; gap: 4px; }
.was .line { color: var(--was); }
.was .line b { color: var(--muted); }
.lean { border: 1.5px dashed var(--accent); background: var(--panel); padding: 6px 10px; max-width: 76ch; }
.lean .line b { color: var(--accent); }
.lean > :last-child { margin-bottom: 0; }
.rule { font: 15px/1.4 var(--mono); border: 1.5px dashed var(--rule); background: var(--panel); padding: 6px 8px; width: fit-content; max-width: 100%; }
.heat { display: inline-flex; align-items: center; gap: 8px; }
.gauge { display: inline-flex; gap: 2px; }
.gauge i { width: 7px; height: 14px; border: 1.5px solid var(--ink); }
.gauge i.on { background: var(--ink); }
.gauge i.half { margin-left: 5px; }
.act { display: flex; flex-direction: column; gap: 8px; }
.marks { display: grid; grid-template-columns: repeat(auto-fit, minmax(64px, 1fr)); gap: 4px; }
.mark { padding: 7px 4px; text-align: center; }
.mark[data-style="dashed"] { border-style: dashed; }
.mark[data-style="dotted"] { border-style: dotted; }
.mark[aria-pressed="true"] { background: var(--accent); color: var(--accent-ink); border-color: var(--accent); border-style: solid; }
.mark:disabled { cursor: default; opacity: .6; }
textarea { font: 16px/1.35 var(--body); color: var(--ink); background: var(--panel); border: 1.5px solid var(--rule); padding: 8px; width: 100%; min-height: 44px; resize: vertical; }
.scroll { overflow-x: auto; }
table.map { border-collapse: collapse; width: 100%; background: var(--panel); font-size: 15px; }
.map th, .map td { text-align: left; vertical-align: top; padding: 6px 10px; border-bottom: 1px solid var(--rule); }
.map th { font: 13px var(--mono); text-transform: uppercase; letter-spacing: .06em; color: var(--muted); border-bottom: 1.5px solid var(--ink); }
.map td:first-child { font-weight: 600; }
.empty-note { padding-block: 28px; color: var(--muted); }
@media (max-width: 760px) {
  .item, .calls, .tiers { grid-template-columns: minmax(0, 1fr); }
  .count { margin-left: 0; }
  h1 { font-size: 32px; }
}
@media (max-width: 600px) {
  .stack thead { display: none; }
  .stack tr { display: grid; padding-block: 8px; border-bottom: 1px solid var(--rule); }
  .stack td { display: flow-root; border: 0; padding: 2px 10px 2px 8.4em; }
  .stack td::before { content: attr(data-l); float: left; width: 7.6em; margin-left: -8em; font: 13px/1.5 var(--mono); color: var(--muted); }
}
@media (prefers-reduced-motion: no-preference) { .mark, .chip, .tab { transition: background-color .12s, color .12s; } }
</style>
</head>
<body>
<div class="wrap">
  <h1>The tier-one bench</h1>
  <div class="lede"><p>__LEDE__</p><p>__CONTENT__ Tap a mark on each card. Change, Ask and Overrule want a note. Marks save as you go and Claude reads them back.</p></div>
  <div class="calls">
    <section class="box" aria-labelledby="calls-h"><h2 id="calls-h">Your calls</h2><ol>__OPEN__</ol><p>__THEN__</p></section>
    <section class="box" aria-labelledby="tally-h"><h2 id="tally-h">At tier one, as marked</h2>
      <div class="makers" id="makers"></div>
      <div class="twins" id="twins"></div>
      <p>Components not cut and the five from tier two once brought down; modules not cut.</p>
    </section>
  </div>
  <div class="tools">
    <div class="filters" id="filters" role="group" aria-label="Show"></div>
    <button class="copy" type="button" id="copy">Copy for chat</button>
    <div class="count" id="count"></div>
    <textarea class="clip" id="clip" rows="4" readonly hidden aria-label="Your marks as text"></textarea>
  </div>
  <div class="strip">
    <div class="tabs" id="tabs" role="tablist" aria-label="Parts of the bench"></div>
    <div class="state" id="state" role="status">Loading the marks.</div>
  </div>
  <div id="list"></div>
</div>
<script>
{
const SECTIONS = __SECTIONS__;
const ITEMS = __ITEMS__;
const INTROS = __INTROS__;
const MAKERS = __MAKERS__;
const PAIRS = __PAIRS__;
const FILTERS = [["all", "All"], ["none", "Unmarked"], ["marked", "Marked"], ["noted", "Noted"]];
const KEY = "t1bench-";
let marks = {};          // id -> {mark, note}
let db = null, local = false, readOnly = false, filter = "all", tab = SECTIONS[0].id, sure = "";
const queues = {}, timers = {};
const $ = id => document.getElementById(id);
const markable = ITEMS.filter(it => it.marks.length);
function el(tag, attrs, kids) {
  const n = document.createElement(tag);
  for (const k in attrs || {}) { if (k === "text") n.textContent = attrs[k]; else if (k === "html") n.innerHTML = attrs[k]; else n.setAttribute(k, attrs[k]); }
  for (const c of kids || []) n.appendChild(c);
  return n;
}
function said(text, kind) { const s = $("state"); s.textContent = text; s.dataset.kind = kind || ""; }
function of(id) { return marks[id] || {mark: "", note: ""}; }
function blank(m) { return !m.mark && !m.note; }
function markText(it, m) { const f = it.marks.find(x => x[0] === m.mark); return f ? f[1] : ""; }
// What stays at tier one: a drafted piece or a module unless cut, one from tier two once brought down, the Tensor if it stays.
function stays(it) {
  const m = of(it.id).mark;
  if (it.kind === "comp" || it.kind === "mod") return m !== "cut";
  if (it.kind === "t2") return m === "down";
  if (it.kind === "tensor") return m === "stays";
  return false;
}
// What the mark takes out of tier one: the title is struck.
function out(it) {
  const m = of(it.id).mark;
  if (it.kind === "t2") return m === "stays";
  if (it.kind === "tensor") return m === "up";
  return m === "cut";
}
function shows(it) {
  if (it.sec !== tab) return false;
  if (!it.marks.length) return filter === "all";
  const m = of(it.id);
  if (filter === "none") return blank(m);
  if (filter === "marked") return !!m.mark;
  if (filter === "noted") return !!m.note;
  return true;
}
function card(it) {
  const title = el("h4", {class: "title"}, [el("span", {text: it.title})]);
  if (it.tag) title.appendChild(el("span", {class: "tag", text: it.tag}));
  const words = el("div", {class: "words"}, [title]);
  if (it.spec) words.appendChild(el("div", {html: it.spec}));
  if (it.lines) words.appendChild(el("div", {class: "words", html: it.lines}));
  if (it.was) words.appendChild(el("div", {class: "was", html: it.was}));
  if (it.lean) words.appendChild(el("div", {class: "lean", html: it.lean}));
  if (!it.marks.length) return el("article", {class: "item settled", id: it.id}, [words]);
  const bar = el("div", {class: "marks", role: "group", "aria-label": "Mark " + it.title});
  for (const [key, text, style] of it.marks) {
    const b = el("button", {class: "mark", type: "button", "data-style": style, "aria-pressed": "false", id: "m-" + it.id + "-" + key}, [document.createTextNode(text)]);
    b.addEventListener("click", () => { if (readOnly) return; const cur = of(it.id); put(it, {mark: cur.mark === key ? "" : key, note: cur.note}); });
    bar.appendChild(b);
  }
  const note = el("textarea", {id: "n-" + it.id, rows: "1", placeholder: "Note", "aria-label": "Note on " + it.title});
  note.addEventListener("input", () => { clearTimeout(timers[it.id]); timers[it.id] = setTimeout(() => keep(it, note), 900); });
  note.addEventListener("blur", () => { clearTimeout(timers[it.id]); keep(it, note); });
  return el("article", {class: "item", id: it.id, "data-mark": ""}, [words, el("div", {class: "act"}, [bar, note])]);
}
function build() {
  const list = $("list"), tabs = $("tabs");
  for (const s of SECTIONS) {
    const t = el("button", {class: "tab", type: "button", role: "tab", id: "t-" + s.id, "aria-selected": "false", "aria-controls": "s-" + s.id}, [document.createTextNode(s.tab), el("span", {})]);
    t.addEventListener("click", () => { location.hash = s.id; });
    tabs.appendChild(t);
    const head = el("div", {class: "sechead"}, [el("h2", {text: s.name}), el("div", {class: "lede", html: s.lede}), el("div", {class: "bulk", id: "b-" + s.id})]);
    const sec = el("section", {id: "s-" + s.id, role: "tabpanel", "aria-labelledby": "t-" + s.id}, [head]);
    let box = null, name = null, pair = null, pairBox = null;
    for (const it of ITEMS.filter(x => x.sec === s.id)) {
      if (it.group !== name) {
        name = it.group;
        box = el("div", {class: "groupbox"}, [el("h3", {class: "group"}, [document.createTextNode(name), el("span", {class: "gcount"})])]);
        const intro = INTROS[s.id + "|" + name];
        if (intro) box.appendChild(el("div", {class: "intro", html: intro}));
        sec.appendChild(box);
        pair = null;
      }
      if (it.pair !== undefined) {
        if (it.pair !== pair) {
          pair = it.pair;
          pairBox = el("div", {class: "pair", role: "group", "aria-label": "Twins, keep one"}, [el("div", {class: "pair-head"}, [el("b", {text: "Twins, keep one"}), el("span", {class: "st", id: "pair-" + pair})])]);
          box.appendChild(pairBox);
        }
        pairBox.appendChild(card(it));
      } else { pair = null; box.appendChild(card(it)); }
    }
    list.appendChild(sec);
  }
  list.appendChild(el("div", {class: "empty-note", id: "empty", hidden: ""}, [document.createTextNode("Nothing on this tab carries that yet.")]));
  const f = $("filters");
  for (const [id, text] of FILTERS) {
    const b = el("button", {class: "chip", type: "button", id: "f-" + id, "aria-pressed": String(id === filter)}, [document.createTextNode(text), el("span", {})]);
    b.addEventListener("click", () => { filter = id; try { localStorage.setItem(KEY + "filter", id); } catch (e) {} paint(); });
    f.appendChild(b);
  }
  const mk = $("makers");
  for (const k of MAKERS.concat(["All"])) mk.appendChild(el("div", {class: "mk" + (k === "All" ? " all" : "")}, [el("span", {class: "mk-name", text: k}), el("b", {class: "mk-n", id: "mk-" + k}), el("span", {class: "mk-sub", id: "mks-" + k})]));
  $("copy").addEventListener("click", copy);
}
function keep(it, note) { if (readOnly) return; const cur = of(it.id), text = note.value.trim(); if (text !== cur.note) put(it, {mark: cur.mark, note: text}); }
function pairState(n) {
  const two = ITEMS.filter(it => it.pair === n), left = two.filter(stays).length;
  if (two.some(it => !of(it.id).mark || of(it.id).mark === "ask")) return ["Not yet marked", ""];
  if (left === 2) return ["Both stay: cut one", "warn"];
  if (left === 0) return ["Neither stays", "warn"];
  return ["Settled", ""];
}
function tally() {
  let comps = 0, mods = 0;
  for (const k of MAKERS) {
    const c = ITEMS.filter(it => it.maker === k && (it.kind === "comp" || it.kind === "t2") && stays(it)).length;
    const m = ITEMS.filter(it => it.maker === k && (it.kind === "mod" || it.kind === "tensor") && stays(it)).length;
    comps += c; mods += m;
    $("mk-" + k).textContent = c;
    $("mks-" + k).textContent = m ? m + (m === 1 ? " module" : " modules") : "no modules";
  }
  $("mk-All").textContent = comps;
  $("mks-All").textContent = mods + " modules";
  let done = 0;
  for (let n = 0; n < PAIRS; n++) { const [text, kind] = pairState(n); if (text === "Settled") done++; const s = $("pair-" + n); s.textContent = text; s.dataset.kind = kind; }
  $("twins").textContent = "Twins settled: " + done + " of " + PAIRS;
  return {comps, mods, done};
}
function paintBulk(s) {
  const box = $("b-" + s.id), [key, text] = s.bulk, left = markable.filter(it => it.sec === s.id && it.marks.some(x => x[0] === key) && blank(of(it.id)));
  box.textContent = "";
  if (readOnly || !left.length) return;
  if (sure === s.id) {
    box.appendChild(el("span", {class: "sure", text: (key === "agree" ? "Agree to" : text) + " the " + left.length + " still unmarked?"}));
    const yes = el("button", {class: "copy", type: "button", id: "b-" + s.id + "-yes"}, [document.createTextNode("Yes, " + text.toLowerCase())]);
    yes.addEventListener("click", () => { sure = ""; for (const it of left) put(it, {mark: key, note: ""}); paint(); });
    const no = el("button", {class: "chip", type: "button", id: "b-" + s.id + "-no"}, [document.createTextNode("Not yet")]);
    no.addEventListener("click", () => { sure = ""; paint(); });
    box.appendChild(yes); box.appendChild(no);
    return;
  }
  const go = el("button", {class: "chip", type: "button", id: "b-" + s.id + "-go"}, [document.createTextNode((key === "agree" ? "Agree to" : text) + " the rest"), el("span", {text: String(left.length)})]);
  go.addEventListener("click", () => { sure = s.id; paint(); });
  box.appendChild(go);
}
function paint() {
  let shown = 0;
  const per = {};
  for (const s of SECTIONS) per[s.id] = {all: 0, none: 0, marked: 0, noted: 0};
  for (const it of ITEMS) {
    const row = $(it.id), on = shows(it);
    row.hidden = !on;
    if (on) shown++;
    if (!it.marks.length) continue;
    const m = of(it.id), t = per[it.sec];
    row.dataset.mark = m.mark;
    row.dataset.out = String(out(it));
    for (const [key] of it.marks) { const b = $("m-" + it.id + "-" + key); b.setAttribute("aria-pressed", String(m.mark === key)); b.disabled = readOnly; }
    const note = $("n-" + it.id);
    note.readOnly = readOnly;
    if (document.activeElement !== note && note.value.trim() !== m.note) note.value = m.note;
    t.all++;
    if (blank(m)) t.none++;
    if (m.mark) t.marked++;
    if (m.note) t.noted++;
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
      for (const p of box.querySelectorAll(".pair")) p.hidden = ![...p.querySelectorAll(".item")].some(x => !x.hidden);
      box.querySelector(".gcount").textContent = live === rows.length ? rows.length + (rows.length === 1 ? " card" : " cards") : live + " of " + rows.length;
    }
    paintBulk(s);
  }
  const here = per[tab];
  for (const [id] of FILTERS) { const b = $("f-" + id); b.setAttribute("aria-pressed", String(id === filter)); b.querySelector("span").textContent = here[id]; }
  $("empty").hidden = shown > 0;
  $("count").textContent = "Marked " + markable.filter(it => !blank(of(it.id))).length + " of " + markable.length;
  tally();
}
function summary() {
  const t = tally(), out = [];
  out.push("At tier one as marked: " + MAKERS.map(k => k + " " + $("mk-" + k).textContent).join(", ") + "; " + t.comps + " components, " + t.mods + " modules; twins settled " + t.done + " of " + PAIRS + ".");
  for (const s of SECTIONS) {
    const lines = [];
    for (const it of markable.filter(x => x.sec === s.id)) {
      const m = of(it.id);
      if (blank(m)) continue;
      lines.push("- " + it.title + ": " + (markText(it, m) || "note") + (m.note ? ": " + m.note : ""));
    }
    if (lines.length) out.push(s.name + "\n" + lines.join("\n"));
  }
  return out.length > 1 ? out.join("\n\n") : "No marks yet.";
}
function copy() {
  const text = summary(), clip = $("clip");
  const fallback = () => { clip.hidden = false; clip.value = text; clip.focus(); clip.select(); said("Select the text below and copy it.", "warn"); };
  try { navigator.clipboard.writeText(text).then(() => { clip.hidden = true; said("Copied your marks as text, ready to paste in chat."); }, fallback); }
  catch (e) { fallback(); }
}
function put(it, next) {
  next = {mark: next.mark || "", note: next.note || ""};
  marks[it.id] = next;
  paint();
  if (local || !db) { try { localStorage.setItem(KEY + "marks", JSON.stringify(marks)); } catch (e) {} return; }
  said("Saving.");
  const ref = db.doc("marks/" + it.id);
  const body = {title: it.title, group: it.group, mark: next.mark, note: next.note, at: new Date().toISOString()};
  const write = () => (blank(next) ? ref.delete() : ref.set(body));
  const again = e => (e && e.code === "unavailable" ? new Promise(r => setTimeout(r, 400 + Math.random() * 800)).then(write) : Promise.reject(e));
  queues[it.id] = (queues[it.id] || Promise.resolve()).then(() => write().catch(again)).then(
    () => said("Saved."),
    e => {
      if (e && (e.code === "invalid_argument" || e.code === "transform_error" || e.code === "permission_denied")) { readOnly = true; paint(); said("This view reads only, so marks can't be saved here.", "warn"); }
      else if (e && e.code === "quota_exceeded") said("The page's store is full, so this mark did not save.", "warn");
      else said("A mark did not save. Tap it again in a moment.", "warn");
    });
}
function route() {
  const h = (location.hash || "").slice(1);
  const sec = SECTIONS.find(s => s.id === h), item = ITEMS.find(it => it.id === h);
  if (sec) tab = sec.id; else if (item) tab = item.sec;
  sure = "";
  paint();
  if (item) { const row = $(item.id); if (row && !row.hidden) row.scrollIntoView({block: "start"}); }
}
function start() {
  try { const f = localStorage.getItem(KEY + "filter"); if (FILTERS.some(x => x[0] === f)) filter = f; } catch (e) {}
  build();
  route();
  window.addEventListener("hashchange", route);
  const use = window.claude && window.claude.use ? window.claude.use.bind(window.claude) : null;
  const offline = () => {
    local = true;
    try { marks = JSON.parse(localStorage.getItem(KEY + "marks") || "{}") || {}; } catch (e) { marks = {}; }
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
      for (const d of snap.docs) { const b = d.data() || {}; next[d.id] = {mark: String(b.mark || ""), note: String(b.note || "")}; }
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
}
</script>
</body>
</html>
"""


if __name__ == "__main__":
    main()
