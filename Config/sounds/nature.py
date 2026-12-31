"""What each break scene sounds like, over its tone: air, water, rain, crickets, a fire.

    python3 Config/sounds/nature.py [name ...]

Two rules keep these easy on the ears, and gentle.py checks them.
No hiss: air and water are low and rounded, and anything bright is a separate small sound with quiet round it.
No surprises: nothing calls, bangs or gusts. The loudest moment is only a little louder than the rest.

Everything is built on a circle, so the end runs into the beginning without a seam.
"""

import sys

import numpy as np
from kit import RATE, band, even, rms, save, seconds, swell, wrap_room
from scipy import signal

LOOP = 32.0


# ---------------------------------------------------------------- the pieces


def air(low, high, seed, length=LOOP):
    """Soft noise between two pitches, darker towards the top, that repeats exactly."""
    n = int(length * RATE)
    rng = np.random.default_rng(seed)
    f = np.fft.rfftfreq(n, 1 / RATE)
    f[0] = 1
    shape = f**-0.5 / np.sqrt((1 + (low / f) ** 8) * (1 + (f / high) ** 5))
    x = np.fft.irfft((rng.standard_normal(len(f)) + 1j * rng.standard_normal(len(f))) * shape, n)
    return x / rms(x)


def wide(low, high, seed, length=LOOP):
    """The same air at both ears, and a little of each ear's own."""
    both = air(low, high, seed, length)
    return np.stack([0.75 * both + 0.66 * air(low, high, seed + side, length) for side in (1, 2)], axis=1)


def place(out, x, at, pan=0.5, gain=1.0):
    """Adds a small sound at a moment, from 0 (left) to 1 (right). Past the end, it goes on at the beginning."""
    where = (int(at * RATE) + np.arange(len(x))) % len(out)
    out[where, 0] += x * gain * np.cos(pan * np.pi / 2)
    out[where, 1] += x * gain * np.sin(pan * np.pi / 2)


def space(x, length, wet, dark):
    return np.stack([wrap_room(x[:, side], length, 70 + side, dark, wet) for side in (0, 1)], axis=1)


def empty(length=LOOP):
    return np.zeros((int(length * RATE), 2))


def by_db(curve, depth):
    """0 to 1 as a gain: `depth` dB quieter at 0 than at 1."""
    return (10 ** (depth * (curve - 1) / 20))[:, None]


def plip(freq, rise, decay, rng, soft=0.002, wet=0.25):
    """A small bubble of water: a note that climbs as it fades, a little rough from the ripples round it."""
    t = seconds(decay * 8)
    pitch = freq * (1 + rise * (1 - np.exp(-t / decay)))
    ripples = 1 + wet * band(rng.standard_normal(len(t)), None, 700, 1) / 0.35
    return np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t / decay) * (1 - np.exp(-t / soft)) * ripples


# ---------------------------------------------------------------- air


def opening(x, cutoff, round_off=1.5, step=256):
    """Lets more of the top through as `cutoff` rises, which is what makes air sound like moving air."""
    twice, cutoff = np.concatenate([x, x]), np.concatenate([cutoff, cutoff])
    out, state = np.empty_like(twice), np.zeros(2)
    for i in range(0, len(twice), step):
        w = 2 * np.pi * cutoff[i] / RATE
        a, c = np.sin(w) / (2 * round_off), np.cos(w)
        out[i : i + step], state = signal.lfilter(np.array([(1 - c) / 2, 1 - c, (1 - c) / 2]) / (1 + a), [1, -2 * c / (1 + a), (1 - a) / (1 + a)], twice[i : i + step], zi=state)
    # The second time round, the filter has settled into the loop.
    return out[len(x) :]


def breeze(seed, low, high, depth, slowest=16, quickest=6):
    """Wind a long way off. When it lifts, its pitch climbs a little as well as its level."""
    lift = swell(LOOP, seed, slowest, quickest)
    x = wide(low * 0.8, high * 2.2, seed * 10)
    return np.stack([opening(x[:, side], 1.6 * low * (high / low) ** lift, 0.9) for side in (0, 1)], axis=1) * by_db(lift, depth)


def hills():
    return breeze(3, 270, 900, 6, 12, 5)


def snow():
    """Hardly wind at all: the hush of a snowfall."""
    return breeze(8, 320, 720, 4, 32, 10)


def petals():
    """The breeze that moves the chimes."""
    return breeze(13, 330, 1_000, 5)


def breath():
    """In for four seconds, out for six, twice."""
    length = 20.0
    t = seconds(length) % 10
    level = np.where(t < 4, np.sin(np.pi / 2 * t / 4) ** 2, np.cos(np.pi / 2 * (t - 4) / 6) ** 2)
    return wide(280, 620, 41, length) * by_db(level, 10) + 0.7 * wide(600, 1_300, 46, length) * by_db(level, 17)


