"""The hangar's Text tab: every text the player reads, as one inventory.

Ryan, 9 November: "I want to start working on all in-game text that the player sees ... I need
to get a strong foothold on content I've written myself, so that you can do a better job of
mimicking my intended writing style for the game when guessing at new entries. The hangar as
is, is difficult to do that in, it's hard to find what is visible in-game, what needs editing,
what's outdated, and compare between entries to ensure style consistency."

A slot is one shown text: an entry's codex, its flavour, a passive's description, a foe move's
line, a term's entry in the keywords list. This file is the one definition of what a slot is,
what kind it is, where the game draws it and whether any screen draws it today; the page
(tools/hangar.html, the Text tab) only lays out what this writes into build/hangar/text.json.

Who wrote a text is the ledger's, docs/hangar/text.json: a slot Ryan signs is his ("ryan": he
wrote it, the corpus a session copies its style from) or accepted ("ok": a session's draft he
passed as it stands); a slot the ledger does not name is a draft. A signature keeps the text
as signed and the mechanics it described, so a slot reads as moved when a session changed his
words, and as stale when the numbers or the rule under them changed and the words did not.
docs/voice.md is the ledger's "ryan" texts laid out by kind, for a session to read before it
drafts anything shown: shown text is in Ryan's voice whoever made the piece (1 December: "Codex
entries and flavour are in my voice"); a maker's voice is for that maker's own messages alone.

His work on the page waits in the artifact's database (collection "text", one document a
slot: a new text, a mark, a note; the Text tab's, and a Chassis sheet's codex and flavour, which
write the same documents) until a session folds it in:

    python3 tools/hangar_text.py                    # write build/hangar/text.json, print the counts
    python3 tools/hangar_text.py --check            # check only: every string key classified, the ledger sound
    python3 tools/hangar_text.py --fold DIR --dry   # what the "text" collection (ArtifactData's list, out_dir DIR) would change
    python3 tools/hangar_text.py --fold DIR         # write content/*.json, the ledger and docs/voice.md; print the batch that clears the documents
    python3 tools/hangar_text.py --corpus           # docs/voice.md again, from the ledger

The words the game composes from a piece's numbers are content too (content/templates.json, 20
November: the die's readout and the codex's rows, a component's own rules, the compact line, the
hold's lines in a fight, a foe move's words): a slot a template, or one of its forms by a count,
edited and folded as any other, its braces the values the game fills in (`fills`). Text the code
still holds in a table (a status's line in sim/effects.gd) is listed read-only, so it can be seen,
compared and noted on; the fold changes no code. What it does not list at all is said in
NOT_LISTED, which the page prints.
"""
import datetime, glob, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join("build", "hangar", "text.json")
LEDGER = os.path.join("docs", "hangar", "text.json")
CORPUS = os.path.join("docs", "voice.md")
FILES = ["vocabulary", "chassis", "components", "modules", "commander", "foes", "factions", "loot", "templates"]

# The kinds of shown text, in the order the page lists them: what one is, where the game
# draws it (checked against the code that draws it, 9 November), and what its rows group by.
KINDS = [
    {"id": "term", "label": "Keywords and statuses", "group": "category",
     "what": "A term's entry: the rule as the player reads it.",
     "where": "The tip a tap on the term opens over any text, and a status chip's meaning. The keywords list in the pause menu holds the shared ones: a piece's own term, a boss's, a family's and a spoiler stay out (the vocabulary's glossary, since 30 November), and a keyword that lays a status wears its name and is merged into its entry, its line on top."},
    {"id": "chassis_codex", "label": "Chassis codex", "group": "maker",
     "what": "A machine's history, in Ryan's voice.",
     "where": "The codex (a double-tap on a machine), under its name and designation."},
    {"id": "chassis_flavour", "label": "Chassis flavour", "group": "maker",
     "what": "An in-world quote about the machine.",
     "where": "The codex, the quote at the foot of a machine's page."},
    {"id": "passive", "label": "Passives", "group": "maker",
     "what": "What a machine's passive does, after its name.",
     "where": "The codex, the Gauntlet's hangar and a Frame's kit in the main menu, under the passive's NAME, which stands on a line of its own."},
    {"id": "upgrade", "label": "Upgrades", "group": "maker",
     "what": "What one step of an upgrade's branch does to its machine's locked piece or its passive.",
     "where": "The codex, for a machine that has taken the step, under its DIRECTION I, which stands on a line of its own: under the passive, or on the row of the one locked piece its every effect is on, after that piece's own lines. A Frame's kit in the main menu picks them, by their steps' names; a run buys none until a machine's tier is built."},
    {"id": "component_codex", "label": "Component codex", "group": "maker",
     "what": "One or two lines on a piece of kit.",
     "where": "The die's readout (a tap on a die) and the codex's entry list, under the component's name."},
    {"id": "component_flavour", "label": "Component flavour", "group": "maker",
     "what": "An in-world quote about the piece.",
     "where": ""},
    {"id": "module_text", "label": "Module rules", "group": "maker",
     "what": "What a module does beyond its stat lines.",
     "where": "Wherever a module is listed (the codex's active effects, under its NAME (MODULE) on a line of its own; the hangar's module slots; a Frame's kit in the main menu and its module chooser, run on to a line), after its stat lines."},
    {"id": "module_codex", "label": "Module codex", "group": "maker",
     "what": "One or two lines on a module.", "where": ""},
    {"id": "module_flavour", "label": "Module flavour", "group": "maker",
     "what": "An in-world quote about the module.", "where": ""},
    {"id": "power", "label": "Commander powers", "group": "",
     "what": "What a commander power does, after its name: its own lines, {value} filled with its number. Its target line (Target: Any Frame) and its Cooldown are templates of their own.",
     "where": "The skirmish screen, the readout a tap on a power's slot opens (the slots stand where the log strip stood); the main menu's power chooser, run on to a line after its name."},
    {"id": "foe_codex", "label": "Foe codex", "group": "domain",
     "what": "What a foe is and how it fights.",
     "where": "The codex (a double-tap on a foe or a pack), under its name."},
    {"id": "foe_flavour", "label": "Foe flavour", "group": "domain",
     "what": "An in-world quote about the foe.",
     "where": "The codex, the quote at the foot of a foe's page."},
    {"id": "foe_move", "label": "Foe moves", "group": "domain",
     "what": "One move's line; {damage} and {value} are filled with its numbers.",
     "where": "The foe's codex, under the move's name, and the readout of its intent."},
    {"id": "domain_flavour", "label": "Domain flavour", "group": "domain",
     "what": "An in-world quote about a domain.", "where": ""},
    {"id": "loot_codex", "label": "Caches", "group": "",
     "what": "A line on a cache lying on the field.",
     "where": "The readout a tap on a cache opens, after its likely contents."},
    {"id": "title", "label": "Titles", "group": "owner",
     "what": "A designation, a passive's name, a move's name: the short names that are not an entry's own.",
     "where": "Over the text they head, each on a line of its own: a machine's designation under its name, a passive's name over its description, a direction's over its step, a move's name over its line and on the plaque when it lands."},
    {"id": "die_rule", "label": "Die rules", "group": "",
     "what": "A component's own rule, a starred line each: a template the game fills with the piece's numbers, a brace a value ({per_load}, {n}), and forms by a count (one, other) where the words change with it. Each is a line of the standard, its event first (Commit: Reduce Heat to 0. +1 damage per 2 Heat vented.), and a rule one piece carries is written whole, with no term standing for it. The compact line runs them on after its head, each set off by a dot.",
     "where": "The die's readout (a tap on a die) and the codex's component rows, a line each; the compact line, run on (the Gauntlet's lists and the main menu's kit, a charged spend's form, the battle log)."},
    {"id": "die_words", "label": "Die readout words", "group": "",
     "what": "The words around a component's numbers: what it is (Attack {n}), its costs (Heat {n}), whom it is spent on, its keywords' lines and where a gated one lands, and the compact line's own words (entry.*).",
     "where": "The die's readout and the codex's component rows; the compact line's in the Gauntlet's lists and the main menu's kit, a charged spend's form and the battle log; kind.* heads a foe move's line too, and readout.hits says its hits under it, in a foe's codex and its intent."},
    {"id": "hold_words", "label": "Die hold in a fight", "group": "",
     "what": "What a machine's passive does to the entry showing (hold.*), and the entry's state (state.*: jammed, locked, corrupted).",
     "where": "The die's readout over the tray in a fight (a tap on a die), on the machine whose passive or state it is."},
    {"id": "chip_words", "label": "Chip lines", "group": "",
     "what": "What a unit's chip says in its hold: a Sprite's ability (ability.*), a Frame's count or state (chip.*: a free reroll, a destroyed component, the reboot's states), a status's head (Buff, Debuff), and what the round does to it (preview.*).",
     "where": "The hold over a unit in a fight (a tap on a Frame or a Sprite), a chip a row; the words before a status's name head its row there."},
    {"id": "map_words", "label": "Map readout", "group": "",
     "what": "What the battle map's info panel says of what is tapped (map.*): a Frame's Hull, Move and actions, a pack's or the boss's threat level, target and time to it (a hunter's aim, hunt.*; a pack's name and the party's, unit.*), the ground's crossings, a cache's contents, and a refused order's notice.",
     "where": "The info panel over the battle map, on a tap of a Frame, a pack, the boss, a hex or a cache; a notice in its place when an order is refused."},
    {"id": "hud_words", "label": "Battle screen words", "group": "",
     "what": "The battle screens' own words (hud.*): the orders board's title and ladder (ORDERS // TURN 01, READY, ONE MORE, HUNTED BY), its field lines (PACKS, GATE // CLEAR), the top bar's three gauges, the round's number, the warning bands (HUNTED, CAUGHT, FRACTURE, RUPTURE), the end-turn question, the reveal's order, the codex subtitle, the map's plaques (BLOCKED, NO ROOM, CAUGHT) and frame readouts, the three outcomes with their words, and the skirmish's own (its two outcomes, its end-turn question, its log before anything is told). The HUD's own voice, in capitals.",
     "where": "The battle screen: the board under the map, the top bar, the bands over the map, the end-turn question, the boss reveal, a foe's codex header, the map's plaques and frame, the outcome overlay; a skirmish's end-turn question, log and outcome."},
    {"id": "log_words", "label": "Battle log", "group": "",
     "what": "Every line the battle log writes (log.*), in Ryan's form of 1 December: a hit as \"Kite hits Gel: 8 damage, -7 HP (Armour)\", a status as \"Kite gains 1 Ablate\", a change as \"Honey Badger: -1 Shield (Ablate)\", a Sprite's move as \"Mandragora's Last Gasp: Honey Badger gains 2 Brittle\"; the pieces a line is built from (a loss, a gain, a cause) are templates of their own.",
     "where": "The log under the fight's field and the battle map's log, a line an event as the engine resolves it."},
    {"id": "intent_words", "label": "Foe move words", "group": "",
     "what": "How a foe move's lines say it: its aim (aim.*), whom a move that is no blow acts on (foe_target.*), its condition (when.*), its countdown, its follow-up, and how they join (move.*).",
     "where": "A move's lines, in a foe's codex and its intent: its target (the hottest Frame, Any Frame, Every Sprite) and its condition (When below half)."},
]

