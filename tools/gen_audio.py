#!/usr/bin/env python3
"""Synthesises original chiptune music and sound effects as WAV files."""
import sys, os, wave
import numpy as np

SR = 22050
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1)


def save(name, x):
    x = np.clip(x, -1, 1)
    data = (x * 32000).astype('<i2').tobytes()
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data)


def t_(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, r=0.1, total=None):
    e = np.ones(n)
    na, nr = int(SR * a), int(SR * r)
    if na: e[:na] = np.linspace(0, 1, na)
    if nr and nr < n: e[-nr:] *= np.linspace(1, 0, nr)
    return e


def square(f, d, duty=0.5):
    t = t_(d)
    return np.where((t * f) % 1.0 < duty, 1.0, -1.0)


def tri(f, d):
    t = t_(d)
    return 2 * np.abs(2 * ((t * f) % 1.0) - 1) - 1


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def sweep(f0, f1, d, wave='square'):
    t = t_(d)
    f = np.linspace(f0, f1, len(t))
    ph = np.cumsum(f) / SR
    if wave == 'square':
        return np.where(ph % 1.0 < 0.5, 1.0, -1.0)
    if wave == 'tri':
        return 2 * np.abs(2 * (ph % 1.0) - 1) - 1
    return np.sin(2 * np.pi * ph)


# ---------------- SFX ----------------
d = 0.12; x = noise(d) * np.linspace(1, 0, int(SR * d)) ** 2
save('swing', np.convolve(x, np.ones(6) / 6, 'same') * 0.6)
d = 0.1; save('hit', (sweep(300, 80, d) * 0.5 + noise(d) * 0.5) * np.linspace(1, 0, int(SR * d)) * 0.6)
d = 0.15; save('arrow', sweep(1200, 500, d, 'tri') * np.linspace(1, 0, int(SR * d)) * 0.4)
d = 0.35; save('fireball', (noise(d) * 0.6 + sweep(200, 600, d) * 0.3) * env(int(SR * d), 0.02, 0.2) * 0.5)
d = 0.3; save('explode', noise(d) * np.linspace(1, 0, int(SR * d)) ** 1.5 * 0.7)
d = 0.12; save('pickup', np.concatenate([square(midi(84), 0.06, 0.25), square(midi(91), 0.06, 0.25)]) * 0.25)
d = 0.25; save('hurt', sweep(500, 120, d) * np.linspace(1, 0, int(SR * d)) * 0.45)
skill = np.concatenate([square(midi(n), 0.07, 0.25) * env(int(SR * 0.07), 0.002, 0.03) for n in (72, 76, 79, 84)])
save('skill', skill * 0.22)
save('door', (sweep(90, 60, 0.4, 'tri') * 0.6 + noise(0.4) * 0.15) * env(int(SR * 0.4), 0.01, 0.2) * 0.6)
save('chest', np.concatenate([tri(midi(n), 0.09) * env(int(SR * 0.09), 0.002, 0.04) for n in (67, 71, 74, 79, 83)]) * 0.5)
d = 0.8; save('roar', (sweep(120, 50, d, 'square') * 0.5 + noise(d) * 0.4) * env(int(SR * d), 0.05, 0.4) * 0.6)
d = 0.2; save('enemy_die', sweep(600, 100, d) * np.linspace(1, 0, int(SR * d)) * 0.4)
save('craft', np.concatenate([noise(0.05) * 0.5 * np.linspace(1, 0, int(SR * .05)), np.zeros(int(SR * 0.05)),
                              noise(0.05) * 0.5 * np.linspace(1, 0, int(SR * .05)), tri(midi(79), 0.15) * env(int(SR * .15), 0.002, 0.1) * 0.5]))
save('select', square(midi(88), 0.04, 0.25) * 0.2)
victory = np.concatenate([square(midi(n), dur, 0.5) * env(int(SR * dur), 0.005, dur * 0.5)
                          for n, dur in ((67, .15), (72, .15), (76, .15), (79, .3), (76, .15), (79, .6))])
