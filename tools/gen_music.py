"""Gera por código a música de abertura (tela de título).

Rock chiptune rápido e heroico, com a *energia* das trilhas de ação dos anos
90 (baixo em oitavas, guitarra distorcida em palhetada abafada, bateria de
rock e melodia de pulso com vibrato). Melodia, acordes e arranjo são
originais: nada copiado de outro jogo.

Estrutura (160 BPM, Mi menor):
  Intro (4 compassos, toca uma vez) -> loop: A (8) + B/refrão (8) + ponte (4)
O arquivo tem a intro + uma volta do loop; o jogo repete a partir do fim da
intro (`LOOP_START` vai impresso e fica no title_screen.gd).

Uso:
  python tools/gen_music.py            # gera my-hero-son/assets/audio/music/title_theme.ogg
  python tools/gen_music.py --wav x.wav  # também grava um WAV (para ouvir)

Reaproveita os osciladores e filtros do tools/gen_sfx.py.
"""
import os
import subprocess
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_sfx import (SR, note, osc, chorus, lowpass, highpass, bandpass,  # noqa: E402
                     soft_clip, echo, reverb)

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
OUT_PATH = os.path.join(ROOT, 'my-hero-son', 'assets', 'audio', 'music', 'title_theme.ogg')

BPM = 160.0
S16 = SR * 60.0 / BPM / 4.0          # amostras por semicolcheia
BAR = 16                              # semicolcheias por compasso
TAIL = 2.0                            # cauda (s) de eco/reverb além do fim
RNG = np.random.default_rng(7)

# ---------------------------------------------------------------- partitura
# Notas: (nome ou None = pausa, duração em semicolcheias).

INTRO_CHORDS = ['E', 'E', 'C', 'D']
A_CHORDS = ['E', 'C', 'D', 'B', 'E', 'C', 'A', 'B']
B_CHORDS = ['C', 'D', 'E', 'E', 'C', 'D', 'B', 'B']
BRIDGE_CHORDS = ['A', 'A', 'B', 'B']

# raiz do baixo (oitava 2) de cada acorde
BASS_ROOT = {'E': 'E2', 'C': 'C2', 'D': 'D2', 'B': 'B1', 'A': 'A1'}
# arpejo (tríade + oitava) de cada acorde
ARP = {
    'E': ['E4', 'G4', 'B4', 'E5'],
    'C': ['C4', 'E4', 'G4', 'C5'],
    'D': ['D4', 'F#4', 'A4', 'D5'],
    'B': ['B3', 'D#4', 'F#4', 'B4'],
    'A': ['A3', 'C4', 'E4', 'A4'],
}

LEAD_A = [
    ('B4', 4), ('E5', 2), ('F#5', 2), ('G5', 4), ('F#5', 2), ('E5', 2),
    ('G5', 6), ('A5', 2), ('G5', 4), ('E5', 4),
    ('F#5', 4), ('D5', 2), ('E5', 2), ('F#5', 4), ('A5', 4),
    ('B5', 8), ('A5', 2), ('F#5', 2), ('D#5', 4),
    ('E5', 2), ('E5', 2), ('B4', 2), ('E5', 2), ('G5', 4), ('B5', 4),
    ('C6', 6), ('B5', 2), ('G5', 4), ('E5', 4),
    ('A5', 4), ('G5', 2), ('F#5', 2), ('E5', 4), ('C5', 4),
    ('D#5', 6), ('F#5', 2), ('B5', 8),
]
LEAD_B = [
    ('G5', 2), ('C6', 2), ('E6', 8), ('D6', 2), ('C6', 2),
    ('D6', 8), ('A5', 4), ('F#5', 4),
    ('G5', 4), ('B5', 4), ('E6', 4), ('F#6', 4),
    ('G6', 8), ('F#6', 4), ('E6', 4),
    ('E6', 6), ('D6', 2), ('C6', 4), ('G5', 4),
    ('A5', 4), ('D6', 4), ('F#6', 4), ('A6', 4),
    ('B6', 12), ('A6', 2), ('F#6', 2),
    ('D#6', 8), ('F#6', 4), ('B5', 4),
]
# ponte: frases curtas e secas, respondendo a guitarra
LEAD_BRIDGE = [
    ('A5', 2), (None, 2), ('A5', 2), (None, 2), ('C6', 2), ('B5', 2), ('A5', 4),
    ('E5', 2), (None, 2), ('E5', 2), (None, 2), ('G5', 2), ('F#5', 2), ('E5', 4),
    ('F#5', 2), (None, 2), ('F#5', 2), (None, 2), ('A5', 2), ('G5', 2), ('F#5', 4),
    ('D#5', 4), ('F#5', 4), ('A5', 4), ('B5', 4),
]


