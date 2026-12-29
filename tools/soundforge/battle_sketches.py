"""The battle effects' fresh sample, for both sides (Ryan, 29 December: "I want to do an FX pass on battle
sounds. Ignore previous assumptions and design notes, and give me a sample of battle effects that fits the
visuals and battle text, for both the ally and enemy sides, drawing inspiration from their respective
homages"). A sample to judge a direction by, unheard and unshipped: nothing here is in SHIP and the game plays
none of it.

The direction, a session's, from the three things he named and nothing older:
  - Each side sounds like the medium it is drawn in. The Frames are low-poly hardware on a dark floor under a
    vector console, and their homages are mecha anime and real ordnance: full-range, saturated, mechanical,
    each weapon its own machine (a breech, a casing, a capacitor, a two-stroke, a beam). The Sprites are pixel
    art under a blue plaque in a five-by-seven font, and their homages are sixteen-bit console role-playing
    games: every Sprite sound is made as that console made sound (CONSOLE below), a handful of voices playing
    short looped samples and a clocked noise at 32 kHz, a pitch moved in the driver's steps, the echo.
  - Where they meet, the sound crosses with the blow. A Frame's shot leaves as hardware and lands as the
    Sprite's own hit, the number rising; a Sprite's blow leaves as the console's and lands on our metal.
  - The battle text is the brief for each: the component's name and what its entry says it does, the name the
    plaque shows. A named move sounds under its plaque, the second it is held, and its blow after.

What is kept from before is engineering alone: a phone's speaker plays little under 250 Hz, so every blow
carries its weight between 250 Hz and 2 kHz (the phone model, phone_sketches.py); a sound is levelled by its
loudest 50 ms (forge.loudness) at the level its kind ships at (forge.LEVELS); a master is 48 kHz mono.

Each row says when its shot leaves and when its blow lands, in seconds from its start, since the screen is cut
to the sound (Sound.LAND is `lands` less `leaves`; a sound that winds up before its shot has a `leaves` the
game has no table for yet).

    python3 tools/soundforge/battle_sketches.py            # every sound and the listening page, into tools/soundforge/out/battle
    python3 tools/soundforge/battle_sketches.py check      # each sound's level, its level on a phone, its length and where it lands, no files
    python3 tools/soundforge/battle_sketches.py laser_carbine fire   # some
"""
import json
import math
import os
import re
import shutil
import sys
import wave

import numpy as np

import forge as F
import phone_sketches as PS

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
OUT = os.path.join(HERE, "out", "battle")


# ================================================================ the console (the Sprites' side)
# A sixteen-bit console's sound chip, as far as it shapes what is heard: eight voices each playing a short
# sample at any pitch through a four-point Gaussian interpolation (which rounds every wave's top off), a
# noise voice that holds a random level between the ticks of a clock with thirty-one rates, a sound driver
# that moves a pitch or a rate in steps of its own tick, an echo fed back through a low-pass, and 32 kHz out.

CR = 32000
TICK = 1.0 / 125.0   # the sound driver's tick: a pitch or a noise rate moves this often and holds between


def cn(seconds):
    return int(round(seconds * CR))


def ct(n):
    return np.arange(n) / CR


def _table(fn, size=32):
    w = fn((np.arange(size) + 0.5) / size)
    return w - w.mean()


## The looped samples a voice plays: one cycle each, thirty-two steps.
WAVE = {
    "sine": _table(lambda p: np.sin(2.0 * np.pi * p)),
    "tri": _table(lambda p: 2.0 * np.abs(2.0 * ((p + 0.25) % 1.0) - 1.0) - 1.0),
    "saw": _table(lambda p: 2.0 * p - 1.0),
    "p50": _table(lambda p: np.where(p < 0.5, 1.0, -1.0)),
    "p25": _table(lambda p: np.where(p < 0.25, 1.0, -1.0)),
    "p12": _table(lambda p: np.where(p < 0.125, 1.0, -1.0)),
    "organ": _table(lambda p: np.sin(2.0 * np.pi * p) + 0.5 * np.sin(4.0 * np.pi * p) + 0.3 * np.sin(6.0 * np.pi * p)),
    "glass": _table(lambda p: np.sin(2.0 * np.pi * p) + 0.45 * np.sin(8.0 * np.pi * p) + 0.2 * np.sin(14.0 * np.pi * p)),
    "reed": _table(lambda p: np.sin(2.0 * np.pi * p) + 0.6 * np.sin(6.0 * np.pi * p) + 0.4 * np.sin(10.0 * np.pi * p) + 0.2 * np.sin(14.0 * np.pi * p)),
}

NOISE_RATES = np.array([16, 21, 25, 31, 42, 50, 63, 83, 100, 125, 167, 200, 250, 333, 400, 500, 667, 800, 1000,
                        1300, 1600, 2000, 2700, 3200, 4000, 5300, 6400, 8000, 10700, 16000, 32000], dtype=float)

_SEMI = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(note):
    """A note's pitch: "A4" is 440, "Eb5", "F#3"."""
    name, octave = note[:-1], int(note[-1])
    s = _SEMI[name[0]] + (1 if name[1:] == "#" else -1 if name[1:] == "b" else 0)
    return 440.0 * 2.0 ** ((s - 9) / 12.0 + (octave - 4))


def ctl(n, points, log=False, tick=TICK):
    """A control line through [(seconds, value), ...] at the console's rate, held between the driver's ticks
    as a pitch or a noise rate is (`tick` 0 for a level, which the chip's own envelope moves smoothly);
    `log` for a pitch, straight in octaves."""
    t = ct(n)
    if tick:
        t = np.floor(t / tick) * tick
    xs = [p[0] for p in points]
    ys = [p[1] for p in points]
    if log:
        return np.exp(np.interp(t, xs, np.log(ys)))
    return np.interp(t, xs, ys)


def lvl(n, points):
    """A level through [(seconds, value), ...], smooth."""
    return ctl(n, points, tick=0)


def _gauss(sample, pos, loop):
    """Read a sample at fractional places through the chip's four-point Gaussian interpolation."""
    i = np.floor(pos).astype(np.int64)
    f = pos - i
    out = np.zeros(len(pos))
    norm = np.zeros(len(pos))
    size = len(sample)
    for d in (-1, 0, 1, 2):
        w = np.exp(-((d - f) ** 2) / 0.79)
        j = i + d
        v = sample[j % size] if loop else np.where((j >= 0) & (j < size), sample[np.clip(j, 0, size - 1)], 0.0)
        out += w * v
        norm += w
    return out / norm


def voice(wave_name, freq, n=None):
    """One voice on a looped sample at `freq` Hz, a number or a line."""
    w = WAVE[wave_name] if isinstance(wave_name, str) else wave_name
    if n is None:
        n = len(freq)
    f = np.broadcast_to(np.asarray(freq, dtype=float), (n,))
    return _gauss(w, np.cumsum(f) / CR * len(w), True)


def cnoise(n, rate):
    """The noise voice: a new random level at every tick of its clock, held between, the clock at the nearest
    of the chip's own rates to `rate` (a number or a line)."""
    r = np.broadcast_to(np.asarray(rate, dtype=float), (n,))
    snapped = NOISE_RATES[np.abs(np.log(np.maximum(r, 1.0))[:, None] - np.log(NOISE_RATES)[None, :]).argmin(axis=1)]
    idx = np.floor(np.cumsum(snapped) / CR).astype(np.int64)
    return F.RNG.uniform(-1.0, 1.0, int(idx[-1]) + 2)[idx]


