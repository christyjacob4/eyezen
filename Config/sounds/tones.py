"""Soft tones, water drops, glass, wind chimes and a bowl for the break screens.

    python3 Config/sounds/tones.py                    # makes all of them
    python3 Config/sounds/tones.py drop-1 bell        # or just the ones named

The three tones share the key of A, so any of them sits under any scene's effect.
Everything that loops is built from things that repeat in exactly 40 seconds
(every pitch is a multiple of 1/40 Hz) and the reverb wraps round, so there's no seam.
"""

import sys

import numpy as np
from kit import RATE, band, even, loudness, noise, save, seconds, stereo, wrap_room
from scipy import signal

LOOP = 40.0
GRID = 1 / LOOP


def on_grid(freq):
    """Nearest pitch that completes whole cycles in one loop."""
    return round(freq / GRID) * GRID


def ring_env(t, cycles, phase, power=1.6):
    """A fade in and out that goes round `cycles` times in a loop."""
    return (0.5 + 0.5 * np.sin(2 * np.pi * cycles * t / LOOP + phase)) ** power


# ---------------------------------------------------------------- the three tones


def voice(t, freq, partials, detune, cycles, phase, power=1.6):
    """One soft voice: a few partials, two slightly detuned copies, fading in and out by itself."""
    out = np.zeros_like(t)
    for k, amp in enumerate(partials, 1):
        for d, side in ((0, 0.5), (detune, 0.5)):
            f = on_grid(freq * k * (1 + d))
            out += amp * side * np.sin(2 * np.pi * f * t + 1.7 * k + phase)
    return out * ring_env(t, cycles, phase, power)


def tone(freqs, partials, seed, tail, dark, breath_gain=0.0, breath_centre=800):
    t = seconds(LOOP)
    rng = np.random.default_rng(seed)
    left = np.zeros_like(t)
    right = np.zeros_like(t)
    for i, f in enumerate(freqs):
        v = voice(
            t,
            f,
            partials,
            rng.uniform(0.0015, 0.004),
            cycles=[1, 2, 1, 3, 2, 1][i % 6],
            phase=rng.uniform(0, 2 * np.pi),
        )
        # lows stay near the middle, higher voices lean out to one side
        lean = np.clip(np.log2(f / 110) / 5, 0, 0.8) * (1 if i % 2 else -1)
        left += v * (1 - lean) / 2
        right += v * (1 + lean) / 2
    if breath_gain:
        for side, target in enumerate((left, right)):
            air = np.zeros_like(t)
            for j in range(3):
                n = band(noise(LOOP, seed * 10 + side * 3 + j), breath_centre * (0.7 + 0.4 * j), breath_centre * (1.1 + 0.5 * j), 2)
                # make it loop: the slow swells are whole cycles
                air += n * ring_env(t, [1, 2, 3][j], rng.uniform(0, 6.28), 1.5)
            target += breath_gain * air / (np.std(air) + 1e-9) * np.std(target)
    swell_env = 1 + 0.28 * np.sin(2 * np.pi * 4 * t / LOOP - 1.0)  # every 10 seconds
    left, right = left * swell_env, right * swell_env
    left = wrap_room(left, tail, seed + 1, dark, 0.65)
    right = wrap_room(right, tail, seed + 2, dark, 0.65)
    return stereo(left, right)


def tone_warm():
    """Low and round, like a far-off bowed bowl."""
    return tone([110, 164.81, 220, 277.18, 329.63, 110, 246.94], [1, 0.45, 0.25, 0.1], 11, 5.0, 2_200)


def tone_air():
    """Higher and lighter, with a little breath, for sky, snow and petals."""
    return tone([440, 659.26, 554.37, 880, 493.88, 329.63], [1, 0.2, 0.02], 21, 6.0, 2_600, 0.0, 900)


def tone_night():
    """The lowest and stillest."""
    return tone([55, 82.41, 110, 164.81, 123.47, 110], [1, 0.5, 0.2, 0.08], 31, 6.5, 1_300)


