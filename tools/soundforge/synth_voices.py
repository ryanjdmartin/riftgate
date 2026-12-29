"""Synthetic voice sets for the music's sketches (Ryan, 29 December: "I want to explore using
instruments with more of a synth edge everywhere, as it matches the visuals and setting more than
faux-real instruments"; of The Far Bank, "written with instruments that reflected the original
esoteric Eldritch enemy, not the retro JRPG one").

The forge's real-ish voices model an instrument (a string's loop, a bow's vibrato, a room); these
model a machine that plays one. Four sets, each a kind of sound hardware the genre was written on,
and a bass for the human side:

  console   the sixteen-bit console's sampler: short looped samples, so a timbre that never moves
            but for its envelope, a vibrato that comes in late and dead regular, a dull top, and
            the chip's echo in place of a room. The set nearest the foes' own sprites.
  fm        the other sixteen-bit board, four operators: brass that blats, glassy keys, a bass
            with a knock on its front, noise for the snare. Dry.
  pulse     the eight-bit end: pulse waves at three widths, a stepped triangle for the bass, a
            chord played as a fast arpeggio on one channel, noise for the kit.
  synth     a modern synthesiser's orchestra: stacked saws for the strings, a filter opening on
            the brass, a plucked filter for the harp, a drum machine with a gated snare.

Each voice is registered with the forge under its set's prefix (`sc_`, `fm_`, `pw_`, `va_`) and a
set names what it puts in each orchestral seat (SETS). `synth_bass` is the human side's: a bass
synthesiser in the driven bass guitar's seat. numpy only, and no voice walks its samples in Python.

    import synth_voices   # registers every voice
"""
import math

import numpy as np

import forge as F

SR = F.SR
TAU = 2.0 * math.pi
E2 = F.E2


# ---------------------------------------------------------------- filters

def fast_len(n):
    """The least length of `n` or more with no factor over five: the forge's filters are one
    transform of the whole signal, and a length with a large prime in it takes many times longer."""
    best = 1 << max(n - 1, 1).bit_length()
    p5 = 1
    while p5 < best:
        p35 = p5
        while p35 < best:
            m = p35
            while m < n:
                m *= 2
            best = min(best, m)
            p35 *= 3
        p5 *= 5
    return best


def fast_filter(x, shape):
    """The forge's `_filter` on a signal padded to a fast length, the padding cut off after: the
    same filter, but for what a circular one wraps round the ends."""
    m = fast_len(len(x) + 64)
    return np.fft.irfft(np.fft.rfft(x, m) * shape(np.fft.rfftfreq(m, 1.0 / SR)), n=m)[:len(x)]


def lp(x, cutoff, order=2):
    return fast_filter(x, lambda f: 1.0 / np.sqrt(1.0 + (f / cutoff) ** (2 * order)))


def hp(x, cutoff, order=2):
    return fast_filter(x, lambda f: 1.0 / np.sqrt(1.0 + (np.maximum(cutoff, 1e-3) / np.maximum(f, 1e-3)) ** (2 * order)))


def bp(x, lo, hi, order=2):
    return lp(hp(x, lo, order), hi, order)


# ---------------------------------------------------------------- oscillators

def cents(c):
    return 2.0 ** (c / 1200.0)


def phase(f, n, vib_hz=0.0, vib_depth=0.0, vib_delay=0.0, vib_in=0.2, ph0=0.0):
    """A note's phase in cycles and its step a sample: steady, or with a vibrato that waits
    `vib_delay` seconds and comes in over `vib_in`, as a keyboard's does."""
    t = F.t_of(n)
    if vib_depth:
        ramp = np.clip((t - vib_delay) / max(vib_in, 1e-3), 0.0, 1.0)
        fr = f * (1.0 + vib_depth * ramp * np.sin(TAU * vib_hz * t))
        return ph0 + np.cumsum(fr) / SR, fr / SR
    return ph0 + f * t, np.full(n, f / SR)


def _blep(t, dt):
    """The band-limiting step at a wave's edge (polyBLEP), so an edge does not alias."""
    y = np.zeros_like(t)
    a = t < dt
    x = t[a] / dt[a]
    y[a] = x + x - x * x - 1.0
    b = t > 1.0 - dt
    x = (t[b] - 1.0) / dt[b]
    y[b] = x * x + x + x + 1.0
    return y


def saw(ph, dt):
    t = ph % 1.0
    return 2.0 * t - 1.0 - _blep(t, dt)


def pulse(ph, dt, duty=0.5):
    """A pulse wave, `duty` its high share of the cycle (a number or a path), its mean taken out."""
    t = ph % 1.0
    y = np.where(t < duty, 1.0, -1.0) + _blep(t, dt) - _blep((t + 1.0 - duty) % 1.0, dt)
    return y - (2.0 * duty - 1.0)


def tri(ph, steps=0):
    """A triangle; with `steps`, drawn on that many levels, as the eight-bit chip's is."""
    y = 4.0 * np.abs((ph % 1.0) - 0.5) - 1.0
    if steps:
        y = np.round((y + 1.0) * 0.5 * (steps - 1)) / (steps - 1) * 2.0 - 1.0
    return y


