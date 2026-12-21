#!/usr/bin/env python3
"""Weather sounds for the data pack: rain_loop, wind_loop, thunder (16-bit mono WAV, 22.05 kHz).
Run: python3 tools/weather_sounds.py <pack>/sounds"""
import os, sys, wave
import numpy as np
from scipy.signal import lfilter

SR = 22050
OUT = sys.argv[1]
rng = np.random.default_rng(11)

def write(name, x):
    x = np.clip(x, -1, 1)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((x * 32000).astype(np.int16).tobytes())

def lp(x, a): return lfilter([a], [1, a - 1], x)
def hp(x, a): return x - lp(x, a)
def norm(x, p): return x / (np.abs(x).max() + 1e-9) * p
def loopify(x, sec=1.0):
    n = int(SR * sec); f = np.linspace(0, 1, n)
    x[:n] = x[:n] * f + x[-n:] * (1 - f)
    return x[:-n]

# rain: hiss of countless drops (band-limited noise) plus individual nearby patters
dur = 9.0; n = int(SR * dur); t = np.arange(n) / SR
hiss = hp(lp(rng.standard_normal(n), 0.35), 0.04) * (0.85 + 0.15 * np.sin(2 * np.pi * t / dur * 3))
drops = np.zeros(n)
for _ in range(1400):
    at = rng.integers(0, n - 400); ln = rng.integers(60, 300)
    tt = np.arange(ln) / SR
    drops[at:at + ln] += rng.uniform(0.2, 1.0) * np.sin(2 * np.pi * rng.uniform(1800, 5200) * tt) * np.exp(-tt / 0.004)
rumble = lp(rng.standard_normal(n), 0.006) * 6
write("rain_loop", norm(loopify(hiss + drops * 0.35 + rumble), 0.55))

# wind: low roar with slow gusts and a whistling band
dur = 10.0; n = int(SR * dur); t = np.arange(n) / SR
gust = 0.55 + 0.45 * np.sin(2 * np.pi * t / dur * 2 + 0.6) * np.sin(2 * np.pi * t / dur * 3)
roar = lp(rng.standard_normal(n), 0.012) * 10 * gust
whistle = lp(hp(rng.standard_normal(n), 0.25), 0.3) * gust ** 2 * 0.25
write("wind_loop", norm(loopify(roar + whistle), 0.6))

# thunder: sharp crack then a long rolling rumble
dur = 6.0; n = int(SR * dur); t = np.arange(n) / SR
crack = rng.standard_normal(n) * np.exp(-t / 0.05) * (t < 0.4)
roll = lp(rng.standard_normal(n), 0.004) * 30 * (np.minimum(t / 0.3, 1) * np.exp(-t / 1.8)) * (0.7 + 0.3 * np.sin(2 * np.pi * 1.3 * t))
write("thunder", norm(lp(crack, 0.3) * 0.6 + roll, 0.95))
print("weather sounds written")

# EMP: electric snap, descending whine and crackle
dur = 1.6; n = int(SR * dur); t = np.arange(n) / SR
snap = rng.standard_normal(n) * np.exp(-t / 0.03)
whine = np.sin(2 * np.pi * (2400 * np.exp(-t * 2.2) + 120) * t) * np.exp(-t / 0.6) * 0.6
crackle = (rng.random(n) < 0.02) * rng.standard_normal(n) * np.exp(-t / 0.8) * 2.0
buzz = np.sign(np.sin(2 * np.pi * 60 * t)) * np.exp(-t / 0.4) * 0.25
write("emp", norm(hp(snap, 0.1) + whine + lp(crackle, 0.5) + buzz, 0.9))
print("emp written")