# The kind of each template, by its id's prefix (content/templates.json).
TEMPLATE_KINDS = {"rule": "die_rule", "cost": "die_rule", "hold": "hold_words", "state": "hold_words",
                  "ability": "chip_words", "chip": "chip_words", "preview": "chip_words",
                  "map": "map_words", "hunt": "map_words", "unit": "map_words", "shape": "map_words", "log": "log_words",
                  "hud": "hud_words",
                  "move": "intent_words", "aim": "intent_words", "when": "intent_words", "foe_target": "intent_words"}


def template_kind(tid):
    return TEMPLATE_KINDS.get(tid.split(".")[0], "die_words")

# What the page says it does not carry, so the gap is seen and not guessed at.
NOT_LISTED = [
    "An entry's own name (a machine, a component, a foe, a term): a rename moves ids, models and records, so it is asked for in chat (docs/naming.md says what each maker's names are like; tools/check_name.py checks one).",
    "Words the code composes on its own: none a screen shows since 2 December (the compact line, the chips, the map's readout, the log and the battle screen's own words are templates; a status's and a reach's name are the vocabulary's, Effects.status_name and Face.reach_word, the engine's own Swallowing alone named in the code); a passive's generic wording (Effects.effect_text) is the tests' alone. A unit's initial where no picture is drawn is the first letter of its name.",
    "Screen furniture: buttons, headings, the pause menu, the main menu and the loading cover, and the Gauntlet's and the campaign's screens (the campaign's a first cut whose words move into templates once its flow settles).",
    "Jenny's lines (art/audio/voice/lines.json): each is a rendered sound, so a new line is a soundforge run.",
    "A maker's voice (content/chassis.json's makers, design.voice): the brief for that maker's own messages to the player, the Sponsorship notice, an acknowledgement or an offer, none drawn yet; codex and flavour are in Ryan's voice whoever made the piece (1 December: \"Codex entries and flavour are in my voice\").",
]

# Every string an entry may hold at its top level that is no shown text: ids, enums and names.
# A key outside this and the slot table fails the check, so a new text key is classified here
# or given a slot before the page can lose sight of it.
OTHER_KEYS = {
    "vocabulary.entries": {"id", "category", "name", "status", "glossary"},   # glossary: false, or the id of the status a keyword is listed with (30 November), never shown
    "chassis.entries": {"id", "name", "maker", "size", "status"},
    "chassis.makers": {"id", "name", "sponsorship", "capital"},   # its style and voice are internal, under design
    "components.entries": {"id", "name", "maker", "shape", "sound", "status"},
    "modules.entries": {"id", "name", "maker", "status"},   # status: planned, back in design and undealt (30 November)
    "commander.entries": {"id", "name", "effect", "status"},   # effect: what the engine runs (Commander.EFFECTS), never shown
    "foes.entries": {"id", "name", "faction", "rank", "promotes", "guard", "role"},   # role: a pusher's, a hunter's or a flanker's (10 November), read by the validator and never shown
    "factions.entries": {"id", "name", "bleed"},
    "loot.entries": {"id", "name"},
    "templates.entries": {"id", "count"},
}
SLOT_KEYS = {
    "vocabulary.entries": {"codex"},
    "chassis.entries": {"codex", "flavour", "designation"},
    "chassis.makers": set(),
    "components.entries": {"codex", "flavour"},
    "modules.entries": {"codex", "flavour"},
    "commander.entries": {"description"},
    "foes.entries": {"codex", "flavour"},
    "factions.entries": {"flavour"},
    "loot.entries": {"codex"},
    "templates.entries": {"text"},
}


def read(rel):
    return open(os.path.join(ROOT, rel), encoding="utf-8").read()


def load(name):
    return json.loads(read("content/%s.json" % name))


def canon(x):
    """One spelling of a piece of content, for telling whether it moved."""
    return json.dumps(x, sort_keys=True, ensure_ascii=False, separators=(",", ":"))


def slot_id(key, entry, path):
    return "%s/%s/%s" % (key, entry, path)


def doc_id(sid):
    """A slot's document in the page's database: its id with the slashes doubled to underscores."""
    return sid.replace("/", "__")