# ---------------------------------------------------------------- water


def sunset():
    """Slow waves on sand, heard from up the beach: each one swells, turns over and draws back."""
    t = seconds(LOOP)
    wave, back = np.zeros_like(t), np.zeros_like(t)
    for start, size in ((0.0, 1.0), (8.6, 0.8), (16.2, 0.95), (24.5, 0.75)):
        for shift, curve in ((0.0, wave), (1.3, back)):
            u = (t - start - shift) % LOOP
            curve += size * np.where(u < 3.4, np.sin(np.pi / 2 * u / 3.4) ** 2, np.cos(np.pi / 2 * np.clip((u - 3.4) / 5.2, 0, 1)) ** 2)
    wave, back = np.clip(wave, 0, 1), np.clip(back, 0, 1)
    return wide(170, 420, 211) * by_db(wave, 7) + 0.8 * wide(400, 1_100, 216) * by_db(wave, 13) + 0.35 * wide(900, 2_000, 221) * by_db(back, 18)


def rain():
    """Rain on a pond and on leaves: drops you can hear one by one, over many too far off to tell apart."""
    n = int(LOOP * RATE)
    rng = np.random.default_rng(302)
    near, far = empty(), empty()
    for _ in range(int(LOOP * 14)):
        note = 800 * 2.3 ** rng.random()
        place(near, drip(note, rng), rng.uniform(0, LOOP), rng.uniform(0.08, 0.92), rng.uniform(0.25, 0.6))
    for side in (0, 1):
        for _ in range(40):
            hits = np.zeros(n)
            hits[rng.integers(0, n, int(LOOP * 9))] = rng.uniform(0.5, 1, int(LOOP * 9))
            far[:, side] += np.fft.irfft(np.fft.rfft(hits) * np.fft.rfft(drip(700 * 2.3 ** rng.random(), rng), n), n)
    near, far = space(near, 0.6, 0.15, 2_000), space(far, 0.8, 0.3, 1_500)
    x = 0.6 * near / rms(near) + far / rms(far)
    return np.stack([opening(x[:, side], np.full(n, 1_950.0), 0.7) for side in (0, 1)], axis=1) + 0.7 * wide(300, 1_000, 311)


def drip(note, rng):
    """A raindrop: more of a pat than a note."""
    t = seconds(0.04)
    pat = band(rng.standard_normal(len(t)), note * 0.6, note * 1.3, 2) * np.exp(-t / rng.uniform(0.002, 0.005)) * (1 - np.exp(-t / 0.0008))
    ring = plip(note, rng.uniform(0.1, 0.4), 0.005, rng, 0.001)[: len(t)]
    pat[: len(ring)] += 0.35 * ring * np.abs(pat).max()
    return pat / np.abs(pat).max()


def deep():
    """Under water: a slow, low swell, and now and then a few bubbles going up."""
    rng = np.random.default_rng(6)
    out = empty()
    for start, length, pan, size, count in ((2.0, 3.4, 0.35, 0.9, 22), (9.5, 2.6, 0.7, 0.6, 15), (16.0, 3.6, 0.45, 0.8, 24), (23.5, 2.8, 0.6, 0.6, 16)):
        for at in start + length * rng.beta(2, 2, count):
            note = 230 * 4 ** rng.random()
            where = np.clip(pan + rng.uniform(-0.15, 0.15), 0, 1)
            place(out, plip(note, rng.uniform(0.35, 0.8), rng.uniform(0.012, 0.024) * (400 / note) ** 0.3, rng, 0.004, 0.45), at, where, size * rng.uniform(0.45, 0.8))
            # The smaller ones it leaves behind.
            for _ in range(int(rng.integers(2, 6))):
                place(out, plip(rng.uniform(900, 2_200), rng.uniform(0.3, 0.7), 0.007, rng, 0.002, 0.45), at + 0.03 + rng.exponential(0.12), where, size * 0.14)
    out = space(out, 1.0, 0.25, 1_500)
    slow = 0.5 - 0.5 * np.cos(2 * np.pi * seconds(LOOP) / 8)
    return 0.35 * out / rms(out) + wide(170, 620, 401) * by_db(slow, 4)


def pond():
    """Water hardly moving. The drops themselves are cues, played as they land."""
    lap = swell(LOOP, 41, 8, 3)
    return wide(280, 800, 501) * by_db(lap, 5)


# ---------------------------------------------------------------- the night


