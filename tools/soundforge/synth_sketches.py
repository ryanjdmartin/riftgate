"""The shipped tracks on synthetic voices, for Ryan's ear (29 December):

  "I'd like to explore what Far Bank could sound like as a more digital, finale-level track for the
  final capital defense and/or true final boss. The current version was written with instruments
  that reflected the original esoteric Eldritch enemy, not the retro JRPG one. I want to explore
  instrument and sound sets that fit the enemy faction better. This also somewhat applies to night
  shift."

  "I also want to hear a version of hold the line with a more synthetic bass everywhere where we
  have the Omnific one, and a version with the finger bass from C replacing Omnific everywhere. I
  want to explore using instruments with more of a synth edge everywhere, as it matches the visuals
  and setting more than faux-real instruments."

Every row is a shipped half's own groove call, captured as the pairs' scripts capture one, with
voices changed and no note moved (but a finale row's added layer), from the shipped half's seed, so
a row differs from what ships only by what its title names. The voices are synth_voices.py's.

  The Far Bank    the battle half on each of the four sets (console, fm, pulse, synth): every
                  orchestral seat, the choir, the strings, the hit and the kit. Then each again with
                  a finale layer over it (FINALE): an arpeggio in sixteenths over the harp and the
                  roots pulsing in eighths through the lift and the climax, an organ under the
                  climax and its closer. The layer adds instruments, never loudness or a faster drum (the bible's
                  music row: "Boss themes are epic, not intense").
  Night Shift     both halves with the faux-real voices on synthesisers (HUMAN): the basses, the
                  guitars, the plucked string, the choir; then with the kit on a drum machine too.
  Hold The Line   the battle half with the Omnific bass, wherever it plays, on the bass synthesiser,
                  on the track's own crunch synth, and on the fingers bass of the lifts; then with
                  every faux-real voice on a synthesiser.

A new voice takes the level of the voice it replaces, by measurement: each group of voices that
changes is rendered alone both ways and the new one's gain set halfway between meeting the old
one's level in full and meeting it through the phone model (the pairs' rule, "met halfway"); a drum
the same by its loudest 50 ms. A row is then brought to the shipped half's own level. Nobody has
heard these: the levels are measured and the timbres are first cuts.

    tools/spriter/.venv/bin/python tools/soundforge/synth_sketches.py            # every row, then the page into out/synth/
    tools/spriter/.venv/bin/python tools/soundforge/synth_sketches.py far hold   # those tracks' rows (a row's id begins with what is named; a job renders the rows that share its levelling)
    tools/spriter/.venv/bin/python tools/soundforge/synth_sketches.py page       # the manifest and the page from the rows rendered

The page is synth_page.html, copied in as index.html: publish it with manifest.json and the rows'
files.
"""
import json
import math
import os
import shutil
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import forge as F  # noqa: E402
import pair_sketches as P  # noqa: E402
import hold_sketches as H  # noqa: E402
import night_sketches as N  # noqa: E402
import synth_voices as S  # noqa: E402
from phone_sketches import phone_model  # noqa: E402

OUT = os.path.join(F.OUT_SKETCH, "synth")
PAGE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "synth_page.html")
KBPS = 160


# ---------------------------------------------------------------- levels

def phone(x):
    """A signal through the phone model, on a length its filters are quick at."""
    with P.Patched(_filter=S.fast_filter):
        return phone_model(x)


def levels(x):
    """A signal's level in full and through the phone model."""
    return F.mean_level(x), F.mean_level(phone(x))


def hit_levels(sound):
    """A drum's loudest 50 ms in full and through the phone model, over its variants, as the groove
    plays it: a sample over full scale it brings down to full scale (`pick`). Read raw, Night
    Shift's toms, which peak at 4.4, measured 13 dB over what they play at, and the machine's toms
    came in that far over them."""
    out = []
    for s in sound if isinstance(sound, list) else [sound]:
        s = np.concatenate([s / max(1.0, float(np.max(np.abs(s)))), np.zeros(F.n_of(0.2))])
        out.append((F.loudness(s), F.loudness(phone(s))))
    return tuple(float(np.mean(v)) for v in zip(*out))