def glossary_shape():
    """The categories the keywords list shows (PauseMenu.GLOSSARY) and the terms with a row in
    Terms.TABLE, the two things that decide whether a term's entry is ever opened."""
    g = re.search(r"^const GLOSSARY := (\[.*\])\s*$", read("game/ui/pause_menu.gd"), re.M)
    cats = [c[0] for c in json.loads(g.group(1))]
    t = re.search(r"^const TABLE := \{\n(.*?)^\}", read("game/ui/terms.gd"), re.M | re.S)
    terms = set(re.findall(r'"([a-z0-9_]+)": \[', t.group(1)))
    return cats, terms


def effect_words(effects):
    """A passive's or a module's effects in the engine's own words, one clause each."""
    out = []
    for e in effects or []:
        rest = ", ".join("%s %s" % (k, canon(v) if isinstance(v, (list, dict)) else v) for k, v in e.items() if k not in ("trigger", "effect"))
        out.append("%s: %s%s" % (e.get("trigger", "?"), e.get("effect", "?"), " (" + rest + ")" if rest else ""))
    return "; ".join(out)


def face_words(face):
    """A component's die entry in a line: its kind, its number, its heat, its reach and the rest."""
    if not isinstance(face, dict):
        return ""
    bits = [str(face.get("kind", ""))]
    if "power" in face:
        bits.append(str(face["power"]))
    for k in ("shield", "vents"):
        if k in face:
            bits.append("%s %s" % (k, face[k]))
    if "heat" in face:
        bits.append("heat %s" % face["heat"])
    if face.get("reach"):
        bits.append(str(face["reach"]))
    for kw in face.get("keywords", []) or []:
        bits.append("%s %s" % (kw, face[kw]) if kw in face and not isinstance(face[kw], (dict, list)) else str(kw))
    skip = {"kind", "power", "shield", "vents", "heat", "reach", "keywords"} | set(face.get("keywords", []) or [])
    for k, v in face.items():
        if k not in skip:
            bits.append("%s %s" % (k, canon(v) if isinstance(v, (list, dict)) else v))
    return ", ".join(b for b in bits if b)


def move_words(a):
    """A foe's move in a line: its kind and everything the engine reads off it."""
    bits = [str(a.get("kind", ""))]
    for k, v in a.items():
        if k in ("id", "name", "text", "kind", "status"):
            continue
        bits.append("%s %s" % (k, canon(v) if isinstance(v, (list, dict)) else v))
    return ", ".join(bits)


def dealt_foes(foes, factions):
    """Every foe something sends: a composition's grid, a boss list, a bench, a summon, a split,
    a core's parts, a hero's promoted form. A foe outside it is written and never met."""
    seen = set()
    for f in factions:
        for c in f.get("compositions", []):
            for cell in list(c.get("front", [])) + list(c.get("back", [])):
                if cell:
                    seen.add(cell)
            if c.get("boss"):
                seen.add(c["boss"])
        seen.update(f.get("boss", []))
        seen.update(f.get("bench", []))
    grew = True
    while grew:
        grew = False
        for e in foes:
            if e["id"] not in seen and not (e.get("promotes") in seen):
                continue
            more = set([e["id"]])
            for a in e.get("actions", []):
                more.update(a["foe"] if isinstance(a.get("foe"), list) else [a["foe"]] if a.get("foe") else [])
            if isinstance(e.get("on_death"), dict) and e["on_death"].get("summon"):
                more.add(e["on_death"]["summon"])
            more.update(e.get("parts", []) or [])
            if not more <= seen:
                seen |= more
                grew = True
    return seen