def chirp(freq, pulses, rng, gap, length):
    """A cricket's few quick pulses, each with a soft start and end."""
    t = seconds(pulses * gap)
    u = (t % gap) / length
    beat = np.where(u < 1, np.sin(np.pi * np.clip(u, 0, 1)) ** 2, 0) * (0.6 + 0.4 * t / t[-1])
    # Each pulse slides down a little, and no wing is perfectly smooth.
    pitch = freq * (1.012 - 0.03 * np.clip(u, 0, 1)) * (1 + 0.004 * np.sin(2 * np.pi * 30 * t))
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    rough = 1 + 0.5 * band(rng.standard_normal(len(t)), None, 400, 1) / 0.13 * 0.3
    return (np.sin(phase) + 0.15 * np.sin(2 * phase)) * beat * rough


def crickets(out, freq, every, pan, gain, pulses, rng, gap=0.045, length=0.018):
    """One cricket, keeping its own time, a whole number of calls to a loop."""
    calls = round(LOOP / every)
    late = rng.uniform(0, every)
    for k in range(calls):
        place(out, chirp(freq * rng.uniform(0.995, 1.005), pulses, rng, gap, length), late + (k + rng.uniform(-0.04, 0.04)) * LOOP / calls, pan, gain * rng.uniform(0.8, 1))


def fireflies():
    """A warm meadow at night, with a few unhurried crickets."""
    rng = np.random.default_rng(21)
    near, far = empty(), empty()
    for freq, every, pan, gain in ((4_350, 0.52, 0.2, 1.0), (4_620, 0.6, 0.8, 0.85), (4_480, 0.56, 0.55, 0.7)):
        crickets(near, freq, every, pan, gain, 3, rng)
    for freq, every, pan in ((4_250, 0.55, 0.05), (4_540, 0.64, 0.95), (4_400, 0.6, 0.4)):
        crickets(far, freq, every, pan, 0.3, 4, rng)
    song = near + space(far, 0.8, 0.2, 4_000)
    return 0.8 * wide(200, 600, 61) * by_db(swell(LOOP, 62, 16, 6), 4) + 0.3 * song / rms(song)


def night():
    """Later, and further off: still air, and one slow cricket somewhere."""
    rng = np.random.default_rng(31)
    far = empty()
    crickets(far, 4_300, 1.1, 0.3, 1.0, 5, rng, 0.011, 0.005)
    crickets(far, 4_520, 1.35, 0.75, 0.6, 5, rng, 0.011, 0.005)
    far = space(far, 0.8, 0.15, 4_000)
    return 0.8 * wide(180, 480, 71) * by_db(swell(LOOP, 72, 16, 8), 4) + 0.2 * far / rms(far)


def crackle(rng, size):
    """One dry tick of burning wood. Bigger ones are lower and a little longer."""
    decay = 0.0009 + 0.0035 * size
    t = seconds(0.04)
    snap = band(rng.standard_normal(len(t)), 1_000 - 500 * size, 3_400 - 1_500 * size, 1) * np.exp(-t / decay) * (1 - np.exp(-t / 0.0004))
    return snap / np.abs(snap).max()


def embers():
    """A small fire burning down: a low flutter, and crackles with quiet between them."""
    rng = np.random.default_rng(22)
    ticks = empty()
    at = 0.0
    while at < LOOP:
        at += 0.05 + rng.exponential(0.14)
        pan, burst = rng.uniform(0.25, 0.75), at
        for _ in range(int(rng.integers(2, 10))):
            size = min(rng.exponential(0.2), 0.6)
            place(ticks, crackle(rng, size), burst, pan, 0.1 + 0.4 * size)
            burst += 0.004 + rng.exponential(0.022)
    ticks = space(ticks, 0.3, 0.06, 3_000)
    ticks /= rms(ticks)
    # Two at once are never louder than one.
    ticks = 7 * np.tanh(ticks / 7)
    flutter = by_db(swell(LOOP, 23, 0.9, 0.2), 4) * by_db(swell(LOOP, 24, 10, 4), 3)
    return 0.42 * wide(220, 800, 25) * flutter + 0.38 * ticks


# ---------------------------------------------------------------- making them

# The level of each, and how much its swells are evened out, from 0 to 1.
SOUNDS = {
    "hills": (hills, -36, 0),
    "snow": (snow, -39, 0),
    "petals": (petals, -39, 0),
    "breath": (breath, -36, 0),
    "sunset": (sunset, -35, 0),
    "rain": (rain, -40.5, 0),
    "deep": (deep, -36, 0.4),
    "pond": (pond, -39, 0),
    "fireflies": (fireflies, -38, 0),
    "night": (night, -39, 0),
    "embers": (embers, -41, 0),
}


def main(names):
    for name in names or SOUNDS:
        make, level, evening = SOUNDS[name]
        save(name, even(make(), evening), level=level, peak=0.16, rate="72000", loop=True)


if __name__ == "__main__":
    main(sys.argv[1:])