def meet(old, new):
    """The gain that brings `new` halfway between `old`'s level in full and on a phone."""
    return 10.0 ** (((old[0] - new[0]) + (old[1] - new[1])) / 40.0)


def solo(call, voices=(), pads=()):
    """A call's named voices and pads alone, without its drums, up to its master and no further. For
    measuring: its filters run on a fast length (a track's own takes each of them seven seconds), so
    its last milliseconds differ from a render's."""
    kw = dict(call, drums={}, voices=list(voices), pad=list(pads) or None)
    with P.Patched(_filter=S.fast_filter):
        return H.unmastered(kw)[0]


# ---------------------------------------------------------------- a call, revoiced

def revoice(call, groups, said=None):
    """`call` with each group's voices or pads changed and levelled. A group is (label, kind, test,
    change): every entry of `kind` ("voices" or "pad") that `test` passes becomes `change(entry)`,
    and the group's new entries together take its old ones' level (`meet`). Entries keep their
    places, so every other voice keeps its humanising."""
    new = dict(call, voices=list(call["voices"]), pad=list(call.get("pad") or []))
    state = F.RNG.bit_generator.state
    for label, kind, test, change in groups:
        idx = [i for i, e in enumerate(call[kind] or []) if test(e)]
        if not idx:
            continue
        old = [call[kind][i] for i in idx]
        fresh = [change(dict(e)) for e in old]
        which = {"voices": "voices", "pad": "pads"}[kind]
        F.RNG.bit_generator.state = state
        was = levels(solo(call, **{which: old}))
        F.RNG.bit_generator.state = state
        now = levels(solo(new, **{which: fresh}))
        g = meet(was, now)
        for i, e in zip(idx, fresh):
            new[kind][i] = dict(e, gain=round(e.get("gain", 0.4) * g, 4))
        if said is not None:
            said.append("%-22s %2d  %+5.1f dB (full %+.1f, phone %+.1f)" % (label, len(idx), 20.0 * math.log10(g), was[0] - now[0], was[1] - now[1]))
    F.RNG.bit_generator.state = state
    return new


def to_inst(name, **params):
    def change(e):
        e["inst"] = name
        if params or "params" in e:
            e["params"] = dict(params)
        return e
    return change


def whole_levels(sound):
    """A drum's whole energy in full and through the phone model, as the groove plays it."""
    out = []
    for s in sound if isinstance(sound, list) else [sound]:
        s = np.concatenate([s / max(1.0, float(np.max(np.abs(s)))), np.zeros(F.n_of(0.2))])
        out.append(tuple(10.0 * math.log10(float(np.sum(v ** 2)) + 1e-12) for v in (s, phone(s))))
    return tuple(float(np.mean(v)) for v in zip(*out))


def rekit(call, sounds, seats, said=None, ring=()):
    """`call`'s kit with each drum in `seats` (drum: (seat, pitch)) on `sounds`' seat, at the level of
    the drum it replaces (its loudest 50 ms, halfway between full and a phone). A drum in `ring` is
    one whose weight is its tail (The Far Bank's kick booms for 3.8 s, a machine's for 0.4): its
    gain is halfway between that and the one that matches its whole energy, or the short drum
    arrives with a third of the boom's sub and the track's bottom goes."""
    kit = dict(call["kit"])
    for drum, seat in seats.items():
        if drum not in kit or drum not in call["drums"]:
            continue
        entry = kit[drum]
        sound = sounds[seat] if isinstance(seat, str) else seat()
        g = meet(hit_levels(entry[0]), hit_levels(sound))
        if drum in ring:
            g = math.sqrt(g * meet(whole_levels(entry[0]), whole_levels(sound)))
        kit[drum] = (sound, entry[1] * g) + tuple(entry[2:])
        if said is not None:
            said.append("%-22s     %+5.1f dB" % ("kit " + drum, 20.0 * math.log10(g)))
    return dict(call, kit=kit)