# ---------------------------------------------------------------- utilidades

def pos(step):
    return int(round(step * S16))


def dur_s(steps):
    return steps * S16 / SR


def add(buf, at, sig):
    end = min(at + len(sig), len(buf))
    if end > at:
        buf[at:end] += sig[:end - at]


def env(n, attack, decay, sustain, release_n):
    """Envelope simples: ataque, queda até sustain e soltura no fim."""
    t = np.arange(n) / SR
    e = sustain + (1.0 - sustain) * np.exp(-t / max(decay, 1e-4))
    a = int(attack * SR)
    if a > 0:
        e[:a] *= np.linspace(0.0, 1.0, a)
    r = min(release_n, n)
    if r > 0:
        e[-r:] *= np.linspace(1.0, 0.0, r)
    return e


# ---------------------------------------------------------------- instrumentos

def kick():
    d = 0.32
    t = np.arange(int(d * SR)) / SR
    f = 45.0 + 120.0 * np.exp(-t / 0.035)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.13)
    click = highpass(RNG.uniform(-1, 1, len(t)), 2000) * np.exp(-t / 0.004)
    return soft_clip(1.3 * body + 0.25 * click, 1.4)


def snare():
    d = 0.25
    t = np.arange(int(d * SR)) / SR
    rattle = bandpass(RNG.uniform(-1, 1, len(t)), 3500, 0.7) * np.exp(-t / 0.07)
    tone = np.sin(2 * np.pi * 185.0 * t) * np.exp(-t / 0.04)
    return 0.9 * rattle + 0.6 * tone


def hat(open_=False):
    d = 0.2 if open_ else 0.05
    t = np.arange(int(d * SR)) / SR
    return highpass(RNG.uniform(-1, 1, len(t)), 7000, stages=2) * np.exp(-t / (0.08 if open_ else 0.015))


def crash():
    d = 1.6
    t = np.arange(int(d * SR)) / SR
    return highpass(RNG.uniform(-1, 1, len(t)), 4500) * np.exp(-t / 0.5)


def tom(freq):
    d = 0.3
    t = np.arange(int(d * SR)) / SR
    f = freq * (1.0 + 0.6 * np.exp(-t / 0.03))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.14)


KICK, SNARE, HAT, OHAT, CRASH = kick(), snare(), hat(), hat(True), crash()


def bass_note(name, steps, accent=1.0):
    n = pos(steps) - 40
    f = note(name)
    sig = 0.6 * osc(f, n / SR, 'saw') + 0.5 * osc(f, n / SR, 'pulse', duty=0.3)
    sig = lowpass(sig, 900 + 500 * accent, q=1.1)
    sig = soft_clip(sig * 1.8, 1.5)
    return sig * env(n, 0.002, 0.08, 0.55, int(0.01 * SR)) * accent