def centred(x, below=240):
    """Keeps the lows the same on both sides. Wide lows cancel out on a single speaker."""
    # Started two seconds early on the loop's own end, so the join stays perfect.
    early = np.concatenate([x[-2 * RATE :], x])
    low = np.stack([band(early[:, 0], None, below), band(early[:, 1], None, below)], axis=1)[2 * RATE :]
    return x - low + low.mean(axis=1, keepdims=True)


# ---------------------------------------------------------------- water drops


def bubble(freq, rise, decay, length=0.5):
    """An air bubble rings as a sine whose pitch rises while it fades."""
    t = seconds(length)
    pitch = freq * (1 + rise * (1 - np.exp(-t / (decay * 0.9))))
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    attack = 1 - np.exp(-t / 0.0025)
    wet = 1 + K["fuzz"] * band(noise(length, int(freq * 10) % 9973), None, 700, 1) / 0.35
    return (np.sin(phase) * np.exp(-t / decay) * attack + 0.12 * np.sin(2 * phase) * np.exp(-t / (decay * 0.5)) * attack) * wet


K = dict(decay=1.0, body=0.12, tick=0.15, echo=0.7, wet=0.12, ripple=0.15, fuzz=0.25)


def drop(seed, size, answers):
    """One drop into a deep still pond heard close up. `size` is the main bubble's note in Hz."""
    rng = np.random.default_rng(seed)
    length = 1.9
    out = np.zeros(int(length * RATE))

    def put(x, at, gain):
        i = int(at * RATE)
        out[i : i + len(x)] += x[: len(out) - i] * gain

    decay = (0.014 + 0.026 * (1100 - size) / 750) * K['decay']  # bigger bubbles ring longer
    put(bubble(size, rng.uniform(0.3, 0.75), decay), 0.004, 1.0)
    # the splash of the entry: a soft low body and a brief wet tick
    t = seconds(0.2)
    body = band(noise(0.2, seed + 1), 60, 500, 2) * np.exp(-t / 0.018) * (1 - np.exp(-t / 0.002))
    put(body / np.abs(body).max(), 0.0, K['body'])
    tick = band(noise(0.06, seed + 2), 1_200, 4_800, 2) * np.exp(-seconds(0.06) / 0.006)
    put(tick / np.abs(tick).max(), 0.0, K['tick'])
    # a hollow thump under the bubble
    thump = np.sin(2 * np.pi * size * 0.28 * seconds(0.25)) * np.exp(-seconds(0.25) / 0.05)
    put(thump, 0.004, 0.0)
    for k, (gap, ratio, level) in enumerate(answers):
        f = min(size * ratio, 1_700)
        put(bubble(f, rng.uniform(0.4, 0.8), decay * 0.6, 0.35), 0.004 + gap, level)
    # tiny bubbles and ripples left behind, fewer and fainter as the water settles
    for _ in range(int(rng.integers(8, 16))):
        at = 0.03 + rng.exponential(0.16)
        f = rng.uniform(1_100, 3_200) * (1 + 0.5 * (880 - size) / 880) * (0.6 + 0.4 * (size / 880) ** -0.5)
        put(bubble(min(f, 3_600), rng.uniform(0.3, 0.9), rng.uniform(0.004, 0.011), 0.08), at, K["ripple"] * rng.uniform(0.3, 1) * np.exp(-at / 0.35))
    # a pond or cave: a few discrete echoes and a dark wet tail
    dry = out.copy()
    for delay, g in ((0.19, 0.26 * K['echo']), (0.37, 0.17 * K['echo']), (0.61, 0.1 * K['echo'])):
        d = band(np.roll(dry, int(delay * RATE)), 150, 2_600, 1)
        d[: int(delay * RATE)] = 0
        out += g * d
    t = seconds(1.6)
    tail = band(noise(1.6, seed + 3), 100, 2_400, 2) * np.exp(-t * 4.2) * np.minimum(1, t / 0.03)
    tail /= np.sqrt(np.sum(tail**2))
    wet = signal.fftconvolve(out, tail)[: len(out)]
    out = out * 0.8 + wet * K['wet']
    # a little width: the echoes lean a different way from the drop
    t2 = seconds(1.2)
    tail2 = band(noise(1.2, seed + 4), 100, 2_400, 2) * np.exp(-t2 * 5) * np.minimum(1, t2 / 0.03)
    tail2 /= np.sqrt(np.sum(tail2**2))
    wet2 = signal.fftconvolve(out, tail2)[: len(out)]
    left = out
    right = out * 0.82 + wet2 * 0.32
    st = stereo(left, right)
    fade = np.minimum(1, (len(st) - np.arange(len(st))) / (0.3 * RATE))
    st *= fade[:, None] ** 2
    return st