# ---------------------------------------------------------------- The Far Bank

FAR = "music_far_bank"
FAR_SEATS = {"kick": "kick", "kick_soft": "kick", "snare": "snare", "hat": "hat", "open": "open", "timp": "low"}
# The finale layer: what a set adds over the track as written. The arpeggio rolls up the bar's chord
# and back in sixteenths, an octave over the harp's figure (in its octave the two were one blur on
# paper: the same chord's notes in the same register at twice the pace); the roots pulse in eighths
# under it; the organ holds the chord. Each comes in at a level against a voice the track already
# has there, measured as a swap's is: the arpeggio at the harp's figure's level in the climax, the
# pulse 1.5 dB under the contrabass's line there, the organ at the climax's choir's. The first cut
# had them 2 to 3 dB under and the arpeggio in the harp's octave, and the layer moved the climax's
# level on a phone by 0.2 dB: too timid to judge, so it starts hotter (CLAUDE.md's lean).
ARP = "0123432101234321"
ARP_OCTAVE = 3
PULSE = "0.0.0.0.0.0.0.0."
FINALE = {"arp": ("CG", 0.0), "pulse": ("CG", -1.5), "organ": ("GH", 0.0)}
FINALE_SAID = ("; over it the finale layer: an arpeggio in sixteenths an octave over the harp and the roots pulsing in eighths through the lift and the climax, "
               "an organ under the climax and its closer")


def far_groups(st):
    groups = [(old, "voices", (lambda e, o=old: e["inst"] == o and e.get("mode", "riff") != "stab"), to_inst(new)) for old, new in st["notes"].items()]
    groups += [(old, "voices", (lambda e, o=old: e["inst"] == o and e.get("mode") == "stab"), to_inst(new)) for old, new in st["stabs"].items()]
    groups += [(old + " pad", "pad", (lambda e, o=old: e["inst"] == o), to_inst_pad(new)) for old, new in st["pads"].items()]
    return groups


def to_inst_pad(name):
    def change(e):
        e["inst"] = name
        return e
    return change


def in_sections(entry, sections):
    """A voice's part in `sections` alone."""
    return dict(entry, pat={s: p for s, p in entry["pat"].items() if s in sections})


def far_finale(call, st, said=None):
    """The finale layer over a revoiced call, each part levelled against its reference in the climax."""
    state = F.RNG.bit_generator.state

    def level_of(**which):
        F.RNG.bit_generator.state = state
        return levels(solo(call, **which))
    voices, pads = list(call["voices"]), list(call["pad"])
    harp = [in_sections(v, "G") for v in call["voices"] if v["inst"] == st["notes"]["harp"] and "G" in v["pat"]]
    bass = [in_sections(v, "G") for v in call["voices"] if v["inst"] == st["notes"]["contrabass"] and "G" in v["pat"]]
    choir = [p for p in call["pad"] if p["inst"] == st["pads"]["choir"] and p.get("sections") == "G" and p.get("vowel")]   # the choir's, where a set gives the strings the same voice
    parts = (("arp", {"inst": st["arp"], "mode": "chord", "octave": ARP_OCTAVE, "dur": 1.0, "gain": 0.2}, ARP, harp),
             ("pulse", {"inst": st["bass"], "mode": "chord", "octave": 0, "dur": 1.6, "gain": 0.3}, PULSE, bass))
    for name, voice, pat, ref in parts:
        sections, db = FINALE[name]
        g = meet(level_of(voices=ref), level_of(voices=[dict(voice, pat={"G": pat})])) * 10.0 ** (db / 20.0)
        voices.append(dict(voice, gain=round(voice["gain"] * g, 4), pat={s: pat for s in sections}))
        if said is not None:
            said.append("%-22s     %+5.1f dB" % ("finale " + name, 20.0 * math.log10(g)))
    sections, db = FINALE["organ"]
    organ = {"inst": st["organ"], "gain": 0.15, "sections": "G"}
    g = meet(level_of(pads=choir), level_of(pads=[organ])) * 10.0 ** (db / 20.0)
    pads.append(dict(organ, gain=round(organ["gain"] * g, 4), sections=sections))
    if said is not None:
        said.append("%-22s     %+5.1f dB" % ("finale organ", 20.0 * math.log10(g)))
    F.RNG.bit_generator.state = state
    return dict(call, voices=voices, pad=pads)