def content_slots():
    """Every shown text content holds, in content's order. Returns (slots, groups, problems)."""
    slots, problems = [], []
    docs = {n: load(n) for n in FILES}
    cats, terms = glossary_shape()
    makers = {m["id"]: m for m in docs["chassis"]["makers"]}
    domains = {f["id"]: f for f in docs["factions"]["entries"]}
    comps = {c["id"]: c for c in docs["components"]["entries"]}
    foes = {f["id"]: f for f in docs["foes"]["entries"]}
    cat_names = {c: c.replace("_", " ") for c in docs["vocabulary"].get("categories", [])}
    groups = {}
    for m in makers.values():
        groups["maker:" + m["id"]] = {"label": m["name"], "style": m.get("design", {}).get("style", "")}   # its voice (design.voice) is its own messages', not the codex's (Ryan, 1 December)
    for d in domains.values():
        groups["domain:" + d["id"]] = {"label": d["name"], "style": d.get("design", {}).get("fantasy", "")}
    for c, label in cat_names.items():
        groups["category:" + c] = {"label": label[:1].upper() + label[1:], "style": ""}

    def add(key, entry, path, kind, text, name, group, **more):
        if not isinstance(text, str):
            problems.append("%s: not a string" % slot_id(key, entry, path))
            return
        s = {"id": slot_id(key, entry, path), "key": key, "entry": entry, "path": path, "kind": kind, "name": name,
             "group": group, "text": text, "shown": True, "why": "", "sub": "", "facts": "", "pitch": "", "mech": "", "edit": True}
        s.update(more)
        slots.append(s)

    def classify(key, e):
        for k, v in e.items():
            if isinstance(v, str) and k not in OTHER_KEYS[key] and k not in SLOT_KEYS[key]:
                problems.append("%s/%s: the key \"%s\" holds text the Text tab does not know; give it a slot or list it in OTHER_KEYS (tools/hangar_text.py)" % (key, e.get("id"), k))

    # The vocabulary: a term's entry.
    for e in docs["vocabulary"]["entries"]:
        classify("vocabulary.entries", e)
        cat, st = e.get("category", ""), e.get("status", "")
        shown, why = True, ""
        if st != "implemented":
            shown, why = False, "%s: the engine does not run it, so the list leaves it out" % st
        elif cat not in cats:
            shown, why = False, "the rules' reference only: the keywords list shows no %s terms, so no screen opens this entry (docs/vocabulary.md and the bible's tables read it)" % cat_names.get(cat, cat)
        add("vocabulary.entries", e["id"], "codex", "term", e.get("codex", ""), e.get("name", e["id"]), "category:" + cat,
            shown=shown, why=why, facts=cat_names.get(cat, cat), pitch=str(e.get("design", {}).get("holes", "")))

    # The makers' guides hold no slot; the check still reads their keys.
    for m in docs["chassis"]["makers"]:
        classify("chassis.makers", m)

    def passive_slots(key, e, group, shown, why, owner):
        p = e.get("passive")
        if not isinstance(p, dict):
            return
        planned = p.get("status") == "planned"
        sh, wy = (False, "planned: the engine does not run this passive yet") if planned else (shown, why)
        mech = canon(p.get("effects", []))
        add(key, e["id"], "passive.name", "title", p.get("name", ""), owner, group, shown=sh, why=wy, sub="passive", facts=p.get("description", ""))
        add(key, e["id"], "passive.description", "passive", p.get("description", ""), owner, group, shown=sh, why=wy,
            sub=p.get("name", ""), facts=effect_words(p.get("effects")), mech=mech)
        form_slots(key, e["id"], "passive.effects", p.get("effects"), "passive", owner, group, sh, wy)

    def form_slots(key, entry, at, effects, kind, owner, group, shown, why):
        """An offhand's forms (the Macaque's, 19 November): each form's name, which text taps like a
        term's, and its line, on the held die's readout of a weapon it rides and the tip a tap on its
        name opens (2 December: no Offhand term); a step's forms as upgrades, and the name a step
        gives the piece it upgrades (the Aile Blitzer), on the die's readout."""
        for i, eff in enumerate(effects or []):
            if isinstance(eff, dict) and eff.get("effect") == "reboot_piece" and "label" in eff:
                # the word REBOOT wears while the die is held of a machine whose reboot fires a piece
                # first (the Whip Scorpion's Death Ray, 23 November)
                add(key, entry, "%s.%d.label" % (at, i), "title", eff.get("label", ""), owner, group, shown=shown, why=why, sub="reboot control",
                    facts="%s, %s" % (eff.get("piece", ""), effect_words([eff])))
                continue
            if isinstance(eff, dict) and eff.get("effect") != "offhand" and eff.get("entry") and "name" in eff:
                # the name a step gives the piece it upgrades (the Aile Booster as its Blitzer)
                add(key, entry, "%s.%d.name" % (at, i), "title", eff.get("name", ""), owner, group, shown=shown, why=why, sub="upgraded piece",
                    facts="%s, %s" % (eff.get("entry", ""), effect_words([eff])))
                continue
            if not isinstance(eff, dict) or eff.get("effect") != "offhand" or not eff.get("id"):
                continue
            path = "%s.%s" % (at, eff["id"])
            add(key, entry, path + ".name", "title", eff.get("name", ""), owner, group, shown=shown, why=why, sub="offhand form", facts=eff.get("description", ""))
            add(key, entry, path + ".description", kind, eff.get("description", ""), owner, group, shown=shown, why=why,
                sub=eff.get("name", ""), facts=effect_words(eff.get("riders")), mech=canon(eff.get("riders", [])))

    # Chassis.
    for e in docs["chassis"]["entries"]:
        classify("chassis.entries", e)
        g = "maker:" + str(e.get("maker", ""))
        p = e.get("passive")
        # ContentDB.chassis_runnable: the chassis back in design, its passive or a locked piece a planned draft
        runnable = e.get("status") != "planned" and not (isinstance(p, dict) and p.get("status") == "planned") and all(comps.get(c, {}).get("status") != "planned" for c in e.get("fixed", []))
        shown, why = (True, "") if runnable else (False, "planned: the machine cannot be fielded yet")
        facts = ", ".join(str(x) for x in [e.get("designation", ""), e.get("size", ""), " ".join(e.get("traits", [])), "tier %s" % e.get("tier", "?")] if x)
        pitch = str(e.get("design", {}).get("fantasy", ""))
        add("chassis.entries", e["id"], "codex", "chassis_codex", e.get("codex", ""), e["name"], g, shown=shown, why=why, facts=facts, pitch=pitch)
        add("chassis.entries", e["id"], "flavour", "chassis_flavour", e.get("flavour", ""), e["name"], g, shown=shown, why=why, facts=facts, pitch=pitch)
        add("chassis.entries", e["id"], "designation", "title", e.get("designation", ""), e["name"], g, shown=shown, why=why, sub="designation", facts=pitch)
        passive_slots("chassis.entries", e, g, shown, why, e["name"])
        # An upgrade's branches (the Storm Petrel's first, 17 November): a direction's name heads
        # each of its steps' lines, I and II.
        for b in e.get("branches") or []:
            if not isinstance(b, dict):
                continue
            bid = str(b.get("id", ""))
            add("chassis.entries", e["id"], "branches.%s.name" % bid, "title", b.get("name", ""), e["name"], g, shown=shown, why=why,
                sub="upgrade direction", facts=" / ".join(str(st.get("description", "")) for st in b.get("steps") or [] if isinstance(st, dict)))
            for i, st in enumerate(b.get("steps") or []):
                if isinstance(st, dict):
                    add("chassis.entries", e["id"], "branches.%s.steps.%d.description" % (bid, i), "upgrade", st.get("description", ""), e["name"], g,
                        shown=shown, why=why, sub="%s %s" % (b.get("name", ""), "I" if i == 0 else "II"), facts=effect_words(st.get("effects")),
                        mech=canon(st.get("effects", [])))
                    form_slots("chassis.entries", e["id"], "branches.%s.steps.%d.effects" % (bid, i), st.get("effects"), "upgrade", e["name"], g, shown, why)

    # Components.
    for e in docs["components"]["entries"]:
        classify("components.entries", e)
        g = "maker:" + str(e.get("maker", ""))
        shown, why = (False, "planned: the engine cannot run this piece yet") if e.get("status") == "planned" else (True, "")
        facts, pitch = face_words(e.get("face")) + (" · " + " ".join(e.get("tags", [])) if e.get("tags") else ""), str(e.get("design", {}).get("fantasy", ""))
        add("components.entries", e["id"], "codex", "component_codex", e.get("codex", ""), e["name"], g, shown=shown, why=why,
            facts=facts, pitch=pitch, mech=canon({"face": e.get("face"), "passive": (e.get("passive") or {}).get("effects") if isinstance(e.get("passive"), dict) else None}))
        add("components.entries", e["id"], "flavour", "component_flavour", e.get("flavour", ""), e["name"], g, shown=False,
            why="no screen draws a component's flavour yet: the die's readout shows its codex alone", facts=facts, pitch=pitch)
        face = e.get("face") if isinstance(e.get("face"), dict) else {}
        # a piece's named forms (the Giant Sloth's shots by their Charges, 2 December): each the
        # die's title while it is the form in use, the piece's own at no Charge
        if "form_name" in face:
            add("components.entries", e["id"], "face.form_name", "title", face.get("form_name", ""), e["name"], g, shown=shown, why=why,
                sub="form at no Charge", facts=face_words(face))
        for i, lv in enumerate(face.get("levels") or []):
            if isinstance(lv, dict) and "form_name" in lv:
                add("components.entries", e["id"], "face.levels.%d.form_name" % i, "title", lv.get("form_name", ""), e["name"], g, shown=shown,
                    why=why, sub="form at %d Charge%s" % (i + 1, "" if i == 0 else "s"), facts=face_words(lv))
        passive_slots("components.entries", e, g, shown, why, e["name"])

    # Modules.
    for e in docs["modules"]["entries"]:
        classify("modules.entries", e)
        g = "maker:" + str(e.get("maker", ""))
        stats = ", ".join("%s %+d" % (k, v) for k, v in (e.get("stats") or {}).items())
        t = e.get("text")
        pitch = str(e.get("design", {}).get("fantasy", ""))
        if isinstance(t, dict):
            planned = t.get("status", "implemented") != "implemented"
            add("modules.entries", e["id"], "text.description", "module_text", t.get("description", ""), e["name"], g,
                shown=not planned, why="planned: the engine does not run this rule yet, so only the stat lines show" if planned else "",
                facts="; ".join(x for x in [stats, effect_words(t.get("effects"))] if x), pitch=pitch,
                mech=canon({"stats": e.get("stats"), "effects": t.get("effects")}))
        for path, kind in (("codex", "module_codex"), ("flavour", "module_flavour")):
            add("modules.entries", e["id"], path, kind, e.get(path, ""), e["name"], g, shown=False,
                why="no screen draws a module's %s yet: a module shows its name, its stat lines and its rule" % path,
                facts="; ".join(x for x in [stats, t.get("description", "") if isinstance(t, dict) else ""] if x), pitch=pitch)

    # The commander's powers (3 December): a power's lines after its name.
    for e in docs["commander"]["entries"]:
        classify("commander.entries", e)
        planned = e.get("status", "implemented") != "implemented"
        facts = "%s, cooldown %s%s" % (e.get("effect", ""), e.get("cooldown", "?"), ", value %s" % e["value"] if "value" in e else "")
        add("commander.entries", e["id"], "description", "power", e.get("description", ""), e["name"], "",
            shown=not planned, why="planned: the engine does not run this power, so no hangar offers it" if planned else "",
            facts=facts, pitch=str(e.get("design", {}).get("fantasy", "")),
            mech=canon({k: e.get(k) for k in ("effect", "cooldown", "value")}))

    # Foes.
    dealt = dealt_foes(docs["foes"]["entries"], docs["factions"]["entries"])
    for e in docs["foes"]["entries"]:
        classify("foes.entries", e)
        hero = foes.get(e.get("promotes", ""), {})
        name = e.get("name") or (hero.get("name", e["id"]) + ", promoted")
        g = "domain:" + str(e.get("faction", hero.get("faction", "")))
        met = e["id"] in dealt
        shown, why = (True, "") if met else (False, "nothing deals it: no composition, boss list, bench or summon names this foe")
        kind_words = ", ".join(x for x in ["boss" if e.get("boss") else "", "elite" if e.get("elite") else "", "hero" if e.get("hero") else "",
                                            "massive" if e.get("size") == 2 else "", "%s rank" % e.get("rank", ""), "HP %s" % e.get("hp", "?"),
                                            "attack %s" % e["attack"] if "attack" in e else "", "tier %s" % e["tier"] if "tier" in e else ""] if x)
        pitch = str(e.get("design", {}).get("fantasy", ""))
        for path, kind in (("codex", "foe_codex"), ("flavour", "foe_flavour")):
            if path in e:
                add("foes.entries", e["id"], path, kind, e[path], name, g, shown=shown, why=why, facts=kind_words, pitch=pitch)
        for a in e.get("actions", []):
            if "__" in str(a.get("id", "")) or "/" in str(a.get("id", "")):
                problems.append("foes.entries/%s: the move id \"%s\" would break a slot's id" % (e["id"], a.get("id")))
            planned = a.get("status") != "implemented"
            sh, wy = (False, "planned: the engine does not run this move, so the codex leaves it out") if planned else (shown, why)
            mech = canon({k: v for k, v in a.items() if k not in ("id", "name", "text", "status")})
            add("foes.entries", e["id"], "actions.%s.name" % a["id"], "title", a.get("name", ""), name, g, shown=sh, why=wy, sub="move", facts=a.get("text", ""))
            add("foes.entries", e["id"], "actions.%s.text" % a["id"], "foe_move", a.get("text", ""), name, g, shown=sh, why=wy,
                sub=a.get("name", ""), facts=move_words(a), mech=mech)
        # A fall: a last act's blow, or one special in its place (16 November), either with steps.
        for key in ("blow", "act"):
            blow = e.get("on_death", {}).get(key) if isinstance(e.get("on_death"), dict) else None
            if isinstance(blow, dict):
                mech = canon({k: v for k, v in blow.items() if k not in ("name", "text")})
                if "name" in blow:
                    add("foes.entries", e["id"], "on_death.%s.name" % key, "title", blow["name"], name, g, shown=shown, why=why, sub="last act", facts=blow.get("text", ""))
                if "text" in blow:
                    add("foes.entries", e["id"], "on_death.%s.text" % key, "foe_move", blow["text"], name, g, shown=shown, why=why,
                        sub=blow.get("name", "last act"), facts="last act, " + move_words(blow), mech=mech)

    # Domains and caches.
    for e in docs["factions"]["entries"]:
        classify("factions.entries", e)
        add("factions.entries", e["id"], "flavour", "domain_flavour", e.get("flavour", ""), e["name"], "domain:" + e["id"], shown=False,
            why="no screen draws a domain's flavour yet", pitch=str(e.get("design", {}).get("fantasy", "")),
            facts=str(e.get("design", {}).get("signature", "")))
    for e in docs["loot"]["entries"]:
        classify("loot.entries", e)
        add("loot.entries", e["id"], "codex", "loot_codex", e.get("codex", ""), e["name"], "", facts="tier %s, salvage %s to %s" % (e.get("tier"), *e.get("salvage", ["?", "?"])),
            pitch=str(e.get("design", {}).get("holes", "")))

    # The words the game composes (content/templates.json): a slot a template, or each of its forms.
    drawn = template_drawn(problems)
    for e in docs["templates"]["entries"]:
        classify("templates.entries", e)
        tid, fills = e["id"], [str(x) for x in e.get("fills", [])]
        facts = ("fills " + ", ".join("{%s}" % f for f in fills)) if fills else "fills nothing"
        text = e.get("text")
        if isinstance(text, dict):
            facts += "; its form by the count {%s}" % e.get("count", "n")
        shown, why = drawn.get(tid, (True, ""))
        common = dict(shown=shown, why=why, facts=facts, fills=fills, mech=canon(fills))
        if isinstance(text, dict):
            for form, t in text.items():
                add("templates.entries", tid, "text." + form, template_kind(tid), t, tid, "", sub=form, **common)
        else:
            add("templates.entries", tid, "text", template_kind(tid), text, tid, "", **common)
    return slots, groups, problems