save('victory', victory * 0.25)


# ---------------- MUSIC ----------------
def render(bpm, lead, bass, arp=None, drums=True, bars=8, lead_duty=0.25, swing=0.0):
    beat = 60.0 / bpm
    step = beat / 2  # eighth notes
    total = int(SR * step * 8 * bars)
    out = np.zeros(total)

    def place(sig, at):
        i = int(SR * at)
        n = min(len(sig), total - i)
        if n > 0:
            out[i:i + n] += sig[:n]

    def seq(notes, voice, vol):
        pos = 0.0
        for n, l in notes:
            dur = l * step
            if n is not None:
                s = voice(midi(n), dur) * env(int(SR * dur), 0.004, min(0.08, dur * 0.4)) * vol
                place(s, pos)
            pos += dur
    seq(lead, lambda f, d: square(f, d, lead_duty), 0.16)
    seq(bass, tri, 0.30)
    if arp:
        seq(arp, lambda f, d: square(f, d, 0.125), 0.06)
    if drums:
        for i in range(bars * 8):
            at = i * step
            if i % 2 == 1:
                place(noise(0.03) * np.linspace(1, 0, int(SR * .03)) * 0.08, at)
            if i % 8 == 0 or i % 8 == 5:
                place(sweep(150, 40, 0.12, 'sine') * np.linspace(1, 0, int(SR * .12)) * 0.35, at)
            if i % 8 == 4:
                place(noise(0.08) * np.linspace(1, 0, int(SR * .08)) ** 2 * 0.18, at)
    return out


# Overworld: G major, own melody (I - vi - IV - V feel with variations)
G, A, B, C, D, E, Fs = 67, 69, 71, 72, 74, 76, 78
lead = [
    (D, 2), (B, 1), (D, 1), (G + 12, 3), (Fs, 1),
    (E, 2), (C, 1), (E, 1), (A + 12, 2), (G + 12, 2),
    (Fs, 1), (E, 1), (D, 2), (C, 1), (B, 1), (A, 2),
    (B, 1), (C, 1), (D, 3), (None, 3),
    (D, 2), (B, 1), (D, 1), (G + 12, 3), (A + 12, 1),
    (B + 12, 2), (A + 12, 1), (G + 12, 1), (E, 2), (C, 2),
    (D, 1), (E, 1), (Fs, 2), (A + 12, 1), (Fs, 1), (D, 2),
    (G + 12, 4), (None, 4),
]
bass = []
for root in (43, 40, 36, 38, 43, 40, 36, 38):
    bass += [(root, 2), (root + 7, 2), (root + 12, 2), (root + 7, 2)]
arp = []
for chord in ((55, 59, 62), (52, 55, 59), (48, 52, 55), (50, 54, 57)) * 2:
    arp += [(n + 12, 1) for n in chord + (chord[1],)] * 2
save('music_overworld', render(112, lead, bass, arp, bars=8))

# Dungeon: A minor, slow and sparse
Am = 57
lead = [
    (69, 3), (None, 1), (72, 2), (71, 2),
    (69, 2), (65, 2), (64, 4),
    (62, 3), (None, 1), (65, 2), (64, 2),
    (62, 2), (60, 2), (59, 4),
    (69, 3), (None, 1), (72, 2), (76, 2),
    (77, 2), (76, 2), (72, 4),
    (71, 2), (69, 2), (68, 2), (71, 2),
    (69, 6), (None, 2),
]
bass = []
for root in (45, 41, 38, 40, 45, 41, 40, 45):
    bass += [(root, 3), (root, 1), (root + 7, 2), (root + 12, 2)]
arp = []
for chord in ((57, 60, 64), (53, 57, 60), (50, 53, 57), (52, 56, 59), (57, 60, 64), (53, 57, 60), (52, 56, 59), (57, 60, 64)):
    arp += [(n + 12, 1) for n in (chord[0], chord[1], chord[2], chord[1])] * 2
save('music_dungeon', render(84, lead, bass, arp, drums=True, bars=8, lead_duty=0.5))
print('ok')