def far_rows(which):
    """A set's two rows, the track as written and with the finale layer, on one levelling."""
    st = S.SETS[which]
    said = []
    F.seed(FAR)
    call = P.recipe_call(F.music_far_bank)
    sounds = st["kit"]()
    kept = {k: v for k, v in (call.get("swap") or {}).items() if k not in st["notes"] and k not in st["pads"] and k not in st["stabs"]}
    new = revoice(call, far_groups(st), said)
    new = rekit(dict(new, swap=kept or None, air=st["air"] or call["air"]), sounds, FAR_SEATS, said, ring=("kick", "kick_soft"))
    state = F.RNG.bit_generator.state

    def mixed(kw):
        F.RNG.bit_generator.state = state
        x = F.groove(**kw)
        if st["top"]:
            x = F.lp(x, st["top"], order=3)
        return S.echo(x, *st["echo"]) if st["echo"] else x
    yield "far_" + which, mixed(new), said
    more = []
    yield "far_" + which + "_finale", mixed(far_finale(new, st, more)), said + more


FAR_SAID = {
    "console": ("The console's sampler", "Looped samples for the strings, the brass, the harp, the choir and a tubular bell, each one fixed tone with a late, regular vibrato; an orchestra hit at a low rate; a sampled kit with a gated snare; the chip's echo in the room's place and a dull top. The set nearest the foes' sprites."),
    "fm": ("The FM board", "Four operators: brass that blats, a glassy lead on the violins' tune, a bass with a knock on its front under it, a plucked key for the harp, a sung pad made of operators, the bells as they were (they were FM already); an FM kit with the noise channel for the snare. Dry."),
    "pulse": ("Pulse waves", "The eight-bit end: a quarter pulse on the tune, a square for the horns, a stepped triangle for every bass line, an eighth pulse for the harp and the bells, each pad a chord arpeggiated on one channel, noise for the kit. No room."),
    "synth": ("A synthesiser's orchestra", "Stacked saws on the tune and the low strings, a filter opening on the brass, a plucked filter for the harp, a saw-and-pulse bass, the stack through a vowel for the choir, the bells as they were; a drum machine's kit with a gated snare. The track's own room."),
}


# ---------------------------------------------------------------- the human side

def is_bass(e):
    return e["inst"] == "real_bass"


def is_omnific(e):
    return is_bass(e) and (e.get("params") or {}).get("preset") == "active"


def bass_groups(test, change, label):
    """One group an octave and a kind (a line, or a power chord: the root and its fifth), so each
    meets its own old level."""
    out = []
    for octave in (-1, 0, 1):
        for fifth in (False, True):
            out.append(("%s %+d%s" % (label, octave, " chords" if fifth else ""), "voices",
                        (lambda e, o=octave, f=fifth: test(e) and e.get("octave", 0) == o and bool((e.get("params") or {}).get("fifth")) == f),
                        change))
    return out


def bass_to(inst, **params):
    def change(e):
        fifth = bool((e.get("params") or {}).get("fifth"))
        e["inst"], e["params"] = inst, dict(params, fifth=fifth)
        return e
    return change


def is_guitar(e, muted):
    return e["inst"] == "guitar_real" and e.get("mode", "riff") == "riff" and bool((e.get("params") or {}).get("mute", True)) == muted