def stack(f, n, voices=5, spread=14.0, **vib):
    """Saws stacked a few cents apart, their phases fixed: a synthesiser's unison."""
    out = np.zeros(n)
    for k in range(voices):
        off = (k - (voices - 1) / 2.0) / max(1.0, (voices - 1) / 2.0)
        ph, dt = phase(f * cents(spread * off), n, ph0=(k * 0.381966) % 1.0, **vib)
        out += saw(ph, dt)
    return out / math.sqrt(voices)


def adsr(n, attack, decay, sustain, release):
    """Up over `attack`, down to `sustain` over `decay`, held, and let go over `release`; a note
    too short for them keeps their order."""
    T = n / float(SR)
    r = min(release, T * 0.4)
    a = min(attack, T * 0.3)
    d = min(decay, max(T - r - a, 1e-4))
    return np.interp(F.t_of(n), [0.0, a, a + d, max(T - r, a + d), T], [0.0, 1.0, sustain, sustain, 0.0])


def swept(x, env, lo, hi, res=0.0, stages=4):
    """A low-pass whose cutoff follows `env` (0 to 1) from `lo` to `hi`: fixed filters blended, so
    it costs a few transforms and no walk; `res` a peak at the cutoff."""
    cuts = lo * (hi / lo) ** np.linspace(0.0, 1.0, stages)
    pos = np.clip(env, 0.0, 1.0) * (stages - 1)
    out = np.zeros(len(x))
    for i, c in enumerate(cuts):
        w = np.clip(1.0 - np.abs(pos - i), 0.0, 1.0)
        if not w.any():
            continue
        y = lp(x, c)
        if res:
            y = y + bp(x, c * 0.8, c * 1.25) * res
        out += y * w
    return out


def held(x, hold):
    """Every `hold` samples held: a sample played at a lower rate with nothing smoothing it."""
    return np.repeat(x[::hold], hold)[:len(x)]


def echo(x, delay, feedback=0.4, mix=0.3, cut=3500.0):
    """A feedback delay round the whole loop, each pass through a low-pass: the console chip's echo.
    Circular, so the loop's seam holds."""
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    z = np.exp(-1j * TAU * f * delay) / np.sqrt(1.0 + (f / cut) ** 4)
    return np.fft.irfft(spec * (1.0 + mix * z / (1.0 - feedback * z)), n=len(x))


def _chord(note, semis, n, octave=1):
    return sum(note(E2 * 2.0 ** (s / 12.0) * 2 ** octave, n) for s in semis) / max(1, len(semis))


def _stutter(note):
    s = F.n_of(0.042)
    head = np.concatenate([note[:s] * g for g in (1.0, 0.8, 0.65, 0.5)])
    return np.concatenate([head, note[len(head):]]) if len(note) > len(head) else head


# ---------------------------------------------------------------- the console's sampler

def sc_string(f, dur, cut=3400.0, attack=0.06, depth=0.0045, level=0.8):
    """A string sample looped: two saws a few cents apart, one fixed tone, the vibrato late."""
    n = F.n_of(dur)
    x = np.zeros(n)
    for det, ph0 in ((-5.0, 0.0), (5.0, 0.37)):
        ph, dt = phase(f * cents(det), n, 5.6, depth, 0.22, 0.25, ph0)
        x += saw(ph, dt)
    return lp(x * 0.5, cut) * adsr(n, attack, 0.12, 0.85, 0.06) * level


def sc_brass(f, dur):
    """A brass sample: a bright blat on the front that settles, then the loop."""
    n = F.n_of(dur)
    t = F.t_of(n)
    ph, dt = phase(f, n, 5.2, 0.004, 0.25, 0.2)
    x = saw(ph, dt) * 0.7 + pulse(ph, dt, 0.3) * 0.3
    x = swept(x, 0.4 + 0.6 * np.exp(-t / 0.09), 900.0, 4200.0)
    return x * adsr(n, 0.025, 0.15, 0.8, 0.06) * 0.8


def sc_harp(f, dur):
    """A plucked sample: bright for a moment, then its loop dying."""
    n = F.n_of(dur)
    t = F.t_of(n)
    ph, dt = phase(f, n)
    x = swept(saw(ph, dt) * 0.6 + tri(ph) * 0.6, np.exp(-t / 0.1), 500.0, 6000.0)
    return x * F.env_ad(n, 0.002, max(dur * 0.5, 0.08), curve=3.0) * 0.9


def sc_bell(f, dur):
    """A tubular bell's sample: a few partials off the harmonic series, each dying at its own rate,
    played back at half the rate."""
    n = F.n_of(dur)
    t = F.t_of(n)
    x = np.zeros(n)
    for k, (ratio, amp) in enumerate(((1.0, 1.0), (2.76, 0.5), (5.4, 0.25), (8.93, 0.12))):
        if f * ratio < SR * 0.24:
            x += amp * np.sin(TAU * f * ratio * t) * np.exp(-t / (dur * 0.42 / (1.0 + 0.7 * k)))
    return held(x, 2) * F.env_ad(n, 0.002, dur * 0.6, curve=2.0) * 0.6