def gd_string(s):
    """A GDScript string literal's inside, as text."""
    return s.replace('\\"', '"').replace("\\\\", "\\")


def drawn_moves():
    """The moves a foe's lines are drawn for, in its codex and its intent: a dealt foe's
    implemented moves and its fall (ContentDB's entry for a foe), each as (move, is a fall's act)."""
    foes = load("foes")["entries"]
    dealt = dealt_foes(foes, load("factions")["entries"])
    out = []
    for e in foes:
        if e["id"] not in dealt:
            continue
        out += [(a, False) for a in e.get("actions", []) if a.get("status") == "implemented"]
        fall = e["on_death"] if isinstance(e.get("on_death"), dict) else {}
        out += [(fall[k], k == "act") for k in ("blow", "act") if isinstance(fall.get(k), dict)]
    return out


def drawn_falls():
    """A dealt foe's fall, the blow or the act it makes as it is defeated, each as (move, is an act)."""
    foes = load("foes")["entries"]
    dealt = dealt_foes(foes, load("factions")["entries"])
    out = []
    for e in foes:
        fall = e["on_death"] if e["id"] in dealt and isinstance(e.get("on_death"), dict) else {}
        out += [(fall[k], k == "act") for k in ("blow", "act") if isinstance(fall.get(k), dict)]
    return out


def of_moves(n):
    return "%d move%s" % (n, "" if n == 1 else "s")


def template_drawn(problems):
    """Whether a foe move's words are drawn (aim.*, when.*, foe_target.*): carried by a move of a
    foe the game deals, as (shown, why). Whom a move that is no blow acts on reads its first step
    alone (game/ui/entry_readout.gd's MOVE_TARGETS, effect -> its template), so an effect only ever
    a later step's is never drawn; every machine is said by the term's name. Every other template
    is drawn wherever its piece is (the page reads which from the readouts)."""
    src = read("game/ui/entry_readout.gd")
    b = re.search(r"^const MOVE_TARGETS := \{\n(.*?)^\}", src, re.M | re.S)
    pairs = re.findall(r'"([a-z0-9_]+)": "([a-z0-9_]+)"', b.group(1) if b else "")
    if not pairs:
        problems.append("game/ui/entry_readout.gd: MOVE_TARGETS no longer reads as a table of effect -> template; mend template_drawn in tools/hangar_text.py")
    moves = drawn_moves()
    carry, opens, later = {}, {}, set()
    for a, act in moves:
        for w in ([a["aim"]] if a.get("aim") else []):
            carry["aim." + w] = carry.get("aim." + w, 0) + 1
        for w in (a["when"] if isinstance(a.get("when"), list) else [a["when"]] if a.get("when") else []):
            carry["when." + w] = carry.get("when." + w, 0) + 1
        # A move is a blow unless it says otherwise (Foe.kind_of); a fall's act is never one.
        if a.get("effect") and (act or a.get("kind", "attack") != "attack"):
            opens[a["effect"]] = opens.get(a["effect"], 0) + 1
        later.update(st.get("effect") for st in a.get("also", []) if isinstance(st, dict))
    for effect, key in pairs:
        if effect in opens:
            carry["foe_target." + key] = carry.get("foe_target." + key, 0) + opens[effect]
    # A Last Gasp at one Frame names its killer (move_lines): a blow not at every Frame, or an act
    # whose effect is aimed at any one.
    targets = dict(pairs)
    for fall, act in drawn_falls():
        one = targets.get(fall.get("effect", ""), "any_machine") == "any_machine" if act else "all" not in fall.get("keywords", [])
        if one:
            carry["foe_target.killer"] = carry.get("foe_target.killer", 0) + 1
    out = {}
    for e in load("templates")["entries"]:
        tid = e["id"]
        if not tid.startswith(("aim.", "when.", "foe_target.")) or tid == "foe_target.any_machine":
            continue
        if carry.get(tid):
            out[tid] = (True, "")
        elif tid.startswith("foe_target.") and any(k == tid[len("foe_target."):] and eff in later for eff, k in pairs):
            out[tid] = (False, "only a later step of a move does it, and a move's target line is its first step's")
        else:
            out[tid] = (False, "no move of a foe the game deals carries it")
    return out