# The human side's faux-real voices and the synthesiser in each one's seat: the palm-muted guitar on
# a sequencer's saw, the ringing and the lead guitar on the stacked-saw lead, the plucked string on
# the plucked filter, the struck guitar chords on the stack, the choir on the stack through a vowel,
# and every bass guitar on the bass synthesiser.
HUMAN = ([("muted guitar %+d" % o, "voices", (lambda e, o=o: is_guitar(e, True) and e.get("octave", 0) == o), to_inst("va_seq")) for o in (-1, 0, 1)]
         + [("ringing guitar %+d" % o, "voices", (lambda e, o=o: is_guitar(e, False) and e.get("octave", 0) == o), to_inst("va_lead")) for o in (-1, 0, 1)]
         + [("lead guitar", "voices", lambda e: e["inst"] in ("lead_real", "guitar_one", "lead_power"), to_inst("va_lead")),
            ("plucked string", "voices", lambda e: e["inst"] == "pluck", to_inst("va_pluck")),
            ("guitar chords", "voices", lambda e: e.get("mode") == "stab" and e["inst"] in ("guitar_chord", "guitar_hold"), to_inst("va_chord")),
            ("choir pad", "pad", lambda e: e["inst"] in ("choir", "choir_real"), to_inst_pad("va_vox"))]
         + bass_groups(is_bass, bass_to("synth_bass"), "bass"))
# The drum machine under a band: its kick tight and tuned deep, its pitch falling fast and its thump
# low, which is the shipped kick's balance (16 dB between its level in full and on a phone, an eighth
# of its energy between 80 and 300 Hz). The orchestra's long kick, and then a tight one on the same
# tuning, put three times that share into 80 to 300 Hz, and Night Shift's battle half at the shipped
# level played 3.7 dB down on a phone, everything over the kick turned down to make room for it.
TIGHT = dict(decay=0.1, base=42.0, sweep=150.0, fall=0.012, knock=0.15)
HALF_OPEN = 0.12   # the half-open hat's length: the machine's open hat shut early (its closed one in that seat came up 7.8 dB to meet it, a tick)
MACHINE_SEATS = {"kick": lambda: F.variants(lambda p: S.va_kick(p, **TIGHT)), "kick_hard": lambda: F.variants(lambda p: S.va_kick(p, **TIGHT)),
                 "snare": "snare", "hat": "hat", "open": "open", "hat_open": "open",
                 "hat_half": lambda: F.variants(lambda p: S.va_hat(True, p)[:F.n_of(HALF_OPEN)] * F.env_pts(F.n_of(HALF_OPEN), [(0.0, 1.0), (HALF_OPEN * 0.6, 1.0), (HALF_OPEN, 0.0)])),
                 "tom": lambda: F.variants(lambda p: S.va_tom(p * 2.3)), "tom2": lambda: F.variants(lambda p: S.va_tom(p * 1.6))}
HUMAN_SAID = "the palm-muted guitar on a sequencer's saw, the ringing and lead guitars on a stacked-saw lead, the struck guitar chords on the stack, the plucked string on a plucked filter, the choir on saws through a vowel, every bass guitar on the bass synthesiser"
# Night Shift's battle half as it ships plays no guitar line (every guitar_real voice in its call is silent), so
# its row moves less than HUMAN names.
NIGHT_SAID = "Every bass guitar on the bass synthesiser (the fingers on the rhythms and the walk, the lead line over them), the plucked string's arpeggio on a plucked filter, the ringing guitar chord on the stack, the breakdown's choir on saws through a vowel. The piano, the chime, the synth leads, the crunch synth and the sub were synthesisers already."