DROPS = {
    1: (1_020, [(0.075, 1.38, 0.35)]),
    2: (760, [(0.11, 1.26, 0.3), (0.2, 1.7, 0.16)]),
    3: (540, [(0.14, 1.5, 0.28), (0.23, 1.19, 0.14)]),
    4: (880, [(0.09, 1.33, 0.3), (0.16, 1.88, 0.14), (0.22, 1.5, 0.08)]),
    5: (420, [(0.18, 1.5, 0.25)]),
    6: (660, [(0.12, 1.2, 0.32), (0.19, 1.6, 0.2)]),
}


# ---------------------------------------------------------------- the northern lights


def aurora():
    """Glassy, slow, sparse: a wet finger on a wine glass, far above."""
    t = seconds(LOOP)
    rng = np.random.default_rng(77)
    notes = [659.26, 880, 554.37, 739.99, 880, 659.26, 987.77, 880, 554.37]
    starts = [1.0, 5.5, 10.5, 16.0, 20.5, 25.0, 29.5, 33.5, 37.0]
    left = np.zeros_like(t)
    right = np.zeros_like(t)
    for f, s in zip(notes, starts):
        # distance from this note's start, going round the loop
        d = (t - s) % LOOP
        rise = 3.0 + rng.uniform(0, 1.5)
        env = np.where(d < rise, np.sin(0.5 * np.pi * d / rise) ** 2, np.exp(-(d - rise) / rng.uniform(3.5, 5.0)))
        v = np.zeros_like(t)
        # a glass sings its fundamental, a second mode and a faint third, each slightly doubled
        for ratio, amp in ((1, 1.0), (2.32, 0.05)):
            for det in (0, 0.0035):
                freq = on_grid(f * ratio * (1 + det))
                v += amp * np.sin(2 * np.pi * freq * t + rng.uniform(0, 6.28)) * 0.5 * env
        pan = rng.uniform(0.3, 0.7)
        left += v * (1 - pan)
        right += v * pan
    left = wrap_room(left, 6.0, 91, 2_400, 0.6)
    right = wrap_room(right, 6.0, 92, 2_400, 0.6)
    return stereo(left, right)


# ---------------------------------------------------------------- wind chime and bowl


def struck(freq, ratios, amps, decays, length, rng, detune=0.0):
    t = seconds(length)
    out = np.zeros_like(t)
    for r, a, dt in zip(ratios, amps, decays):
        for sign in (1, -1) if detune else (0,):
            f = freq * r + sign * detune * r
            out += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / dt) * (0.5 if detune else 1)
    return out


NOTES = [659.26, 739.99, 880.0, 987.77, 1108.73]


def chime(index):
    """One note of a small metal wind chime, touched rather than struck."""
    rng = np.random.default_rng(index)
    freq = NOTES[index - 1]
    length = 4.2
    # a hollow metal tube: modes at 1, 2.76, 5.40 of the first
    metal = struck(freq, [1, 2.76, 5.4], [1, 0.3, 0.08], [1.3, 0.6, 0.3], length, rng, detune=0.6)
    t = seconds(length)
    x = metal * (1 - np.exp(-t / 0.012))
    # its neighbours jostled by the same breeze: two more tubes, fainter and a moment later
    others = [n for n in NOTES if n != freq]
    for gap, gain in ((0.05, 0.28), (0.13, 0.16)):
        f2 = float(rng.choice(others))
        side = struck(f2, [1, 2.76, 5.4], [1, 0.3, 0.08], [1.0, 0.5, 0.25], length, rng, detune=0.6)
        k = int(gap * RATE)
        x[k:] += gain * side[:-k] * (1 - np.exp(-t[:-k] / 0.012))
    x = band(x, 200, 4_000, 2)
    x = wrap_free(x, 1.8, index + 5, 4_500)
    fade = np.minimum(1, (len(x) - np.arange(len(x))) / (0.5 * RATE)) ** 2
    st = stereo(x * (1.0 - 0.18 * (index % 3 - 1)), x * (1.0 + 0.18 * (index % 3 - 1)))
    return st * fade[:, None]


