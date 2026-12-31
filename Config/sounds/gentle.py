"""Whether the break sounds are gentle enough for headphones at full volume. Reads the finished files, plays nothing.

    python3 Config/sounds/gentle.py [name ...]

Levels are in dB below full scale. Players sold in the EU are limited to about 100 dB(A) for sound
that averages -10 dB. On one of those, a whole scene at -31 dB stays under about 80 dB(A) with everything
turned all the way up, which the WHO puts at 40 hours a week. Eyezen starts out 3 dB below that.
"""

import subprocess
import sys
import tempfile
import warnings
from pathlib import Path

import numpy as np
from kit import FOLDERS, RATE, band, middle
from scipy import signal
from scipy.io import wavfile

warnings.filterwarnings("ignore", category=wavfile.WavFileWarning)

#        average  peak   loudest moment  sudden rise  hiss   hiss in the quiet parts
LIMITS = {
    "tone": (-33, 0.14, 5, 5, -58, -60),
    "wind": (-35, 0.12, 5, 5, -54, -58),
    "water": (-34, 0.16, 5, 6, -50, -56),
    # Crickets are notes, not hiss, and there is nearly always one calling, so the last limit is only for how loud they are.
    "life": (-35, 0.16, 5, 7, -44, -52),
    "fire": (-35, 0.18, 6, 11, -46, -62),
}
KINDS = {
    "tone-warm": "tone", "tone-air": "tone", "tone-night": "tone", "aurora": "tone",
    "hills": "wind", "snow": "wind", "petals": "wind", "breath": "wind",
    "sunset": "water", "rain": "water", "deep": "water", "pond": "water",
    "fireflies": "life", "night": "life",
    "embers": "fire",
}  # fmt: skip
#             peak, share of the energy above 3 kHz, seconds the start takes
SHOTS = {"drop": (0.22, 0.06, 0.0), "chime": (0.12, 0.2, 0.004), "bell": (0.25, 0.05, 0.02)}

# What's heard together: a tone, a loop, and the loudest of the small sounds.
SCENES = {
    "pond": ("tone-warm", "drop"), "sunset": ("tone-warm", None), "rain": ("tone-warm", None), "breath": ("tone-warm", None),
    "hills": ("tone-air", None), "snow": ("tone-air", None), "petals": ("tone-air", "chime"), "aurora": ("tone-air", None),
    "deep": ("tone-night", None), "embers": ("tone-night", None), "fireflies": ("tone-night", None), "night": ("tone-night", None),
}  # fmt: skip
TOGETHER, TOGETHER_PEAK = -31, 0.4


def read(name):
    with tempfile.TemporaryDirectory() as folder:
        wav = Path(folder) / "x.wav"
        subprocess.run(["afconvert", "-f", "WAVE", "-d", f"LEI16@{RATE}", FOLDERS[0] / f"{name}.m4a", wav], check=True)
        x = wavfile.read(wav)[1] / 32768
    x = x if x.ndim == 2 else np.stack([x, x], axis=1)
    return middle(x) if name in KINDS else x


def db(x):
    return 20 * np.log10(np.maximum(x, 1e-7))


def levels(x, window):
    """The level of the louder ear, a window at a time, four steps to a window."""
    n = int(window * RATE)
    power = signal.oaconvolve(x**2, np.full((n, 1), 1 / n), "valid", axes=0).max(axis=1)
    return db(np.sqrt(np.maximum(power[:: n // 4], 0)))


def loop(name, x):
    average, peak, loudest, sudden, hiss, quiet = LIMITS[KINDS[name]]
    steps = np.abs(np.diff(np.concatenate([x[-RATE:], x[:RATE]]), axis=0)).max(axis=1)
    click = steps[RATE - 4 : RATE + 4].max() / np.percentile(steps, 99.9)
    # Twice round, so the join counts too.
    x = np.concatenate([x, x[: 3 * RATE]])
    high = np.stack([band(x[:, 0], 2_500, None), band(x[:, 1], 2_500, None)], axis=1)
    now, short = levels(x, 0.4), levels(x, 0.05)
    # Each twentieth of a second against the second before it.
    step = 4 * 20
    before = np.array([short[max(0, i - step) : i].mean() if i > step // 2 else short[i] for i in range(len(short))])
    overall = db(np.sqrt((x**2).mean()))
    return [
        ("average", overall, average + 0.6),
        ("peak", np.abs(x).max(), peak),
        ("loudest moment, over the average", now.max() - overall, loudest),
        ("most sudden rise", (short - before)[np.where(short > overall - 12)].max(initial=0), sudden),
        ("hiss", db(np.sqrt((high**2).mean())), hiss),
        ("hiss in the quiet parts", np.percentile(levels(high, 0.1), 10), quiet),
        ("step at the join, against the usual", click, 1.2),
    ]


def shot(name, x):
    peak, bright, start = SHOTS[name.rsplit("-", 1)[0]]
    high = np.stack([band(x[:, 0], 3_000, None), band(x[:, 1], 3_000, None)], axis=1)
    envelope = np.abs(signal.hilbert(x.mean(axis=1)))
    return [
        ("peak", np.abs(x).max(), peak),
        ("share above 3 kHz", (high**2).sum() / (x**2).sum(), bright),
        ("starts faster than allowed by, seconds", start - np.argmax(envelope > envelope.max() * 0.7) / RATE, 0),
        ("ends at", np.abs(x[-200:]).max(), 0.002),
    ]


def together(name):
    """A whole scene: its average, and the highest it could ever reach if every peak met."""
    tone, cue = SCENES[name]
    parts = [read(tone), read(name)]
    average = db(np.sqrt(sum((x**2).mean() for x in parts)))
    return average, sum(np.abs(x).max() for x in parts) + (SHOTS[cue][0] if cue else 0)


def main(names):
    everything = not names
    names = names or sorted(p.stem for p in FOLDERS[0].glob("*.m4a"))
    bad = 0
    for name in names:
        rows = loop(name, read(name)) if name in KINDS else shot(name, read(name))
        wrong = [f"{label} {value:.3g} (at most {limit:.3g})" for label, value, limit in rows if value > limit]
        bad += bool(wrong)
        print(f"{name:12} {'gentle ' if not wrong else 'TOO MUCH'}  " + ("; ".join(wrong) or ", ".join(f"{label} {value:.3g}" for label, value, _ in rows)))
    for name in SCENES if everything else ():
        average, peak = together(name)
        fine = average <= TOGETHER and peak <= TOGETHER_PEAK
        bad += not fine
        print(f"{name + ' in all':18} {'gentle ' if fine else 'TOO MUCH'}  average {average:.1f}, never above {peak:.2f}")
    print("all gentle" if not bad else f"{bad} to fix")
    return bad


if __name__ == "__main__":
    sys.exit(1 if main(sys.argv[1:]) else 0)
