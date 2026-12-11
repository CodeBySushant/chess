"""Kingside sound set: physically-inspired wooden chess sounds, generated from scratch.

    python tools/sounds/gen_sounds.py apps/mobile/assets/sounds

Model: a short force pulse (felt-padded piece hitting a wooden board) excites a bank of
damped wooden-plate modes; the piece body adds a brief high resonance; a tiny room
reverb glues it. Chimes use a marimba-style bar model. All original, no samples used.
"""
import sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
rng = np.random.default_rng(2026)

def t(dur): return np.arange(int(SR * dur)) / SR

def pulse(width_ms):
    """Raised-cosine contact force; longer = softer (more felt)."""
    n = max(3, int(SR * width_ms / 1000))
    return 0.5 - 0.5 * np.cos(2 * np.pi * np.arange(n) / (n - 1))

def modes(freqs, taus, amps, dur, detune=0.015):
    out = np.zeros(int(SR * dur)); tt = t(dur)
    for f, tau, a in zip(freqs, taus, amps):
        f = f * (1 + rng.uniform(-detune, detune))
        out += a * np.exp(-tt / tau) * np.sin(2 * np.pi * f * tt + rng.uniform(0, 2 * np.pi))
    return out

def bandpass(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], btype='band', fs=SR, output='sos'), x)

def room(x, mix=0.10, length=0.07):
    ir = rng.standard_normal(int(SR * length)) * np.exp(-t(length) / 0.018)
    ir = bandpass(ir, 300, 6000)
    wet = fftconvolve(x, ir)[: len(x)]
    wet /= (np.max(np.abs(wet)) + 1e-9)
    return x + mix * wet * np.max(np.abs(x))

def finish(x, peak=0.89, fade_ms=8):
    x = sosfilt(butter(2, 70, btype='high', fs=SR, output='sos'), x)
    x = sosfilt(butter(2, 11000, btype='low', fs=SR, output='sos'), x)
    # trim trailing silence below -60 dB, then fade
    env = np.abs(x); thr = np.max(env) * 1e-3
    last = np.max(np.nonzero(env > thr)) if np.any(env > thr) else len(x) - 1
    x = x[: last + int(SR * 0.01)]
    n = int(SR * fade_ms / 1000); x[-n:] *= np.linspace(1, 0, n)
    return x / (np.max(np.abs(x)) + 1e-9) * peak

def knock(strength=1.0, felt_ms=0.7, pitch=1.0, dur=0.14, bright=1.0):
    """One piece set down on the board: crisp contact click + short, dry wooden body."""
    # Dense, slightly inharmonic plate modes; short decays keep it dry ("thock", not "bonk").
    board_f = np.array([170, 262, 371, 515, 708, 905, 1160, 1480, 1890, 2420, 3080, 3900, 4900]) * pitch
    board_tau = 0.030 * (board_f / 170) ** -0.7 + 0.0025
    shape = np.exp(-((np.log(board_f / 1150)) ** 2) / 1.8)
    board = modes(board_f, board_tau, shape, dur, detune=0.03)
    # The piece itself rings very briefly at high frequencies.
    piece = modes(np.array([2350, 3450, 4700, 6100]) * pitch, [0.005, 0.0035, 0.0025, 0.0018],
                  np.array([0.9, 0.7, 0.45, 0.25]) * bright, dur)
    body = fftconvolve(board + piece, pulse(felt_ms))[: int(SR * dur)]
    body /= (np.max(np.abs(body)) + 1e-9)
    # Contact transient: band-limited noise, a few ms.
    click = bandpass(rng.standard_normal(int(SR * dur)), 1800, 8000) * np.exp(-t(dur) / 0.0016)
    click /= (np.max(np.abs(click)) + 1e-9)
    return (body + 0.55 * bright * click) * strength

def place(sig, at, total):
    out = np.zeros(int(SR * total)); i = int(SR * at)
    out[i: i + len(sig)] += sig[: len(out) - i]
    return out

def bar(f, dur=0.6, amp=1.0, tau=0.22):
    """Marimba-like tuned bar (fundamental + 4x and ~10x partials)."""
    tt = t(dur)
    att = np.minimum(1, tt / 0.002)
    x = (np.sin(2*np.pi*f*tt) * np.exp(-tt/tau)
         + 0.28 * np.sin(2*np.pi*4*f*tt) * np.exp(-tt/(tau*0.25))
         + 0.08 * np.sin(2*np.pi*9.9*f*tt) * np.exp(-tt/(tau*0.1)))
    return x * att * amp

def write(path, x):
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())

def build(out):
    S = {}
    S['move'] = finish(room(knock()))
    # Capture: the taken piece is clipped (bright, hard), then the capturer lands heavier.
    clack = knock(0.8, felt_ms=0.35, pitch=1.45, dur=0.07, bright=1.5)
    land = knock(1.0, felt_ms=0.9, pitch=0.9, dur=0.16)
    S['capture'] = finish(room(place(clack, 0, 0.24) + place(land, 0.028, 0.24), mix=0.12))
    # Castle: king then rook, a beat apart.
    S['castle'] = finish(room(place(knock(1.0), 0, 0.32) + place(knock(0.85, pitch=1.08), 0.115, 0.32)))
    # Check: the move plus a soft high bell so it's unmistakable without being shrill.
    S['check'] = finish(room(place(knock(), 0, 0.55) + place(bar(1318.5, 0.5, 0.22, 0.12), 0.03, 0.55)))
    # Promote: move plus a short rising pair.
    S['promote'] = finish(room(place(knock(), 0, 0.6) + place(bar(784, 0.4, 0.25), 0.05, 0.6) + place(bar(1175, 0.45, 0.25), 0.16, 0.6)))
    # Game start / end: warm wooden chimes.
    S['game_start'] = finish(place(bar(523.25, 0.7, 0.9), 0, 0.9) + place(bar(784, 0.7, 0.8), 0.12, 0.9), peak=0.7)
    S['game_end'] = finish(place(bar(784, 0.8), 0, 1.1) + place(bar(659.25, 0.8), 0.14, 1.1) + place(bar(523.25, 0.9, 1.0, 0.3), 0.28, 1.1), peak=0.7)
    # Low time: dry wooden tick.
    S['low_time'] = finish(knock(1.0, felt_ms=0.3, pitch=1.9, dur=0.05, bright=1.0), peak=0.55)
    # Puzzles.
    S['correct'] = finish(place(bar(880, 0.45, 0.8, 0.15), 0, 0.6) + place(bar(1318.5, 0.5, 0.8, 0.15), 0.09, 0.6), peak=0.65)
    S['wrong'] = finish(place(bar(233, 0.35, 1.0, 0.08), 0, 0.5) + place(bar(196, 0.4, 1.0, 0.09), 0.1, 0.5), peak=0.6)
    for name, x in S.items():
        write(f"{out}/{name}.wav", x)
        print(f"{name:11s} {len(x)/SR*1000:5.0f} ms  peak {np.max(np.abs(x)):.2f}")

if __name__ == '__main__':
    build(sys.argv[1] if len(sys.argv) > 1 else '.')