def wrap_free(x, length, seed, dark, wet=0.3):
    t = seconds(length)
    tail = band(noise(length, seed), 200, dark, 2) * np.exp(-t * 5.5 / length) * np.minimum(1, t / 0.02)
    tail /= np.sqrt(np.sum(tail**2))
    return x * (1 - wet) + signal.fftconvolve(x, tail)[: len(x)] * wet


def bell():
    """The end of the break: one warm singing bowl struck with a soft mallet."""
    rng = np.random.default_rng(5)
    length = 6.4
    t = seconds(length)
    f = 215.0
    ratios = [1, 2.71, 5.19, 8.2]
    amps = [0.8, 1, 0.55, 0.1]
    decays = [5.0, 3.6, 2.2, 1.2]
    x = np.zeros_like(t)
    for r, a, d in zip(ratios, amps, decays):
        for det, side in ((0, 1), (2.4 * r**0.5, 1.0)):
            x += a * side * np.sin(2 * np.pi * (f * r + det) * t + rng.uniform(0, 6.28)) * np.exp(-t / d)
    # a soft mallet: a gentle attack and a dull thud
    x *= np.sin(0.5 * np.pi * np.minimum(1, t / 0.3)) ** 2
    x += np.sin(2 * np.pi * 95 * t) * np.exp(-t / 0.05) * 0.18 * (1 - np.exp(-t / 0.01))
    # a slow shimmer as the beating pairs drift
    x *= 1 + 0.08 * np.sin(2 * np.pi * 1.1 * t) * np.exp(-t / 3)
    x = band(x, 60, 6_000, 2)
    x = wrap_free(x, 2.4, 9, 3_500, 0.3)
    fade = np.minimum(1, (len(x) - np.arange(len(x))) / (0.8 * RATE)) ** 2
    right = np.roll(x, int(0.0006 * RATE))
    return stereo(x, right) * fade[:, None]


# ---------------------------------------------------------------- making them


def peaked(name, x, peak):
    x = x - x.mean(axis=0)
    x = x * peak / np.abs(x).max()
    save(name, x, level=loudness(x), peak=peak + 0.01)


def sounds():
    out = {
        "tone-warm": lambda: save("tone-warm", even(centred(tone_warm()), 0.6, 4), level=-34, peak=0.14, rate="72000", loop=True),
        "tone-air": lambda: save("tone-air", even(centred(tone_air()), 0.8, 4), level=-36.5, peak=0.14, rate="72000", loop=True),
        "tone-night": lambda: save("tone-night", even(centred(tone_night()), 0.8, 3), level=-34, peak=0.14, rate="72000", loop=True),
        "aurora": lambda: save("aurora", even(aurora(), 0.7, 3), level=-38, peak=0.14, rate="72000", loop=True),
        "bell": lambda: peaked("bell", bell(), 0.24),
    }
    for i, (size, answers) in DROPS.items():
        out[f"drop-{i}"] = lambda i=i, size=size, answers=answers: peaked(f"drop-{i}", drop(i * 7, size, answers), 0.2)
    for i in range(1, 6):
        out[f"chime-{i}"] = lambda i=i: peaked(f"chime-{i}", chime(i), 0.11)
    return out


def main(names):
    table = sounds()
    for name in names or table:
        table[name]()


if __name__ == "__main__":
    main(sys.argv[1:])
