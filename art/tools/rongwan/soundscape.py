"""Edit the original Sound takes for the village. Run with a local takes directory.

Inputs are 48 kHz stereo WAVs, kept with the local generation receipts. No
synthesis or downloaded material. The packaged music player crossfades songs;
the flowing water and the breeze need seamless internal loops instead.
"""
from pathlib import Path
import sys

import numpy as np
from scipy.signal import butter, sosfilt, resample_poly
import soundfile as sf

OUT = Path(__file__).resolve().parents[3] / 'game/assets/audio'
HZ = 48000


def take(name, low=48., high=17500.):
    x, sr = sf.read(Path(sys.argv[1]) / f'{name}.wav', always_2d=True)
    assert sr == HZ
    return sosfilt(butter(2, [low, high], 'bandpass', fs=HZ, output='sos'), x, axis=0)


def gain(x, target):
    return x * min(.84 / np.max(np.abs(x)), 10 ** (target / 20) / np.sqrt(np.mean(x*x)))


def bed(name, path, level, low, high, overlap=1.8):
    x = take(name, low, high)
    n = round(overlap * HZ)
    if n:
        phase = np.linspace(0., np.pi / 2, n)[:, None]
        x = np.concatenate([x[n:-n], x[-n:] * np.cos(phase) + x[:n] * np.sin(phase)])
    y = gain(x, level)
    with sf.SoundFile(OUT / path, 'w', samplerate=HZ, channels=y.shape[1], subtype='VORBIS') as f:
        for i in range(0, len(y), 2048):
            f.write(y[i:i+2048])


def cut(source, start, duration):
    x = source[round(HZ * start):round(HZ * start) + round(HZ * duration)].mean(axis=1)
    x[:240] *= np.linspace(0., 1., 240)
    x[-2880:] *= np.linspace(1., 0., 2880)
    return x


def cue(name, sample, level=-21):
    sf.write(OUT / 'sfx' / (name + '.wav'), resample_poly(gain(sample, level), 2, 3), 32000)


if __name__ == '__main__':
    bed('breeze', 'music/village_breeze.ogg', -24, 40, 14900, 0)
    bed('brook', 'amb/stone_brook.ogg', -23, 85, 11000)
    bed('leaves', 'amb/bamboo_air.ogg', -22, 135, 8500)
    door = take('door')
    cue('fx_door_open', cut(door, .145, .53) + gain(cut(door, .778, .53), -53), -20)
    cue('fx_door_close', cut(door, 2.70, .78), -20)
    jump = take('jump', 64)
    cue('fx_lift', cut(jump, .386, .39), -20)
    cue('fx_land', cut(jump, 2.186, .45), -19)
    leaves = take('brush', 125, 9400)
    for i, t in enumerate([1.59, 3.02, 4.58]):
        cue(f'fx_brush_{i}', cut(leaves, t, .81), -23)
    for surface, starts in {'stone': [1.85, 2.96, 4.03, 5.09], 'wood': [1., 1.94, 2.84, 3.8],
                            'gravel': [1.01, 1.91, 2.91, 3.90]}.items():
        sound = take(surface, 64)
        for i, t in enumerate(starts):
            cue(f'walk_{surface}_{i}', cut(sound, t, .41), -20)
    turf = take('gravel', 75, 2700)
    for i, t in enumerate([1.01, 1.91, 2.91, 3.90]):
        soft = gain(cut(turf, t, .41), -22)
        rustle = cut(leaves, [.27, 1.77, 3.18, 5.82][i], .41)
        cue(f'walk_grass_{i}', soft + gain(rustle, -27), -21)