def power_chord(root, steps, muted):
    """Guitarra distorcida: raiz + quinta + oitava, abafada ou aberta."""
    n = pos(steps) - (30 if muted else 60)
    f = note(root)
    sig = (chorus(f, n / SR, 'saw', detune=9) + 0.8 * chorus(f * 1.5, n / SR, 'saw', detune=7)
           + 0.5 * chorus(f * 2, n / SR, 'pulse', duty=0.4, detune=11))
    sig = soft_clip(sig * 3.5, 3.0)
    sig = lowpass(sig, 1800 if muted else 3200, q=0.9)
    e = env(n, 0.002, 0.05 if muted else 0.4, 0.15 if muted else 0.55, int(0.015 * SR))
    return sig * e


def lead_note(name, steps, duty=0.25):
    n = pos(steps)
    f = note(name)
    t = np.arange(n) / SR
    # vibrato só entra nas notas longas, depois de um instante
    depth = np.clip((t - 0.18) / 0.15, 0.0, 1.0) * 0.012 if steps >= 6 else 0.0
    freq = f * (1.0 + depth * np.sin(2 * np.pi * 6.0 * t))
    # "slide" curtinho de baixo no ataque (guitarra/chip)
    freq = freq * (1.0 - 0.03 * np.exp(-t / 0.012))
    sig = osc(freq, kind='pulse', duty=duty) + 0.35 * osc(freq * 2.0, kind='pulse', duty=0.5)
    return sig * env(n, 0.004, 0.25, 0.7, int(0.03 * SR))


def arp_note(name, steps):
    n = pos(steps)
    sig = osc(note(name), n / SR, 'pulse', duty=0.125)
    return sig * env(n, 0.001, 0.05, 0.2, int(0.008 * SR))


# ---------------------------------------------------------------- seções

class Track:
    def __init__(self, bars):
        n = pos(bars * BAR) + int(TAIL * SR)
        self.bars = bars
        self.drums = np.zeros(n)
        self.bass = np.zeros(n)
        self.gtr_l = np.zeros(n)
        self.gtr_r = np.zeros(n)
        self.lead = np.zeros(n)
        self.lead_low = np.zeros(n)
        self.arp = np.zeros(n)


def write_melody(buf, start_bar, melody, duty=0.25, octave_down=None):
    step = start_bar * BAR
    for name, steps in melody:
        if name is not None:
            add(buf, pos(step), lead_note(name, steps, duty))
            if octave_down is not None:
                low = name[:-1] + str(int(name[-1]) - 1)
                add(octave_down, pos(step), lead_note(low, steps, 0.5))
        step += steps