def _zone(f):
    """How far a sampled voice is played from its sample's own pitch: one sample an octave, so the
    vowel rises and falls with the note inside it."""
    return f / (220.0 * 2.0 ** round(math.log2(f / 220.0)))


def sc_choir(semis, n, gain=0.2, vowel="ah", octave=1):
    """A choir sample: two voices a note through the vowel's formants, which move with the pitch
    as a sample's do."""
    f1, f2, f3 = F.VOWELS[vowel]
    y = np.zeros(n)
    for i, s in enumerate(semis):
        f = E2 * 2.0 ** (s / 12.0) * 2 ** octave
        x = np.zeros(n)
        for det, ph0 in ((-6.0, 0.11 * i), (6.0, 0.53 + 0.07 * i)):
            ph, dt = phase(f * cents(det), n, 5.0, 0.004, 0.3, 0.4, ph0)
            x += saw(ph, dt)
        k = _zone(f)
        y += bp(x, f1 * k * 0.8, f1 * k * 1.25) + bp(x, f2 * k * 0.85, f2 * k * 1.18) * 0.5 + bp(x, f3 * k * 0.88, f3 * k * 1.14) * 0.22
    return y / max(1, len(semis)) * gain * 1.6


def sc_strings(semis, n, gain=0.15, octave=1):
    return _chord(lambda f, m: sc_string(f, m / float(SR), 2600.0, 0.12, 0.003, 1.0), semis, n, octave)[:n] * gain * 1.2


def sc_organ(semis, n, gain=0.15, octave=1):
    """A pipe organ's sample: the principal and the octaves over it, nothing moving."""
    t = F.t_of(n)
    x = np.zeros(n)
    for s in semis:
        f = E2 * 2.0 ** (s / 12.0) * 2 ** octave
        for k, a in ((0.5, 0.5), (1.0, 1.0), (2.0, 0.7), (3.0, 0.3), (4.0, 0.45), (6.0, 0.15), (8.0, 0.2)):
            x += a * np.sin(TAU * f * k * t)
    return lp(x / max(1, len(semis)), 5000.0) * gain * 0.5


def sc_hit(semis, dur):
    """The orchestra hit: the whole band on one sample, short, at a low rate and few bits."""
    n = F.n_of(dur)
    x = _chord(lambda f, m: sc_string(f, m / float(SR), 3000.0, 0.004, 0.0, 1.0), semis, n, 1)[:n]
    x = x + _chord(lambda f, m: sc_brass(f, m / float(SR)), semis, n, 2)[:n] * 0.6
    x = x * F.env_ad(n, 0.004, dur * 0.2) + F.at(np.zeros(n), F.burst(0.05, 300.0, 6000.0, decay=0.018) * 0.6, 0.0)[:n]
    x = x + F.at(np.zeros(n), F.thud(110.0, 42.0, 0.35, click=0.4, drive=2.5) * 0.6, 0.0)[:n]
    return lp(F.crush(x * 0.9, bits=7, hold=3), 7000.0)


def sc_kick(pitch=1.0):
    n = F.n_of(0.3)
    t = F.t_of(n)
    skin = np.sin(TAU * np.cumsum((48.0 + 110.0 * np.exp(-t / 0.028)) * pitch) / SR) * F.env_ad(n, 0.001, 0.1, curve=3.0)
    knock = np.sin(TAU * 180.0 * pitch * t) * F.env_ad(n, 0.0008, 0.03, curve=3.0) * 0.5
    click = F.at(np.zeros(n), bp(F.noise(F.n_of(0.006)), 1500.0, 5000.0) * F.env_ad(F.n_of(0.006), 0.0002, 0.002), 0.0)[:n]
    return lp(held(F.sat(skin + knock, 1.8) + click * 0.7, 3), 5000.0)


def sc_snare(pitch=1.0):
    n = F.n_of(0.3)
    t = F.t_of(n)
    tone = np.sin(TAU * 190.0 * pitch * t) * F.env_ad(n, 0.0005, 0.04) * 0.7
    wires = bp(F.noise(n), 300.0, 7000.0) * F.env_ad(n, 0.001, 0.07, curve=2.5)
    x = held(tone + wires, 2)
    wet = echo(np.concatenate([x, np.zeros(F.n_of(0.3))]), 0.045, 0.45, 0.5, 4000.0)
    wet = wet[:F.n_of(0.3)]
    return wet * np.interp(F.t_of(len(wet)), [0.0, 0.24, 0.3], [1.0, 1.0, 0.0])   # the echo cut off: the gate


def sc_hat(open_=False, pitch=1.0):
    n = F.n_of(0.35 if open_ else 0.06)
    x = held(hp(F.noise(n), 5000.0 * pitch), 3)   # the low rate folds the hiss into a ring
    return hp(x, 3000.0) * F.env_ad(n, 0.001, 0.1 if open_ else 0.014) * 0.4


