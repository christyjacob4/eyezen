"""What the break sounds are made with. Everything is synthesised here, so there's nothing to license.

    python3 Config/sounds/tones.py           # the tones, drops, chimes and bell
    python3 Config/sounds/nature.py [name]   # what each scene sounds like, or just one of them
    python3 Config/sounds/gentle.py          # checks that none of them could hurt with headphones on

`save` writes eyezen/Resources/Sounds/<name>.m4a for the app and a copy for the website.
"""

import subprocess
import tempfile
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile

RATE = 44_100
REPO = Path(__file__).resolve().parents[2]
FOLDERS = [REPO / "eyezen/Resources/Sounds", REPO / "website/public/sounds"]
# Compressing spoils the very ends of a file, which would click where a loop joins. So a loop is a whole number of
# seconds, saved with this much of itself again at each end. Only the middle is played round, and its last moments
# fade into the copy before its start, so it runs on exactly.
SPARE = 0.25


def seconds(length):
    return np.arange(int(length * RATE)) / RATE


def noise(length, seed):
    return np.random.default_rng(seed).standard_normal(int(length * RATE))


def band(x, low, high, order=2):
    """Keeps what's between two pitches. None leaves that side open."""
    if low is None:
        sos = signal.butter(order, high, "lowpass", fs=RATE, output="sos")
    elif high is None:
        sos = signal.butter(order, low, "highpass", fs=RATE, output="sos")
    else:
        sos = signal.butter(order, [low, high], "bandpass", fs=RATE, output="sos")
    return signal.sosfilt(sos, x)


def swell(length, seed, slowest, quickest):
    """A slow random curve from 0 to 1 that ends where it began, for gusts and waves."""
    rng = np.random.default_rng(seed)
    t = seconds(length)
    curve = np.zeros_like(t)
    for turns in range(max(1, round(length / slowest)), max(2, round(length / quickest)) + 1):
        curve += rng.uniform(0.4, 1) / turns**0.6 * np.sin(2 * np.pi * turns * t / length + rng.uniform(0, 2 * np.pi))
    return (curve - curve.min()) / (np.ptp(curve) or 1)


def wrap_room(x, length, seed, dark, wet):
    """A soft space round a sound, whose end runs into the beginning, so loops stay seamless."""
    n = len(x)
    t = seconds(length)
    tail = band(noise(length, seed) * np.exp(-t * 6.9 / length), 90, dark)
    tail *= np.minimum(1, t / 0.08)
    tail /= np.sqrt(np.sum(tail**2))
    return x * (1 - wet) + np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(tail, n), n) * wet


def rms(x):
    return np.sqrt(np.mean(np.square(x)))


def even(x, amount, window=1.5):
    """Brings a loop's loud and quiet stretches closer together. 0 leaves it alone, 1 makes it level."""
    if not amount:
        return x
    n = int(window * RATE)
    shape = np.zeros(len(x))
    shape[:n] = np.hanning(n) / np.hanning(n).sum()
    power = np.fft.irfft(np.fft.rfft((x**2).mean(axis=1)) * np.fft.rfft(np.roll(shape, -n // 2)), len(x))
    return x * (np.maximum(power, power.max() * 1e-4) ** (-amount / 2))[:, None]


def middle(x):
    """What goes round of a saved loop, as the app and the website play it."""
    start, n, blend = int(SPARE * RATE), len(x) // RATE * RATE, int(0.05 * RATE)
    out = x[start : start + n].copy()
    fade = (np.arange(blend) / blend)[:, None]
    out[-blend:] = out[-blend:] * (1 - fade) + x[start - blend : start] * fade
    return out


def stereo(left, right):
    return np.stack([left, right], axis=1)


def loudness(x):
    """RMS in decibels, below full scale."""
    return 20 * np.log10(rms(x) + 1e-9)


def save(name, x, level=-30.0, peak=0.5, rate="96000", loop=False):
    """Brings a sound to a quiet, even level, keeps its peaks soft, and writes it."""
    x = np.asarray(x, dtype=np.float64)
    x = x - x.mean(axis=0)
    x = x * 10 ** ((level - loudness(x)) / 20)
    top = np.abs(x).max()
    if top > peak:
        x = np.tanh(x / peak) * peak if top < peak * 2 else x * peak / top
    if loop:
        assert len(x) % RATE == 0, "a loop is a whole number of seconds"
        spare = int(SPARE * RATE)
        x = np.concatenate([x[-spare:], x, x[:spare]])
    with tempfile.TemporaryDirectory() as folder:
        wav = Path(folder) / f"{name}.wav"
        wavfile.write(wav, RATE, (x * 32767).astype(np.int16))
        for out in FOLDERS:
            out.mkdir(parents=True, exist_ok=True)
            subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", rate, wav, out / f"{name}.m4a"], check=True)
    size = (FOLDERS[0] / f"{name}.m4a").stat().st_size
    print(f"{name:12} {len(x) / RATE:5.1f}s  {loudness(x):6.1f} dB  peak {np.abs(x).max():.2f}  {size // 1024} KB")


def picture(name, x, path):
    """A spectrogram and the loudness over time, to look at a sound that can't be heard here."""
    import matplotlib

    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    mono = x if x.ndim == 1 else x.mean(axis=1)
    figure, (top, low) = plt.subplots(2, 1, figsize=(12, 7), sharex=True, height_ratios=[3, 1])
    f, t, s = signal.spectrogram(mono, RATE, nperseg=2048, noverlap=1536)
    top.pcolormesh(t, f, 10 * np.log10(s + 1e-14), vmin=-130, vmax=-50)
    top.set_yscale("symlog", linthresh=200)
    top.set_ylim(40, 16_000)
    top.set_title(name)
    window = int(0.05 * RATE)
    level = np.sqrt(np.convolve(mono**2, np.ones(window) / window, "same"))
    low.plot(np.arange(len(level)) / RATE, 20 * np.log10(level + 1e-6))
    low.set_ylim(-70, 0)
    figure.savefig(path, dpi=80)
    plt.close(figure)