# The words CLAUDE.md keeps out of shown text, and what a line may hold in braces.
# The kinds the text standard governs (docs/text_standard.md: gameplay text): the tips, the rules
# and every word a screen composes, never a codex's prose, a quote or a name.
GAMEPLAY = {"term", "passive", "upgrade", "module_text", "power", "foe_move", "die_rule", "die_words", "hold_words",
            "chip_words", "map_words", "log_words", "intent_words"}
# The kinds whose lines split on their periods (rule 24, Ryan, 4 December): a die's rule keeps its
# sentences on its one line (rule 43), and the screens' words are a phrase or the log's sentence.
SENTENCE_A_LINE = {"term", "passive", "upgrade", "module_text", "foe_move"}
# Words the standard retires (its rules 1, 4, 5, 13, 21, 22, 29 and 39), each with what it says.
RETIRED = [
    (r"\b(?:foes?|foe's|machines?|machine's|enem(?:y|ies)|enemy's)\b", "says foe, machine or enemy: Frame and Sprite (rule 1)", re.I, ()),
    (r"\b(?:ally|allies|ally's)\b", "says ally: Frame (rule 4)", re.I, ()),
    (r"\bactions?\b", "says action: a Sprite's move, Cannot act (rule 5)", re.I, ("map_words",)),
    (r"\b(?:the|a|each|every|this|that|next|one|its|whole)\s+fights?\b", "says fight as a noun: skirmish (rule 13)", re.I, ()),
    (r"\b(?:blows?|shots?)\b", "says blow or shot: hit (rule 21)", re.I, ()),
    (r"\b(?:strike|strikes|struck)\b", "says strike: attack or hit (rule 21)", 0, ()),
    (r"\b(?:falls|felled)\b", "says falls: defeated (rule 22)", re.I, ()),
    (r"\b(?:overshield|retaliate|braces|burning)\b", "a word rule 29 retires", re.I, ()),
    (r"\btakes?\s+(?:\d+|\{[A-Za-z_]+\})\s+damage\b", "says take N damage: hit for, suffer or lose (rule 39)", re.I, ()),
    (r"\b(?:entry|entries)\b", "says entry: component, a blank hardpoint (rule 29)", re.I, ()),
]
# Term names that are ordinary words wherever they stand lower-case (a component, a fight, the
# ground's kinds), so the lower-case check passes them by (the standard's rules 15 and 38).
LOWER_EXEMPT = {"Approach", "Buffed", "Carry", "Caught", "Component", "Composition", "Destroy", "Direct", "Drain", "Fight", "Fixed",
                "Formation", "Hardpoint", "Module", "Pack", "Parts", "Patrol", "Plain", "Ramp", "Reroll", "Road", "Roll", "Rough", "Ruins", "Seam",
                "Spawn", "Spent", "Strikes", "Targets", "Tear", "Tier", "Walk", "Water", "Crags", "Cliffs", "Mesas",
                "Towers", "Chasms"}
TIP_LONG = 500   # characters: past it a tip is flagged long (rule 24, precise and succinct)
# The standard's event labels (rules 10, 31 and 33), each then a capital: "Turn Start: Gain 1 Ward."
EVENT_LABEL = (r"^\s*((?:Turn|Round) (?:Start|End)|Commit|Hit|After Hit|Resolve|When [A-Za-z ]{1,24}|Hit By Weapon|"
               r"Reboot|Shield Broken|Hull Damaged|Skirmish Start|On Kill|At [0-9A-Za-z ]{1,16}):\s+([a-z])")


def lints(s, planned_terms, live_terms=()):
    out = []
    t = s["text"]
    if not t:
        return out
    # A foe has a face of its own; the word is the die's only on our side of the field.
    if not s["kind"].startswith(("foe_", "domain_")) and not (s["kind"] == "title" and s["key"] == "foes.entries") and re.search(r"\b(?:a|the|its|each|every|per|this|that|same|another|one|any|whose|which|blank|rolled) (?:\w+ )?face\b|\bfaces (?:on|of|that|which|are|is|show|roll)\b", t, re.I):
        out.append("says \"face\": the player sees no polyhedron, an entry is a component or an entry")
    if re.search(r"damaging weapon", t, re.I):
        out.append("says \"damaging weapon\": a weapon deals damage by definition")
    allowed = {"damage", "value"} if s["kind"] in ("foe_move", "passive", "module_text") else {"value"} if s["kind"] == "power" else set(s.get("fills") or [])
    if s["kind"] == "term":
        allowed |= {"caster", "move", "sprite"}   # a tip's who-laid-it, and a Countdown's Sprite and move, filled from the unit whose readout is open (KeywordTip.filled; {N} is its sum)
    allowed |= {"self"}   # the unit itself, by name where one is open, "this Frame" where none is (Templates.with_self; 27 November)
    for b in re.findall(r"\{([a-z_]+)\}", t):
        if b not in allowed:
            out.append("{%s} is filled by nothing here" % b)
    # A grant's block line opens on two spaces (text standard, rule 41), drawn in beside a bar.
    if t != t.strip() or "  " in re.sub(r"(?m)^  (?=\S)", "", t):
        out.append("stray spaces")
    if s["kind"] != "term":
        for name in planned_terms:
            if re.search(r"(?<![A-Za-z])%s(?![A-Za-z])" % re.escape(name), t):
                out.append("names %s, a term the engine does not run yet" % name)
    if s["kind"] in GAMEPLAY and s.get("shown", True):
        out += standard_lints(s["kind"], t, live_terms)   # a text nothing draws waits for its kind's pass
    return out


def standard_lints(kind, t, live_terms):
    """What a gameplay text breaks of the text standard (docs/text_standard.md), one flag a rule:
    flags only, for the Text tab's Flagged filter; the text stays as it is written."""
    out = []
    for pattern, said, flags, skip in RETIRED:
        if kind not in skip and re.search(pattern, t, flags):
            out.append(said)
    if re.search(r"\buntil (?:its|their) next turn\b", t, re.I):
        out.append("says until its next turn: a count with its tick (rule 12)")
    if re.search(r"\b[A-Z][A-Za-z]+(?: [A-Z][A-Za-z]+)* ×\s?(?:\d+|\{[A-Za-z_]+\})", t):
        out.append("writes ×N after a status: N Name in a sentence, Name N on a label (rule 16)")
    if re.search(r"\bApply\b[^.\n]*\bon hit\b", t, re.I):
        out.append("says Apply … on hit: whom gains it, under its event (rules 16 and 41)")
    if re.search(r"(?:\d|\{[A-Za-z_]+\})\s+[A-Za-z]+(?:\s+[A-Za-z]+)?\s+an?\s+(?:stack|turn|round|hit|hex|point|kill|use)\b", t):
        out.append("a rate says per, not a (rule 25)")
    if ";" in t:
        out.append("a semicolon: a sentence a line (rule 24)")
    if kind in SENTENCE_A_LINE and any(re.search(r"\S\.\s+[A-Z{\"“]", re.sub(r"^\s*\d+\.\s+", "", line).replace("vs. ", "vs "))
                                       for line in t.split("\n")):
        out.append("two sentences on a line: a sentence a line (rule 24)")
    for line in t.split("\n"):
        m = re.match(EVENT_LABEL, line)
        if m:
            out.append("%s: goes on with a capital after its label (rule 10)" % m.group(1))
            break
    for name in live_terms:
        words = name.split(" ")
        if name in LOWER_EXEMPT or name.lower() == name or any(w[:1].islower() for w in words[1:]):
            continue   # an ordinary word, or a name in sentence case (Front rank), lower-case mid-line by design
        if re.search(r"(?<![A-Za-z{])%s(?![A-Za-z}])" % re.escape(name.lower()), t):
            out.append("writes %s in lower case (rule 15)" % name)
    if kind == "term" and len(t) > TIP_LONG:
        out.append("long for a tip: %d characters (rule 24, precise and succinct)" % len(t))
    return out