def sc_timp(pitch=1.0):
    n = F.n_of(0.8)
    t = F.t_of(n)
    f = (62.0 + 14.0 * np.exp(-t / 0.05)) * pitch
    ph = np.cumsum(f) / SR
    x = (np.sin(TAU * ph) + 0.35 * np.sin(TAU * 1.5 * ph) + 0.2 * np.sin(TAU * 2.0 * ph)) * F.env_ad(n, 0.003, 0.3)
    x = x + F.at(np.zeros(n), lp(F.noise(F.n_of(0.03)), 1200.0) * F.env_ad(F.n_of(0.03), 0.0005, 0.008) * 0.6, 0.0)[:n]
    return lp(held(F.sat(x, 1.5), 2), 4000.0)


# ---------------------------------------------------------------- four operators

def _fm(ph, index, ratio=1.0, carrier=1.0):
    return np.sin(TAU * carrier * ph + index * np.sin(TAU * ratio * ph))


def fm_brass(f, dur):
    n = F.n_of(dur)
    t = F.t_of(n)
    idx = 3.2 * (1.0 - np.exp(-t / 0.05)) * (0.6 + 0.4 * np.exp(-t / 0.4))
    x = np.zeros(n)
    for det, ph0 in ((-3.0, 0.0), (3.0, 0.25)):
        ph, _ = phase(f * cents(det), n, 5.4, 0.004, 0.3, 0.2, ph0)
        x += _fm(ph, idx)
    return x * 0.5 * adsr(n, 0.02, 0.1, 0.85, 0.05) * 0.8


def fm_string(f, dur, attack=0.07, bright=1.0, depth=0.005):
    n = F.n_of(dur)
    x = np.zeros(n)
    for det, ph0 in ((-6.0, 0.0), (6.0, 0.41)):
        ph, _ = phase(f * cents(det), n, 5.6, depth, 0.2, 0.25, ph0)
        x += _fm(ph, 1.6 * bright) + 0.5 * _fm(ph, 1.2 * bright, 1.0, 2.0)
    return x / 3.0 * adsr(n, attack, 0.15, 0.85, 0.07) * 0.8


def fm_lead(f, dur):
    n = F.n_of(dur)
    t = F.t_of(n)
    x = np.zeros(n)
    for det, ph0 in ((-4.0, 0.0), (4.0, 0.3)):
        ph, _ = phase(f * cents(det), n, 5.8, 0.006, 0.18, 0.2, ph0)
        x += _fm(ph, 2.2 + 0.8 * np.exp(-t / 0.08)) + 0.25 * _fm(ph, 1.0, 2.0)
    return x / 2.5 * adsr(n, 0.012, 0.1, 0.85, 0.05) * 0.8


def fm_bass(f, dur):
    """The board's bass: the bend high on the front and falling, a knock, then a round held tone."""
    n = F.n_of(dur)
    t = F.t_of(n)
    ph, _ = phase(f, n)
    x = _fm(ph, 0.9 + 4.5 * np.exp(-t / 0.07)) + 0.5 * np.sin(TAU * ph)
    return lp(x, 5000.0) * adsr(n, 0.004, 0.25, 0.7, 0.03) * 0.6


def fm_pluck(f, dur):
    n = F.n_of(dur)
    t = F.t_of(n)
    ph, _ = phase(f, n)
    x = _fm(ph, 3.0 * np.exp(-t / 0.05), 3.0) + 0.4 * _fm(ph, 1.5 * np.exp(-t / 0.03), 1.0, 2.0)
    return x * F.env_ad(n, 0.002, max(dur * 0.5, 0.08), curve=3.0) * 0.6


def fm_voice(semis, n, gain=0.2, vowel="ah", octave=1):
    """A sung pad from operators: a carrier on the harmonic nearest each formant, bent by the note."""
    f1, f2, _f3 = F.VOWELS[vowel]
    y = np.zeros(n)
    for i, s in enumerate(semis):
        f = E2 * 2.0 ** (s / 12.0) * 2 ** octave
        for det, ph0 in ((-5.0, 0.13 * i), (5.0, 0.47)):
            ph, _ = phase(f * cents(det), n, 5.0, 0.004, 0.3, 0.4, ph0)
            y += 0.5 * np.sin(TAU * ph) + _fm(ph, 1.1, 1.0, max(1.0, round(f1 / f))) * 0.6 + _fm(ph, 0.9, 1.0, max(1.0, round(f2 / f))) * 0.35
    return y / max(1, len(semis)) * gain * 0.45


def fm_strings(semis, n, gain=0.15, octave=1):
    return _chord(lambda f, m: fm_string(f, m / float(SR), 0.12, 0.8, 0.003), semis, n, octave)[:n] * gain * 1.4


def fm_organ(semis, n, gain=0.15, octave=1):
    return sc_organ(semis, n, gain, octave)   # sines summed are an organ on either board


def fm_hit(semis, dur):
    n = F.n_of(dur)
    x = _chord(lambda f, m: fm_brass(f, m / float(SR)), semis, n, 1)[:n] + _chord(lambda f, m: fm_string(f, m / float(SR), 0.004), semis, n, 2)[:n] * 0.7
    x = x * F.env_ad(n, 0.004, dur * 0.22) + F.at(np.zeros(n), F.mix(fm_kick() * 0.7, held(F.burst(0.06, 400.0, 7000.0, decay=0.02), 4) * 0.5), 0.0)[:n]
    return x