def _resample(x, rate_from, rate_to):
    """Band-limited, by the spectrum, for the whole of a short sound; silence is held either side while it is
    done, since the spectrum takes the buffer for a loop and a hard front would ring round onto the end."""
    k = int(round(0.02 * rate_from))
    y = np.concatenate([np.zeros(k), x, np.zeros(k)])
    n = len(y)
    m = int(round(n * rate_to / rate_from))
    spec = np.fft.rfft(y)
    out = np.zeros(m // 2 + 1, dtype=complex)
    j = min(len(spec), len(out))
    out[:j] = spec[:j]
    lead = int(round(0.02 * rate_to))
    return (np.fft.irfft(out, n=m) * (m / n))[lead: lead + int(round(len(x) * rate_to / rate_from))]


def sampled(x48, rate=8000, bits=8):
    """Something recorded onto the cartridge: a forge sound brought down to `rate` and `bits`, for a voice to
    play (`play`). The low rate and the coarse steps are the grit of a sampled roar or a crash."""
    x = _resample(np.concatenate([x48, np.zeros(F.n_of(0.02))]), F.SR, rate)
    x = x / (np.max(np.abs(x)) + 1e-9)
    q = 2.0 ** (bits - 1)
    return np.round(x * q) / q


def play(sample, rate, pitch=1.0, n=None):
    """A voice playing a recorded sample once: `pitch` 1 at the speed it was recorded, a number or a line."""
    if n is None:
        n = int(len(sample) * CR / rate / (pitch if np.isscalar(pitch) else float(np.mean(pitch)))) + 8
    step = np.broadcast_to(np.asarray(pitch, dtype=float), (n,)) * rate / CR
    return _gauss(sample, np.cumsum(step) - step[0], False)


def _clp(x, cutoff):
    """The echo's low-pass: one pole, in time, so a repeat is duller and never early."""
    a = 1.0 - math.exp(-2.0 * math.pi * cutoff / CR)
    taps = int(math.ceil(-14.0 / math.log(1.0 - a))) + 1
    return np.convolve(x, a * (1.0 - a) ** np.arange(taps))[: len(x)]


def echo(x, delay=0.128, feedback=0.42, level=0.4, cut=3200.0, repeats=7):
    """The chip's echo: the mix after `delay`, each repeat `feedback` of the last and duller through the
    echo's own filter."""
    d = cn(delay)
    out = np.concatenate([x, np.zeros(d * repeats + cn(0.05))])
    cur = np.concatenate([x, np.zeros(cn(0.05))])
    g = level
    for k in range(1, repeats + 1):
        cur = _clp(cur, cut)
        out[d * k: d * k + len(cur)] += cur * g
        g *= feedback
    return out


def cat_at(buf, sound, seconds, gain=1.0):
    """Add `sound` into `buf` at `seconds`, at the console's rate (F.at counts at the forge's)."""
    start = cn(seconds)
    end = start + len(sound)
    if end > len(buf):
        buf = np.concatenate([buf, np.zeros(end - len(buf))])
    buf[start:end] += sound * gain
    return buf


def console(x, wet=None, dry=None):
    """Out of the console: the echo on `x` (`wet`: its delay, feedback and level, or none), `dry` the voices
    with the echo switched off (the chip switches it a voice at a time: a low knock repeated is a train), and
    32 kHz brought up to the forge's rate with nothing above the chip's 16 kHz."""
    if wet:
        x = echo(x, *wet)
    if dry is not None:
        x = F.mix(x, dry)
    x = np.concatenate([x, np.zeros(cn(0.03))])
    fade = cn(0.004)
    x[-fade:] *= np.linspace(1.0, 0.0, fade)
    return _resample(x, CR, F.SR)


def blip_run(wave_name, pitches, each, decay=None, gap=0.0, attack=0.002, bend=1.0):
    """The driver's arpeggio: one voice stepping through `pitches` (Hz, or 0 for a rest), `each` seconds a
    note, every note struck afresh and dying over `decay` (cut at the next note unless told); `bend`, how far
    each note's pitch has moved by the time the next is struck (1 holds it)."""
    n1 = cn(each)
    m = cn(max(each - gap, 0.004) if decay is None else decay * 4.0)
    out = np.zeros(n1 * len(pitches) + m + 8)
    t = ct(m)
    shape = np.clip(t / attack, 0.0, 1.0) * np.exp(-t / (decay or each * 0.6)) * np.clip((m - np.arange(m)) / cn(0.002), 0.0, 1.0)
    for k, p in enumerate(pitches):
        if p:
            out[k * n1: k * n1 + m] += voice(wave_name, p * bend ** (t / max(each, 1e-3))) * shape
    return out


# ================================================================ the iron (the Frames' side)

def pad(x, seconds):
    return np.concatenate([x, np.zeros(F.n_of(seconds))])


def within(fn, x, seconds=0.1):
    """A forge filter over a sound with silence held either side of it: the forge filters by the spectrum, which
    takes a buffer for a loop, and a sharp front would ring round onto its own end."""
    k = F.n_of(seconds)
    return fn(np.concatenate([np.zeros(k), x, np.zeros(k)]))[k: k + len(x) + k // 2]


def crack(decay=0.004, lo=2000.0, hi=14000.0, gain=1.0):
    """The snap on the front of a shot: a few milliseconds of bright noise."""
    n = F.n_of(decay * 8.0 + 0.004)
    return F.bp(F.noise(n), lo, hi) * F.env_ad(n, 0.00015, decay) * gain


def blast(decay=0.03, cut0=6000.0, cut1=600.0, drive=3.0, gain=1.0):
    """A muzzle's blast: hard noise, driven, its top closing as it dies."""
    n = F.n_of(decay * 7.0)
    t = F.t_of(n)
    x = F.noise(n) * F.env_ad(n, 0.0003, decay)
    cut = cut1 + (cut0 - cut1) * np.exp(-t / (decay * 0.8))
    return F.lp_var(F.sat(x * 2.0, drive), cut) * gain


def space(x, rt=0.5, mix=0.14, lo=250.0, hi=4500.0, pre=0.012):
    """A place round a sound: its tail falls 60 dB in `rt` seconds and keeps out of the low end, where a tail is
    only mud under the next blow."""
    n = F.n_of(rt * 1.1)
    ir = F.bp(F.noise(n), lo, hi) * np.exp(-F.t_of(n) * 6.9 / rt)   # filtered while it is plain noise: nothing wraps round to its end
    ir[: F.n_of(pre)] = 0.0
    ir /= math.sqrt(float(np.sum(ir ** 2))) + 1e-9
    m = len(x) + n - 1
    nfft = 1 << (m - 1).bit_length()
    wet = np.fft.irfft(np.fft.rfft(x, nfft) * np.fft.rfft(ir, nfft), nfft)[:m]
    wet *= (np.max(np.abs(x)) + 1e-9) / (np.max(np.abs(wet)) + 1e-9)
    out = np.zeros(m)
    out[: len(x)] = x
    return out + wet * mix


def report(x, rt=0.7, mix=0.16, slaps=((0.11, 0.3), (0.19, 0.16)), slap_cut=2200.0):
    """A shot heard across open ground: it comes back off what stands near (`slaps`: seconds and gain), duller
    each time, and rolls away."""
    out = pad(x, 0.0)
    dull = within(lambda y: F.hp(F.lp(y, slap_cut), 250.0), x)
    for when, g in slaps:
        out = F.at(out, dull, when, g)
    return space(out, rt=rt, mix=mix)


def boom(dur=0.6, low=40.0, debris=2, rt=0.9):
    """A shell going off: the front, the chest, the dirt coming down, in the open."""
    n = F.n_of(dur)
    front = F.mix(F.thud(160.0, low, dur * 0.7, click=1.2, drive=4.0, body_gain=1.5) * 0.8,
                  F.body(300.0, 110.0, dur * 0.4, drive=3.0, click=0.6) * 0.7,
                  F.burst(dur * 0.35, 150.0, 5000.0, decay=dur * 0.08),
                  F.bp(F.noise(n), 180.0, 900.0) * F.env_ad(n, 0.004, dur * 0.14) * 0.9,
                  crack(0.005, 2000.0, 11000.0, 0.8))
    for k in range(debris):
        piece = F.mix(F.body(F.RNG.uniform(240.0, 360.0), 100.0, 0.07, click=0.6) * 0.5,
                      F.knock([F.RNG.uniform(700.0, 1300.0), F.RNG.uniform(1500.0, 2400.0)], [0.03, 0.02], [0.6, 0.3]) * 0.4)
        front = F.at(front, piece, 0.2 + k * F.RNG.uniform(0.08, 0.14), 1.0 - k * 0.2)
    return space(front, rt=rt, mix=0.18)


def trim(x, floor_db=-54.0, fade=0.06):
    """Cut the silence off a sound's end: all that follows the last moment it stands within `floor_db` of its
    peak, eased out."""
    a = np.abs(x)
    over = np.nonzero(a > a.max() * 10.0 ** (floor_db / 20.0))[0]
    k = F.n_of(fade)
    y = x[: min(len(x), int(over[-1]) + k)].copy()
    y[-k:] *= np.linspace(1.0, 0.0, k)
    return y


def ring(freqs, decays, amps=None, gain=1.0, dur=None):
    """Metal left to ring: partials that last, where a knock's are stopped."""
    dur = dur or max(decays) * 6.0
    n = F.n_of(dur)
    t = F.t_of(n)
    amps = amps or [1.0] * len(freqs)
    out = np.zeros(n)
    for f, d, a in zip(freqs, decays, amps):
        out += a * np.sin(2.0 * math.pi * f * t + F.RNG.uniform(0.0, 2.0 * math.pi)) * np.exp(-t / d)
    return out / max(1.0, sum(amps) * 0.7) * np.clip(t / 0.0006, 0.0, 1.0) * gain


def casing(pitch=1.0, gain=1.0):
    """A spent case on the deck: a small bright ping."""
    return ring([3100.0 * pitch, 4750.0 * pitch, 7100.0 * pitch], [0.03, 0.02, 0.012], [1.0, 0.6, 0.35], gain)


def breech(pitch=1.0, gain=1.0):
    """An action cycling: steel on steel, stopped at once."""
    return F.knock([640.0 * pitch, 1010.0 * pitch, 1730.0 * pitch, 2450.0 * pitch], [0.012, 0.01, 0.007, 0.005],
                   [1.0, 0.7, 0.5, 0.3], noise_gain=0.45) * gain


def glide(f_points, n):
    """A pitch through [(seconds, Hz), ...], straight in octaves, as a phase."""
    t = F.t_of(n)
    f = np.exp(np.interp(t, [p[0] for p in f_points], np.log([p[1] for p in f_points])))
    return 2.0 * math.pi * np.cumsum(f) / F.SR, f


def saw_of(phase):
    return 2.0 * ((phase / (2.0 * math.pi)) % 1.0) - 1.0


def engine(f_points, n, rough=0.18, pipe=((420.0, 1.0), (1150.0, 0.7), (2300.0, 0.5), (3900.0, 0.3))):
    """A small two-stroke: a bang a turn, each its own size and a hair off its time, sharp enough to buzz, heard
    through its pipe's own notes with the exhaust's breath on every bang."""
    phase, _f = glide(f_points, n)
    turns = phase / (2.0 * math.pi)
    turns = turns + 0.04 * F.lp(F.noise(n), 30.0) * 30.0
    k = np.maximum(np.floor(turns), 0.0).astype(np.int64)
    frac = turns - np.floor(turns)
    size = 1.0 + rough * F.RNG.standard_normal(int(k.max()) + 2)
    bang = np.exp(-frac * 22.0) * size[k]
    bang -= bang.mean()
    breath = F.hp(F.noise(n), 1200.0) * np.exp(-frac * 6.0) * 0.12
    src = bang + breath
    out = F.bp(src, 90.0, 6000.0) * 0.5
    for f, g in pipe:
        out += F.bp(src, f * 0.75, f * 1.35) * g
    return F.sat(out * 1.6, 1.8)


def crackle(n, rate, decay=0.004, lo=2500.0, hi=11000.0):
    """Sparks: bright ticks at random, about `rate` a second (a number or a line over the buffer)."""
    r = np.broadcast_to(np.asarray(rate, dtype=float), (n,))
    hits = (F.RNG.random(n) < r / F.SR).astype(float) * F.RNG.uniform(0.4, 1.0, n)
    k = np.exp(-F.t_of(F.n_of(decay * 6.0)) / decay)
    return F.bp(np.convolve(hits, k)[:n] * F.noise(n), lo, hi)




# ================================================================ the Frames' weapons
# One function a sound, each returning the forge's rate unlevelled. A weapon's own detonation (a mortar's
# crump, a rocket's burst) is its sound; where a shot simply strikes a Sprite, the Sprite's hit is the strike.

def _autogun(pitch):
    chest = F.body(300.0 * pitch, 130.0 * pitch, 0.09, drive=2.5, click=0.5)
    pom = F.knock([430.0 * pitch, 870.0 * pitch], [0.04, 0.018], [1.0, 0.4], noise_gain=0.0)
    return F.mix(crack(0.0025, 2500.0, 13000.0, 0.8), blast(0.016, 7000.0, 900.0) * 0.9, chest * 0.9, pom * 0.7)


def twin_autoguns():
    """One strike: both barrels, a hair apart, the old firm's pom-pom, the breech and the brass after."""
    buf = np.zeros(F.n_of(0.4))
    buf = F.at(buf, _autogun(1.0), 0.0)
    buf = F.at(buf, breech(1.0, 0.3), 0.03)
    buf = F.at(buf, _autogun(0.93), 0.058)
    buf = F.at(buf, breech(0.9, 0.3), 0.088)
    for when, p in ((0.15, 1.0), (0.2, 1.12), (0.28, 0.94)):
        buf = F.at(buf, casing(p, 0.1), when)
    return report(buf, rt=0.45, mix=0.12, slaps=((0.1, 0.2),))


def slugthrower():
    """A mining launcher: the charge let go, the tube and the recoil, the slug arriving, the ram hauling the
    next one up and locking. The reload is the cooldown, heard."""
    n = F.n_of(0.5)
    t = F.t_of(n)
    choom = F.lp_var(F.sat(F.noise(n) * F.env_ad(n, 0.0008, 0.05) * 2.0, 3.0), 260.0 + 4800.0 * np.exp(-t / 0.045))
    chest = F.mix(F.thud(170.0, 42.0, 0.42, click=0.8, drive=3.2, body_gain=1.3) * 0.7, F.body(280.0, 105.0, 0.2, drive=3.0) * 0.8)
    tube = F.knock([190.0, 305.0, 470.0, 760.0], [0.07, 0.05, 0.035, 0.02], [1.0, 0.8, 0.5, 0.3], noise_gain=0.0)
    buf = F.mix(choom * 0.9, chest, tube * 0.6, crack(0.003, 1500.0, 9000.0, 0.5))
    recoil = F.mix(F.knock([150.0, 240.0, 410.0, 690.0, 1150.0], [0.05, 0.04, 0.03, 0.02, 0.012], [1.0, 0.9, 0.7, 0.5, 0.3], noise_gain=0.5) * 0.6,
                   F.body(220.0, 90.0, 0.12) * 0.5)
    buf = F.at(buf, recoil, 0.07)
    strike = F.mix(F.body(260.0, 85.0, 0.14, drive=3.0, click=1.0) * 0.8, crack(0.004, 1200.0, 7000.0, 0.5))
    buf = F.at(buf, strike, 0.14)
    buf = report(buf, rt=0.8, mix=0.18)
    buf = F.at(buf, F.hydraulic(0.32, 1400.0, 420.0, 0.22), 0.32)
    buf = F.at(buf, F.ratchet(5, 0.22, f=1500.0, gain=0.16), 0.36)
    lock = F.mix(F.knock([330.0, 540.0, 900.0, 1500.0], [0.035, 0.03, 0.02, 0.012], [1.0, 0.8, 0.5, 0.3], noise_gain=0.5) * 0.4, F.relay(0.3))
    return F.at(buf, lock, 0.68)


def laser_carbine():
    """Light, flat, warm: onto its note at once and held there, flickering as the beam on the screen does
    (seventy radians a second), then the lens ticking cool."""
    n = F.n_of(0.36)
    t = F.t_of(n)
    f0 = hz("Bb5")
    ph, _f = glide([(0.0, f0 * 2.6), (0.03, f0), (0.36, f0)], n)
    tone = saw_of(ph) * 0.5 + saw_of(ph * 1.5 + 1.0) * 0.28 + np.sin(ph * 0.5) * 0.55 + saw_of(ph * 1.004) * 0.3
    flick = 0.8 + 0.2 * np.sin(70.0 * t)
    env = F.env_pts(n, [(0.0, 0.0), (0.008, 1.0), (0.26, 0.85), (0.36, 0.0)])
    beam = F.bp(F.sat(tone, 1.6), 450.0, 4200.0) * flick * env
    fizz = F.hp(F.noise(n), 5000.0) * (0.55 + 0.45 * np.sin(70.0 * t + 1.0)) * env * 0.1
    buf = F.mix(beam, fizz, F.relay(0.5, 1.4), crack(0.002, 3000.0, 12000.0, 0.35))
    m = F.n_of(0.25)
    buf = F.at(buf, F.bp(F.noise(m), 3000.0, 9000.0) * F.env_ad(m, 0.01, 0.035) * 0.1, 0.34)
    return space(buf, rt=0.3, mix=0.1)


def ankle_mortar():
    """Small and rude: a cork out of a tube, the round whistling down, the crump behind the front rank."""
    n = F.n_of(0.22)
    t = F.t_of(n)
    cork = np.sin(2.0 * np.pi * np.cumsum(240.0 + 230.0 * np.clip(t / 0.035, 0.0, 1.0)) / F.SR) * F.env_ad(n, 0.001, 0.03)
    tonk = F.knock([318.0, 636.0, 955.0, 1540.0], [0.045, 0.03, 0.02, 0.012], [1.0, 0.6, 0.35, 0.2], noise_gain=0.3)
    pop = F.mix(cork * 0.8, tonk * 0.9, blast(0.02, 3500.0, 500.0, 2.5) * 0.6, F.body(240.0, 110.0, 0.12) * 0.8)
    buf = report(pop, rt=0.4, mix=0.1, slaps=((0.1, 0.2),))
    m = F.n_of(0.7)
    tw = F.t_of(m)
    phw, _fw = glide([(0.0, 2700.0), (0.7, 1450.0)], m)
    rise = F.env_pts(m, [(0.0, 0.0), (0.25, 0.25), (0.62, 1.0), (0.7, 0.0)])
    whistle = (np.sin(phw) * (1.0 + 0.1 * np.sin(2.0 * np.pi * 31.0 * tw)) + F.bp(F.noise(m), 1400.0, 3200.0) * 0.25) * rise * 0.16
    buf = F.at(buf, whistle, 0.15)
    return F.at(buf, boom(0.55, low=40.0, debris=2, rt=0.8), 0.85)


def airburst_rocket():
    """The motor catching and flying away from us, then the burst over the rank: a crack in the air, higher
    than any crump, and the fragments pattering down under it."""
    n = F.n_of(0.86)
    t = F.t_of(n)
    burn = F.lp_var(F.hp(F.noise(n), 500.0), 900.0 + 2600.0 * np.exp(-t / 0.3))
    flutter = 1.0 + 0.35 * np.sin(2.0 * np.pi * 47.0 * t + 0.6 * np.sin(2.0 * np.pi * 7.0 * t))
    away = F.env_pts(n, [(0.0, 0.0), (0.03, 1.0), (0.12, 0.7), (0.8, 0.12), (0.86, 0.0)])
    motor = F.sat(burn * flutter * 2.0, 2.0) * away
    phm, _fm = glide([(0.0, 420.0), (0.86, 190.0)], n)
    whine = F.bp(saw_of(phm), 300.0, 2000.0) * away * 0.12
    ignite = F.mix(blast(0.03, 9000.0, 1500.0) * 0.8, crack(0.003, 2000.0, 12000.0, 0.5), F.body(260.0, 120.0, 0.1) * 0.6)
    buf = F.mix(motor * 0.7, whine, ignite)
    burst = F.mix(crack(0.004, 1500.0, 14000.0, 1.3), blast(0.02, 9000.0, 1800.0), F.body(420.0, 160.0, 0.07, click=0.8) * 0.7)
    burst = report(burst, rt=0.6, mix=0.16, slaps=((0.12, 0.2),))
    for k in range(16):
        when = 0.025 + 0.2 * (k / 16.0) ** 1.4 + F.RNG.uniform(0.0, 0.008)
        frag = crack(0.0015, 3000.0, 12000.0, F.RNG.uniform(0.2, 0.5))
        if F.RNG.random() < 0.35:
            frag = F.mix(frag, F.knock([F.RNG.uniform(1800.0, 3400.0)], [0.012], [0.5], noise_gain=0.0) * 0.4)
        burst = F.at(burst, frag, when, 1.0 - 0.5 * k / 16.0)
    return F.at(buf, burst, 0.84)


def cyclic_cannon():
    """One strike of a rotary cannon at its full rate: seven rounds in a tenth of a second, a buzz more than a
    burst, the barrels spinning down and the roar coming back off the ground."""
    buf = np.zeros(F.n_of(0.5))
    for k in range(7):
        p = F.RNG.uniform(0.96, 1.04)
        rnd = F.mix(blast(0.007, 6500.0, 1200.0) * 0.9, F.body(230.0 * p, 120.0 * p, 0.03, drive=3.0, click=0.6) * 0.9,
                    crack(0.0015, 3000.0, 12000.0, 0.4))
        buf = F.at(buf, rnd, k * 0.0155)
    buf = report(buf, rt=0.8, mix=0.22, slaps=((0.13, 0.3), (0.22, 0.15)))
    n = F.n_of(0.5)
    phs, _fs = glide([(0.0, 950.0), (0.11, 1150.0), (0.5, 420.0)], n)
    spin = F.bp(saw_of(phs) * 0.6 + np.sin(phs * 2.0) * 0.3, 500.0, 3500.0) * F.env_pts(n, [(0.0, 0.5), (0.11, 0.6), (0.5, 0.0)]) * 0.1
    buf = F.mix(buf, spin)
    for k in range(4):
        buf = F.at(buf, casing(F.RNG.uniform(0.9, 1.2), 0.07), 0.12 + 0.05 * k + F.RNG.uniform(0.0, 0.02))
    return buf


RAIL_LEAD = 0.36


def overclocked_railgun():
    """The interlock is out: the capacitors wind up past their mark, shaking, the relays chattering; a breath
    of nothing; then the crack, the rails singing and the arc spitting after it."""
    n = F.n_of(0.34)
    t = F.t_of(n)
    f = 500.0 * (5200.0 / 500.0) ** ((t / 0.34) ** 1.6)
    f = f * (1.0 + 0.03 * np.sin(2.0 * np.pi * 38.0 * t) * np.clip((t - 0.2) / 0.1, 0.0, 1.0))
    ph = 2.0 * np.pi * np.cumsum(f) / F.SR
    whine = (saw_of(ph) * 0.4 + np.sin(ph) * 0.6 + np.sin(ph * 0.5) * 0.3) * F.env_pts(n, [(0.0, 0.0), (0.02, 0.15), (0.3, 0.6), (0.335, 0.7), (0.34, 0.0)])
    buf = pad(within(lambda y: F.bp(y, 350.0, 9000.0), whine)[:n] * 0.45, 0.7)
    for when in (0.2, 0.27, 0.315):
        buf = F.at(buf, F.relay(0.35, 1.3), when)
    shot = F.mix(crack(0.003, 3000.0, 16000.0, 1.5), blast(0.012, 12000.0, 2500.0, 3.5),
                 F.thud(190.0, 50.0, 0.3, click=1.0, drive=3.5, body_gain=1.3) * 0.7, F.body(360.0, 130.0, 0.12, drive=3.0) * 0.8,
                 ring([1870.0, 2930.0, 4410.0, 6240.0], [0.16, 0.11, 0.07, 0.04], [1.0, 0.7, 0.5, 0.3], 0.22),
                 F.zap(4200.0, 300.0, 0.16, 0.45))
    m = F.n_of(0.4)
    arc = crackle(m, np.linspace(260.0, 20.0, m)) * F.env_pts(m, [(0.0, 1.0), (0.4, 0.0)]) * 0.6
    shot = F.at(shot, arc, 0.02)
    return F.at(buf, report(shot, rt=1.0, mix=0.18), RAIL_LEAD)


def plasma_arquebus(take=0):
    """Plasma loaded like powder: the match hissing as the bloom grows, the discharge a hollow whoom with a
    bell tolling under it, the bolt wobbling across and bursting wet. No two shots alike: three takes, each
    its own pitch, its own length and its own toll."""
    pitch = (1.0, 0.92, 1.09)[take % 3]
    length = (1.0, 1.15, 0.88)[take % 3]
    third = (1.19, 1.26, 1.335)[take % 3]
    n = F.n_of(0.16)
    t = F.t_of(n)
    match = F.hp(F.noise(n), 3500.0) * F.env_pts(n, [(0.0, 0.0), (0.14, 0.3), (0.16, 0.0)]) + crackle(n, 120.0) * 0.5 * (t / 0.16)
    hph, _hf = glide([(0.0, 150.0 * pitch), (0.16, 215.0 * pitch)], n)
    buf = pad(match * 0.35 + np.sin(hph) * (t / 0.16) ** 2 * 0.25, 1.2)
    m = F.n_of(0.42 * length)
    tm = F.t_of(m)
    src = F.noise(m) * 0.8 + saw_of(2.0 * np.pi * 62.0 * pitch * tm) * 0.6
    cut = np.interp(tm, [0.0, 0.05 * length, 0.3 * length, 0.42 * length], [250.0, 1700.0 * pitch, 420.0, 300.0])
    whoom = F.svf(src, cut, q=0.55) * F.env_pts(m, [(0.0, 0.0), (0.012, 1.0), (0.12 * length, 0.7), (0.42 * length, 0.0)])
    toll = ring([196.0 * pitch, 392.0 * pitch, 392.0 * pitch * third, 588.0 * pitch, 784.0 * pitch, 1188.0 * pitch],
                [0.3, 0.26, 0.22, 0.18, 0.14, 0.09], [0.5, 1.0, 0.8, 0.5, 0.6, 0.3], 0.22)
    shot = F.mix(whoom, F.thud(120.0 * pitch, 45.0, 0.3, click=0.5, drive=2.5) * 0.5, F.body(250.0 * pitch, 100.0, 0.16, drive=2.5) * 0.6, toll)
    buf = F.at(buf, shot, 0.14)
    k = F.n_of(0.3)
    tk = F.t_of(k)
    wub = np.sin(2.0 * np.pi * 180.0 * pitch * tk) * (0.5 + 0.5 * np.sin(2.0 * np.pi * 14.0 * tk)) * F.env_pts(k, [(0.0, 0.0), (0.04, 0.3), (0.3, 0.08)]) * 0.4
    wub2 = np.sin(2.0 * np.pi * 540.0 * pitch * tk) * (0.5 + 0.5 * np.sin(2.0 * np.pi * 14.0 * tk + 1.0)) * F.env_pts(k, [(0.0, 0.0), (0.04, 0.12), (0.3, 0.03)])
    buf = F.at(buf, wub + wub2 + F.lp(F.noise(k), 900.0) * 0.05, 0.2)
    s = F.n_of(0.5)
    bubble = 0.5 + 0.5 * np.sin(2.0 * np.pi * np.cumsum(40.0 + 50.0 * np.abs(F.lp(F.noise(s), 20.0)) * 30.0) / F.SR)
    drop_ph, _df = glide([(0.0, 900.0 * pitch), (0.12, 300.0 * pitch), (0.5, 280.0 * pitch)], s)
    splash = F.bp(F.noise(s), 800.0, 6000.0) * bubble * F.env_ad(s, 0.002, 0.07) + np.sin(drop_ph) * F.env_ad(s, 0.002, 0.04) * 0.5
    buf = F.at(buf, splash * 0.7, 0.5)
    return space(buf, rt=1.3, mix=0.18, lo=300.0, hi=3500.0, pre=0.02)


CLAW_LEAD = 0.3


def chainsaw_claw():
    """A two-stroke revving up before the lunge, the chain biting through plate as it arrives, bogging under
    the load, then free again and winding down."""
    n = F.n_of(1.15)
    f = [(0.0, 62.0), (0.1, 95.0), (0.28, 168.0), (0.33, 150.0), (0.37, 104.0), (0.62, 98.0), (0.7, 158.0), (0.8, 150.0), (1.15, 48.0)]
    env = F.env_pts(n, [(0.0, 0.0), (0.03, 0.5), (0.28, 0.9), (0.33, 1.0), (0.62, 1.0), (0.72, 0.8), (1.0, 0.25), (1.15, 0.0)])
    buf = engine(f, n, rough=0.2) * env * 0.6
    m = F.n_of(0.3)
    tm = F.t_of(m)
    teeth = (np.sin(2.0 * np.pi * 640.0 * tm) > 0.0).astype(float) * 0.7 + 0.3
    grind = F.bp(F.noise(m), 2200.0, 6500.0) * teeth * F.env_pts(m, [(0.0, 0.0), (0.01, 1.0), (0.24, 0.8), (0.3, 0.0)])
    front = F.mix(F.body(300.0, 120.0, 0.1, drive=3.0, click=0.8), F.knock([520.0, 880.0, 1460.0], [0.03, 0.02, 0.012], [1.0, 0.7, 0.4], noise_gain=0.5) * 0.6)
    buf = F.at(buf, F.mix(grind * 0.35, crackle(m, 180.0) * 0.5, front * 0.9), CLAW_LEAD + 0.03)
    buf = within(lambda y: F.hp(y, 45.0), buf)[: len(buf)]   # the engine's bangs all push one way: no standing offset
    return space(buf, rt=0.3, mix=0.08)


FIST_LEAD = 0.24


def knuckles_of_fury():
    """Fists, and a temper: the arm drawn back on its servo with the plasma spitting up, the blow in the
    Arsenal's own hall, steel and a green burst, and the heat it sheds hissing off after (it cools by 3)."""
    n = F.n_of(FIST_LEAD)
    t = F.t_of(n)
    hph, _hf = glide([(0.0, 88.0), (FIST_LEAD, 150.0)], n)
    charge = crackle(n, np.linspace(40.0, 420.0, n)) * (t / FIST_LEAD) * 0.5 + F.lp(saw_of(hph), 700.0) * (t / FIST_LEAD) * 0.3
    buf = pad(F.mix(F.servo(280.0, 980.0, 0.22, 0.4), charge), 1.0)
    s = F.n_of(0.5)
    ts = F.t_of(s)
    burst = F.svf(F.noise(s), 400.0 + 1700.0 * np.exp(-ts / 0.08), q=0.5) * F.env_ad(s, 0.002, 0.07) * 0.8
    blow = F.mix(F.thud(150.0, 44.0, 0.45, click=1.0, drive=3.5, body_gain=1.4) * 0.7, F.body(330.0, 110.0, 0.16, drive=3.0),
                 ring([520.0, 866.0, 1342.0, 2105.0], [0.11, 0.09, 0.06, 0.04], [1.0, 0.8, 0.5, 0.3], 0.3),
                 crack(0.003, 1500.0, 10000.0, 0.8), burst)
    buf = F.at(buf, report(blow, rt=1.1, mix=0.2, slaps=((0.13, 0.3),)), FIST_LEAD + 0.03)
    v = F.n_of(0.45)
    vent = F.hp(F.noise(v), 2500.0) * F.env_pts(v, [(0.0, 0.0), (0.03, 1.0), (0.2, 0.5), (0.45, 0.0)]) * 0.14
    buf = F.at(buf, vent, FIST_LEAD + 0.36)
    return F.at(buf, F.relay(0.3, 0.8), FIST_LEAD + 0.34)


def beam_rifle():
    """The Macaque's offhand rifle: the falling cry every beam rifle has had since 1979, grained like the
    beam, in the long tail an anime gives it."""
    n = F.n_of(0.42)
    t = F.t_of(n)
    ph, f = glide([(0.0, 3100.0), (0.05, 1500.0), (0.2, 520.0), (0.42, 300.0)], n)
    src = np.sign(np.sin(ph)) * 0.5 + saw_of(ph * 1.007) * 0.4 + saw_of(ph * 0.5) * 0.3
    grain = 1.0 + 0.35 * np.sin(2.0 * np.pi * 72.0 * t)
    cry = F.svf(src * grain, np.clip(f * 2.4, 300.0, 6500.0), q=0.45) * F.env_pts(n, [(0.0, 0.0), (0.004, 1.0), (0.08, 0.75), (0.42, 0.0)])
    fifth = F.bp(saw_of(ph * 1.5), 600.0, 7000.0) * F.env_ad(n, 0.002, 0.05) * 0.35
    buf = F.mix(cry, fifth, crack(0.003, 2500.0, 14000.0, 0.9), F.body(340.0, 150.0, 0.06) * 0.5)
    return space(buf, rt=1.0, mix=0.2, hi=5000.0, pre=0.02)


def beam_sword():
    """The Macaque's offhand sword: the blade catching, the swing bending its hum up and back, the cut
    spitting where it lands."""
    n = F.n_of(0.6)
    t = F.t_of(n)
    ph, f = glide([(0.0, 70.0), (0.08, 130.0), (0.12, 130.0), (0.2, 205.0), (0.32, 120.0), (0.6, 100.0)], n)
    hum = saw_of(ph) * 0.5 + saw_of(ph * 2.01) * 0.3 + saw_of(ph * 3.0) * 0.2
    env = F.env_pts(n, [(0.0, 0.0), (0.03, 0.8), (0.1, 0.6), (0.2, 1.0), (0.32, 0.6), (0.6, 0.0)])
    blade = F.bp(F.sat(hum * 1.5, 2.0), 180.0, 2600.0) * (1.0 + 0.15 * np.sin(2.0 * np.pi * 30.0 * t)) * env
    swish = F.svf(F.noise(n), np.interp(t, [0.0, 0.1, 0.2, 0.34, 0.6], [800.0, 900.0, 3200.0, 1000.0, 800.0]), q=0.5)
    swish = swish * F.env_pts(n, [(0.0, 0.0), (0.1, 0.05), (0.2, 0.6), (0.32, 0.1), (0.6, 0.0)])
    buf = F.mix(blade * 0.8, swish)
    s = F.n_of(0.36)
    cut = (F.hp(F.noise(s), 3000.0) * 0.6 + crackle(s, 220.0) * 0.5) * F.env_ad(s, 0.002, 0.05)
    buf = F.at(buf, cut, 0.2)
    return space(buf, rt=0.5, mix=0.14)


def beam_shield():
    """The Macaque's offhand shield: the emitter snapping a fan of light open, and its hum standing."""
    n = F.n_of(0.6)
    t = F.t_of(n)
    chord = np.zeros(n)
    for f, g in ((220.0, 1.0), (330.0, 0.8), (440.0, 0.7), (660.0, 0.4)):
        chord += saw_of(2.0 * np.pi * f * t + F.RNG.uniform(0.0, 6.0)) * g + saw_of(2.0 * np.pi * f * 1.006 * t) * g * 0.6
    fan = F.svf(chord / 3.0, np.interp(t, [0.0, 0.09, 0.3, 0.6], [400.0, 3200.0, 1800.0, 900.0]), q=0.5)
    fan = fan * (1.0 + 0.12 * np.sin(2.0 * np.pi * 50.0 * t)) * F.env_pts(n, [(0.0, 0.0), (0.02, 1.0), (0.1, 0.8), (0.35, 0.5), (0.6, 0.0)])
    snap = F.mix(F.zap(2600.0, 900.0, 0.05, 0.5), crack(0.002, 3000.0, 12000.0, 0.5))
    return space(F.mix(fan, snap), rt=0.5, mix=0.14, hi=5000.0)


def sonic_needle(step=0):
    """A needle laid in a Sprite: faster than its own sound, a tick as it goes in, and it rings, two bright
    notes, humming while it stands. Each needle in the same Sprite rings a tone higher than the last."""
    p = 2.0 ** (step * 2.0 / 12.0)
    n = F.n_of(0.06)
    t = F.t_of(n)
    tsip = np.sin(2.0 * np.pi * np.cumsum(7000.0 * (2500.0 / 7000.0) ** np.clip(t / 0.02, 0.0, 1.0)) / F.SR) * F.env_ad(n, 0.0005, 0.008) * 0.5
    buf = pad(F.mix(tsip, crack(0.0012, 4000.0, 15000.0, 0.6)), 0.75)
    buf = F.at(buf, F.knock([2600.0 * p, 4100.0 * p], [0.008, 0.005], [1.0, 0.5], noise_gain=0.6) * 0.6, 0.05)
    for k, (f, when) in enumerate(((hz("G6") * p, 0.05), (hz("C7") * p, 0.095))):
        m = F.n_of(0.6)
        tm = F.t_of(m)
        note = F.fm(f, m, ratio=2.0, index=1.6, idx_decay=0.07, amp_decay=0.3) + F.fm(f, m, ratio=3.5, index=0.8, idx_decay=0.03, amp_decay=0.12) * 0.4
        note = note * (1.0 + 0.3 * np.sin(28.0 * tm) * np.clip(tm / 0.15, 0.0, 1.0))
        buf = F.at(buf, note * (0.5 if k == 0 else 0.6), when)
    return space(buf, rt=0.4, mix=0.1, hi=7000.0)


def sonic_bolt():
    """Three needles in one Sprite, and they fire: the three notes at once, chopped as the bolt on the screen
    is jagged (twenty to the second), over the discharge."""
    n = F.n_of(0.28)
    t = F.t_of(n)
    chord = np.zeros(n)
    for step in range(3):
        f = hz("G6") * 2.0 ** (step * 2.0 / 12.0)
        chord += F.fm(f, n, ratio=2.0, index=2.2, idx_decay=0.2, amp_decay=0.4)
    chop = F.lp((np.sin(2.0 * np.pi * 20.0 * t) > -0.3).astype(float), 400.0)
    buf = chord / 3.0 * chop * F.env_pts(n, [(0.0, 1.0), (0.2, 0.7), (0.28, 0.0)])
    buf = F.mix(buf * 0.8, F.zap(5200.0, 600.0, 0.22, 0.5), crack(0.003, 3000.0, 15000.0, 1.0), F.body(380.0, 160.0, 0.06, click=0.5) * 0.5)
    m = F.n_of(0.25)
    buf = F.at(buf, crackle(m, np.linspace(300.0, 30.0, m)) * 0.5, 0.05)
    return space(buf, rt=0.4, mix=0.12, hi=7000.0)


RAY_LEAD = 0.24


def thermal_ray():
    """A heat ray in the old sense: the dynamo run up, the ray itself a pulsing, wavering screech that walks
    across the field, and the works blowing off steam when it stops."""
    n = F.n_of(0.76)
    t = F.t_of(n)
    ph, _f = glide([(0.0, 300.0), (RAY_LEAD, 1500.0), (0.72, 1560.0), (0.76, 1100.0)], n)
    pulse_rate = np.interp(t, [0.0, RAY_LEAD, 0.76], [14.0, 30.0, 30.0])
    pulse = 0.5 + 0.5 * np.sin(2.0 * np.pi * np.cumsum(pulse_rate) / F.SR)
    depth = np.interp(t, [0.0, RAY_LEAD, 0.76], [0.8, 0.5, 0.5])
    src = saw_of(ph) * 0.5 + saw_of(ph * 1.06) * 0.45 + saw_of(ph * 0.5) * 0.3
    wah = np.interp(t, [0.0, RAY_LEAD, 0.4, 0.58, 0.76], [700.0, 1300.0, 3400.0, 1600.0, 2600.0])
    env = F.env_pts(n, [(0.0, 0.0), (0.05, 0.3), (RAY_LEAD - 0.01, 0.55), (RAY_LEAD, 1.0), (0.72, 0.95), (0.76, 0.0)])
    ray = F.svf(F.sat(src * 1.5, 2.0), wah, q=0.45) * (1.0 - depth + depth * pulse) * env
    buf = pad(ray, 0.5)
    m = F.n_of(0.4)
    roast = crackle(m, 240.0, lo=1500.0, hi=9000.0) * F.env_pts(m, [(0.0, 0.0), (0.03, 1.0), (0.36, 0.8), (0.4, 0.0)]) * 0.5
    buf = F.at(buf, roast, RAY_LEAD + 0.1)
    s = F.n_of(0.5)
    steam = F.hp(F.noise(s), 2500.0) * F.env_ad(s, 0.012, 0.07) * 0.3
    buf = F.at(buf, F.mix(steam, F.knock([410.0, 700.0], [0.03, 0.02], [1.0, 0.6], noise_gain=0.3) * 0.3), 0.74)
    return space(buf, rt=0.45, mix=0.1)


def halo_projector():
    """A ring of hard light thrown round a machine: glass struck and singing, thrown, and locking shut."""
    n = F.n_of(0.75)
    t = F.t_of(n)
    glass = np.zeros(n)
    for f, g, d in ((hz("C6"), 1.0, 0.32), (hz("G6"), 0.7, 0.26), (hz("E7"), 0.45, 0.2)):
        glass += (np.sin(2.0 * np.pi * f * t) + np.sin(2.0 * np.pi * (f + 2.5) * t)) * g * np.exp(-t / d)
    glass = glass / 3.0 * np.clip(t / 0.05, 0.0, 1.0)
    m = F.n_of(0.14)
    tm = F.t_of(m)
    throw = F.svf(F.hp(F.noise(m), 1500.0), 2000.0 + 4800.0 * (tm / 0.14), q=0.4) * F.env_pts(m, [(0.0, 0.0), (0.09, 0.5), (0.14, 0.0)])
    buf = F.mix(glass, throw * 0.5)
    lock = F.mix(F.relay(0.25, 1.8), ring([hz("G7")], [0.05], [1.0], 0.15))
    buf = F.at(buf, lock, 0.42)
    return space(buf, rt=0.7, mix=0.16, hi=8000.0)


def inertia_drill():
    """A rocket drill out of the Mole's bore: the motor catching, the bit winding up and going under, where
    all of it turns to a rumble through the ground, and up through the floor into its Sprite."""
    n = F.n_of(0.94)
    t = F.t_of(n)
    ph, _f = glide([(0.0, 180.0), (0.25, 520.0), (0.85, 430.0), (0.94, 300.0)], n)
    gear = 0.6 + 0.4 * np.sign(np.sin(ph * 0.125))
    bit = F.bp(saw_of(ph) * gear + F.noise(n) * 0.3, 250.0, 5000.0)
    burn = F.hp(F.noise(n), 800.0) * F.env_pts(n, [(0.0, 0.0), (0.02, 1.0), (0.2, 0.5), (0.3, 0.1), (0.94, 0.05)])
    ground = np.interp(t, [0.0, 0.25, 0.36, 0.86, 0.9, 0.94], [6000.0, 6000.0, 620.0, 620.0, 6500.0, 6500.0])
    env = F.env_pts(n, [(0.0, 0.0), (0.03, 0.7), (0.25, 1.0), (0.36, 1.6), (0.86, 1.8), (0.94, 0.0)])
    under = F.lp_var(F.sat((bit * 0.6 + burn * 0.5) * 1.5, 2.0), ground) * env
    g = F.n_of(0.56)
    gravel = crackle(g, 70.0, decay=0.006, lo=300.0, hi=1500.0) * 0.8 + F.bp(F.noise(g), 220.0, 520.0) * 0.5 * (0.6 + 0.4 * np.sin(2.0 * np.pi * 11.0 * F.t_of(g)))
    buf = F.at(pad(under * 0.6, 0.8), gravel * F.env_pts(g, [(0.0, 0.0), (0.06, 1.0), (0.5, 1.0), (0.56, 0.0)]) * 0.5, 0.32)
    buf = F.at(buf, F.mix(blast(0.03, 8000.0, 1200.0) * 0.7, F.body(250.0, 110.0, 0.1) * 0.6), 0.0)
    m = F.n_of(0.2)
    tm = F.t_of(m)
    bite = F.bp(F.noise(m), 1800.0, 5000.0) * ((np.sin(2.0 * np.pi * 520.0 * tm) > 0.0) * 0.7 + 0.3) * F.env_pts(m, [(0.0, 0.0), (0.01, 1.0), (0.15, 0.6), (0.2, 0.0)])
    up = F.mix(boom(0.45, low=42.0, debris=3, rt=0.7) * 0.8, bite * 0.45)
    return F.at(buf, up, 0.9)


# ---------------------------------------------------------------- a Frame struck: our metal, whatever struck it

def hull_hit():
    """Through to the hull: a dent, plate, and something shaken loose inside."""
    plate = F.knock([410.0, 690.0, 1130.0, 1870.0, 2600.0], [0.05, 0.04, 0.03, 0.02, 0.012], [1.0, 0.9, 0.7, 0.4, 0.25], noise_gain=0.5)
    buf = F.mix(F.thud(190.0, 60.0, 0.25, click=0.9, drive=3.0) * 0.4, F.body(440.0, 170.0, 0.11, drive=3.0) * 0.9, plate * 0.9, crack(0.003, 1500.0, 9000.0, 0.5))
    buf = F.at(buf, F.ratchet(4, 0.12, f=1800.0, gain=0.2), 0.06)
    return space(buf, rt=0.35, mix=0.1)


def armour_block():
    """Turned on the armour: nothing through, and the plate says so, a bright ring and the blow skidding off."""
    n = F.n_of(0.36)
    ph, _f = glide([(0.0, 3900.0), (0.2, 2300.0), (0.36, 2300.0)], n)
    skid = np.sin(ph) * F.env_ad(n, 0.001, 0.05) * 0.22
    buf = F.mix(ring([2250.0, 3410.0, 5150.0], [0.09, 0.06, 0.035], [1.0, 0.7, 0.4], 0.5), skid,
                F.knock([900.0, 1500.0], [0.02, 0.012], [1.0, 0.6], noise_gain=0.5) * 0.6, crack(0.002, 2500.0, 12000.0, 0.5),
                F.body(320.0, 170.0, 0.05, click=0.3) * 0.5)
    return space(buf, rt=0.35, mix=0.1, hi=7000.0)


def shield_hit():
    """The shield takes it: the field giving and springing back, the ripple running out across it."""
    n = F.n_of(0.8)
    t = F.t_of(n)
    wob = 6.0 * np.exp(-t / 0.06) * np.sin(2.0 * np.pi * 95.0 * t)
    give = np.sin(2.0 * np.pi * 190.0 * t + wob) * F.env_ad(n, 0.002, 0.1) + np.sin(2.0 * np.pi * 380.0 * t + wob * 0.5) * F.env_ad(n, 0.002, 0.07) * 0.6
    ripple = 0.5 + 0.5 * np.sin(2.0 * np.pi * 24.0 * t)
    fizz = F.hp(F.noise(n), 3000.0) * ripple * F.env_ad(n, 0.004, 0.11) * 0.25
    sing = (np.sin(2.0 * np.pi * 1210.0 * t) + np.sin(2.0 * np.pi * 1817.0 * t) * 0.6) * ripple * F.env_ad(n, 0.01, 0.12) * 0.18
    return space(F.mix(F.sat(give, 1.5), fizz, sing), rt=0.4, mix=0.12, hi=6000.0)


# ================================================================ the Sprites' moves
# One function a sound, each built at the console's rate and brought out through `console`. A plain blow
# starts with its Sprite's lunge and lands on the machine; a named move sounds under its plaque for the second
# the plaque is held, and a named blow has its cast and then its blow.

def cz(seconds):
    return np.zeros(cn(seconds))


def _thump(f0, f1, dur, wave_name="p50"):
    """The low knock under a hit: a voice falling fast."""
    n = cn(dur)
    return voice(wave_name, ctl(n, [(0.0, f0), (dur * 0.8, f1)], log=True)) * lvl(n, [(0.0, 1.0), (dur * 0.85, 0.0), (dur, 0.0)])


def _burst(r0, r1, dur, hold=0.0):
    """A burst of the noise voice, its clock falling from r0 to r1 as it dies."""
    n = cn(dur)
    return cnoise(n, ctl(n, [(0.0, r0), (dur * 0.85, r1)], log=True)) * lvl(n, [(0.0, 1.0), (hold, 1.0), (dur, 0.0)])


def stab():
    """The Goblin's knife: the swipe, and the knock where it lands."""
    n = cn(0.07)
    swipe = cnoise(n, ctl(n, [(0.0, 4000.0), (0.06, 16000.0)], log=True)) * lvl(n, [(0.0, 0.0), (0.03, 0.6), (0.07, 0.0)])
    buf = cat_at(cz(0.25), swipe, 0.0)
    buf = cat_at(buf, F.mix(_burst(2700.0, 500.0, 0.12) * 0.8, _thump(240.0, 90.0, 0.1) * 0.7), 0.09)
    return console(buf, wet=(0.096, 0.25, 0.2))


def bite():
    """The Dire Wolf: a snarl running up, the jaws shutting, the crunch."""
    n = cn(0.12)
    t = ct(n)
    f = ctl(n, [(0.0, 95.0), (0.1, 170.0)], log=True) * (1.0 + 0.06 * np.sin(2.0 * np.pi * 43.0 * t))
    growl = voice("p12", f) * lvl(n, [(0.0, 0.0), (0.02, 0.8), (0.1, 0.9), (0.12, 0.0)])
    snap = F.mix(_burst(16000.0, 8000.0, 0.03), _thump(700.0, 220.0, 0.03) * 0.8)
    buf = cat_at(cz(0.32), growl * 0.7, 0.0)
    buf = cat_at(buf, snap, 0.12)
    buf = cat_at(buf, F.mix(_burst(1300.0, 500.0, 0.09) * 0.9, _thump(200.0, 80.0, 0.08) * 0.6), 0.155)
    return console(buf, wet=(0.096, 0.25, 0.2))


def engulf():
    """The Gel: it gathers, sags and springs, a bubble in its throat, and comes down wet."""
    n = cn(0.24)
    t = ct(n)
    wobble = 1.0 + np.interp(t, [0.0, 0.24], [0.0, 0.09]) * np.sin(2.0 * np.pi * 24.0 * t)
    f = ctl(n, [(0.0, 310.0), (0.09, 150.0), (0.22, 640.0)], log=True) * wobble
    blob = (voice("sine", f) * 0.8 + voice("tri", f * 2.0) * 0.25) * lvl(n, [(0.0, 0.0), (0.01, 1.0), (0.2, 0.8), (0.24, 0.0)])
    buf = cat_at(cz(0.45), blob, 0.0)
    m = cn(0.1)
    bloop = voice("sine", ctl(m, [(0.0, 820.0), (0.09, 190.0)], log=True)) * lvl(m, [(0.0, 0.9), (0.1, 0.0)])
    buf = cat_at(buf, F.mix(_burst(2000.0, 500.0, 0.08) * 0.7, bloop), 0.22)
    return console(buf, wet=(0.112, 0.35, 0.3))


def needles():
    """The Needler: ten needles in a quarter of a second, each a hair higher, and the last one home."""
    buf = cz(0.4)
    for k in range(10):
        m = cn(0.016)
        t = ct(m)
        f = 2100.0 * (4300.0 / 2100.0) ** (k / 9.0)
        tick = voice("p25", f, m) * np.exp(-t / 0.004) + cnoise(m, 16000.0) * np.exp(-t / 0.0015) * 0.5
        buf = cat_at(buf, tick, 0.024 * k, 0.6 + 0.04 * k)
    m = cn(0.12)
    t = ct(m)
    tink = voice("glass", hz("A7"), m) * np.exp(-t / 0.03) + cnoise(m, 32000.0) * np.exp(-t / 0.002) * 0.6
    buf = cat_at(buf, tink, 0.26)
    return console(buf, wet=(0.08, 0.3, 0.25))


def hex_bolt():
    """The Ghost: a voice sliding down, shaking harder as it comes, another under it a tritone off, and a dull
    knock where it arrives."""
    n = cn(0.36)
    t = ct(n)
    vib = 1.0 + 0.035 * np.sin(2.0 * np.pi * np.cumsum(7.0 + 9.0 * t / 0.36) / CR)
    f = ctl(n, [(0.0, 920.0), (0.32, 300.0)], log=True) * vib
    env = lvl(n, [(0.0, 0.0), (0.03, 1.0), (0.28, 0.8), (0.36, 0.0)])
    buf = cat_at(cz(0.6), (voice("sine", f) * 0.7 + voice("tri", f * 0.7071) * 0.45) * env, 0.0)
    knock = cat_at(cz(0.5), F.mix(_thump(260.0, 130.0, 0.12, "sine"), _burst(1600.0, 800.0, 0.05) * 0.3), 0.32)
    return console(buf, wet=(0.144, 0.45, 0.4), dry=knock)


def self_destruct():
    """The Bomb: it swells, a rising tone shaking faster and faster, and goes off, the console's own
    explosion rolling down through the echo."""
    n = cn(0.52)
    t = ct(n)
    f = ctl(n, [(0.0, 210.0), (0.52, 1250.0)], log=True)
    gate = 0.55 + 0.45 * np.sign(np.sin(2.0 * np.pi * np.cumsum(8.0 + 26.0 * (t / 0.52) ** 2) / CR))
    swell = voice("p25", f) * gate * lvl(n, [(0.0, 0.3), (0.5, 1.0), (0.52, 0.0)])
    buf = cat_at(cz(1.7), swell * 0.6, 0.0)
    m = cn(0.85)
    roll = cnoise(m, ctl(m, [(0.0, 6400.0), (0.08, 2000.0), (0.4, 800.0), (0.85, 250.0)], log=True)) * lvl(m, [(0.0, 1.0), (0.05, 0.9), (0.3, 0.45), (0.85, 0.0)])
    buf = cat_at(buf[: cn(1.4)], F.mix(roll, _thump(220.0, 90.0, 0.3) * 0.8), 0.55)
    return console(buf, wet=(0.16, 0.42, 0.4))


def _stat(up=True):
    """What a buff or a debuff ends on, as the genre has it: three notes up, or three down."""
    notes = [hz("E5"), hz("A5"), hz("C#6")] if up else [hz("Eb5"), hz("B4"), hz("F4")]
    return blip_run("p25", notes, 0.07, decay=0.06)


def howl():
    """The Dire Wolf's Howl: a howl recorded onto the cartridge, played back low and coarse through the echo,
    and the pack's rise after it."""
    n = F.n_of(0.9)
    t = F.t_of(n)
    ph, _f = glide([(0.0, 300.0), (0.22, 600.0), (0.6, 640.0), (0.9, 430.0)], n)
    ph = ph + 0.9 * np.sin(2.0 * np.pi * 5.5 * t) * np.clip((t - 0.25) / 0.2, 0.0, 1.0)
    src = saw_of(ph) + 0.4 * F.noise(n) * 0.2
    mouth = F.bp(src, 350.0, 900.0) + F.bp(src, 900.0, 1500.0) * 0.5 + F.bp(src, 2200.0, 2900.0) * 0.15
    mouth = mouth * F.env_pts(n, [(0.0, 0.0), (0.12, 1.0), (0.6, 0.9), (0.9, 0.0)])
    buf = cat_at(cz(1.3), play(sampled(mouth, rate=8000, bits=8), 8000), 0.0)
    buf = cat_at(buf, _stat(True) * 0.5, 0.86)
    return console(buf, wet=(0.16, 0.45, 0.4))


def shield_wall():
    """The Goblins' Shield Wall: two shields knocked together, and the shimmer every guard spell has had."""
    knocks = cz(0.3)
    for when in (0.0, 0.1):
        knocks = cat_at(knocks, F.mix(_burst(1300.0, 667.0, 0.045) * 0.9, _thump(260.0, 150.0, 0.05) * 0.8), when)
    run = blip_run("glass", [hz("C5"), hz("G5"), hz("C6"), hz("E6"), hz("G6")], 0.05, decay=0.12)
    buf = cat_at(cz(0.9), run * 0.6, 0.2)
    m = cn(0.45)
    t = ct(m)
    pad_ = (voice("sine", hz("C6"), m) + voice("sine", hz("G6"), m) * 0.7) * (0.75 + 0.25 * np.sin(2.0 * np.pi * 11.0 * t)) * lvl(m, [(0.0, 0.0), (0.06, 0.5), (0.45, 0.0)])
    buf = cat_at(buf, pad_ * 0.5, 0.42)
    return console(buf, wet=(0.128, 0.45, 0.4), dry=knocks)


def cure():
    """The Cleric's Cure: a sampled bell running up two octaves, a soft chord swelling under it, the last
    note left to ring in the echo."""
    n = F.n_of(0.4)
    chime = F.fm(hz("C6"), n, ratio=4.0, index=1.2, idx_decay=0.08, amp_decay=0.12) + F.fm(hz("C6") * 2.0, n, ratio=1.0, index=0.4, idx_decay=0.05, amp_decay=0.05) * 0.3
    bell = sampled(chime, rate=16000, bits=8)
    buf = cz(1.4)
    run = ["C5", "D5", "E5", "G5", "A5", "C6", "D6", "E6", "G6", "A6", "C7"]
    for k, note in enumerate(run):
        buf = cat_at(buf, play(bell, 16000, hz(note) / hz("C6")) * (0.4 + 0.02 * k), 0.06 * k)
    buf = cat_at(buf, play(bell, 16000, hz("E7") / hz("C6")) * 0.7, 0.06 * len(run) + 0.03)
    m = cn(1.0)
    t = ct(m)
    chord = (voice("sine", hz("C5"), m) + voice("sine", hz("E5"), m) + voice("sine", hz("G5"), m)) / 3.0
    buf = cat_at(buf, chord * (0.85 + 0.15 * np.sin(2.0 * np.pi * 6.0 * t)) * lvl(m, [(0.0, 0.0), (0.5, 0.5), (1.0, 0.0)]) * 0.5, 0.0)
    return console(buf, wet=(0.144, 0.5, 0.5))


def stone():
    """The Cockatrice's Stone: a diminished run falling, each note bent flat, and the thing setting hard, the
    noise stepping down to a dull knock."""
    run = blip_run("p25", [hz(x) for x in ("B5", "Ab5", "F5", "D5", "B4", "Ab4", "F4", "D4")], 0.055, decay=0.05, bend=0.96)
    buf = cat_at(cz(1.0), run * 0.6, 0.0)
    for k, rate in enumerate((2000.0, 1300.0, 800.0, 500.0)):
        m = cn(0.06)
        buf = cat_at(buf, cnoise(m, rate) * lvl(m, [(0.0, 1.0), (0.05, 0.5), (0.06, 0.0)]), 0.46 + 0.065 * k, 0.9 - 0.12 * k)
    buf = cat_at(buf, F.mix(_thump(240.0, 120.0, 0.08), _burst(800.0, 400.0, 0.04) * 0.6), 0.73)
    return console(buf, wet=(0.112, 0.35, 0.3))


def reraise():
    """Reraise: a harp run up out of the ground and a thin choir opening over it, minor, the echo long."""
    run = blip_run("tri", [hz(x) for x in ("A3", "C4", "D4", "E4", "G4", "A4", "C5", "D5", "E5", "G5", "A5", "C6", "E6", "A6")], 0.03, decay=0.18)
    buf = cat_at(cz(1.5), run * 0.5, 0.0)
    m = cn(1.0)
    t = ct(m)
    vib = 1.0 + 0.006 * np.sin(2.0 * np.pi * 5.0 * t)
    choir = np.zeros(m)
    for note, g in (("A4", 1.0), ("E5", 0.8), ("A5", 0.7), ("C6", 0.5)):
        choir += (voice("organ", hz(note) * vib) + voice("organ", hz(note) * 1.004 * vib)) * g
    choir = choir / 6.0 * lvl(m, [(0.0, 0.0), (0.45, 1.0), (0.7, 0.8), (1.0, 0.0)])
    buf = cat_at(buf, choir, 0.35)
    k = cn(0.6)
    glint = voice("glass", hz("E7"), k) * (0.5 + 0.5 * np.sin(2.0 * np.pi * 9.0 * ct(k))) * lvl(k, [(0.0, 0.0), (0.2, 0.25), (0.6, 0.0)])
    buf = cat_at(buf, glint, 0.6)
    return console(buf, wet=(0.176, 0.45, 0.4))


def fire_cast():
    """The Black Mage, under the plaque: black magic gathering, a pulse that comes faster and a minor third
    higher each time."""
    buf = cz(1.0)
    for k, when in enumerate((0.0, 0.24, 0.44, 0.6, 0.73, 0.83)):
        m = cn(0.1)
        f = 110.0 * 2.0 ** (k * 3.0 / 12.0)
        whomp = voice("p50", ctl(m, [(0.0, f), (0.08, f * 1.5)], log=True)) * lvl(m, [(0.0, 0.0), (0.01, 1.0), (0.1, 0.0)])
        buf = cat_at(buf, F.mix(whomp * 0.7, _burst(800.0, 400.0, 0.08) * 0.3), when, 0.6 + 0.08 * k)
    return console(buf, wet=(0.128, 0.3, 0.25))


def fire():
    """Fire: it catches with a whistle up, and burns, the noise voice flickering as flame does."""
    m = cn(0.75)
    flick = 0.65 + 0.35 * cnoise(m, 31.0)
    flame = cnoise(m, ctl(m, [(0.0, 1000.0), (0.07, 8000.0), (0.3, 4000.0), (0.75, 1600.0)], log=True)) * flick * lvl(m, [(0.0, 0.0), (0.02, 1.0), (0.1, 0.85), (0.75, 0.0)])
    low = cnoise(m, 800.0) * lvl(m, [(0.0, 0.0), (0.03, 0.6), (0.5, 0.0), (0.75, 0.0)])
    k = cn(0.14)
    whistle = voice("p25", ctl(k, [(0.0, 500.0), (0.12, 1800.0)], log=True)) * lvl(k, [(0.0, 0.0), (0.02, 0.5), (0.14, 0.0)])
    buf = cat_at(cz(0.9), flame * 0.9 + low * 0.5, 0.0)
    buf = cat_at(buf, whistle, 0.0)
    return console(buf, wet=(0.128, 0.4, 0.35))


def chain_cast():
    """The Goblin Shaman, under the plaque: the air charging, a crackle that thickens and a tone running up
    under it."""
    n = cn(0.92)
    t = ct(n)
    gate = (cnoise(n, ctl(n, [(0.0, 16.0), (0.9, 100.0)], log=True)) > np.interp(t, [0.0, 0.9], [0.5, -0.4])).astype(float)
    spit = cnoise(n, 16000.0) * gate * lvl(n, [(0.0, 0.15), (0.85, 0.7), (0.92, 0.0)])
    rise = voice("p12", ctl(n, [(0.0, 300.0), (0.9, 2400.0)], log=True)) * lvl(n, [(0.0, 0.0), (0.3, 0.15), (0.88, 0.45), (0.92, 0.0)])
    return console(cat_at(cz(1.0), spit * 0.6 + rise, 0.0), wet=(0.096, 0.35, 0.3))


def chain_lightning(jump=0):
    """Chain Lightning, a machine at a time: the crack and the bolt falling through it, each jump lower and
    shorter than the last."""
    p = 0.84 ** jump
    dur = 0.11 * (0.9 ** jump)
    m = cn(dur)
    t = ct(m)
    chop = 0.6 + 0.4 * np.sign(np.sin(2.0 * np.pi * 60.0 * t))
    zap = voice("p25", ctl(m, [(0.0, 3200.0 * p), (dur * 0.9, 180.0 * p)], log=True)) * chop * lvl(m, [(0.0, 1.0), (dur, 0.0)])
    buf = cat_at(cz(0.4), F.mix(_burst(32000.0, 16000.0, 0.02), zap * 0.8), 0.0)
    k = cn(0.16)
    gate = (cnoise(k, 125.0) > 0.2).astype(float)
    buf = cat_at(buf, F.mix(cnoise(k, 8000.0) * gate * lvl(k, [(0.0, 0.5), (0.16, 0.0)]) * 0.6, _thump(300.0 * p, 150.0 * p, 0.09) * 0.7), 0.07)
    return console(buf, wet=(0.096, 0.35, 0.3))


def ultima_cast():
    """The Ruby Colossus, under the plaque: everything drawn in, the noise voice run backwards up its rates,
    three voices climbing under it, shaking faster, and cut dead."""
    n = cn(0.92)
    t = ct(n)
    inhale = cnoise(n, ctl(n, [(0.0, 250.0), (0.9, 16000.0)], log=True)) * lvl(n, [(0.0, 0.05), (0.6, 0.3), (0.9, 1.0), (0.92, 0.0)])
    f = ctl(n, [(0.0, 110.0), (0.9, 1760.0)], log=True)
    trem = 0.6 + 0.4 * np.sin(2.0 * np.pi * np.cumsum(5.0 + 30.0 * (t / 0.92) ** 2) / CR)
    climb = (voice("organ", f) + voice("organ", f * 1.5) * 0.7 + voice("sine", f * 2.0) * 0.5) / 2.2 * trem * lvl(n, [(0.0, 0.1), (0.85, 0.9), (0.92, 0.0)])
    return console(cat_at(cz(1.0), inhale * 0.6 + climb * 0.7, 0.0))   # no echo: the silence before the blast is the point


def ultima():
    """Ultima: one bright note, and the whole field goes, the noise rolling down under a chord sinking with
    it, the echo carrying it on."""
    buf = cz(1.9)
    k = cn(0.08)
    buf = cat_at(buf, voice("glass", hz("C7"), k) * lvl(k, [(0.0, 1.0), (0.08, 0.0)]) * 0.6, 0.0)
    m = cn(1.6)
    roll = cnoise(m, ctl(m, [(0.0, 32000.0), (0.05, 8000.0), (0.3, 2000.0), (0.9, 500.0), (1.6, 167.0)], log=True)) * lvl(m, [(0.0, 1.0), (0.1, 1.0), (0.5, 0.45), (1.6, 0.0)])
    sink = np.zeros(m)
    bend = ctl(m, [(0.0, 1.0), (1.6, 0.5)], log=True)
    for note, g in (("A3", 1.0), ("E4", 0.8), ("A4", 0.7), ("C#5", 0.5)):
        sink += voice("organ", hz(note) * bend) * g
    sink = sink / 3.0 * lvl(m, [(0.0, 0.0), (0.05, 1.0), (0.6, 0.5), (1.6, 0.0)])
    buf = cat_at(buf, F.mix(roll * 0.9, sink * 0.7, _thump(180.0, 80.0, 0.4) * 0.8), 0.08)
    return console(buf, wet=(0.24, 0.5, 0.4))


def ultima_wave():
    """Ultima reaching the next machine: the rush of it coming, and its shock."""
    k = cn(0.08)
    rush = cnoise(k, ctl(k, [(0.0, 1000.0), (0.07, 8000.0)], log=True)) * lvl(k, [(0.0, 0.0), (0.07, 0.5), (0.08, 0.0)])
    buf = cat_at(cz(0.6), rush, 0.0)
    buf = cat_at(buf, F.mix(_burst(2700.0, 500.0, 0.35, hold=0.03) * 0.9, _thump(220.0, 100.0, 0.2) * 0.8), 0.08)
    return console(buf, wet=(0.24, 0.4, 0.3))


# ---------------------------------------------------------------- a Sprite struck: the console's, whatever struck it

def sprite_hit():
    """A Sprite takes a hit, as the number rises: the genre's own knock."""
    buf = cat_at(cz(0.2), F.mix(_burst(4000.0, 500.0, 0.1, hold=0.01), _thump(520.0, 130.0, 0.09) * 0.8), 0.0)
    return console(buf)


def sprite_hit_heavy():
    """A heavy hit on a Sprite: the knock twice over, deeper, with the echo on it."""
    buf = cat_at(cz(0.3), F.mix(_burst(5300.0, 400.0, 0.16, hold=0.02), _thump(520.0, 110.0, 0.12) * 0.8, _thump(780.0, 200.0, 0.1, "p25") * 0.5), 0.0)
    buf = cat_at(buf, _burst(1300.0, 400.0, 0.1) * 0.5, 0.05)
    return console(buf, wet=(0.096, 0.3, 0.25))


def sprite_defeated():
    """A Sprite falls: a ping on its flash, then it comes apart downwards as it fades and drops, the noise
    voice falling through its rates under a run of notes going down."""
    k = cn(0.08)
    ping = F.mix(voice("p25", ctl(k, [(0.0, 1760.0), (0.06, 880.0)], log=True)) * lvl(k, [(0.0, 0.9), (0.08, 0.0)]), _burst(16000.0, 8000.0, 0.02) * 0.6)
    buf = cat_at(cz(0.75), ping, 0.0)
    m = cn(0.42)
    t = ct(m)
    gate = 0.6 + 0.4 * np.sign(np.sin(2.0 * np.pi * 30.0 * t))
    fall = cnoise(m, ctl(m, [(0.0, 16000.0), (0.4, 1000.0)], log=True)) * gate * lvl(m, [(0.0, 0.0), (0.02, 0.7), (0.42, 0.0)])
    buf = cat_at(buf, fall * 0.7, 0.18)
    run = blip_run("p12", [hz(x) for x in ("G6", "Eb6", "B5", "G5", "Eb5", "B4")], 0.06, decay=0.05)
    buf = cat_at(buf, run * 0.5, 0.18)
    return console(buf, wet=(0.112, 0.4, 0.35))


# ================================================================ the sample
# Every sound, the kind it is levelled as, and the rows the page lists: each row a piece of content, with the
# words it took as its brief (the content's own), what is on the screen as it sounds, and the homage drawn on.

## Where each kind sits through the phone model, by its loudest 50 ms (the shipped masters measure -7 to -14
## there, a weapon about -9). The mix between the kinds is a first guess for the page, Ryan's to move.
PHONE_DB = {"weapon": -9.0, "big": -8.0, "light": -11.0, "rider": -10.5, "struck": -10.0, "blow": -11.0, "heavy": -9.0,
            "cast": -14.0, "special": -12.0, "knock": -12.5, "fall": -11.0}
RAW_OVER = 4.0   # a sound heavy under the phone's reach is held to this much over its phone level on anything bigger

SOUNDS = {
    "twin_autoguns": (twin_autoguns, (), "weapon"), "slugthrower": (slugthrower, (), "weapon"),
    "cyclic_cannon": (cyclic_cannon, (), "weapon"), "overclocked_railgun": (overclocked_railgun, (), "big"),
    "laser_carbine": (laser_carbine, (), "weapon"), "thermal_ray": (thermal_ray, (), "weapon"),
    "plasma_arquebus_1": (plasma_arquebus, (0,), "weapon"), "plasma_arquebus_2": (plasma_arquebus, (1,), "weapon"),
    "plasma_arquebus_3": (plasma_arquebus, (2,), "weapon"),
    "ankle_mortar": (ankle_mortar, (), "weapon"), "airburst_rocket": (airburst_rocket, (), "weapon"),
    "inertia_drill": (inertia_drill, (), "weapon"),
    "chainsaw_claw": (chainsaw_claw, (), "weapon"), "knuckles_of_fury": (knuckles_of_fury, (), "big"),
    "beam_rifle": (beam_rifle, (), "rider"), "beam_sword": (beam_sword, (), "rider"), "beam_shield": (beam_shield, (), "light"),
    "sonic_needle_1": (sonic_needle, (0,), "light"), "sonic_needle_2": (sonic_needle, (1,), "light"),
    "sonic_needle_3": (sonic_needle, (2,), "light"), "sonic_bolt": (sonic_bolt, (), "weapon"),
    "halo_projector": (halo_projector, (), "light"),
    "hull_hit": (hull_hit, (), "struck"), "armour_block": (armour_block, (), "struck"), "shield_hit": (shield_hit, (), "struck"),
    "stab": (stab, (), "blow"), "bite": (bite, (), "blow"), "engulf": (engulf, (), "blow"), "needles": (needles, (), "blow"),
    "hex_bolt": (hex_bolt, (), "blow"), "self_destruct": (self_destruct, (), "heavy"),
    "howl": (howl, (), "special"), "shield_wall": (shield_wall, (), "special"), "cure": (cure, (), "special"),
    "stone": (stone, (), "special"), "reraise": (reraise, (), "special"),
    "fire_cast": (fire_cast, (), "cast"), "fire": (fire, (), "heavy"),
    "chain_cast": (chain_cast, (), "cast"), "chain_lightning_1": (chain_lightning, (0,), "blow"),
    "chain_lightning_2": (chain_lightning, (1,), "blow"), "chain_lightning_3": (chain_lightning, (2,), "blow"),
    "ultima_cast": (ultima_cast, (), "cast"), "ultima": (ultima, (), "big"), "ultima_wave": (ultima_wave, (), "blow"),
    "sprite_hit": (sprite_hit, (), "knock"), "sprite_hit_heavy": (sprite_hit_heavy, (), "blow"),
    "sprite_defeated": (sprite_defeated, (), "fall"),
}


def levelled(x, kind):
    """A sound at its kind's level: its end trimmed, then brought up through the forge's master stage (the
    limiter that holds the shipped set's peaks) until what a phone plays of it sits at the kind's level, or
    what a full speaker plays of it sits RAW_OVER above that, whichever comes first."""
    x = trim(x)
    db = PHONE_DB[kind]
    gain = db - F.loudness(PS.phone_model(x))
    y = x
    for _ in range(8):
        gain = min(gain, 20.0 * math.log10(F.CEILING / (np.max(np.abs(x)) + 1e-9)) + F.MASTER_DB)   # never pressed harder than the shipped set is
        y = F.master(x * 10.0 ** (gain / 20.0), gain_db=0.0)
        miss = min(db - F.loudness(PS.phone_model(y)), db + RAW_OVER - F.loudness(y))
        if abs(miss) < 0.1:
            break
        gain += miss
    return y


def render(name):
    fn, args, kind = SOUNDS[name]
    F.seed("battle_" + name)
    return levelled(fn(*args), kind)


def describe(name):
    """A sound in a line, from its recipe's own words."""
    return " ".join((SOUNDS[name][0].__doc__ or "").split())


def front_near(x, when, span=0.07):
    """Where the hardest front within `span` of `when` falls: the moment a blow is heard to land."""
    hop = F.n_of(0.003)
    e = np.array([float(np.sqrt(np.mean(x[i: i + hop * 2] ** 2))) for i in range(0, max(1, len(x) - hop * 2), hop)])
    rise = np.diff(np.concatenate([[0.0], e]))
    t = np.arange(len(e)) * hop / F.SR
    near = np.nonzero(np.abs(t - when) <= span)[0]
    return float(t[near[np.argmax(rise[near])]]) if len(near) else -1.0


# ---------------------------------------------------------------- the rows

def _load(name):
    with open(os.path.join(ROOT, "content", name + ".json"), encoding="utf-8") as f:
        return json.load(f)


def _gd_const(rel, name):
    """A constant out of the game's own script, so the page's stage moves on the game's beats."""
    with open(os.path.join(ROOT, rel), encoding="utf-8") as f:
        m = re.search(r"^const %s := ([0-9.]+)" % name, f.read(), re.M)
    assert m, "%s has no const %s" % (rel, name)
    return float(m.group(1))


def _plaque_font():
    with open(os.path.join(ROOT, "game", "ui", "plaque.gd"), encoding="utf-8") as f:
        body = re.search(r"^const FONT := \{\n(.*?)^\}", f.read(), re.M | re.S).group(1)
    return {m.group(1): re.findall(r'"([.#]{5})"', m.group(2)) for m in re.finditer(r'^\t"(.)": \[(.*?)\],?$', body, re.M)}


def brief(text, most=190):
    """The head of a piece's pitch, for a row: whole if it is short, else cut at a sentence's end."""
    text = " ".join(str(text).split())
    if len(text) <= most:
        return text
    cut = text[:most]
    stop = cut.rfind(". ")
    return cut[: stop + 1] if stop > 50 else cut.rsplit(" ", 1)[0] + "…"


def entry_line(face):
    """A component's entry in a line, for the page: its reach, its number, its strikes, its heat and the rest."""
    if face.get("kind") != "attack":
        bits = [str(face.get("status", face.get("kind", ""))).capitalize()]
    else:
        bits = [str(face.get("reach", "direct")).capitalize(), "%s%s" % (face.get("power", 0), " ×%d" % face["strikes"] if face.get("strikes", 1) > 1 else "")]
    if face.get("heat"):
        bits.append("%d Heat" % face["heat"])
    if face.get("ignores_armour"):
        bits.append("ignores armour")
    for kw in face.get("keywords", []) or []:
        bits.append(("%s %s" % (kw, face[kw]) if kw in face else kw).capitalize())
    if face.get("self_vent"):
        bits.append("cools %d" % face["self_vent"])
    if face.get("cooldown"):
        bits.append("cooldown %d" % face["cooldown"])
    return ", ".join(bits)


## The Frames' rows: id, group, the component it is (or None), the Frame that fires it on the stage, the
## sounds (takes), leaves, lands, the shot and the flare the screen draws, the shipped sound it stands beside,
## what is on the screen, and the homage.
FRAME_ROWS = [
    ("twin_autoguns", "Guns", "twin_autoguns", "cassowary", ["twin_autoguns"], 0.0, 0.07, "tracer", "ballistic", "w_twin",
     "Two strikes a spend, each its own flare, kick, tracer and number, 0.24 s apart; the sound is one strike, played twice.",
     "The old firm's pom-pom: a twin Bofors mount, two barrels a hair apart, breech and brass."),
    ("slugthrower", "Guns", "slugthrower", "badger", ["slugthrower"], 0.0, 0.14, "tracer", "ballistic", "w_barrel",
     "One flare and a long kick; the number rises as the slug arrives, and the piece sits out its cooldown.",
     "Mining plant turned on a monster: a launcher's choom and its hydraulic ram hauling the next slug up, the cooldown heard."),
    ("cyclic_cannon", "Guns", "cyclic_cannon", "buzzard", ["cyclic_cannon"], 0.0, 0.06, "tracer", "ballistic", "w_barrel",
     "Four strikes, four numbers, 0.24 s apart; each strike is one burst.",
     "The Buzzard is drawn on the A-10, so its cannon is that aircraft's: a rotary gun heard as a buzz, never as shots."),
    ("overclocked_railgun", "Guns", "overclocked_railgun", "giant_petrel", ["overclocked_railgun"], RAIL_LEAD, RAIL_LEAD + 0.03, "tracer", "arc", "w_barrel",
     "The die is spent and the machine holds for a third of a second while it charges; then the flare, the kick and an 8.",
     "Every anime railgun: the capacitor whine past its mark, a beat of nothing, the crack. The interlock is out, so the whine shakes."),
    ("laser_carbine", "Beams and plasma", "laser_carbine", "kite", ["laser_carbine"], 0.0, 0.06, "beam", "beam", "w_laser",
     "A red beam held on its Sprite and flickering (the trail's own seventy a second), then gone.",
     "\"Light, flat, warm\": a held note with the beam's own flicker in it, no falling pew."),
    ("thermal_ray", "Beams and plasma", "thermal_ray", "musk_ox", ["thermal_ray"], RAY_LEAD, RAY_LEAD + 0.1, "beam", "beam", "w_laser",
     "The hottest spend there is: a long beam flare, the beam held, 9 Heat on the gauge.",
     "The War of the Worlds heat ray, in the 1953 film's manner: a dynamo run up and a pulsing, wavering screech."),
    ("plasma_arquebus", "Beams and plasma", "plasma_arquebus", "nemesis", ["plasma_arquebus_1", "plasma_arquebus_2", "plasma_arquebus_3"], 0.14, 0.5, "plasma", "plasma", "w_plasma",
     "The green flare swells slowly (its bloom is the slowest of the flares), the bolt crosses, the number rises.",
     "A matchlock: the match, the bloom, the discharge, with a bell under it for the Arsenal's liturgy. Three takes, since no two shots are alike."),
    ("ankle_mortar", "Indirect", "ankle_mortar", "clydesdale", ["ankle_mortar"], 0.0, 0.85, "arc", "ballistic", "w_rack",
     "The shot arcs over the front rank and comes down on the back; the number rises with the crump.",
     "A light infantry mortar as every war film has it: the cork, the whistle down, the crump."),
    ("airburst_rocket", "Indirect", "airburst_rocket", "kite", ["airburst_rocket"], 0.0, 0.84, "arc", "missile", "w_rack",
     "The missile flare, the long arc, and a number on every Sprite under the burst.",
     "Anime missiles fly away from the camera before they burst: the motor receding, then the crack overhead and the fragments."),
    ("inertia_drill", "Indirect", "inertia_drill", "mole", ["inertia_drill"], 0.0, 0.9, "arc", "missile", "w_rack",
     "Fired from the Mole's bore, it travels unseen and comes up under its Sprite.",
     "Thunderbirds' Mole and every super-robot drill: the bit winding up, the whole sound going underground, the eruption."),
    ("chainsaw_claw", "Up close", "chainsaw_claw", "badger", ["chainsaw_claw"], CLAW_LEAD - 0.06, CLAW_LEAD + 0.03, "melee", "blade", "w_blade",
     "The Honey Badger lunges at its Sprite and back; the number rises as it arrives.",
     "A two-stroke saw on a mining arm: revs before the lunge, bogs in the cut, runs free after."),
    ("knuckles_of_fury", "Up close", "knuckles_of_fury", "nemesis", ["knuckles_of_fury"], FIST_LEAD - 0.06, FIST_LEAD + 0.03, "melee", "plasma", "w_blunt_plasma",
     "The Nemesis lunges; a 5, and its own heat falls by 3.",
     "The super-robot punch: the wind-up, the hit in a hall's own echo, and the heat it sheds hissing off."),
    ("beam_rifle", "The Macaque's offhand", None, "macaque", ["beam_rifle"], 0.0, 0.06, "beam", "beam", "",
     "After the weapon's hit, a second beam to the Sprite on the right and a 2.",
     "The Macaque is Ryan's Gundam homage, and a beam rifle has one sound: the falling cry of 1979."),
    ("beam_sword", "The Macaque's offhand", None, "macaque", ["beam_sword"], 0.11, 0.2, "melee", "beam", "",
     "After the weapon's hit, the Macaque cuts the same Sprite again for half.",
     "The beam sabre: a hum that bends up through the swing and spits where it cuts."),
    ("beam_shield", "The Macaque's offhand", None, "macaque", ["beam_shield"], 0.0, 0.03, "ring", "", "",
     "With the weapon's shot, the Macaque gains 2 Armoured.",
     "The later Gundams' beam shield: an emitter snapping a fan of light open."),
    ("sonic_needle", "The Echidna's needles", None, "echidna", ["sonic_needle_1", "sonic_needle_2", "sonic_needle_3"], 0.0, 0.05, "needle", "", "",
     "A blue needle stands in the Sprite and hums (the trail's own twenty-eight a second), rings spreading where it went in.",
     "A sonic weapon named for a hedgehog: each needle rings, and each one in the same Sprite rings a tone higher, so the third is heard coming."),
    ("sonic_bolt", "The Echidna's needles", None, "echidna", ["sonic_bolt"], 0.0, 0.03, "bolt", "", "",
     "The third needle: all three fire as one jagged bolt.",
     "The three notes at once, chopped as the bolt on the screen is jagged."),
    ("halo_projector", "Equipment", "halo_projector", "macaque", ["halo_projector"], 0.0, 0.42, "ring", "", "w_dish_coil",
     "No shot: a Barrier on a machine for the one blow that matters.",
     "Hard light as glass: struck, thrown, and locking shut round the machine."),
]

## A Frame struck, a Sprite struck: id, group, the sounds, the shipped sound beside it, the screen, the homage.
STRUCK_ROWS = [
    ("hull_hit", "A Frame struck", "Hull hit", ["hull_hit"], "hit_wainwright_sutler",
     "The machine flashes and shakes and its hull bar falls.", "Our metal, whatever struck it: a dent, plate, something shaken loose inside."),
    ("armour_block", "A Frame struck", "Armour block", ["armour_block"], "block_wainwright_sutler",
     "The blow is turned and nothing gets through.", "The ricochet off plate that every tank film has."),
    ("shield_hit", "A Frame struck", "Shield hit", ["shield_hit"], "shield_hit",
     "The shield bar falls and the hull does not.", "A field giving and springing back."),
    ("sprite_hit", "A Sprite struck", "A Sprite hit", ["sprite_hit"], "",
     "The Sprite flashes and shakes and the number rises. Today this moment has no sound of its own: the weapon's sound carries its own impact.",
     "The genre's hit: one noise voice dropping through its rates over a falling square."),
    ("sprite_hit_heavy", "A Sprite struck", "A heavy hit", ["sprite_hit_heavy"], "",
     "The same, for a hit of 6 or more (a line of this sample's own).", "The critical's double knock, with the echo on it."),
    ("sprite_defeated", "A Sprite struck", "A Sprite defeated", ["sprite_defeated"], "kill",
     "It flashes, dims, then fades and drops 16 px over 0.4 s.", "The genre's enemy death: it comes apart downwards as it fades."),
]

## The Sprites' rows: id, group, the foe and its move, the sounds (cast, then blows), lands, the screen, the homage.
SPRITE_ROWS = [
    ("stab", "Plain blows", "goblin", "stab", None, ["stab"], 0.09, "The Goblin lunges at a machine and back. No plaque: a plain blow never shows one.",
     "\"The genre's first fight, with a knife\": a swipe and a knock."),
    ("bite", "Plain blows", "wolf", "bite", None, ["bite"], 0.12, "The Dire Wolf lunges.", "A snarl on one pulse voice, the jaws, the crunch."),
    ("engulf", "Plain blows", "gel", "engulf", None, ["engulf"], 0.22, "The Gel lunges, and strips a point of shield (Ablate).",
     "Dragon Quest's slime and Final Fantasy's flan: it sags, springs and lands wet."),
    ("needles", "Plain blows", "needler", "needles", None, ["needles"], 0.26, "The Needler lunges. It has never been seen to move.",
     "The Cactuar's needles: ten ticks in a quarter of a second, each a hair higher, and the last one home."),
    ("hex_bolt", "Plain blows", "ghost", "hex_bolt", None, ["hex_bolt"], 0.32, "The Ghost lunges.", "A curse sliding down with a tritone under it, the way the genre's dark spells fall."),
    ("self_destruct", "Plain blows", "bomb", "self_destruct", None, ["self_destruct"], 0.55, "The Bomb lunges and is gone with its own blow.",
     "Final Fantasy's bomb, \"the one that swells and bursts\": the swell, then the console's own explosion."),
    ("howl", "Under the plaque", "wolf", "howl", None, ["howl"], 0.0, "The plaque reads HOWL for a second. Today a special plays no sound at all.",
     "A howl recorded onto the cartridge at 8 kHz, as the console's roars were, and the stat-up after it."),
    ("shield_wall", "Under the plaque", "goblin", "shield_wall", None, ["shield_wall"], 0.0, "The plaque reads SHIELD WALL; the Goblin and its neighbours gain Armoured.",
     "Two shields knocked together, then the Protect shimmer."),
    ("cure", "Under the plaque", "cleric", "cure", None, ["cure"], 0.0, "The plaque reads CURE; a Sprite heals.",
     "The white mage's Cure: a sampled chime running up two octaves over a soft chord."),
    ("stone", "Under the plaque", "cockatrice", "stone", None, ["stone"], 0.0, "The plaque reads STONE; the component a machine shows is Jammed.",
     "Petrify: a diminished run falling, then setting hard as the noise voice steps down."),
    ("reraise", "Under the plaque", "zombie_knight", "reraise", None, ["reraise"], 0.0, "The plaque reads RERAISE; the Sprite gains Undying.",
     "Raise: a harp run up out of the ground and a thin choir opening over it."),
    ("fire", "A named blow", "black_mage", "fire", "fire_cast", ["fire"], 0.1, "A boss's blow is named: FIRE on the plaque for a second, then the blow.",
     "Black magic's dark pulse under the plaque, then Fire: a whistle up and the noise voice burning."),
    ("chain_lightning", "A named blow", "goblin_shaman", "chain_lightning", "chain_cast", ["chain_lightning_1", "chain_lightning_2", "chain_lightning_3"], 0.08,
     "A blow at every machine: the plaque once, then a blow a machine, 0.45 s apart.",
     "Warcraft's shaman by way of the console: the air charging, then each jump of the chain lower and shorter than the last."),
    ("ultima", "A named blow", "ruby_colossus", "ultima", "ultima_cast", ["ultima", "ultima_wave", "ultima_wave"], 0.08,
     "The plaque, then every machine struck in turn.",
     "The ultimate spell: everything drawn in and cut dead, one bright note, and the field goes. The first machine takes the blast and the rest its shock."),
]

HEAVY_AT = 6   # a Sprite's heavy hit: a hit of this much or more (this sample's own line)


def rows_and_sequences():
    """The page's rows, each with the events its Play runs, and the sequences."""
    comps = {e["id"]: e for e in _load("components")["entries"]}
    chassis_doc = _load("chassis")
    chassis = {e["id"]: e for e in chassis_doc["entries"]}
    makers = chassis_doc["makers"]
    makers = makers if isinstance(makers, dict) else {m["id"]: m for m in makers}
    foes = {e["id"]: e for e in _load("foes")["entries"]}
    game = {
        "BLOW_AT": _gd_const("game/skirmish/skirmish_screen.gd", "BLOW_AT"),
        "STRIKE_GAP": _gd_const("game/skirmish/skirmish_screen.gd", "STRIKE_GAP"),
        "BEAT": _gd_const("game/skirmish/skirmish_screen.gd", "ENEMY_BEAT"),
        "ACT_LEAD": _gd_const("game/skirmish/skirmish_screen.gd", "ACT_LEAD"),
        "PLAQUE_HOLD": _gd_const("game/skirmish/skirmish_screen.gd", "PLAQUE_HOLD"),
        "STREAK": _gd_const("game/skirmish/shot_trail.gd", "STREAK"), "HOLD": _gd_const("game/skirmish/shot_trail.gd", "HOLD"),
        "FADE": _gd_const("game/skirmish/shot_trail.gd", "FADE"), "NEEDLE_STICK": _gd_const("game/skirmish/shot_trail.gd", "NEEDLE_STICK"),
        "RING": _gd_const("game/skirmish/shot_trail.gd", "RING"), "JAG": _gd_const("game/skirmish/shot_trail.gd", "JAG"),
    }
    lead = game["BEAT"] * game["ACT_LEAD"]
    rows = []
    by_id = {}

    def offhand(slot):
        for e in chassis["macaque"]["passive"]["effects"]:
            if e.get("id") == slot:
                return e
        return {}

    def spend(r, t0=0.0, frame=1, foe=1, kill=False, take=0, strikes=None):
        """One spend of a Frame's row: each strike its sound, its shot and its landing on a Sprite."""
        ev = []
        n = strikes if strikes is not None else r["strikes"]
        for k in range(n):
            t = t0 + k * game["STRIKE_GAP"]
            ev.append({"t": t, "play": r["sounds"][(take + k) % len(r["sounds"])] if len(r["sounds"]) > 1 and n > 1 else r["sounds"][take % len(r["sounds"])], "db": 0 if k == 0 else -3})
            ev.append({"t": t + r["leaves"], "fx": "fire", "frame": frame, "foe": foe, "shot": r["shot"], "flare": r["flare"], "dur": max(0.03, r["lands"] - r["leaves"])})
            if r["shot"] == "ring":
                continue
            last = kill and k == n - 1
            heavy = r["power"] >= HEAVY_AT
            ev.append({"t": t + r["lands"], "fx": "hit", "foe": foe, "n": r["power"], "heavy": heavy, "kill": last, "also": r["also"], "needle": r["shot"] == "needle"})
            ev.append({"t": t + r["lands"], "play": "sprite_hit_heavy" if heavy else "sprite_hit", "db": -2, "answer": True})
            if last:
                ev.append({"t": t + r["lands"], "play": "sprite_defeated", "db": 0, "answer": True})
        return ev

    def move(r, t0=0.0, foe=1, frames=(1,)):
        """One move of a Sprite's row: its foe lit, the plaque and the cast if it is named, each blow and its landing."""
        ev = [{"t": t0, "fx": "act", "foe": foe}]
        t = t0 + lead
        if r["plaque"]:
            ev.append({"t": t, "fx": "plaque", "text": r["title"], "hold": game["PLAQUE_HOLD"]})
            if r["cast"]:
                ev.append({"t": t, "play": r["cast"], "db": 0})
            if r["special"]:
                ev.append({"t": t, "play": r["sounds"][0], "db": 0})
                ev.append({"t": t + game["PLAQUE_HOLD"], "fx": "rest"})
                return ev
            t += game["PLAQUE_HOLD"]
        for k, target in enumerate(frames):
            ev.append({"t": t, "play": r["sounds"][min(k, len(r["sounds"]) - 1)], "db": 0})
            ev.append({"t": t, "fx": "lunge", "foe": foe, "frame": target})
            ev.append({"t": t + max(0.08, r["lands"]), "fx": "struck", "frame": target, "n": r["power"]})
            t += game["BEAT"]
        return ev

    def span(ev):
        return max(e["t"] for e in ev)

    for rid, group, comp, frame, sounds, leaves, lands, shot, flare, was, screen, homage in FRAME_ROWS:
        c = comps.get(comp) if comp else None
        if c:
            face = c["face"]
            title, owner = c["name"], makers[c["maker"]]["name"]
            entry = entry_line(face)
            words = brief(c.get("codex") or c.get("flavour") or (c.get("design") or {}).get("fantasy", ""))
            words_are = "codex" if c.get("codex") else "flavour" if c.get("flavour") else "pitch"
            power, strikes = int(face.get("power", 0)), int(face.get("strikes", 1))
        elif rid.startswith("beam_"):
            o = offhand(rid)
            title, owner = o["name"], "%s, %s" % (chassis["macaque"]["name"], chassis["macaque"]["passive"]["name"])
            entry, words, words_are = o["description"], "", ""
            power, strikes = 2, 1
        else:
            passive = chassis["echidna"]["passive"]
            title = "Sonic Needle" if rid == "sonic_needle" else "The third needle"
            owner = "%s, %s" % (chassis["echidna"]["name"], passive["name"])
            entry, words, words_are = passive["description"].replace("\n  ", " ").replace("\n", " "), "", ""
            power, strikes = 0, 1
        r = {"id": rid, "side": "frames", "group": group, "title": title, "owner": owner, "entry": entry, "words": words, "words_are": words_are,
             "screen": screen, "homage": homage, "sound": describe(sounds[0]), "sounds": sounds, "leaves": round(leaves, 3), "lands": round(lands, 3),
             "shot": shot, "flare": flare, "was": was, "power": power, "strikes": strikes, "also": [0, 2] if comp == "airburst_rocket" else [],
             "rotate": len(sounds) > 1 and comp is not None,
             "scene": {"frames": [None, frame, None], "foes": ["goblin", "gel", "wolf"] if shot != "arc" else ["goblin", "wolf", "goblin"], "domain": "meadow"}}
        rows.append(r)
        by_id[rid] = r
    for r in rows:
        if r["id"] == "beam_rifle":
            r["events"] = spend(by_id["laser_carbine"]) + [{"t": 0.3, "play": "beam_rifle", "db": 0},
                                                             {"t": 0.3, "fx": "fire", "frame": 1, "foe": 2, "shot": "beam", "flare": "beam", "dur": 0.06},
                                                             {"t": 0.36, "fx": "hit", "foe": 2, "n": 2, "heavy": False, "kill": False, "also": [], "needle": False},
                                                             {"t": 0.36, "play": "sprite_hit", "db": -2, "answer": True}]
        elif r["id"] == "beam_sword":
            r["events"] = spend(by_id["laser_carbine"]) + [{"t": 0.3, "play": "beam_sword", "db": 0},
                                                             {"t": 0.3 + r["leaves"], "fx": "fire", "frame": 1, "foe": 1, "shot": "melee", "flare": "beam", "dur": 0.09},
                                                             {"t": 0.3 + r["lands"], "fx": "hit", "foe": 1, "n": 2, "heavy": False, "kill": False, "also": [], "needle": False},
                                                             {"t": 0.3 + r["lands"], "play": "sprite_hit", "db": -2, "answer": True}]
        elif r["id"] == "beam_shield":
            r["events"] = [{"t": 0.0, "play": "beam_shield", "db": 0}, {"t": 0.0, "fx": "fire", "frame": 1, "foe": 1, "shot": "ring", "flare": "", "dur": 0.03}] + spend(by_id["laser_carbine"], t0=0.12)
        elif r["id"] == "sonic_needle":
            r["events"] = []
            for k in range(3):
                r["events"] += [{"t": 0.75 * k, "play": r["sounds"][k], "db": 0},
                                {"t": 0.75 * k, "fx": "fire", "frame": 1, "foe": 1, "shot": "needle", "flare": "", "dur": 0.05},
                                {"t": 0.75 * k + 0.05, "fx": "hit", "foe": 1, "n": 0, "heavy": False, "kill": False, "also": [], "needle": True}]
        elif r["id"] == "sonic_bolt":
            r["events"] = [{"t": 0.0, "play": "sonic_bolt", "db": 0}, {"t": 0.0, "fx": "fire", "frame": 1, "foe": 1, "shot": "bolt", "flare": "", "dur": 0.03},
                           {"t": 0.03, "fx": "hit", "foe": 1, "n": 3, "heavy": False, "kill": False, "also": [], "needle": False},
                           {"t": 0.03, "play": "sprite_hit", "db": -2, "answer": True}]
        else:
            r["events"] = spend(r)

    for rid, group, title, sounds, was, screen, homage in STRUCK_ROWS:
        ours = group == "A Frame struck"
        if ours:
            ev = [{"t": 0.0, "fx": "struck", "frame": 1, "n": 0 if rid == "armour_block" else 4, "how": {"hull_hit": "hull", "armour_block": "armour", "shield_hit": "shield"}[rid]}]
        else:
            ev = [{"t": 0.0, "fx": "hit", "foe": 1, "n": 8 if rid == "sprite_hit_heavy" else 3, "heavy": rid == "sprite_hit_heavy", "kill": rid == "sprite_defeated", "also": [], "needle": False},
                  {"t": 0.0, "play": rid, "db": 0}]
        r = {"id": rid, "side": "frames" if ours else "sprites", "group": group, "title": title, "owner": "", "entry": "", "words": "", "words_are": "",
             "screen": screen, "homage": homage, "sound": describe(sounds[0]), "sounds": sounds, "leaves": 0.0, "lands": 0.0, "was": was,
             "scene": {"frames": [None, "cassowary", None], "foes": ["goblin", "gel", "wolf"], "domain": "meadow"}, "events": ev}
        rows.append(r)
        by_id[rid] = r

    trio = {"meadow": ["goblin", "wolf", "gel"], "marsh": ["ghost", "zombie_knight", "lich"], "peak": ["bomb", "black_mage", "bomb"], "waste": ["needler", "cockatrice", "needler"]}
    for rid, group, foe, act, cast, sounds, lands, screen, homage in SPRITE_ROWS:
        f = foes[foe]
        a = next(x for x in f["actions"] if x["id"] == act)
        named = group != "Plain blows"
        special = group == "Under the plaque"
        every = "all" in (a.get("keywords") or [])
        line = (a.get("text") or "").replace("{value}", str(a.get("value", ""))).replace("\n", " ")
        if a["kind"] == "attack":
            marks = [k.replace("_", " ").capitalize() for k in (a.get("keywords") or []) if k != "all"]
            line = " ".join(x for x in ["A blow at every Frame for %d." % f.get("attack", 0) if every else "A blow for %d." % f.get("attack", 0),
                                        ", ".join(marks) + "." if marks else "", line] if x)
        mates = ([x for x in trio[f["faction"]] if x != foe] * 2)[:2]
        r = {"id": rid, "side": "sprites", "group": group, "title": a["name"], "owner": f["name"], "entry": line, "words": brief((f.get("design") or {}).get("fantasy", "")),
             "words_are": "pitch", "screen": screen, "homage": homage, "sound": describe(sounds[0]), "cast_sound": describe(cast) if cast else "",
             "sounds": sounds, "cast": cast or "", "leaves": 0.0, "lands": lands, "plaque": named, "special": special, "power": int(f.get("attack", 3)),
             "was": "" if special else Sound_family(f["faction"]),
             "scene": {"frames": ["macaque", "cassowary", "kite"], "foes": [mates[0], foe, mates[1]], "domain": f["faction"]}}
        r["events"] = move(r, frames=(0, 1, 2) if every else (1,))
        rows.append(r)
        by_id[rid] = r

    def chain(parts, gap=0.25):
        """Row timelines end to end."""
        ev, t = [], 0.0
        for make in parts:
            piece = make(t)
            ev += piece
            t = span(piece) + gap
        return ev

    sequences = [
        {"id": "spend", "title": "A spend, start to finish", "about": "The Cassowary spends Twin Autoguns on a Goblin: two strikes, and the second kills.",
         "scene": {"frames": ["kite", "cassowary", "badger"], "foes": ["goblin", "goblin", "wolf"], "domain": "meadow"},
         "events": spend(by_id["twin_autoguns"], kill=True)},
        {"id": "macaque", "title": "The Macaque's three offhands", "about": "Its Laser Carbine three times, the offhand rotating: Beam Rifle, Beam Sword, Beam Shield.",
         "scene": {"frames": [None, "macaque", None], "foes": ["goblin", "gel", "wolf"], "domain": "meadow"},
         "events": chain([lambda t: [dict(e, t=e["t"] + t) for e in by_id["beam_rifle"]["events"]],
                          lambda t: [dict(e, t=e["t"] + t) for e in by_id["beam_sword"]["events"]],
                          lambda t: [dict(e, t=e["t"] + t) for e in by_id["beam_shield"]["events"]]], gap=0.7)},
        {"id": "needles", "title": "Three needles and the bolt", "about": "The Echidna lays a Sonic Needle in the same Sprite three times; the third fires.",
         "scene": {"frames": [None, "echidna", None], "foes": ["needler", "cockatrice", "needler"], "domain": "waste"},
         "events": [dict(e) for e in by_id["sonic_needle"]["events"]] + [dict(e, t=e["t"] + 1.5 + 0.3) for e in by_id["sonic_bolt"]["events"]]},
        {"id": "their_turn", "title": "A Meadow turn", "about": "Stab, Shield Wall, Howl, Bite, Engulf: three plain blows and two plaques, on the game's own beat.",
         "scene": {"frames": ["macaque", "cassowary", "kite"], "foes": ["goblin", "wolf", "gel"], "domain": "meadow"},
         "events": chain([lambda t: move(by_id["stab"], t, foe=0, frames=(0,)), lambda t: move(by_id["shield_wall"], t, foe=0),
                          lambda t: move(by_id["howl"], t, foe=1), lambda t: move(by_id["bite"], t, foe=1, frames=(1,)),
                          lambda t: move(by_id["engulf"], t, foe=2, frames=(2,))], gap=game["BEAT"] - lead)},
        {"id": "exchange", "title": "An exchange in the Waste", "about": "Ours, then theirs: the Laser Carbine, the Overclocked Railgun and a kill; then Needles and Stone.",
         "scene": {"frames": ["kite", "giant_petrel", None], "foes": ["needler", "cockatrice", "needler"], "domain": "waste"},
         "events": chain([lambda t: spend(by_id["laser_carbine"], t, frame=0, foe=0), lambda t: spend(by_id["overclocked_railgun"], t + 0.5, frame=1, foe=0, kill=True),
                          lambda t: move(by_id["needles"], t + 0.6, foe=2, frames=(0,)), lambda t: move(by_id["stone"], t, foe=1)], gap=0.3)},
        {"id": "ultima", "title": "Ultima", "about": "The Ruby Colossus: the cast under the plaque, the blast, and its shock on the other two machines.",
         "scene": by_id["ultima"]["scene"], "events": [dict(e) for e in by_id["ultima"]["events"]]},
    ]
    for q in rows + sequences:
        q["events"].sort(key=lambda e: e["t"])
        for e in q["events"]:
            e["t"] = round(e["t"], 4)
    return rows, sequences, game


DOMAIN_FAMILY = {"marsh": "undead", "peak": "demonic", "waste": "eldritch", "meadow": "undead"}   # game/audio/sound.gd's own


def Sound_family(faction):
    """The shipped blow a Sprite of this domain makes today (Sound.family)."""
    return "foe_%s_hit" % DOMAIN_FAMILY.get(faction, "undead")


# ================================================================ the files

def write_wav(path, x):
    pcm = (np.clip(x, -1.0, 1.0) * 32767.0).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(F.SR)
        w.writeframes(pcm.tobytes())


def main(argv):
    check = "check" in argv
    only = [a for a in argv if a != "check"]
    names = [n for n in SOUNDS if not only or any(n == o or n.startswith(o + "_") for o in only)]
    rows, sequences, game = rows_and_sequences()
    where = {}
    for r in rows:
        for n in r["sounds"]:
            where[n] = (r["leaves"], r["lands"])
    if not check:
        os.makedirs(os.path.join(OUT, "snd"), exist_ok=True)
    sounds = {}
    print("%-20s %-8s %6s %7s %7s %7s %7s  %s" % ("sound", "kind", "secs", "level", "phone", "leaves", "lands", "front heard at"))
    for name in names:
        x = render(name)
        leaves, lands = where.get(name, (0.0, 0.0))
        heard = front_near(x, lands) if lands else 0.0
        print("%-20s %-8s %6.2f %7.1f %7.1f %7.2f %7.2f  %s" % (name, SOUNDS[name][2], len(x) / F.SR, F.loudness(x), F.loudness(PS.phone_model(x)),
                                                              leaves, lands, "%.3f" % heard if lands else ""))
        sounds[name] = {"secs": round(len(x) / F.SR, 3), "kind": SOUNDS[name][2], "says": describe(name)}
        if not check:
            write_wav(os.path.join(OUT, "snd", name + ".wav"), x)
    if check or only:
        return
    # The page: the game's own art for its stage, the shipped sounds it stands beside, the rows and the page.
    art = {"frames": set(), "foes": set()}
    was = set()
    for q in rows + sequences:
        for kind, folder, pattern in (("frames", "portraits", "%s.png"), ("foes", "foes", "%s_combat.png")):
            for one in q["scene"][kind]:
                if one and one not in art[kind]:
                    src = os.path.join(ROOT, "art", folder, pattern % one)
                    os.makedirs(os.path.join(OUT, "art", kind), exist_ok=True)
                    shutil.copyfile(src, os.path.join(OUT, "art", kind, one + ".png"))
                    art[kind].add(one)
    for r in rows:
        if r["was"] and r["was"] not in was:
            src = os.path.join(ROOT, "art", "audio", r["was"] + ".wav")
            os.makedirs(os.path.join(OUT, "was"), exist_ok=True)
            shutil.copyfile(src, os.path.join(OUT, "was", r["was"] + ".wav"))
            was.add(r["was"])
    manifest = {"rows": rows, "sequences": sequences, "game": game, "font": _plaque_font(), "sounds": sounds}   # what the page reads, no more
    with open(os.path.join(OUT, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, separators=(",", ":"))
    shutil.copyfile(os.path.join(HERE, "battle_page.html"), os.path.join(OUT, "index.html"))
    size = sum(os.path.getsize(os.path.join(d, n)) for d, _dirs, files in os.walk(OUT) for n in files)
    print("%d sounds, %d rows, %d sequences into %s (%.1f MB)" % (len(sounds), len(rows), len(sequences), os.path.relpath(OUT, ROOT), size / 1e6))


if __name__ == "__main__":
    main(sys.argv[1:])