HOLD = H.NAME
HOLD_ROWS = {
    "synth": ("The Omnific on the bass synthesiser", bass_groups(is_omnific, bass_to("synth_bass"), "omnific"), False,
              "Every Omnific part, the low roots and the power chords over them, on a bass synthesiser: two saws and a pulse under a filter that snaps shut after the front, the lows clean and the rest driven as the bass's amp drove them. The fingers bass in the lifts and the seven as it was."),
    "crunch": ("The Omnific on the crunch synth", bass_groups(is_omnific, bass_to("crunch_chord", drive=3.5, cutoff=800.0), "omnific"), False,
               "The same parts on the track's own crunch synth, the voice K's walk plays: a second answer to \"more synthetic\", rougher and darker than the first."),
    "fingers": ("The Omnific on the fingers bass", bass_groups(is_omnific, bass_to("real_bass", preset="finger", amp="modern"), "omnific"), False,
                "The same parts on the lifts' bass: the fingers into the modern drive, the power chords played as the Omnific played them, the root and its fifth into one amp."),
    "all": ("Every faux-real voice on a synthesiser", HUMAN, False,
            "The Omnific and the fingers on the bass synthesiser, and with them " + HUMAN_SAID.split(", every bass")[0] + ". The kit, the piano, the chime, the keys lead and the sub as they were."),
}


def hold_call():
    F.seed(HOLD)
    call = H.copied(H.call_on(H.FORM_28, H.METER))
    H.round32()(call)
    return call


def hold_rows(which):
    said = []
    new = revoice(hold_call(), HOLD_ROWS[which][1], said)
    yield "hold_" + which, F.groove(**new), said


NIGHT = N.NAME


def night_rows(half):
    """A half's two rows, its kit as it was and on a drum machine, on one levelling."""
    said = []
    F.seed(NIGHT + "_battle" if half == "battle" else NIGHT)
    call = P.recipe_call(N.battle if half == "battle" else N.map_half)
    sounds = S.SETS["synth"]["kit"]()
    new = revoice(call, HUMAN, said)
    state = F.RNG.bit_generator.state
    yield "night_" + half, F.groove(**new), said
    more = []
    new = rekit(new, sounds, MACHINE_SEATS, more)
    F.RNG.bit_generator.state = state
    yield "night_" + half + "_kit", F.groove(**new), said + more


# ---------------------------------------------------------------- the rows

def shipped(name):
    return os.path.join(P.AUDIO, name + ".wav")


# Each track: its id, title, the shipped file its rows are levelled to and listed beside, and its rows:
# (id, title, note, the render).
def tracks():
    far = [("far_" + k + ("_finale" if fin else ""), FAR_SAID[k][0] + (", with the finale layer" if fin else ""),
            FAR_SAID[k][1] + (FINALE_SAID.replace("; over it", " Over it") + "." if fin else ""), ("far", k))
           for k in S.SETS for fin in (False, True)]
    hold = [("hold_" + k, v[0], v[3], ("hold", k)) for k, v in HOLD_ROWS.items()]
    night_b = [("night_battle", "The faux-real voices on synthesisers", NIGHT_SAID + " The kit as it was.", ("night", "battle")),
               ("night_battle_kit", "And the kit on a drum machine", "The same, with the kick, the snare, the hats and the toms on a drum machine, the kick tight and the snare gated; the cymbals as they were.", ("night", "battle"))]
    night_m = [("night_map", "The faux-real voices on synthesisers", "The map half has one, the breakdown's choir, on saws through a vowel (B, 1:20); everything else it plays was a synthesiser already. The kit as it was.", ("night", "map")),
               ("night_map_kit", "And the kit on a drum machine", "The same, with the kick, the snare and the hats on a drum machine.", ("night", "map"))]
    return [
        {"id": "far", "title": "The Far Bank", "half": "battle half", "shipped": FAR, "rows": far,
         "sections": [(s, t0, what) for s, _b0, _b1, t0, what in F.sections(FAR)[0]]},
        {"id": "hold", "title": "Hold The Line", "half": "battle half", "shipped": HOLD, "rows": hold,
         "sections": [(e["section"], e["at"], e["what"]) for e in H.sections_of(H.FORM_28, H.METER, F.MUSIC[HOLD]["bpm"], H.NAMES_R32)[0]]},
        {"id": "night_battle", "title": "Night Shift", "half": "battle half", "shipped": NIGHT + "_battle", "rows": night_b,
         "sections": [(s, t0, N.TURNS_SAID.get(s, "")) for s, _b0, _b1, t0 in N.sections_on(N.FORM10)[0]]},
        {"id": "night_map", "title": "Night Shift", "half": "map half", "shipped": NIGHT, "rows": night_m,
         "sections": [(s, t0, N.MAP_SAID.get(s, "")) for s, _b0, _b1, t0 in N.sections_on(N.FORM10)[0]]},
    ]