def fm_kick(pitch=1.0):
    n = F.n_of(0.28)
    t = F.t_of(n)
    ph = np.cumsum((46.0 + 130.0 * np.exp(-t / 0.022)) * pitch) / SR
    return F.sat(_fm(ph, 2.5 * np.exp(-t / 0.012)) * F.env_ad(n, 0.0008, 0.09, curve=3.0), 1.6)


def fm_snare(pitch=1.0):
    n = F.n_of(0.2)
    t = F.t_of(n)
    ph = np.cumsum((175.0 + 60.0 * np.exp(-t / 0.02)) * pitch) / SR
    tone = _fm(ph, 2.0 * np.exp(-t / 0.03), 1.41) * F.env_ad(n, 0.0005, 0.05) * 0.7
    return tone + held(bp(F.noise(n), 400.0, 9000.0), 4) * F.env_ad(n, 0.0008, 0.065, curve=2.5) * 0.9   # the noise channel


def fm_hat(open_=False, pitch=1.0):
    n = F.n_of(0.3 if open_ else 0.05)
    t = F.t_of(n)
    x = np.sin(TAU * 5200.0 * pitch * t + 6.0 * np.sin(TAU * 7350.0 * pitch * t))
    return hp(x, 4000.0) * F.env_ad(n, 0.0008, 0.09 if open_ else 0.012) * 0.35


def fm_tom(pitch=1.0):
    n = F.n_of(0.7)
    t = F.t_of(n)
    ph = np.cumsum((64.0 + 30.0 * np.exp(-t / 0.06)) * pitch) / SR
    return F.sat(_fm(ph, 1.5 * np.exp(-t / 0.08), 1.5) * F.env_ad(n, 0.002, 0.28), 1.4)


# ---------------------------------------------------------------- pulse waves

def _levels(env, steps=16):
    """An envelope on the chip's sixteen volumes."""
    return np.round(env * (steps - 1)) / (steps - 1)


def pw_lead(f, dur, duty=0.25, depth=0.007):
    n = F.n_of(dur)
    ph, dt = phase(f, n, 6.0, depth, 0.16, 0.12)
    return pulse(ph, dt, duty) * _levels(adsr(n, 0.004, 0.12, 0.75, 0.03)) * 0.5


def pw_tri(f, dur):
    """The triangle channel: sixteen steps, one volume, on or off."""
    n = F.n_of(dur)
    ph, _ = phase(f, n)
    return tri(ph, 16) * adsr(n, 0.002, 0.01, 1.0, 0.004) * 0.8


def pw_bell(f, dur):
    n = F.n_of(dur)
    t = F.t_of(n)
    ph, dt = phase(f, n)
    x = pulse(ph, dt, 0.125) + 0.35 * pulse(2.0 * ph, 2.0 * dt, 0.25)
    return x * _levels(np.exp(-t / max(dur * 0.22, 0.05))) * adsr(n, 0.002, 0.01, 1.0, 0.01) * 0.4


def pw_pluck(f, dur):
    n = F.n_of(dur)
    t = F.t_of(n)
    ph, dt = phase(f, n)
    return pulse(ph, dt, 0.125) * _levels(np.exp(-t / max(dur * 0.3, 0.04))) * adsr(n, 0.002, 0.01, 1.0, 0.01) * 0.45


ARP_RATE = 45.0   # notes a second: three a frame-and-a-bit, the chord heard as a buzz with its notes in it


def pw_arp(semis, n, gain=0.2, octave=1, duty=0.5):
    """A chord on one channel: its notes in turn, far faster than a hand, up and round again."""
    order = np.floor(F.t_of(n) * ARP_RATE).astype(int) % len(semis)
    fr = E2 * 2.0 ** (np.asarray(semis, dtype=float)[order] / 12.0) * 2 ** octave
    return pulse(np.cumsum(fr) / SR, fr / SR, duty) * gain * 0.6


def pw_hit(semis, dur):
    n = F.n_of(dur)
    x = pw_arp(semis, n, 1.0, 1, 0.25) * _levels(F.env_ad(n, 0.002, dur * 0.2))
    return x + F.at(np.zeros(n), F.mix(pw_snare() * 0.9, pw_kick() * 0.9), 0.0)[:n]


def pw_kick(pitch=1.0):
    n = F.n_of(0.16)
    t = F.t_of(n)
    return tri(np.cumsum((42.0 + 200.0 * np.exp(-t / 0.025)) * pitch) / SR, 16) * F.env_ad(n, 0.0005, 0.07, curve=2.0)


def pw_noise(dur, hold, decay):
    n = F.n_of(dur)
    return held(np.sign(F.noise(n)), hold) * _levels(F.env_ad(n, 0.0005, decay, curve=2.5))


def pw_snare(pitch=1.0):
    return pw_noise(0.18, 6, 0.06) * 0.6


def pw_hat(open_=False, pitch=1.0):
    return pw_noise(0.2 if open_ else 0.04, 1, 0.07 if open_ else 0.012) * 0.3


def pw_tom(pitch=1.0):
    n = F.n_of(0.5)
    t = F.t_of(n)
    return tri(np.cumsum((58.0 + 70.0 * np.exp(-t / 0.09)) * pitch) / SR, 16) * F.env_ad(n, 0.001, 0.22)