def load_ledger():
    p = os.path.join(ROOT, LEDGER)
    if not os.path.exists(p):
        return {"signed": {}}
    return json.load(open(p, encoding="utf-8"))


LEDGER_ABOUT = ("Who wrote each shown text (tools/hangar_text.py; the hangar's Text tab). signed: a slot's id -> by (\"ryan\": Ryan wrote it, "
                "the corpus docs/voice.md is drawn from; \"ok\": a session's draft he accepted as it stands), text (as he signed it), mech (the "
                "mechanics it described then) and on (the day). A slot not named here is a draft. Written by the fold alone, from his marks on "
                "the page: a session never signs a text for him, and one that changes a signed text leaves the signature as it is, so the page "
                "shows him the change.")


def save_ledger(ledger):
    signed = {k: ledger["signed"][k] for k in sorted(ledger["signed"])}
    with open(os.path.join(ROOT, LEDGER), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"_about": LEDGER_ABOUT, "signed": signed}, f, indent=1, ensure_ascii=False)
        f.write("\n")


def stamp():
    import subprocess
    try:
        head = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT, capture_output=True, text=True).stdout.strip()
        dirty = subprocess.run(["git", "status", "--porcelain", "--", "content", "sim", LEDGER], cwd=ROOT, capture_output=True, text=True).stdout.strip()
        return head + ("+edits" if dirty else "")
    except OSError:
        return "unknown"


def inventory():
    """Every slot with its signature laid on: (slots, groups, problems)."""
    slots, groups, problems = content_slots()
    ids = [s["id"] for s in slots]
    if len(set(ids)) != len(ids):
        problems.append("two slots share an id: " + ", ".join(sorted(set(i for i in ids if ids.count(i) > 1))[:5]))
    ledger = load_ledger()
    by_id = {s["id"]: s for s in slots}
    for sid, sig in ledger["signed"].items():
        if sid not in by_id:
            problems.append("%s: the ledger signs a slot that is gone (%s); a rename moves its ledger line with it (%s)" % (LEDGER, sid, "python3 tools/hangar_text.py --check"))
        elif sig.get("by") not in ("ryan", "ok") or not isinstance(sig.get("text"), str):
            problems.append("%s: %s is not a signature (by ryan or ok, with its text)" % (LEDGER, sid))
    vocab = load("vocabulary")["entries"]
    live_names = {e["name"] for e in vocab if e.get("status") == "implemented"}
    planned = sorted({e["name"] for e in vocab if e.get("status") != "implemented" and e.get("name") and e["name"] not in live_names and len(e["name"]) > 3})
    live_terms = sorted(n for n in live_names if n and len(n) > 2)
    for s in slots:
        sig = ledger["signed"].get(s["id"])
        s["by"] = sig["by"] if sig else ""
        s["on"] = sig.get("on", "") if sig else ""
        # His words as he signed them, kept only where a session has since changed them.
        s["signed"] = sig["text"] if sig and sig["text"] != s["text"] else None
        s["mech_was"] = sig.get("mech", "") if sig and sig.get("mech", "") != s["mech"] else None
        s["lints"] = lints(s, planned, live_terms)
    return slots, groups, problems


def build(check_only=False):
    slots, groups, problems = inventory()
    if not check_only and not problems:
        os.makedirs(os.path.dirname(os.path.join(ROOT, OUT)), exist_ok=True)
        with open(os.path.join(ROOT, OUT), "w", encoding="utf-8", newline="\n") as f:
            json.dump({"_about": "Every shown text as the hangar's Text tab reads it, written by tools/hangar_text.py: the kinds, the groups (a maker, a domain, a category) and one slot a text, its signature from docs/hangar/text.json laid on.",
                       "stamp": stamp(), "kinds": KINDS, "groups": groups, "not_listed": NOT_LISTED, "slots": slots}, f, ensure_ascii=False, separators=(",", ":"))
    return slots, groups, problems


def state_of(s):
    if s["by"]:
        if s["signed"] is not None:
            return "moved"
        if s["mech_was"] is not None:
            return "stale"
        return "yours" if s["by"] == "ryan" else "passed"
    return "draft" if s["text"] else "empty"


def counts(slots):
    kinds = {k["id"]: k for k in KINDS}
    order = ["yours", "passed", "moved", "stale", "draft", "empty"]
    rows = {}
    for s in slots:
        r = rows.setdefault(s["kind"], {"shown": dict.fromkeys(order, 0), "unshown": dict.fromkeys(order, 0)})
        r["shown" if s["shown"] else "unshown"][state_of(s)] += 1
    w = max(len(k["label"]) for k in KINDS)
    print("%-*s  %s   not drawn yet" % (w, "shown in game", "  ".join("%6s" % o for o in order)))
    for k in KINDS:
        r = rows.get(k["id"])
        if r:
            print("%-*s  %s   %d" % (w, kinds[k["id"]]["label"], "  ".join("%6d" % r["shown"][o] for o in order), sum(r["unshown"].values())))
    flagged = [s for s in slots if s["lints"]]
    if flagged:
        print("%d slot%s with a flag:" % (len(flagged), "" if len(flagged) == 1 else "s"))
        for s in flagged[:40]:
            print("  %s: %s" % (s["id"], "; ".join(s["lints"])))


# ------------------------------------------------------------------ the corpus
def write_corpus(slots):
    """docs/voice.md: Ryan's own texts by kind, as he signed them: his voice is the game's, whoever
    made the piece (1 December: "Codex entries and flavour are in my voice")."""
    kinds = {k["id"]: k for k in KINDS}
    _s, groups, _p = content_slots()
    mine = [s for s in slots if s["by"] == "ryan"]
    out = ["# Ryan's voice", "",
           "Generated by `tools/hangar_text.py` from `docs/hangar/text.json`: every shown text Ryan has signed",
           "as his own on the hangar's Text tab, as he signed it, by kind. Read the kind you are about to draft",
           "before writing any shown text; a draft is written to sit beside these and is never signed for him.",
           "Codex and flavour are in his voice whoever made the piece (1 December: \"Codex entries and flavour",
           "are in my voice\"); a maker's voice (content/chassis.json's makers) is for that maker's own messages",
           "to the player alone. A text he only passed (a session's draft accepted as it stands) is not here: it",
           "is fit to ship, not his hand.", ""]
    if not mine:
        out += ["Nothing signed yet.", ""]
    for k in KINDS:
        rows = [s for s in mine if s["kind"] == k["id"]]
        if not rows:
            continue
        out += ["## %s" % k["label"], "", k["what"] + (" " + k["where"] if k["where"] else ""), ""]
        for s in rows:
            text = s["signed"] if s["signed"] is not None else s["text"]
            head = s["name"] + (", " + s["sub"] if s["sub"] else "")
            out += ["- **%s**%s: %s" % (head, " (changed by a session since)" if s["signed"] is not None else "", " ".join(text.split()))]
        out += [""]
    with open(os.path.join(ROOT, CORPUS), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out).rstrip("\n") + "\n")
    return len(mine)


# ------------------------------------------------------------------ the fold
MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]