def wav_path(rid):
    return os.path.join(OUT, rid + ".wav")


def render(job):
    """One job's rows, in a worker (a set's two, a half's two, or a row alone): each rendered,
    brought to its shipped half's level (halfway between full and a phone, as a voice is: a row
    with less under 80 Hz than the shipped half, matched in full alone, played 3 to 6 dB over it
    on a phone), and written with what its levelling did beside it."""
    name, what = job
    ref = P.read_wav(shipped(name))
    done = []
    for rid, x, said in {"far": far_rows, "hold": hold_rows, "night": night_rows}[what[0]](what[1]):
        if len(x) != len(ref):
            raise ValueError("%s is %d samples, the shipped half %d: not one timeline" % (rid, len(x), len(ref)))
        write(rid, F.limit(x * meet(levels(ref), levels(x))))
        with open(os.path.join(OUT, rid + ".txt"), "w") as f:
            f.write("\n".join(said) + "\n")
        done.append(rid)
    return done


def write(rid, x):
    """A row's WAV and its AAC, into OUT."""
    saved = P.OUT
    P.OUT = OUT
    try:
        return P.write(rid, x, kbps=KBPS)
    finally:
        P.OUT = saved


def page():
    """The manifest from the rows rendered, the shipped halves beside them, and the page."""
    out = []
    for t in tracks():
        ref = P.read_wav(shipped(t["shipped"]))
        write(t["id"] + "_shipped", ref)
        ref_levels = levels(ref)
        rows = [{"id": t["id"] + "_shipped", "title": "As it ships", "note": "The shipped " + t["half"] + ", for reference.", "file": t["id"] + "_shipped.mp4"}]
        for rid, title, note, _what in t["rows"]:
            if not os.path.exists(wav_path(rid)):
                continue
            x = P.read_wav(wav_path(rid))
            lv = levels(x)
            print("%-20s full %6.1f  phone %6.1f (%+.1f against the shipped half)  peak %.2f" % (rid, lv[0], lv[1], lv[1] - ref_levels[1], float(np.max(np.abs(x)))))
            rows.append({"id": rid, "title": title, "note": note, "file": rid + ".mp4"})
        out.append({"id": t["id"], "title": t["title"], "half": t["half"], "seconds": round(len(ref) / F.SR, 2), "rows": rows,
                    "sections": [{"section": s, "at": round(float(at), 2), "what": what} for s, at, what in t["sections"]]})
    with open(os.path.join(OUT, "manifest.json"), "w") as f:
        json.dump({"tracks": out}, f, indent=1)
    shutil.copyfile(PAGE, os.path.join(OUT, "index.html"))
    print(os.path.relpath(OUT))


def main(argv):
    os.makedirs(OUT, exist_ok=True)
    if argv != ["page"]:
        jobs = list(dict.fromkeys((t["shipped"], what) for t in tracks() for rid, _title, _note, what in t["rows"]
                                  if not argv or any(rid.startswith(a) for a in argv)))
        with ProcessPoolExecutor(max_workers=4) as pool:
            for done in pool.map(render, jobs):
                print(" ".join(done), flush=True)
    page()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