# ---------------------------------------------------------------- a synthesiser's orchestra

def va_lead(f, dur):
    n = F.n_of(dur)
    t = F.t_of(n)
    x = stack(f, n, 3, 9.0, vib_hz=5.6, vib_depth=0.006, vib_delay=0.2, vib_in=0.25)
    x = swept(x, 0.75 + 0.25 * np.exp(-t / 0.15), 1200.0, 6000.0, res=0.25)
    return x * adsr(n, 0.015, 0.1, 0.85, 0.08) * 0.6


def va_brass(f, dur):
    """The filter opening over the front and easing back: a synthesiser's brass."""
    n = F.n_of(dur)
    t = F.t_of(n)
    x = stack(f, n, 2, 7.0, vib_hz=5.2, vib_depth=0.004, vib_delay=0.3, vib_in=0.25)
    env = np.minimum(t / 0.06, 1.0) * (0.55 + 0.45 * np.exp(-np.maximum(t - 0.06, 0.0) / 0.35))
    return swept(x, env, 500.0, 4500.0, res=0.3) * adsr(n, 0.03, 0.2, 0.85, 0.08) * 0.7


def va_bass(f, dur):
    n = F.n_of(dur)
    t = F.t_of(n)
    ph, dt = phase(f, n)
    x = saw(ph, dt) + pulse(ph * 0.5, dt * 0.5, 0.5) * 0.5
    x = swept(x, np.exp(-t / 0.12), 250.0, 2500.0, res=0.5) + np.sin(TAU * ph) * 0.6
    return F.sat(x, 1.5) * adsr(n, 0.004, 0.15, 0.8, 0.03) * 0.6


def va_string(f, dur, cut=2200.0):
    n = F.n_of(dur)
    x = stack(f, n, 5, 16.0, vib_hz=5.0, vib_depth=0.003, vib_delay=0.3, vib_in=0.4)
    return lp(x, cut) * adsr(n, 0.05, 0.2, 0.9, 0.08) * 0.6


def va_pluck(f, dur):
    n = F.n_of(dur)
    t = F.t_of(n)
    ph, dt = phase(f, n)
    x = swept(saw(ph, dt) + pulse(ph, dt, 0.35) * 0.6, np.exp(-t / 0.06), 400.0, 7000.0, res=0.4)
    return x * F.env_ad(n, 0.002, max(dur * 0.5, 0.08), curve=3.0) * 0.6


def va_pad(semis, n, gain=0.15, octave=1):
    """Stacked saws under a filter that breathes."""
    x = _chord(lambda f, m: stack(f, m, 5, 18.0), semis, n, octave)
    m = 0.5 + 0.35 * np.sin(TAU * 0.07 * F.t_of(n))
    return (lp(x, 700.0) * (1.0 - m) + lp(x, 3200.0) * m) * gain * 1.1


def va_vox(semis, n, gain=0.2, vowel="ah", octave=1):
    """The stack through a vowel's formants: a synthesiser's choir."""
    f1, f2, f3 = F.VOWELS[vowel]
    x = _chord(lambda f, m: stack(f, m, 5, 14.0, vib_hz=5.0, vib_depth=0.003, vib_delay=0.3, vib_in=0.4), semis, n, octave)
    return (bp(x, f1 * 0.8, f1 * 1.25) + bp(x, f2 * 0.85, f2 * 1.18) * 0.5 + bp(x, f3 * 0.88, f3 * 1.14) * 0.22) * gain * 1.8


def va_hit(semis, dur):
    n = F.n_of(dur)
    t = F.t_of(n)
    x = _chord(lambda f, m: stack(f, m, 5, 20.0), semis, n, 1) + _chord(lambda f, m: stack(f, m, 3, 12.0), semis, n, 2) * 0.6
    x = swept(x, np.exp(-t / (dur * 0.12)), 500.0, 6000.0, res=0.3) * F.env_ad(n, 0.004, dur * 0.25)
    return x + F.at(np.zeros(n), F.mix(va_kick() * 0.8, F.burst(0.06, 300.0, 7000.0, decay=0.02) * 0.5), 0.0)[:n]


def va_kick(pitch=1.0, decay=0.16, base=50.0, sweep=150.0, fall=0.035, knock=0.45):
    """The machine's kick: `decay` its skin's length (long under an orchestra, tight under a band),
    `base`, `sweep` and `fall` its pitch's drop, `knock` its 170 Hz thump."""
    n = F.n_of(max(0.2, decay * 2.5))
    t = F.t_of(n)
    skin = np.sin(TAU * np.cumsum((base + sweep * np.exp(-t / fall)) * pitch) / SR) * F.env_ad(n, 0.001, decay, curve=3.0)
    knock = np.sin(TAU * 170.0 * pitch * t) * F.env_ad(n, 0.0008, 0.03, curve=3.0) * knock
    click = F.at(np.zeros(n), bp(F.noise(F.n_of(0.004)), 2000.0, 8000.0) * F.env_ad(F.n_of(0.004), 0.0002, 0.0012), 0.0)[:n]
    return F.sat(skin + knock, 2.0) + click * 0.6