def rock_beat(tr, bar, fill=False, crash_on_one=False, half=False):
    s = bar * BAR
    if crash_on_one:
        add(tr.drums, pos(s), 0.6 * CRASH)
    kicks = [0, 6, 8, 10] if not half else [0, 8]
    for k in kicks:
        add(tr.drums, pos(s + k), KICK)
    for k in ([4, 12] if not half else [8]):
        add(tr.drums, pos(s + k), 0.8 * SNARE)
    for k in range(0, 16, 2):
        add(tr.drums, pos(s + k), (0.35 if k % 4 else 0.45) * (OHAT if k == 14 else HAT))
    if fill:
        # virada nos últimos 2 tempos: caixa + tons descendo
        for i, k in enumerate(range(8, 16)):
            sig = SNARE if i % 2 == 0 else tom([220, 180, 150, 120][(i // 2) % 4])
            add(tr.drums, pos(s + k), (0.45 + 0.05 * i) * sig)


def bass_bar(tr, bar, chord, pattern='octaves'):
    s = bar * BAR
    root = BASS_ROOT[chord]
    up = root[:-1] + str(int(root[-1]) + 1)
    if pattern == 'octaves':
        for k in range(0, 16, 2):
            name = up if k % 4 == 2 else root
            add(tr.bass, pos(s + k), bass_note(name, 2, 1.0 if k % 4 == 0 else 0.8))
    elif pattern == 'gallop':  # galope: colcheia + duas semicolcheias
        for beat in range(4):
            k = beat * 4
            add(tr.bass, pos(s + k), bass_note(root, 2, 1.0))
            add(tr.bass, pos(s + k + 2), bass_note(root, 1, 0.75))
            add(tr.bass, pos(s + k + 3), bass_note(up, 1, 0.75))
    elif pattern == 'hits':
        for k in (0, 3, 6):
            add(tr.bass, pos(s + k), bass_note(root, 3 if k < 6 else 10, 1.0))


def guitar_bar(tr, bar, chord, pattern='chug'):
    s = bar * BAR
    root = BASS_ROOT[chord][:-1] + '3'
    if pattern == 'chug':
        # palhetada abafada com acentos abertos (tempos 1 e "e" do 3)
        for k in range(0, 16, 2):
            muted = k not in (0, 6, 10)
            steps = 2 if muted else (4 if k == 6 else 2)
            sig = power_chord(root, steps, muted) * (0.7 if muted else 1.0)
            add(tr.gtr_l, pos(s + k), sig)
            add(tr.gtr_r, pos(s + k) + 220, sig * 0.95)  # segunda guitarra levemente atrasada
    elif pattern == 'open':
        sig = power_chord(root, 8, False)
        add(tr.gtr_l, pos(s), sig)
        add(tr.gtr_r, pos(s) + 220, sig)
        sig = power_chord(root, 8, False)
        add(tr.gtr_l, pos(s + 8), sig * 0.9)
        add(tr.gtr_r, pos(s + 8) + 220, sig * 0.9)
    elif pattern == 'hits':
        for k, steps in ((0, 3), (3, 3), (6, 10)):
            sig = power_chord(root, steps, False)
            add(tr.gtr_l, pos(s + k), sig)
            add(tr.gtr_r, pos(s + k) + 220, sig)


def arp_bar(tr, bar, chord, rising=False):
    s = bar * BAR
    notes = ARP[chord]
    seq = notes + notes[::-1][1:-1] if not rising else notes
    for k in range(16):
        name = seq[k % len(seq)]
        if rising:
            name = name[:-1] + str(int(name[-1]) + k // 4)
        add(tr.arp, pos(s + k), arp_note(name, 1))


def build_intro():
    tr = Track(len(INTRO_CHORDS))
    for bar, chord in enumerate(INTRO_CHORDS):
        guitar_bar(tr, bar, chord, 'hits')
        bass_bar(tr, bar, chord, 'hits')
        arp_bar(tr, bar, chord, rising=(bar >= 2))
        s = bar * BAR
        add(tr.drums, pos(s), 0.7 * CRASH)
        for k in (0, 3, 6):
            add(tr.drums, pos(s + k), KICK)
            add(tr.drums, pos(s + k), 0.6 * SNARE)
        if bar == len(INTRO_CHORDS) - 1:
            # rufar crescendo para entrar no loop
            for k in range(8, 16):
                add(tr.drums, pos(s + k), (0.3 + 0.08 * (k - 8)) * SNARE)
            add(tr.drums, pos(s + 14), 0.5 * tom(150))
    return tr


def build_loop():
    chords = A_CHORDS + B_CHORDS + BRIDGE_CHORDS
    tr = Track(len(chords))
    a, b, br = 0, len(A_CHORDS), len(A_CHORDS) + len(B_CHORDS)
    for bar, chord in enumerate(chords):
        in_b = b <= bar < br
        in_bridge = bar >= br
        section_bar = bar - (br if in_bridge else b if in_b else a)
        last_of_section = (bar + 1 in (b, br, len(chords)))
        if in_bridge:
            guitar_bar(tr, bar, chord, 'hits' if section_bar < 3 else 'chug')
            bass_bar(tr, bar, chord, 'gallop')
            arp_bar(tr, bar, chord, rising=(section_bar == 3))
            rock_beat(tr, bar, fill=last_of_section, half=(section_bar < 2))
        else:
            guitar_bar(tr, bar, chord, 'open' if in_b else 'chug')
            bass_bar(tr, bar, chord, 'gallop' if in_b else 'octaves')
            if in_b:
                arp_bar(tr, bar, chord)
            rock_beat(tr, bar, fill=last_of_section, crash_on_one=(section_bar % 4 == 0))
    write_melody(tr.lead, a, LEAD_A)
    write_melody(tr.lead, b, LEAD_B, duty=0.25, octave_down=tr.lead_low)
    write_melody(tr.lead, br, LEAD_BRIDGE, duty=0.5)
    return tr


# ---------------------------------------------------------------- mixagem

def fit(x, n):
    """Corta ou completa com silêncio até n amostras (eco/reverb alongam)."""
    return x[:n] if len(x) >= n else np.pad(x, (0, n - len(x)))


def mixdown(tr):
    """Junta as vozes em estéreo (L, R)."""
    n = len(tr.drums)
    lead = tr.lead + 0.35 * tr.lead_low
    lead = lowpass(lead, 6000)
    lead_fx = echo(lead, delay=60.0 / BPM * 0.75, feedback=0.3, mix=0.22, repeats=4, damp=3000)
    lead_fx = fit(reverb(lead_fx, mix=0.12, size=0.9, tail=0.4), n)
    drums = fit(reverb(tr.drums, mix=0.08, size=0.6, tail=0.25), n)
    arp_l = fit(echo(tr.arp, delay=60.0 / BPM * 0.5, feedback=0.25, mix=0.3, repeats=3), n)

    left = (0.55 * drums + 0.55 * tr.bass + 0.30 * tr.gtr_l + 0.08 * tr.gtr_r
            + 0.30 * lead_fx + 0.10 * arp_l)
    right = (0.55 * drums + 0.55 * tr.bass + 0.08 * tr.gtr_l + 0.30 * tr.gtr_r
             + 0.30 * lead_fx + 0.06 * arp_l)
    return np.stack([left, right], axis=1)


def wrap_tail(stereo, body_n):
    """Loop sem costura: a cauda que passa do fim volta para o começo."""
    out = np.copy(stereo[:body_n])
    tail = stereo[body_n:]
    out[:len(tail)] += tail[:body_n]
    return out


def main():
    wav_path = None
    if '--wav' in sys.argv:
        wav_path = sys.argv[sys.argv.index('--wav') + 1]
    intro = mixdown(build_intro())
    loop = mixdown(build_loop())
    intro_n = pos(len(INTRO_CHORDS) * BAR)
    loop_n = pos((len(A_CHORDS) + len(B_CHORDS) + len(BRIDGE_CHORDS)) * BAR)
    loop_part = wrap_tail(loop, loop_n)
    song = np.concatenate([intro[:intro_n], loop_part])
    # Emenda da intro com o loop: os últimos 15 ms da intro se transformam no
    # fim do loop, então entrar no loop pela 1ª vez soa igual a repetir.
    xf = int(0.015 * SR)
    w = np.linspace(0.0, 1.0, xf)[:, None]
    song[intro_n - xf:intro_n] = (intro[intro_n - xf:intro_n] * (1.0 - w)
                                  + loop_part[loop_n - xf:loop_n] * w)
    song *= 10 ** (-1.0 / 20.0) / (np.max(np.abs(song)) + 1e-12)
    pcm = (song * 32767).astype('<i2')

    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    tmp_wav = wav_path or OUT_PATH + '.tmp.wav'
    with wave.open(tmp_wav, 'wb') as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp_wav,
                    '-c:a', 'libvorbis', '-q:a', '5', OUT_PATH], check=True)
    if wav_path is None:
        os.remove(tmp_wav)
    print('gravado %s (%.1f s); LOOP_START = %.4f s' % (OUT_PATH, len(song) / SR, intro_n / SR))


if __name__ == '__main__':
    main()