def load_inbox(path):
    """The page's documents as ArtifactData's list saved them (a file each, or one list)."""
    paths = sorted(glob.glob(os.path.join(path, "**", "*.json"), recursive=True)) if os.path.isdir(path) else [path]
    out = []
    for p in paths:
        j = json.load(open(p, encoding="utf-8"))
        if isinstance(j, dict) and isinstance(j.get("documents", j.get("docs")), list):
            j = j.get("documents", j.get("docs"))
        items = j if isinstance(j, list) else [j]
        for it in items:
            if not isinstance(it, dict):
                continue
            data = it["data"] if isinstance(it.get("data"), dict) and "slot" not in it else it
            nid = it.get("id") or it.get("doc_id") or (os.path.splitext(os.path.basename(p))[0] if len(items) == 1 else None)
            out.append(dict(data, id=nid, version=it.get("version", data.get("version"))))
    return [n for n in out if n.get("slot")]


def _down(node, part):
    """One step along a slot's path: an object's key, or a list's item by its id (a foe's move, a
    machine's branch) or by its place (a branch's step)."""
    if isinstance(node, dict):
        return node.get(part)
    if isinstance(node, list):
        if part.isdigit():
            return node[int(part)] if int(part) < len(node) else None
        return next((a for a in node if isinstance(a, dict) and a.get("id") == part), None)
    return None


def get_at(entry, path):
    """A slot's value inside its entry: a dotted path, a foe's move and a branch by its id, a step
    by its place."""
    node = entry
    for part in path.split("."):
        node = _down(node, part)
        if node is None:
            return None
    return node


def set_at(entry, path, value):
    parts = path.split(".")
    node = entry
    for part in parts[:-1]:
        node = _down(node, part)
    node[parts[-1]] = value


def replace_in_file(raw, key, entry_id, path, old, new):
    """The file's text with one slot's string replaced and nothing else moved: content is laid out
    by hand in places, so the literal is swapped where it stands, and the result is read back and
    held to the one change. Returns the new text, or None when no spot gives exactly that change."""
    fname, lname = key.split(".")
    want = json.loads(raw)
    target = next((e for e in want[lname] if e.get("id") == entry_id), None)
    if target is None or get_at(target, path) != old:
        return None
    set_at(target, path, new)
    field = path.split(".")[-1]
    lit = lambda s: json.dumps(s, ensure_ascii=False)
    for old_lit in {lit(old), json.dumps(old)}:
        for m in re.finditer(r'"%s":\s*%s' % (re.escape(field), re.escape(old_lit)), raw):
            cand = raw[:m.start()] + m.group(0)[:len(m.group(0)) - len(old_lit)] + lit(new) + raw[m.end():]
            try:
                if json.loads(cand) == want:
                    return cand
            except ValueError:
                pass
    return None


def day_of(n):
    if n.get("day"):
        return n["day"]
    m = re.match(r"(\d{4})-(\d\d)-(\d\d)", n.get("updated") or "")
    return "%d %s" % (int(m.group(3)), MONTHS[int(m.group(2)) - 1]) if m else "undated"


def fold(path, dry=False):
    """Lay the page's documents onto content and the ledger. Returns (done, held, notes): done the
    documents fully landed, held those that could not land and why, notes his words for a session."""
    slots, _g, problems = inventory()
    if problems:
        sys.exit("\n".join(problems))
    by_id = {s["id"]: s for s in slots}
    ledger = load_ledger()
    raws = {n: read("content/%s.json" % n) for n in FILES}
    done, held, notes = [], [], []
    for n in load_inbox(path):
        s = by_id.get(n["slot"])
        if s is None:
            held.append((n, "no such slot now (renamed or removed since he wrote it)"))
            continue
        text = n.get("text")
        said = []
        if isinstance(text, str) and text != s["text"]:
            if not s["edit"]:
                held.append((n, "the text is the code's (%s): change it there by hand, with its tests" % s["facts"]))
                continue
            fname = s["key"].split(".")[0]
            new_raw = replace_in_file(raws[fname], s["key"], s["entry"], s["path"], s["text"], text)
            if new_raw is None:
                held.append((n, "could not place the change in content/%s.json; apply it by hand" % fname))
                continue
            if isinstance(n.get("base"), str) and n["base"] != s["text"]:
                said.append("a session had changed it since he read it (he read: %s)" % json.dumps(n["base"], ensure_ascii=False))
            raws[fname] = new_raw
            s["text"] = text
            said.append("text")
        mark = n.get("mark", "")
        if mark in ("ryan", "ok"):
            # The mechanics as the page showed them to him, so a change since reads as stale.
            ledger["signed"][s["id"]] = {"by": mark, "text": s["text"], "mech": n.get("mech", s["mech"]) if not said else s["mech"], "on": day_of(n)}
            said.append("signed his" if mark == "ryan" else "passed")
        elif mark == "draft":
            if ledger["signed"].pop(s["id"], None) is not None:
                said.append("unsigned")
        elif said and s["id"] in ledger["signed"]:
            # His own change to a text he had signed, with no new mark: the signature follows it.
            ledger["signed"][s["id"]].update(text=s["text"], mech=s["mech"], on=day_of(n))
        if n.get("note"):
            notes.append((n, s))
        n["did"] = ", ".join(said) or ("nothing to land" if not n.get("note") else "note")
        # A note is a session's task: its document stays until the session has answered it.
        (held if n.get("note") else done).append((n, "its note waits for a session") if n.get("note") else n)
    if not dry:
        for fname, raw in raws.items():
            if raw != read("content/%s.json" % fname):
                open(os.path.join(ROOT, "content", "%s.json" % fname), "w", encoding="utf-8", newline="\n").write(raw)
        save_ledger(ledger)
        slots, _g, problems = inventory()
        if problems:
            sys.exit("after the fold:\n" + "\n".join(problems))
        write_corpus(slots)
    return done, held, notes


def fold_main(path, dry):
    if not os.path.exists(path):
        print("nothing to fold: no %s (ArtifactData's list saves no folder for an empty collection)" % path)
        return
    done, held, notes = fold(path, dry)
    print("%s %d:" % ("would fold" if dry else "folded", len(done)))
    for n in done:
        print("  %s: %s" % (n["slot"], n["did"]))
    if held:
        print("held %d (each stays on the page):" % len(held))
        for n, why in held:
            print("  %s: %s%s" % (n["slot"], why, " (%s)" % n["did"] if n.get("did") and n["did"] != "note" else ""))
    if notes:
        print("his notes %d (answer each in the work, then clear its document):" % len(notes))
        for n, s in notes:
            print("  %s [%s, %s]: %s" % (n["slot"], s["name"] + (", " + s["sub"] if s["sub"] else ""), day_of(n), " ".join(str(n["note"]).split())))
    if done and not dry:
        writes = [dict({"op": "delete", "collection": "text", "doc_id": n["id"]}, **({"if_version": n["version"]} if n.get("version") else {})) for n in done]
        print("clear the folded with ArtifactData batch, writes:")
        print(json.dumps(writes))
        print("then: git diff content docs/hangar/text.json docs/voice.md, the tests, python3 tools/hangar_data.py, commit, republish the hangar")


def main():
    if "--fold" in sys.argv:
        k = sys.argv.index("--fold")
        if k + 1 >= len(sys.argv):
            sys.exit("--fold wants the folder ArtifactData's list wrote the text collection to")
        fold_main(sys.argv[k + 1], "--dry" in sys.argv)
        return
    check_only = "--check" in sys.argv
    slots, _groups, problems = build(check_only)
    if problems:
        print("\n".join(problems), file=sys.stderr)
        sys.exit(1)
    if "--corpus" in sys.argv:
        print("%d of his texts in %s" % (write_corpus(slots), CORPUS))
        return
    counts(slots)
    print("%d slots%s" % (len(slots), "" if check_only else " in " + OUT))


if __name__ == "__main__":
    main()