def va_snare(pitch=1.0):
    """A drum machine's snare in a big room shut off short: the gated snare."""
    n = F.n_of(0.2)
    t = F.t_of(n)
    tone = (np.sin(TAU * 185.0 * pitch * t) + 0.5 * np.sin(TAU * 330.0 * pitch * t)) * F.env_ad(n, 0.0005, 0.04) * 0.7
    x = tone + bp(F.noise(n), 1000.0, 9000.0) * F.env_ad(n, 0.0008, 0.06, curve=2.5)
    wet = F.room(np.concatenate([x, np.zeros(F.n_of(0.25))]), decay=0.5, mix=0.45, cut=6000.0)
    wet = wet[:F.n_of(0.3)]
    return wet * np.interp(F.t_of(len(wet)), [0.0, 0.26, 0.3], [1.0, 1.0, 0.0])


def va_hat(open_=False, pitch=1.0):
    n = F.n_of(0.3 if open_ else 0.05)
    t = F.t_of(n)
    x = sum(np.sign(np.sin(TAU * fr * pitch * t)) for fr in (2050.0, 3060.0, 3250.0, 4350.0, 5400.0, 8000.0))   # six squares: the machine's metal
    return hp(x, 7000.0) * F.env_ad(n, 0.0008, 0.09 if open_ else 0.012) * 0.12


def va_tom(pitch=1.0):
    n = F.n_of(0.7)
    t = F.t_of(n)
    return F.sat(np.sin(TAU * np.cumsum((62.0 + 45.0 * np.exp(-t / 0.07)) * pitch) / SR) * F.env_ad(n, 0.002, 0.3), 1.6)


# ---------------------------------------------------------------- the human side's bass

FIFTH = 2.0 ** (7.0 / 12.0)


def synth_bass(f, dur, fifth=False, share=0.7):
    """A bass synthesiser in the driven bass guitar's seat: two saws and a pulse under a filter that
    snaps shut after the front and stays ajar, the lows kept clean under a split and the rest driven,
    as the bass's own amp does; `fifth` plays the fifth over the root into the same drive, the two
    growling against each other as a power chord's strings do."""
    n = F.n_of(dur)
    t = F.t_of(n)
    x = np.zeros(n)
    for fr, g in ((f, 1.0), (f * FIFTH, share)) if fifth else ((f, 1.0),):
        for det, ph0 in ((-7.0, 0.0), (7.0, 0.31)):
            ph, dt = phase(fr * cents(det), n, ph0=ph0)
            x += saw(ph, dt) * 0.5 * g
        ph, dt = phase(fr, n, ph0=0.17)
        x += pulse(ph, dt, 0.4) * 0.45 * g
    x = swept(x, 0.3 + 0.7 * np.exp(-t / 0.14), 500.0, 3600.0, res=0.6)
    low = lp(x, 160.0)
    x = low + lp(np.tanh((x - low) * 3.5) * 0.6, 5200.0) + np.sin(TAU * f * t) * 0.5
    return x * adsr(n, 0.003, 0.22, 0.78, 0.03) * 0.5


def va_seq(f, dur):
    """A sequencer's saw in the palm-muted guitar's seat: a filter with a peak snapping shut on every
    note, driven."""
    n = F.n_of(dur)
    t = F.t_of(n)
    ph, dt = phase(f, n)
    x = swept(saw(ph, dt) + pulse(ph, dt, 0.45) * 0.5, np.exp(-t / 0.05), 300.0, 4500.0, res=0.8)
    return np.tanh(x * 2.0) * F.env_ad(n, 0.002, min(0.16, max(dur * 0.6, 0.05)), curve=3.0) * 0.6


def va_chord(semis, dur):
    """The stack struck on a chord and left to ring down, its filter closing: the ringing guitar's seat."""
    n = F.n_of(dur)
    t = F.t_of(n)
    x = _chord(lambda f, m: stack(f, m, 3, 12.0), semis, n, 1)
    return swept(x, np.exp(-t / max(dur * 0.35, 0.1)), 600.0, 5000.0, res=0.3) * F.env_ad(n, 0.004, dur * 0.7, curve=2.0) * 0.7


def crunch_chord(f, dur, drive=3.5, cutoff=800.0, fifth=False, share=0.7):
    """The forge's crunch synth, with a fifth over the root where its part is a power chord."""
    x = F.bass_note(f, dur, drive, cutoff)
    return x + F.bass_note(f * FIFTH, dur, drive, cutoff) * share if fifth else x


# ---------------------------------------------------------------- the register

def _note(fn):
    return lambda f, d, p: fn(f, d)


for _name, _fn in {"sc_violin": lambda f, d: sc_string(f, d), "sc_cello": lambda f, d: sc_string(f, d, 1500.0, 0.05, 0.004),
                   "sc_bass": lambda f, d: sc_string(f, d, 1000.0, 0.035, 0.003) + np.sin(TAU * f * F.t_of(F.n_of(d))) * adsr(F.n_of(d), 0.03, 0.1, 0.85, 0.06) * 0.3,
                   "sc_brass": sc_brass, "sc_harp": sc_harp, "sc_bell": sc_bell, "sc_bell_stutter": lambda f, d: _stutter(sc_bell(f, d)),
                   "fm_lead": fm_lead, "fm_cello": lambda f, d: fm_string(f, d, 0.05, 0.9, 0.004), "fm_bass": fm_bass, "fm_brass": fm_brass,
                   "fm_pluck": fm_pluck,
                   "pw_lead": pw_lead, "pw_square": lambda f, d: pw_lead(f, d, 0.5, 0.004), "pw_tri": pw_tri, "pw_bell": pw_bell,
                   "pw_bell_stutter": lambda f, d: _stutter(pw_bell(f, d)), "pw_pluck": pw_pluck,
                   "va_lead": va_lead, "va_cello": lambda f, d: va_string(f, d, 1500.0), "va_bass": va_bass, "va_brass": va_brass,
                   "va_pluck": va_pluck, "va_seq": va_seq}.items():
    F.NOTE_INST[_name] = _note(_fn)
F.NOTE_INST["synth_bass"] = lambda f, d, p: synth_bass(f, d, p.get("fifth", False))
F.NOTE_INST["crunch_chord"] = lambda f, d, p: crunch_chord(f, d, p.get("drive", 3.5), p.get("cutoff", 800.0), p.get("fifth", False))

for _name, _fn in {"sc_choir": sc_choir, "fm_voice": fm_voice, "va_vox": va_vox}.items():
    F.PAD_INST[_name] = (lambda fn: lambda c, n, p: fn(c, n, p.get("gain", 0.2), p.get("vowel", "ah")))(_fn)
for _name, _fn in {"sc_strings": sc_strings, "sc_organ": sc_organ, "fm_strings": fm_strings, "fm_organ": fm_organ, "pw_arp": pw_arp,
                   "va_pad": va_pad}.items():
    F.PAD_INST[_name] = (lambda fn: lambda c, n, p: fn(c, n, p.get("gain", 0.15)))(_fn)
F.STAB_INST.update(sc_hit=sc_hit, fm_hit=fm_hit, pw_hit=pw_hit, va_hit=va_hit, va_chord=va_chord)


def _kit(kick, snare, hat, low):
    """A set's drums by the seat each fills: built when asked, since a kit draws on the forge's
    random stream."""
    return lambda: {"kick": F.variants(kick), "snare": F.variants(snare), "hat": F.variants(lambda p: hat(False, p)),
                    "open": [hat(True)], "low": F.variants(low)}


# Each set: the voice in each of the orchestra's seats (the forge's instruments by their own names),
# its pads, its stabs, its drums, the voices its finale layer plays (an arpeggio, an organ, a bass),
# and what the whole mix goes through: `top` a low-pass, `echo` the chip's (delay, feedback, mix, cut),
# `air` the room (the groove's own, in place of the track's).
SETS = {
    "console": {"notes": {"violin": "sc_violin", "cello": "sc_cello", "contrabass": "sc_bass", "horn": "sc_brass", "harp": "sc_harp",
                          "bell": "sc_bell", "bell_stutter": "sc_bell_stutter"},
                "pads": {"choir": "sc_choir", "strings": "sc_strings"}, "stabs": {"hit": "sc_hit"},
                "kit": _kit(sc_kick, sc_snare, sc_hat, sc_timp), "arp": "sc_harp", "organ": "sc_organ", "bass": "sc_bass",
                "top": 11000.0, "echo": (0.16, 0.42, 0.3, 3500.0), "air": (0.1, 0.03)},
    "fm": {"notes": {"violin": "fm_lead", "cello": "fm_cello", "contrabass": "fm_bass", "horn": "fm_brass", "harp": "fm_pluck"},
           "pads": {"choir": "fm_voice", "strings": "fm_strings"}, "stabs": {"hit": "fm_hit"},
           "kit": _kit(fm_kick, fm_snare, fm_hat, fm_tom), "arp": "fm_pluck", "organ": "fm_organ", "bass": "fm_bass",
           "top": 14000.0, "echo": None, "air": (0.12, 0.05)},
    "pulse": {"notes": {"violin": "pw_lead", "cello": "pw_tri", "contrabass": "pw_tri", "horn": "pw_square", "harp": "pw_pluck",
                        "bell": "pw_bell", "bell_stutter": "pw_bell_stutter"},
              "pads": {"choir": "pw_arp", "strings": "pw_arp"}, "stabs": {"hit": "pw_hit"},
              "kit": _kit(pw_kick, pw_snare, pw_hat, pw_tom), "arp": "pw_pluck", "organ": "pw_arp", "bass": "pw_tri",
              "top": None, "echo": None, "air": (0.08, 0.02)},
    "synth": {"notes": {"violin": "va_lead", "cello": "va_cello", "contrabass": "va_bass", "horn": "va_brass", "harp": "va_pluck"},
              "pads": {"choir": "va_vox", "strings": "va_pad"}, "stabs": {"hit": "va_hit"},
              "kit": _kit(va_kick, va_snare, va_hat, va_tom), "arp": "va_pluck", "organ": "va_pad", "bass": "va_bass",
              "top": None, "echo": None, "air": None},
}
