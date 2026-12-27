"""Gera por código os efeitos sonoros do jogo (WAV 16-bit, 44,1 kHz, mono).

Uso:
    python tools/gen_sfx.py                 # gera todos os sons
    python tools/gen_sfx.py jump dash       # gera só alguns
    python tools/gen_sfx.py --preview SAIDA.wav [--sheet FOLHA.png]
        # também monta um WAV com todos os sons em sequência (0,4 s de
        # silêncio entre eles), uma lista em texto (SAIDA.txt) e, se pedido,
        # uma folha com forma de onda + espectrograma de cada som

Saídas:
- my-hero-son/assets/audio/sfx/<id>.wav
- my-hero-son/data/audio/sfx_library.tres (SfxLibrary: id → som + mixagem)

Direção de som ("chiptune com corpo", não bipes secos):
- base de síntese 8/16-bit (pulso com duty variável, triângulo em degraus,
  ruído), sempre em camadas: sub-grave senoidal nos impactos, ruído filtrado
  para ar e poeira, transiente curto de ataque, envelopes com cauda,
  varreduras de altura, vibrato, duas vozes desafinadas (chorus) e um eco ou
  reverb curto e discreto para dar espaço.
- Miguel: metálico/servo + energia elétrica vermelha (zumbido quente, com
  passa-baixa, nunca estridente). Chefes: mais graves e pesados.
- Nada de clipping: cada som é normalizado com pico em -1 dBFS, sem DC e com
  fade de entrada e saída (não estala).
- Sons em loop (carga, wall-slide) são emendados sem costura e levam o
  bloco 'smpl' no WAV: o Godot detecta o loop sozinho na importação.

Determinístico: cada receita tem a própria semente. Para ajustar um som,
mexa na função da receita em RECIPES (e na mixagem: volume_db, vozes,
variação de altura) e rode de novo. numpy é obrigatório; scipy é opcional
(deixa os filtros mais rápidos).
"""
import argparse
import math
import os
import struct
import sys

import numpy as np

try:
    from scipy.signal import lfilter as _scipy_lfilter
except ImportError:  # sem scipy: filtro em Python puro (mais lento, mesmo som)
    _scipy_lfilter = None

SR = 44100
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
OUT_DIR = os.path.join(ROOT, 'my-hero-son', 'assets', 'audio', 'sfx')
LIBRARY_PATH = os.path.join(ROOT, 'my-hero-son', 'data', 'audio', 'sfx_library.tres')
RES_SFX_DIR = 'res://assets/audio/sfx'
## Pico de cada som (dBFS): folga para não clipar.
PEAK_DB = -1.0
FADE_IN = 0.002
FADE_OUT = 0.012
PREVIEW_GAP = 0.4


# ---------------------------------------------------------------- básicos

def n_of(dur):
    return max(int(round(dur * SR)), 1)


def time_axis(dur):
    return np.arange(n_of(dur)) / SR


def note(name):
    """'A4' → 440 Hz. Aceita sustenido (C#5)."""
    names = {'C': -9, 'D': -7, 'E': -5, 'F': -4, 'G': -2, 'A': 0, 'B': 2}
    semis = names[name[0]]
    rest = name[1:]
    if rest.startswith('#'):
        semis += 1
        rest = rest[1:]
    elif rest.startswith('b'):
        semis -= 1
        rest = rest[1:]
    octave = int(rest)
    return 440.0 * 2.0 ** ((semis + (octave - 4) * 12) / 12.0)


def cents(value):
    return 2.0 ** (value / 1200.0)


def lfilter(b, a, x):
    if _scipy_lfilter is not None:
        return _scipy_lfilter(b, a, x)
    # Forma direta II transposta, amostra por amostra.
    b = [v / a[0] for v in b]
    a = [v / a[0] for v in a]
    order = max(len(a), len(b)) - 1
    b = b + [0.0] * (order + 1 - len(b))
    a = a + [0.0] * (order + 1 - len(a))
    z = [0.0] * (order + 1)
    y = np.empty(len(x))
    for i, xi in enumerate(x):
        yi = b[0] * xi + z[0]
        for k in range(1, order + 1):
            z[k - 1] = b[k] * xi + (z[k] if k < order else 0.0) - a[k] * yi
        y[i] = yi
    return y


def _biquad_coeffs(kind, fc, q):
    w0 = 2.0 * math.pi * min(max(fc, 10.0), SR * 0.45) / SR
    alpha = math.sin(w0) / (2.0 * q)
    cw = math.cos(w0)
    if kind == 'lp':
        b = [(1 - cw) / 2, 1 - cw, (1 - cw) / 2]
    elif kind == 'hp':
        b = [(1 + cw) / 2, -(1 + cw), (1 + cw) / 2]
    else:  # 'bp' (ganho 1 no centro)
        b = [alpha, 0.0, -alpha]
    a = [1 + alpha, -2 * cw, 1 - alpha]
    return b, a


def lowpass(x, fc, q=0.707, stages=1):
    for _ in range(stages):
        x = lfilter(*_biquad_coeffs('lp', fc, q), x)
    return x


def highpass(x, fc, q=0.707, stages=1):
    for _ in range(stages):
        x = lfilter(*_biquad_coeffs('hp', fc, q), x)
    return x


def bandpass(x, fc, q=1.0):
    return lfilter(*_biquad_coeffs('bp', fc, q), x)


def svf(x, fc, q=0.8, mode='lp'):
    """Filtro de estado variável com corte variando no tempo (fc: array)."""
    fc = np.broadcast_to(np.asarray(fc, dtype=float), x.shape)
    g = np.tan(np.pi * np.clip(fc, 20.0, SR * 0.45) / SR)
    k = 1.0 / q
    a1 = 1.0 / (1.0 + g * (g + k))
    ic1 = ic2 = 0.0
    out = np.empty_like(x)
    lp_mode = mode == 'lp'
    bp_mode = mode == 'bp'
    for i in range(len(x)):
        gi = g[i]
        v3 = x[i] - ic2
        v1 = a1[i] * ic1 + gi * a1[i] * v3
        v2 = ic2 + gi * v1
        ic1 = 2.0 * v1 - ic1
        ic2 = 2.0 * v2 - ic2
        if lp_mode:
            out[i] = v2
        elif bp_mode:
            out[i] = v1 * k
        else:
            out[i] = x[i] - k * v1 - v2
    return out


# ---------------------------------------------------------------- osciladores

def _polyblep(t, dt):
    out = np.zeros_like(t)
    lo = t < dt
    tl = t[lo] / dt[lo]
    out[lo] = tl + tl - tl * tl - 1.0
    hi = t > 1.0 - dt
    th = (t[hi] - 1.0) / dt[hi]
    out[hi] = th * th + th + th + 1.0
    return out


def osc(freq, dur=None, kind='pulse', duty=0.5, phase=0.0, steps=16):
    """Oscilador com antialias (polyBLEP) no pulso e no serrote.
    freq: número ou array (Hz por amostra). duty: número ou array.
    kind: pulse, saw, tri (triângulo), tri_step (triângulo em degraus, NES),
    sine."""
    if np.isscalar(freq):
        freq = np.full(n_of(dur), float(freq))
    dt = np.clip(np.abs(freq) / SR, 1e-9, 0.5)
    t = (phase + np.cumsum(dt) - dt[0]) % 1.0
    if kind == 'sine':
        return np.sin(2 * np.pi * t)
    if kind == 'saw':
        return 2.0 * t - 1.0 - _polyblep(t, dt)
    if kind in ('tri', 'tri_step'):
        tri = 1.0 - 4.0 * np.abs(t - 0.5)
        if kind == 'tri_step':
            tri = np.round((tri + 1.0) * (steps - 1) / 2.0) / ((steps - 1) / 2.0) - 1.0
        return tri
    duty = np.broadcast_to(np.asarray(duty, dtype=float), t.shape)
    square = np.where(t < duty, 1.0, -1.0)
    return square + _polyblep(t, dt) - _polyblep((t - duty) % 1.0, dt)


def chorus(freq, dur=None, kind='pulse', duty=0.5, detune=8.0, phase=0.0):
    """Duas vozes desafinadas (±detune cents): som mais largo e vivo."""
    if np.isscalar(freq):
        freq = np.full(n_of(dur), float(freq))
    a = osc(freq * cents(detune), kind=kind, duty=duty, phase=phase)
    b = osc(freq * cents(-detune), kind=kind, duty=duty, phase=phase + 0.37)
    return 0.5 * (a + b)


def noise(dur, rng):
    return rng.uniform(-1.0, 1.0, n_of(dur))


def crackle(dur, rng, density=60.0, decay=0.002):
    """Estalos elétricos esparsos (impulsos com cauda curtinha)."""
    n = n_of(dur)
    out = np.zeros(n)
    count = int(density * dur)
    for pos in rng.integers(0, n, count):
        length = min(int(decay * SR * 4), n - pos)
        out[pos:pos + length] += rng.uniform(-1, 1) * np.exp(-np.arange(length) / (decay * SR))
    return out


def metal(freq, dur, decay=0.15, rng=None, ratios=(1.0, 2.76, 5.40, 8.93), bright=1.0):
    """Clangor metálico: parciais desafinadas como uma barra de aço."""
    t = time_axis(dur)
    out = np.zeros_like(t)
    for i, ratio in enumerate(ratios):
        amp = (0.8 ** i) * (bright ** i)
        partial_decay = decay / (1.0 + 0.6 * i)
        phase = rng.uniform(0, 2 * np.pi) if rng is not None else 0.0
        out += amp * np.sin(2 * np.pi * freq * ratio * t + phase) * np.exp(-t / partial_decay)
    return out


# ---------------------------------------------------------------- envelopes

def sweep(f0, f1, dur, curve='exp'):
    """Frequência indo de f0 a f1 (exponencial soa natural ao ouvido)."""
    t = np.linspace(0.0, 1.0, n_of(dur))
    if curve == 'exp':
        return f0 * (f1 / f0) ** t
    if curve == 'fast':  # cai rápido e assenta
        return f1 + (f0 - f1) * np.exp(-t * 6.0)
    return f0 + (f1 - f0) * t


def env_exp(dur, decay, attack=0.002):
    t = time_axis(dur)
    env = np.exp(-t / decay)
    if attack > 0:
        env *= np.clip(t / attack, 0.0, 1.0)
    return env


def adsr(dur, a=0.005, d=0.05, s=0.6, r=0.1):
    """Envelope ADSR com curvas suaves (r = cauda no fim do som)."""
    n = n_of(dur)
    t = np.arange(n) / SR
    env = np.empty(n)
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    for i in range(n):
        ti = t[i]
        if i < na:
            v = (ti / a) ** 0.7 if a > 0 else 1.0
        elif i < na + nd:
            v = s + (1 - s) * math.exp(-5.0 * (ti - a) / max(d, 1e-6))
        else:
            v = s
        if i > n - nr:
            v *= ((n - i) / nr) ** 1.6
        env[i] = v
    return env


def release(dur, part=0.3):
    """Envelope que fica em 1 e desce suave até 0 na última `part` do som
    (para sinos e anéis terminarem sem corte)."""
    t = np.linspace(0.0, 1.0, n_of(dur))
    return np.clip((1.0 - t) / part, 0.0, 1.0) ** 2


def vibrato(freq, rate=6.0, depth_cents=12.0, delay=0.0):
    t = np.arange(len(freq)) / SR
    ramp = np.clip((t - delay) / 0.08, 0.0, 1.0)
    return freq * cents(depth_cents * ramp * np.sin(2 * np.pi * rate * t))


def steps_freq(notes, step_time, dur, glide=0.0):
    """Arpejo: cada nota por `step_time` s (a última fica até o fim)."""
    n = n_of(dur)
    out = np.empty(n)
    per = n_of(step_time)
    for i in range(n):
        out[i] = notes[min(i // per, len(notes) - 1)]
    if glide > 0:
        out = lowpass(out, 1.0 / glide, stages=1)
    return out


# ---------------------------------------------------------------- efeitos

def soft_clip(x, drive=1.5):
    return np.tanh(x * drive) / np.tanh(drive)


def crush(x, bits=6, hold=1):
    """Redução de bits (e de taxa, com `hold`): o "grão" 8-bit."""
    levels = 2 ** (bits - 1)
    y = np.round(x * levels) / levels
    if hold > 1:
        y = np.repeat(y[::hold], hold)[:len(x)]
    return y


def _comb(x, delay, gain):
    y = np.copy(x)
    for start in range(delay, len(x), delay):
        end = min(start + delay, len(x))
        y[start:end] += gain * y[start - delay:end - delay]
    return y


def _allpass(x, delay, gain):
    y = np.zeros_like(x)
    xd = np.concatenate([np.zeros(delay), x])[:len(x)]
    y[:delay] = -gain * x[:delay] + xd[:delay]
    for start in range(delay, len(x), delay):
        end = min(start + delay, len(x))
        y[start:end] = -gain * x[start:end] + xd[start:end] + gain * y[start - delay:end - delay]
    return y


def reverb(x, mix=0.15, size=1.0, damp=4500.0, tail=0.5):
    """Reverb curta (Schroeder): 4 pentes + 2 passa-tudo. `tail` (s) é o
    espaço extra no fim para a cauda soar inteira."""
    x = np.concatenate([tail_fade(x), np.zeros(n_of(tail))])
    wet = np.zeros_like(x)
    for ms, g in ((29.7, 0.77), (37.1, 0.74), (41.1, 0.71), (43.7, 0.69)):
        wet += _comb(x, int(ms * size * SR / 1000), g)
    for ms, g in ((5.0, 0.7), (1.7, 0.7)):
        wet = _allpass(wet, int(ms * SR / 1000), g)
    wet = lowpass(wet * 0.25, damp)
    return x * (1.0 - mix) + wet * mix


def echo(x, delay=0.11, feedback=0.35, mix=0.3, repeats=4, damp=3500.0):
    d = n_of(delay)
    x = tail_fade(x)
    out = np.concatenate([x, np.zeros(d * repeats)])
    tap = np.concatenate([x, np.zeros(d * repeats)])
    for i in range(1, repeats + 1):
        tap = lowpass(np.concatenate([np.zeros(d), tap[:-d]]), damp)
        out += tap * mix * feedback ** (i - 1)
    return out


def place(dst, src, at):
    start = n_of(at) if at > 0 else 0
    src = tail_fade(src)
    end = min(start + len(src), len(dst))
    dst[start:end] += src[:end - start]
    return dst


def pad(x, dur):
    n = n_of(dur)
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros(n - len(x))])


def mix(*layers):
    """Soma camadas (array ou (array, ganho, início s)) no tamanho da maior."""
    items = []
    for layer in layers:
        if isinstance(layer, tuple):
            arr, gain = layer[0], layer[1]
            at = layer[2] if len(layer) > 2 else 0.0
        else:
            arr, gain, at = layer, 1.0, 0.0
        items.append((arr, gain, at))
    n = max(n_of(at) + len(arr) for arr, _, at in items)
    out = np.zeros(n)
    for arr, gain, at in items:
        place(out, tail_fade(arr) * gain, at)
    return out


def tail_fade(x, dur=0.006):
    """Fade curtinho no fim de uma camada: se ela acaba ainda soando
    (um envelope que não chegou a zero), o corte seco viraria estalo."""
    k = min(n_of(dur), len(x) // 2)
    if k < 2:
        return x
    y = np.copy(x)
    y[-k:] *= np.linspace(1.0, 0.0, k)
    return y


def finish(x, loop=False):
    """Tira DC, faz fades, corta o silêncio do fim e normaliza com folga."""
    x = np.asarray(x, dtype=float)
    if loop:
        x = x - np.mean(x)  # sem filtro: o filtro quebraria a emenda do loop
    else:
        x = highpass(x, 25.0)
        # corta a cauda inaudível (abaixo de -54 dB do pico)
        peak = np.max(np.abs(x)) + 1e-12
        loud = np.nonzero(np.abs(x) > peak * 0.002)[0]
        if len(loud):
            x = x[:min(loud[-1] + n_of(0.01), len(x))]
        fi, fo = n_of(FADE_IN), min(n_of(FADE_OUT), len(x) // 4)
        x[:fi] *= np.linspace(0.0, 1.0, fi)
        x[-fo:] *= np.linspace(1.0, 0.0, fo) ** 1.5
    peak = np.max(np.abs(x)) + 1e-12
    return x * (10 ** (PEAK_DB / 20.0)) / peak


def make_loop(render, length):
    """Loop sem costura: renderiza 3 voltas, pega a do meio e emenda o
    começo com a continuação do fim (crossfade de 30 ms)."""
    full = render(length * 3)
    n = n_of(length)
    mid = np.copy(full[n:2 * n])
    xf = n_of(0.03)
    after = full[2 * n:2 * n + xf]
    w = np.linspace(0.0, 1.0, xf)
    mid[:xf] = after * (1.0 - w) + mid[:xf] * w
    return mid


# ---------------------------------------------------------------- metal e laser
# (dez/2026, o dono: "sons bobos, mais metálicos; espadas mais parecidas com laser")

def plate(freq, dur, rng, decay=0.12, bright=1.0):
    """Impacto de armadura pesada: "tunc" seco e abafado, não "plim".
    O dono achou a 1ª versão (parciais soando 0,1 s) parecida com bater em
    panela: agora o metal é grave, abafado e morre em ~30 ms, com o corpo
    vindo de um baque de ruído filtrado."""
    f = freq * 0.45
    short = min(decay, 0.035) * 0.8
    ring = metal(f, dur, short, rng, ratios=(1.0, 1.59, 2.14, 2.65), bright=0.6 * bright)
    ring = lowpass(ring, 1800, stages=2)
    body = bandpass(noise(dur, rng), f * 2.2, 0.9) * env_exp(dur, 0.018, 0.001)
    knock = osc(sweep(f * 1.4, f * 0.7, 0.05, 'fast'), kind='sine') * env_exp(0.05, 0.015)
    return mix((ring, 0.55), (body, 0.8), (knock, 0.7))


def servo(f0, f1, dur, rng):
    """Motor elétrico/servo: serrote com engrenagem (trepidação) e filtro."""
    t = time_axis(dur)
    f = sweep(f0, f1, dur, 'exp')
    gear = 0.65 + 0.35 * np.sign(np.sin(2 * np.pi * np.cumsum(f / 6.0) / SR))
    return lowpass(osc(f, kind='saw') * gear, 2400) * adsr(dur, 0.004, 0.04, 0.6, dur * 0.35)


def saber_hum(f, dur):
    """Zumbido de lâmina laser: duas serras desafinadas em batimento lento,
    filtradas por um pente (o "zzzm" característico)."""
    a = osc(f, dur, 'saw') if np.isscalar(f) else osc(f, kind='saw')
    b = osc(f * 1.012, dur, 'saw') if np.isscalar(f) else osc(f * 1.012, kind='saw')
    hum = a + 0.8 * b
    d = n_of(0.0027)
    comb = np.copy(hum)
    comb[d:] += 0.7 * hum[:-d]
    return lowpass(comb, 3800)


# ---------------------------------------------------------------- receitas
# Cada receita recebe um gerador aleatório (semente própria) e devolve o
# som cru; `finish` normaliza. Mixagem no jogo fica em RECIPES.

def r_jump(rng):
    d = 0.22
    hiss = svf(noise(d, rng), sweep(1800, 5200, d, 'exp'), q=1.8, mode='bp') * env_exp(d, 0.05, 0.002)
    motor = servo(260, 620, 0.16, rng)
    clink = plate(820, 0.14, rng, 0.03)
    sub = osc(sweep(130, 70, 0.06), kind='sine') * env_exp(0.06, 0.02)
    return reverb(mix((hiss, 0.55), (motor, 0.4), (clink, 0.35), (sub, 0.55)), 0.07, tail=0.15)


def _land(rng, heavy):
    d = 0.4 if heavy else 0.22
    thud = osc(sweep(120 if heavy else 150, 38 if heavy else 60, d, 'fast'), kind='sine') \
        * env_exp(d, 0.11 if heavy else 0.05)
    dust = lowpass(noise(d, rng), 900 if heavy else 1400) * env_exp(d, 0.06 if heavy else 0.03)
    clank = plate(240 if heavy else 430, d, rng, 0.12 if heavy else 0.06)
    hiss = highpass(noise(0.12, rng), 3000) * env_exp(0.12, 0.03)  # amortecedor hidráulico
    layers = [(thud, 1.0), (dust, 0.4), (clank, 0.45 if heavy else 0.35), (hiss, 0.15, 0.01)]
    if heavy:
        layers.append((_gravel(rng, 0.3, 50, 1500, 4500), 0.3, 0.02))
    return reverb(soft_clip(mix(*layers), 1.3), 0.08, tail=0.18)


def r_land(rng):
    return _land(rng, False)


def r_land_heavy(rng):
    return _land(rng, True)


def r_dash(rng):
    d = 0.32
    fc = sweep(600, 3800, d, 'exp')
    whoosh = svf(noise(d, rng), fc, q=1.6, mode='bp') * adsr(d, 0.03, 0.1, 0.55, 0.15)
    hum_f = sweep(95, 140, d)
    hum = lowpass(chorus(hum_f, kind='saw', detune=14), 900) * adsr(d, 0.01, 0.1, 0.5, 0.15)
    zap = lowpass(osc(sweep(300, 1100, d), kind='pulse', duty=0.125), 2500) * env_exp(d, 0.08)
    sparks = bandpass(crackle(d, rng, 90, 0.0015), 3000, 0.8) * adsr(d, 0.02, 0.1, 0.6, 0.15)
    kick = osc(sweep(140, 60, 0.06), kind='sine') * env_exp(0.06, 0.02)
    return reverb(mix((whoosh, 0.9), (hum, 0.45), (zap, 0.18), (sparks, 0.35), (kick, 0.5)), 0.1, tail=0.2)


def _gravel(rng, dur, count, lo=1200, hi=5000):
    """Cascalho: grãos curtinhos de ruído em alturas diferentes."""
    out = np.zeros(n_of(dur))
    for _ in range(count):
        at = rng.uniform(0, dur) ** 1.6 / dur ** 0.6
        length = rng.uniform(0.004, 0.018)
        grain = bandpass(noise(length, rng), rng.uniform(lo, hi), 2.0) * env_exp(length, length / 3)
        place(out, grain * rng.uniform(0.3, 1.0) * (1.0 - at / dur) ** 0.5, at)
    return out


def r_wall_slide(rng):
    def render(dur):
        t = time_axis(dur)
        # "trepidação" de mão metálica raspando: 22 batidas por segundo
        judder = 0.45 + 0.55 * np.abs(np.sin(np.pi * 22.0 * t)) ** 3
        grit = svf(noise(dur, rng), 2600 + 700 * np.sin(2 * np.pi * 2.0 * t), q=2.2, mode='bp')
        grit = lowpass(grit, 6000)
        grains = lowpass(_gravel(rng, dur, int(dur * 50), 1800, 4500), 6000)
        squeal = osc(vibrato(np.full(n_of(dur), 1320.0), 6.0, 20.0), kind='tri')
        low = lowpass(noise(dur, rng), 350, stages=2)
        return grit * judder * 0.8 + grains * 0.45 + squeal * 0.04 + low * 0.5 * judder
    return make_loop(render, 0.5)


def r_wall_jump(rng):
    d = 0.3
    clank = plate(560, d, rng, 0.08, bright=1.1)
    kick = osc(sweep(170, 70, 0.07), kind='sine') * env_exp(0.07, 0.025)
    hiss = svf(noise(0.2, rng), sweep(2000, 5000, 0.2, 'exp'), q=1.8, mode='bp') * env_exp(0.2, 0.05)
    motor = servo(300, 700, 0.14, rng)
    return reverb(mix((clank, 0.6), (kick, 0.55), (hiss, 0.45, 0.02), (motor, 0.3, 0.02)), 0.09, tail=0.18)


def r_hurt(rng):
    d = 0.5
    hit = osc(sweep(190, 55, 0.18, 'fast'), kind='sine') * env_exp(0.18, 0.06)
    crack = highpass(noise(0.05, rng), 1200) * env_exp(0.05, 0.012)
    clang = metal(380, 0.25, 0.06, rng)
    # Glitch robótico: altura saltando (sample & hold), cortes e grão 8-bit.
    glitch_notes = [note(n) for n in ('E5', 'A#4', 'D5', 'G#4', 'C5', 'F#4', 'A4')]
    gf = steps_freq(glitch_notes, 0.028, 0.34)
    gf = gf * sweep(1.0, 0.6, 0.34)
    glitch = osc(gf, kind='pulse', duty=0.25)
    gate = (np.floor(np.arange(len(glitch)) / n_of(0.018)) % 3 != 1).astype(float)
    glitch = crush(lowpass(glitch * gate, 3500), bits=5, hold=3) * adsr(0.34, 0.002, 0.1, 0.6, 0.12)
    return reverb(mix((hit, 0.9), (crack, 0.5), (clang, 0.3), (glitch, 0.4, 0.03)), 0.1, tail=0.2)


def r_death(rng):
    d = 1.25
    f = sweep(440, 38, d, 'exp')
    trem_rate = sweep(18, 3, d, 'lin')
    trem = 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(trem_rate) / SR)
    body = chorus(f, kind='saw', detune=12) * 0.6 + osc(f * 0.5, kind='pulse', duty=0.3) * 0.4
    body = svf(body, sweep(6000, 180, d, 'exp'), q=1.1) * trem * adsr(d, 0.005, 0.2, 0.8, 0.35)
    stutter_gate = (np.floor(np.arange(n_of(0.25)) / n_of(0.03)) % 2 == 0).astype(float)
    stutter = crush(osc(note('A5'), 0.25, 'pulse', 0.125), 4, 4) * stutter_gate * env_exp(0.25, 0.1)
    thump = osc(sweep(90, 30, 0.4, 'fast'), kind='sine') * env_exp(0.4, 0.15)
    hiss = lowpass(noise(d, rng), 2000) * adsr(d, 0.4, 0.3, 0.3, 0.4)
    out = mix((body, 0.8), (stutter, 0.25), (hiss, 0.12), (thump, 0.7, d - 0.35))
    return reverb(out, 0.18, size=1.2, tail=0.5)


def _shot(rng, f0, f1, d, duty0, sub_f, weight):
    f = sweep(f0, f1, d, 'fast')
    duty = np.linspace(duty0, 0.5, len(f))
    zap = lowpass(chorus(f, kind='pulse', duty=duty, detune=10), 5500) * env_exp(d, d * 0.35, 0.001)
    body = osc(sweep(sub_f, sub_f * 0.5, d, 'fast'), kind='sine') * env_exp(d, d * 0.3)
    click = highpass(noise(0.005, rng), 3000)
    hum = lowpass(osc(sweep(f0 * 0.25, f1 * 0.25, d), kind='saw'), 1200) * env_exp(d, d * 0.4)
    return mix((zap, 0.6), (body, 0.55 * weight), (click, 0.3), (hum, 0.25))


def r_shoot_small(rng):
    return reverb(_shot(rng, 1500, 520, 0.15, 0.125, 320, 0.8), 0.06, tail=0.12)


def r_shoot_medium(rng):
    d = 0.32
    core = _shot(rng, 1050, 300, d, 0.2, 200, 1.0)
    burst = svf(noise(d, rng), sweep(4000, 600, d), q=1.0, mode='bp') * env_exp(d, 0.07)
    return reverb(mix((core, 1.0), (burst, 0.35)), 0.1, tail=0.2)


def r_shoot_large(rng):
    d = 0.6
    boom = osc(sweep(130, 38, d, 'fast'), kind='sine') * env_exp(d, 0.18)
    blast = svf(noise(d, rng), sweep(5500, 300, d, 'exp'), q=0.9) * env_exp(d, 0.12, 0.003)
    root = sweep(720, 170, d, 'fast')
    chord = chorus(root, kind='pulse', duty=0.3, detune=12) + 0.7 * chorus(root * 1.5, kind='pulse', duty=0.25, detune=-9)
    chord = lowpass(chord, 3000) * env_exp(d, 0.16, 0.002)
    sparks = bandpass(crackle(0.3, rng, 120, 0.0015), 3500, 0.8) * env_exp(0.3, 0.1)
    out = soft_clip(mix((boom, 1.0), (blast, 0.5), (chord, 0.35), (sparks, 0.25)), 1.6)
    return reverb(out, 0.14, size=1.1, tail=0.35)


def r_charge_loop(rng):
    # Zumbido quente que pulsa (duas vozes em 220/222 Hz batem 2x por volta),
    # arpejo elétrico baixinho por cima e estalos. Tudo fecha em 0,5 s.
    def render(dur):
        t = time_axis(dur)
        hum = lowpass(osc(220, dur, 'saw') + osc(222, dur, 'saw') + 0.6 * osc(110, dur, 'pulse', 0.3), 1300)
        wob = 0.75 + 0.25 * np.sin(2 * np.pi * 8.0 * t)
        arp = steps_freq([note('A5'), note('C#6'), note('E6'), note('A6')] * int(dur * 2 + 1), 0.0625, dur)
        arp_v = lowpass(osc(arp, kind='pulse', duty=0.25), 3500) * (0.6 + 0.4 * np.sin(2 * np.pi * 16 * t) ** 2)
        shimmer = osc(1320, dur, 'sine') * (0.5 + 0.5 * np.sin(2 * np.pi * 4 * t))
        sparks = bandpass(crackle(dur, rng, 40, 0.0012), 4000, 0.9)
        return hum * wob * 0.55 + arp_v * 0.16 + shimmer * 0.07 + sparks * 0.3
    return make_loop(render, 0.5)


def _ding(rng, root, arp, d, bright):
    t = time_axis(d)
    bell = np.zeros_like(t)
    for ratio, amp, dec in ((1.0, 1.0, 0.35), (2.0, 0.5, 0.2), (3.01, 0.25, 0.12), (4.2, 0.15 * bright, 0.08)):
        bell += amp * np.sin(2 * np.pi * root * ratio * t) * np.exp(-t / (dec * d * 2.5))
    bell *= release(d, 0.35)
    blips = lowpass(osc(steps_freq(arp, 0.03, 0.12), kind='pulse', duty=0.25), 5000) * env_exp(0.12, 0.08)
    return echo(mix((bell, 0.8), (blips, 0.35)), 0.09, 0.3, 0.25, 3)


def r_charge_level1(rng):
    return _ding(rng, note('E6'), [note('A5'), note('C#6'), note('E6')], 0.35, 0.8)


def r_charge_level2(rng):
    d = 0.5
    ding = _ding(rng, note('A6'), [note('E6'), note('A6'), note('C#7'), note('E7')], d, 1.2)
    sweep_up = lowpass(osc(sweep(600, 2400, 0.12), kind='saw'), 4000) * env_exp(0.12, 0.05)
    return reverb(mix((ding, 1.0), (sweep_up, 0.15)), 0.12, tail=0.3)


def aurora_band(rng, duration, center, q):
    """Ruído em banda com energia uniforme entre as camadas."""
    samples = bandpass(noise(duration, rng), center, q)
    return samples / samples.std()


def aurora_field(rng, t, rate):
    """Duas frequências próximas e seus harmônicos formam o corpo da lâmina."""
    drift = .009*np.sin(t*29) + .005*np.sin(t*53)
    phase = np.cumsum(rate * (1 + drift)) * (2*np.pi / SR)
    a, b = 99*phase, 121.7*phase
    hum = (np.sin(a) + .48*np.sin(2*a+.3) + .2*np.sin(4*a) + .14*np.sin(6*a+1.3)
           + .65*np.sin(b+.4*np.sin(a)) + .18*np.sin(3*b) + .12*np.sin(5*b)
           + .07*np.sin(8*b))
    grain = bandpass(rng.standard_normal(len(t)), 445, 1.25)
    return (.31*np.tanh(hum*1.12) + .052*np.sin(3*a+.8*np.sin(2*b))
            + .028*np.sin(6*a+.9*np.sin(2*b)) + .025*grain/grain.std())


def aurora_hum(rng):
    return make_loop(lambda d: aurora_field(rng, np.arange(n_of(d))/SR, 1.), .6)


def aurora_jet(rng):
    """Ignição curta, fluxo de ar e ressonância da turbina da Forma Base."""
    d = .45
    t = np.arange(n_of(d)) / SR
    pressure = (1-np.exp(-t/.012))*np.exp(-t/.19)
    release = np.clip((d-t)/.16, 0., 1.)
    blast = (.28*aurora_band(rng, d, 310, .95)
             + .14*aurora_band(rng, d, 1250, 1.3)
             + .07*aurora_band(rng, d, 4700, .8))
    whine = 510 + 1140*np.exp(-t/.06) + 74*np.sin(11*t)
    rotor = osc(whine, kind='sine') + .26*osc(whine*1.51, kind='sine')
    body = osc(90+152*np.exp(-t/.055), kind='sine')
    air = aurora_band(rng, d, 2400, .85) * np.exp(-((t-.123)/.10)**2)
    return release*np.tanh((blast*.76+.22*rotor+.34*body)*pressure + .055*air)


def aurora_cut(rng, duration, peak, width, weight):
    """Aproximação e afastamento da lâmina em torno do instante de corte."""
    t = np.arange(n_of(duration)) / SR
    u = (t - peak) / width
    arc = np.exp(-u*u) * weight
    rate = 1 + weight*(.57*np.exp(-((u+.39)/.68)**2) - .22*np.exp(-((u-.74)/.68)**2))
    air = (.09*aurora_band(rng, duration, 430, 1.)
           + .038*aurora_band(rng, duration, 1600, 1.)
           + .016*aurora_band(rng, duration, 5350, 1.4))
    return np.tanh(1.35 * arc * (aurora_field(rng, t, rate) + air))


def aurora_switch(rng, opening):
    d = .22 if opening else .26
    t = np.arange(n_of(d)) / SR
    pulse = np.exp(-((t-.075)/.064)**2 if opening else -((t-.095)/.075)**2)
    freq = 215 + (660 if opening else 290)*pulse
    spark = (.13*aurora_band(rng, d, 1400, .7)
             + .066*aurora_band(rng, d, 4900, 1.) + .19*osc(freq, kind='sine'))
    if opening:
        spark += .20*np.exp(-((t-.046)/.020)**2)*osc(600+2400*np.exp(-45*t), kind='sine')
        rate = 1 + .39*pulse
    else:
        rate = 1 - .46*np.minimum(t/.24, 1)
    return np.tanh(1.35*pulse*(spark + .53*aurora_field(rng, t, rate)))


def aurora_hit(rng):
    d = .19
    t = np.arange(n_of(d)) / SR
    spark = bandpass(noise(d, rng), 4450, .8) * np.exp(-t*35)
    snap = bandpass(noise(d, rng), 1470, .65) * np.exp(-t*21)
    shock = osc(90+180*np.exp(-t*105), kind='sine') * np.exp(-t*29)
    return np.tanh(1.35*(.82*spark + 1.44*snap + .5*shock))


def r_slash(rng):
    # Lâmina laser cortando o ar: zumbido grave que sobe e desce de altura
    # com o movimento (efeito Doppler), chiado elétrico e um "fiiu" agudo.
    d = 0.34
    t = np.linspace(0.0, 1.0, n_of(d))
    swing = np.sin(np.pi * np.clip(t * 1.15, 0.0, 1.0)) ** 1.5   # cresce e some
    f = 92.0 * (1.0 + 0.55 * swing)
    hum = saber_hum(f, d) * (0.25 + 0.75 * swing)
    buzz = bandpass(osc(f * 4.0, kind='pulse', duty=0.1), 1800, 0.9) * swing
    whine = osc(sweep(1400, 2600, d, 'exp') * (1.0 + 0.2 * swing), kind='saw')
    whine = bandpass(whine, 2600, 2.0) * swing ** 2
    air = svf(noise(d, rng), 1500 + 4500 * swing, q=1.5, mode='bp') * swing
    sizzle = bandpass(crackle(d, rng, 160, 0.0008), 5000, 0.9) * swing
    out = mix((hum, 0.8), (buzz, 0.3), (whine, 0.18), (air, 0.3), (sizzle, 0.2))
    return reverb(soft_clip(out, 1.4), 0.1, tail=0.18)


def r_slash_hit(rng):
    # Laser rasgando metal: estalo, "bzzt" elétrico, clangor e chiado.
    d = 0.32
    crack = highpass(noise(0.02, rng), 2500) * env_exp(0.02, 0.005)
    zap_f = sweep(180, 70, 0.18, 'fast')
    zap = saber_hum(zap_f, 0.18) * env_exp(0.18, 0.07)
    clang = plate(760, d, rng, 0.09, bright=1.2)
    sizzle = bandpass(crackle(0.25, rng, 260, 0.0008), 4200, 0.8) * env_exp(0.25, 0.08)
    thump = osc(sweep(170, 60, 0.1, 'fast'), kind='sine') * env_exp(0.1, 0.035)
    out = mix((crack, 0.5), (zap, 0.6), (clang, 0.45), (sizzle, 0.4), (thump, 0.7))
    return reverb(soft_clip(out, 1.5), 0.1, tail=0.2)


def r_punch(rng):
    d = 0.24
    whoosh = svf(noise(d, rng), sweep(300, 1400, d, 'exp'), q=1.4, mode='bp') * adsr(d, 0.03, 0.06, 0.5, 0.12)
    motor = servo(110, 240, d, rng)
    hiss = highpass(noise(0.08, rng), 3500) * env_exp(0.08, 0.02)  # pistão do braço
    return reverb(mix((whoosh, 0.8), (motor, 0.45), (hiss, 0.25)), 0.06, tail=0.12)


def r_punch_hit(rng):
    d = 0.38
    sub = osc(sweep(130, 40, d, 'fast'), kind='sine') * env_exp(d, 0.09)
    thud = lowpass(noise(d, rng), 1500) * env_exp(d, 0.045)
    clang = plate(260, d, rng, 0.14, bright=1.1)
    crack = highpass(noise(0.01, rng), 2500)
    out = soft_clip(mix((sub, 1.0), (thud, 0.5), (clang, 0.6), (crack, 0.3)), 2.0)
    return reverb(out, 0.1, tail=0.18)


def r_slam(rng):
    d = 0.95
    boom = osc(sweep(85, 28, d, 'fast'), kind='sine') * env_exp(d, 0.3)
    rumble = svf(noise(d, rng), sweep(3000, 140, d, 'exp'), q=0.8) * env_exp(d, 0.25, 0.004)
    clank = metal(210, 0.4, 0.1, rng)
    gravel = _gravel(rng, 0.7, 140, 900, 5000)
    out = soft_clip(mix((boom, 1.0), (rumble, 0.7), (clank, 0.3), (gravel, 0.45, 0.03)), 1.8)
    return reverb(out, 0.15, size=1.3, tail=0.45)


def r_form_change(rng):
    d = 0.95
    arp_notes = [note(n) for n in ('C5', 'E5', 'G5', 'B5', 'D6', 'E6', 'G6', 'B6', 'D7')]
    arp = steps_freq(arp_notes, 0.04, 0.5)
    arp_v = lowpass(chorus(arp, kind='pulse', duty=0.25, detune=10), 6000) * adsr(0.5, 0.002, 0.1, 0.7, 0.15)
    riser = svf(noise(0.55, rng), sweep(500, 9000, 0.55, 'exp'), q=2.5, mode='bp') * adsr(0.55, 0.3, 0.1, 0.8, 0.15)
    t = time_axis(0.6)
    shimmer = np.zeros_like(t)
    for f in (note('C7'), note('G7'), note('E7')):
        shimmer += np.sin(2 * np.pi * f * t) * np.exp(-t / 0.22)
    shimmer *= (0.6 + 0.4 * np.sin(2 * np.pi * 14 * t)) * np.clip(t / 0.015, 0.0, 1.0)
    whirr = lowpass(osc(sweep(90, 360, 0.5), kind='saw'), 1200) * adsr(0.5, 0.02, 0.1, 0.6, 0.2)
    out = mix((arp_v, 0.5), (riser, 0.4), (whirr, 0.25), (shimmer, 0.14, 0.42))
    return reverb(echo(out, 0.1, 0.3, 0.2, 3), 0.15, tail=0.3)


def r_form_denied(rng):
    d1 = 0.09
    a = osc(185, d1, 'pulse', 0.5) * adsr(d1, 0.002, 0.02, 0.8, 0.02)
    b = osc(139, 0.14, 'pulse', 0.5) * adsr(0.14, 0.002, 0.03, 0.8, 0.05)
    out = lowpass(mix((a, 1.0), (b, 1.0, d1 + 0.02)), 2200)
    return reverb(crush(out, 6), 0.06, tail=0.1)


def _footstep(rng, f):
    d = 0.1
    tap = lowpass(noise(0.02, rng), 2500) * env_exp(0.02, 0.005)
    body = osc(sweep(f, f * 0.5, d, 'fast'), kind='sine') * env_exp(d, 0.02)
    clank = plate(f * 3.4, d, rng, 0.025)
    whirr = servo(f * 2.0, f * 2.6, 0.05, rng)  # junta do joelho
    return mix((tap, 0.4), (body, 0.7), (clank, 0.35), (whirr, 0.12))


def r_footstep_1(rng):
    return _footstep(rng, 180)


def r_footstep_2(rng):
    return _footstep(rng, 160)


def r_hit_enemy(rng):
    d = 0.24
    clang = plate(520, d, rng, 0.07, bright=1.1)
    crack = bandpass(noise(0.03, rng), 3000, 0.7) * env_exp(0.03, 0.008)
    thump = osc(sweep(220, 90, 0.08, 'fast'), kind='sine') * env_exp(0.08, 0.025)
    sizzle = bandpass(crackle(0.12, rng, 180, 0.0008), 4000, 0.8) * env_exp(0.12, 0.04)
    return reverb(mix((clang, 0.6), (crack, 0.5), (thump, 0.6), (sizzle, 0.25)), 0.06, tail=0.12)


def r_shield_block(rng):
    d = 0.4
    t = time_axis(d)
    ring = metal(2150, d, 0.18, rng, ratios=(1.0, 1.52, 2.43, 3.6), bright=0.8)
    ring *= (1.0 + 0.08 * np.sin(2 * np.pi * 9 * t)) * release(d, 0.4)
    click = highpass(noise(0.004, rng), 4000)
    low = osc(sweep(400, 250, 0.05), kind='tri') * env_exp(0.05, 0.015)
    return reverb(mix((ring, 0.6), (click, 0.35), (low, 0.25)), 0.12, tail=0.2)


def r_enemy_explode(rng):
    d = 0.65
    boom = osc(sweep(110, 32, d, 'fast'), kind='sine') * env_exp(d, 0.14)
    blast = svf(noise(d, rng), sweep(4500, 250, d, 'exp'), q=0.9) * env_exp(d, 0.13, 0.002)
    debris = _gravel(rng, 0.5, 60, 1500, 5000)
    out = mix((boom, 1.0), (blast, 0.75), (debris, 0.35, 0.02))
    out = crush(soft_clip(out, 1.6), 6, 2)
    return reverb(out, 0.12, tail=0.3)


def r_boss_hit(rng):
    d = 0.3
    clang = metal(250, d, 0.1, rng, bright=0.9)
    sub = osc(sweep(110, 45, 0.18, 'fast'), kind='sine') * env_exp(0.18, 0.06)
    crack = bandpass(noise(0.05, rng), 2200, 0.7) * env_exp(0.05, 0.012)
    zap = lowpass(osc(sweep(600, 200, 0.1), kind='pulse', duty=0.25), 2500) * env_exp(0.1, 0.03)
    out = soft_clip(mix((clang, 0.55), (sub, 0.9), (crack, 0.45), (zap, 0.2)), 1.5)
    return reverb(out, 0.1, tail=0.2)


def r_boss_explode(rng):
    d = 1.8
    out = np.zeros(n_of(d))
    for at, f, gain in ((0.0, 90, 0.7), (0.18, 75, 0.8), (0.42, 60, 1.0)):
        dd = d - at
        boom = osc(sweep(f, 24, dd, 'fast'), kind='sine') * env_exp(dd, 0.3)
        blast = svf(noise(dd, rng), sweep(5000, 120, dd, 'exp'), q=0.8) * env_exp(dd, 0.28, 0.003)
        place(out, (boom + blast * 0.8) * gain, at)
    rumble = lowpass(noise(d, rng), 220, stages=2) * adsr(d, 0.3, 0.3, 0.7, 0.8)
    debris = _gravel(rng, 1.2, 160, 900, 5000)
    out = mix((out, 1.0), (rumble, 1.2), (debris, 0.3, 0.45))
    out = soft_clip(out, 1.8)
    return reverb(out, 0.22, size=1.4, tail=0.8)


def r_boss_warn(rng):
    d = 0.42
    t = time_axis(d)
    f1 = sweep(1760, 1975, d)
    glint = osc(f1, kind='sine') + 0.6 * osc(f1 * 1.5, kind='sine')
    glint *= adsr(d, 0.01, 0.1, 0.5, 0.2) * (0.7 + 0.3 * np.sin(2 * np.pi * 22 * t))
    tones = steps_freq([note('A5'), note('E6')], 0.07, 0.16)
    blip = lowpass(osc(tones, kind='pulse', duty=0.25), 4000) * adsr(0.16, 0.002, 0.03, 0.7, 0.03)
    shing = svf(noise(0.25, rng), sweep(3000, 9000, 0.25), q=3.0, mode='bp') * env_exp(0.25, 0.08)
    return reverb(mix((glint, 0.35), (blip, 0.5), (shing, 0.25)), 0.12, tail=0.2)


def r_quake(rng):
    d = 0.65
    t = time_axis(d)
    rumble = lowpass(noise(d, rng), 260, stages=2) * (0.6 + 0.4 * np.sin(2 * np.pi * 18 * t))
    sub = osc(sweep(62, 45, d), kind='sine')
    env = adsr(d, 0.01, 0.15, 0.6, 0.3)
    gravel = _gravel(rng, 0.55, 60, 800, 3500)
    crack = highpass(noise(0.02, rng), 1000) * env_exp(0.02, 0.006)
    out = mix((rumble * env, 1.3), (sub * env, 0.7), (gravel, 0.35), (crack, 0.4))
    return reverb(soft_clip(out, 1.4), 0.1, tail=0.25)


def r_boss_roar(rng):
    d = 1.15
    pitch = np.concatenate([sweep(55, 80, 0.3, 'exp'), sweep(80, 46, d - 0.3, 'exp')])[:n_of(d)]
    growl = 1.0 + 0.35 * np.sin(2 * np.pi * 31 * time_axis(d))
    src = (osc(pitch * growl ** 0.1, kind='saw') + osc(pitch * 1.5 * cents(7), kind='saw') * 0.6
           + osc(pitch * 2 * cents(-6), kind='pulse', duty=0.3) * 0.5)
    vowel = np.concatenate([sweep(500, 800, 0.35), sweep(800, 450, d - 0.35)])[:n_of(d)]
    form = svf(src, vowel, q=4.0, mode='bp') + 0.7 * svf(src, vowel * 1.75, q=5.0, mode='bp')
    form *= growl
    breath = svf(noise(d, rng), vowel * 2.5, q=1.5, mode='bp') * 0.3
    env = adsr(d, 0.08, 0.2, 0.75, 0.4)
    out = soft_clip((form + breath + lowpass(src, 300) * 0.4) * env, 2.2)
    out = crush(out, 7, 2)
    return reverb(out, 0.2, size=1.3, tail=0.5)


def aurora_horn(rng):
    # Duas cornetas eletromecânicas. Primeiro toque curto, segundo sustentado.
    def honk(d):
        t = time_axis(d)
        detune = 1 - .047*np.exp(-t/.018) - .018*np.exp((t-d)/.024)
        sound = .12 * bandpass(noise(d, rng), 1600)
        for hz in (403, 508):
            phase = 2*np.pi*hz*np.cumsum(detune)/SR
            sound += np.sin(phase) + .65*np.sin(2*phase) + .3*np.sin(3*phase)
        return np.tanh(sound*.68)*adsr(d, .012, .025, .87, .038)
    pair = np.concatenate([honk(.145), np.zeros(n_of(.075)), honk(.32)])
    return echo(pair, delay=.089, feedback=.26, mix=.19, repeats=2)


def r_checkpoint(rng):
    # Farol do pai acendendo: um acorde quente que abre devagar (Lá maior
    # com 9ª, notas entrando de baixo para cima), vibrato suave e um sino.
    d = 1.6
    chord = ('A3', 'E4', 'A4', 'C#5', 'E5', 'B5')
    out = np.zeros(n_of(d))
    for i, name in enumerate(chord):
        at = i * 0.07
        dd = d - at
        f = vibrato(np.full(n_of(dd), note(name)), 5.0, 9.0, delay=0.25)
        voice = osc(f, kind='tri') * 0.7 + lowpass(chorus(f, kind='pulse', duty=0.25, detune=7), 2600) * 0.35
        voice *= adsr(dd, 0.06, 0.3, 0.55, 0.7) * (0.9 if i < 3 else 0.6)
        place(out, voice, at)
    t = time_axis(1.2)
    bell = np.zeros_like(t)
    for ratio, amp in ((1.0, 1.0), (2.0, 0.4), (3.0, 0.2)):
        bell += amp * np.sin(2 * np.pi * note('E6') * ratio * t) * np.exp(-t / (0.5 / ratio))
    power_up = lowpass(osc(sweep(60, 220, 0.3), kind='saw'), 900) * adsr(0.3, 0.05, 0.1, 0.5, 0.12)
    hum = lowpass(osc(110, d, 'saw'), 500) * adsr(d, 0.3, 0.2, 0.4, 0.6)
    out = mix((out, 0.55), (bell, 0.25, 0.35), (power_up, 0.2), (hum, 0.1))
    return reverb(out, 0.25, size=1.4, damp=3500, tail=0.6)


def r_capsule(rng):
    d = 1.05
    notes = [note(n) for n in ('C5', 'E5', 'G5', 'C6', 'E6', 'G6', 'C7')]
    arp = steps_freq(notes, 0.045, 0.45)
    arp_v = lowpass(chorus(arp, kind='pulse', duty=0.25, detune=8), 7000) * adsr(0.45, 0.002, 0.05, 0.8, 0.05)
    chord = np.zeros(n_of(0.6))
    for name in ('C6', 'E6', 'G6'):
        chord += osc(vibrato(np.full(n_of(0.6), note(name)), 6, 10, 0.1), kind='tri')
    chord *= adsr(0.6, 0.01, 0.2, 0.5, 0.35)
    sparkle = bandpass(crackle(0.6, rng, 50, 0.001), 7000, 1.0) * env_exp(0.6, 0.25)
    out = mix((arp_v, 0.5), (chord, 0.3, 0.42), (sparkle, 0.2, 0.4))
    return reverb(echo(out, 0.12, 0.3, 0.2, 3), 0.15, tail=0.3)


def r_door(rng):
    d = 0.65
    motor_f = np.concatenate([sweep(70, 140, 0.35), sweep(140, 90, d - 0.35)])[:n_of(d)]
    motor = lowpass(chorus(motor_f, kind='saw', detune=15), 800) * adsr(d, 0.04, 0.1, 0.6, 0.18)
    hiss = highpass(noise(d, rng), 3000) * adsr(d, 0.15, 0.1, 0.4, 0.2)
    clunk = mix((osc(sweep(120, 50, 0.15, 'fast'), kind='sine') * env_exp(0.15, 0.05), 1.0),
                (metal(330, 0.2, 0.05, rng), 0.3))
    out = mix((motor, 0.5), (hiss, 0.25), (clunk, 0.8, d - 0.18))
    return reverb(out, 0.12, tail=0.25)


def r_block_break(rng):
    d = 0.65
    crack = highpass(noise(0.03, rng), 1500) * env_exp(0.03, 0.008)
    thud = osc(sweep(140, 45, 0.25, 'fast'), kind='sine') * env_exp(0.25, 0.08)
    debris = np.zeros(n_of(d))
    for _ in range(45):
        at = rng.uniform(0.0, 0.45) ** 1.3
        f = rng.uniform(400, 2400)
        length = rng.uniform(0.02, 0.06)
        chunk = bandpass(noise(length, rng), f, 3.0) * env_exp(length, length / 4)
        place(debris, chunk * rng.uniform(0.3, 1.0), at)
    dust = lowpass(noise(d, rng), 1200) * env_exp(d, 0.15)
    out = soft_clip(mix((crack, 0.6), (thud, 1.0), (debris, 0.7), (dust, 0.3)), 1.4)
    return reverb(out, 0.1, tail=0.25)


def _blip(f_notes, step, d, duty=0.25, tail=0.0):
    f = steps_freq(f_notes, step, d)
    v = osc(f, kind='pulse', duty=duty) * 0.7 + osc(f * 0.5, kind='tri_step') * 0.3
    v = lowpass(v, 5000) * adsr(d, 0.002, 0.03, 0.6, d * 0.35)
    return echo(v, 0.07, 0.3, 0.18, 2) if tail else v


def r_menu_move(rng):
    return _blip([note('E6')], 0.05, 0.055)


def r_menu_confirm(rng):
    return reverb(_blip([note('E5'), note('B5'), note('E6')], 0.05, 0.22, tail=1), 0.1, tail=0.15)


def r_menu_back(rng):
    return reverb(_blip([note('B5'), note('E5')], 0.06, 0.16, duty=0.5, tail=1), 0.08, tail=0.12)


def r_pause(rng):
    v = _blip([note('E6'), note('B5'), note('E6'), note('B6')], 0.05, 0.3, duty=0.125, tail=1)
    return reverb(v, 0.12, tail=0.2)


def r_enemy_shoot(rng):
    d = 0.18
    f = sweep(700, 250, d, 'fast')
    zap = lowpass(osc(f, kind='pulse', duty=0.5), 2500) * env_exp(d, 0.06)
    body = osc(sweep(180, 90, d), kind='sine') * env_exp(d, 0.05)
    return reverb(crush(mix((zap, 0.6), (body, 0.6)), 7), 0.06, tail=0.12)


## id: (receita, semente, mixagem no jogo)
## Mixagem: volume_db (relativo; todo som sai com pico -1 dBFS), max_voices
## (quantos iguais tocam juntos; o mais velho é cortado), pitch_jitter
## (variação de altura de cada toque, ±), ignore_pause (toca com o jogo
## pausado: menus e troca de sala), loop.
RECIPES = {
    # Herói
    'jump':          (r_jump, 11, dict(volume_db=-6.0, max_voices=2)),
    'land':          (r_land, 12, dict(volume_db=-8.0, max_voices=2)),
    'land_heavy':    (r_land_heavy, 13, dict(volume_db=-4.0, max_voices=2)),
    'dash':          (r_dash, 14, dict(volume_db=-6.0, max_voices=2)),
    'wall_slide':    (r_wall_slide, 15, dict(volume_db=-14.0, max_voices=1, pitch_jitter=0.0, loop=True)),
    'wall_jump':     (r_wall_jump, 16, dict(volume_db=-6.0, max_voices=2)),
    'hurt':          (r_hurt, 17, dict(volume_db=-3.0, max_voices=1)),
    'death':         (r_death, 18, dict(volume_db=-2.0, max_voices=1, pitch_jitter=0.0)),
    'shoot_small':   (r_shoot_small, 19, dict(volume_db=-8.0, max_voices=3)),
    'shoot_medium':  (r_shoot_medium, 20, dict(volume_db=-5.0, max_voices=2)),
    'shoot_large':   (r_shoot_large, 21, dict(volume_db=-3.0, max_voices=2)),
    'charge_loop':   (r_charge_loop, 22, dict(volume_db=-15.0, max_voices=1, pitch_jitter=0.0, loop=True)),
    'charge_level1': (r_charge_level1, 23, dict(volume_db=-10.0, max_voices=1, pitch_jitter=0.0)),
    'charge_level2': (r_charge_level2, 24, dict(volume_db=-9.0, max_voices=1, pitch_jitter=0.0)),
    'slash':         (r_slash, 25, dict(volume_db=-6.0, max_voices=2)),
    'slash_hit':     (r_slash_hit, 26, dict(volume_db=-5.0, max_voices=3)),
    'punch':         (r_punch, 27, dict(volume_db=-6.0, max_voices=2)),
    'punch_hit':     (r_punch_hit, 28, dict(volume_db=-3.0, max_voices=3)),
    'slam':          (r_slam, 29, dict(volume_db=-2.0, max_voices=1)),
    'form_change':   (r_form_change, 30, dict(volume_db=-6.0, max_voices=1, pitch_jitter=0.0)),
    'form_denied':   (r_form_denied, 31, dict(volume_db=-8.0, max_voices=1, pitch_jitter=0.0)),
    'footstep_1':    (r_footstep_1, 32, dict(volume_db=-20.0, max_voices=2, pitch_jitter=0.06)),
    'footstep_2':    (r_footstep_2, 33, dict(volume_db=-20.0, max_voices=2, pitch_jitter=0.06)),
    # Combate
    'hit_enemy':     (r_hit_enemy, 40, dict(volume_db=-7.0, max_voices=3)),
    'shield_block':  (r_shield_block, 41, dict(volume_db=-8.0, max_voices=2)),
    'enemy_explode': (r_enemy_explode, 42, dict(volume_db=-4.0, max_voices=3)),
    'enemy_shoot':   (r_enemy_shoot, 43, dict(volume_db=-10.0, max_voices=3)),
    'boss_hit':      (r_boss_hit, 44, dict(volume_db=-5.0, max_voices=2)),
    'boss_explode':  (r_boss_explode, 45, dict(volume_db=0.0, max_voices=1, pitch_jitter=0.0)),
    'boss_warn':     (r_boss_warn, 46, dict(volume_db=-9.0, max_voices=2, pitch_jitter=0.02)),
    'quake':         (r_quake, 47, dict(volume_db=-4.0, max_voices=2)),
    'boss_roar':     (r_boss_roar, 48, dict(volume_db=-3.0, max_voices=1, pitch_jitter=0.03)),
    # Mundo e interface
    'checkpoint':    (r_checkpoint, 60, dict(volume_db=-5.0, max_voices=1, pitch_jitter=0.0)),
    'capsule':       (r_capsule, 61, dict(volume_db=-5.0, max_voices=1, pitch_jitter=0.0)),
    'door':          (r_door, 62, dict(volume_db=-7.0, max_voices=1, ignore_pause=True)),
    'block_break':   (r_block_break, 63, dict(volume_db=-4.0, max_voices=2)),
    'menu_move':     (r_menu_move, 64, dict(volume_db=-12.0, max_voices=2, pitch_jitter=0.0, ignore_pause=True)),
    'menu_confirm':  (r_menu_confirm, 65, dict(volume_db=-9.0, max_voices=1, pitch_jitter=0.0, ignore_pause=True)),
    'menu_back':     (r_menu_back, 66, dict(volume_db=-10.0, max_voices=1, pitch_jitter=0.0, ignore_pause=True)),
    'pause':         (r_pause, 67, dict(volume_db=-9.0, max_voices=1, pitch_jitter=0.0, ignore_pause=True)),
}

# Mantém os ids da biblioteca original, inclusive a receita usada pela garra.
AURORA = {
    'aurora_cut': (lambda rng: aurora_cut(rng, .260, .070, .084, .92), 71, dict(volume_db=-6., max_voices=2)),
    'aurora_rise': (lambda rng: aurora_cut(rng, .221, .069, .081, .83), 72, dict(volume_db=-6., max_voices=2)),
    'aurora_finish': (lambda rng: aurora_cut(rng, .318, .078, .106, 1.19), 73, dict(volume_db=-5., max_voices=2)),
    'aurora_on': (lambda rng: aurora_switch(rng, True), 75, dict(volume_db=-12., max_voices=1)),
    'aurora_off': (lambda rng: aurora_switch(rng, False), 76, dict(volume_db=-11., max_voices=1)),
    'aurora_hum': (aurora_hum, 77, dict(volume_db=-17., max_voices=1, loop=True, pitch_jitter=0.)),
    'aurora_hit': (aurora_hit, 74, dict(volume_db=-6., max_voices=3)),
    'aurora_jet': (aurora_jet, 78, dict(volume_db=-5., max_voices=2, pitch_jitter=.02)),
    'aurora_horn': (aurora_horn, 79, dict(volume_db=-7., max_voices=1, pitch_jitter=.02)),
}
RECIPES.update(AURORA)


# Jungle Royale. Cada disparo de áudio parte do evento de jogo, inclusive
# as três paradas dos rolos e os três pulsos de uma contagem interrompível.
def reel_stop(rng):
    dur = .105
    click = highpass(noise(dur, rng), 1450) * env_exp(dur, .006, .0005)
    tooth = metal(702, dur, decay=.009, rng=rng)
    stop = osc(sweep(330, 125, dur), kind='sine') * env_exp(dur, .015)
    return mix(click + tooth * .22, (click, .5, .012), (stop, .71, .01))


def jackpot_pulse(rng):
    dur = .31
    tone = sweep(166, 76, dur)
    bass = osc(tone, kind='sine') + .36 * osc(tone * 2, kind='tri_step')
    return bass * env_exp(dur, .115, .009) + .18 * metal(370, dur, decay=.04, rng=rng)


def card_snap(rng):
    dur = .125
    paper = bandpass(noise(dur, rng), 4050, .74) * env_exp(dur, .025)
    bend = osc(sweep(1230, 260, dur), kind='tri') * env_exp(dur, .014)
    snap = paper + .51 * bend
    # Uma única voz por salva, mesmo na Dama de Copas.
    return mix(snap, (snap, .56, .018), (snap, .29, .041))


def tray_return(rng):
    dur = .51
    t = time_axis(dur)
    turn = 1050 - 550 * (t / dur) ** 1.4 + 21 * np.sin(2 * np.pi * 15 * t)
    whistle = osc(turn, kind='sine') + .17 * osc(turn * 2.03, kind='sine')
    air = bandpass(noise(dur, rng), 2150, 1.6)
    return (whistle * .24 + air * .83) * np.sin(np.pi * t / dur) ** 1.45


CASINO = {
    'reel_stop': (reel_stop, 80, dict(volume_db=-10., max_voices=2, pitch_jitter=0.)),
    'jackpot_pulse': (jackpot_pulse, 81, dict(volume_db=-6., max_voices=1, pitch_jitter=0.)),
    'card_snap': (card_snap, 82, dict(volume_db=-7., max_voices=2, pitch_jitter=0.)),
    'tray_return': (tray_return, 83, dict(volume_db=-12., max_voices=2, pitch_jitter=0.)),
}
RECIPES.update(CASINO)

## O que cada som é (vai para a lista da prévia).
DESCRIPTIONS = {
    'reel_stop': 'Jackpot do cassino, trava de cada rolo',
    'jackpot_pulse': 'pulso grave do aro do 777',
    'card_snap': 'Crupiê soltando o leque ou a Dama de Copas',
    'tray_return': 'assobio da bandeja ao voltar para o Garçom',
    'aurora_horn': 'buzina dupla da travessia da Rua 01',
    'aurora_jet': 'turbinas das botas do Miguel na Forma Base',
    'aurora_cut': 'sabre do Miguel: corte frontal',
    'aurora_rise': 'sabre do Miguel: retorno ascendente',
    'aurora_finish': 'sabre do Miguel: finalização',
    'aurora_on': 'sabre do Miguel: ignição',
    'aurora_off': 'sabre do Miguel: retração',
    'aurora_hum': 'sabre do Miguel: campo contínuo',
    'aurora_hit': 'sabre do Miguel: descarga no alvo',
    'jump': 'pulo: jato hidráulico, servo e tilintar de armadura',
    'land': 'pouso leve: baque grave + poeira',
    'land_heavy': 'pouso pesado: baque fundo, clangor e cascalho',
    'dash': 'dash: whoosh de ruído com zumbido elétrico e estalos',
    'wall_slide': 'wall-slide (loop): raspar metálico com grão',
    'wall_jump': 'wall-jump: clangor do chute na parede + pulo',
    'hurt': 'dano: impacto + glitch robótico (altura saltando, 8-bit)',
    'death': 'morte: power-down (altura e filtro caindo) com estalo final',
    'shoot_small': 'tiro pequeno do canhão',
    'shoot_medium': 'tiro médio (carga nível 1)',
    'shoot_large': 'tiro grande (carga máxima): estouro com acorde',
    'charge_loop': 'carga (loop): zumbido quente com arpejo; o jogo sobe a altura por nível',
    'charge_level1': 'carga chegou ao nível 1: "ding"',
    'charge_level2': 'carga chegou ao máximo: "ding" mais brilhante',
    'slash': 'golpe de lâmina laser: zumbido com Doppler, chiado e "fiiu"',
    'slash_hit': 'lâmina laser acertou: bzzt elétrico, clangor e chiado',
    'punch': 'soco (Forma Rinoceronte): whoosh pesado',
    'punch_hit': 'soco acertou: baque pesado',
    'slam': 'pancada no chão: estrondo grave + cascalho',
    'form_change': 'troca de Forma: arpejo brilhante subindo com varredura',
    'form_denied': 'troca negada: duas notas graves',
    'footstep_1': 'passo (variação 1)',
    'footstep_2': 'passo (variação 2)',
    'hit_enemy': 'inimigo levou dano: clangor curto',
    'shield_block': 'golpe no escudo: "tink" metálico',
    'enemy_explode': 'explosão pequena (inimigo)',
    'enemy_shoot': 'tiro de inimigo (torre)',
    'boss_hit': 'chefe levou dano: clangor grave',
    'boss_explode': 'explosão final do chefe, com cauda longa',
    'boss_warn': 'aviso de ataque do chefe (brilho)',
    'quake': 'onda no chão: ronco grave com cascalho',
    'boss_roar': 'rugido robótico do chefe (início da luta)',
    'checkpoint': 'farol do pai acendendo: acorde caloroso com sino',
    'capsule': 'cápsula de vida máxima: arpejo maior brilhante',
    'door': 'porta / troca de sala: motor e trava',
    'block_break': 'bloco rachado quebrando',
    'menu_move': 'menu: mover',
    'menu_confirm': 'menu: confirmar',
    'menu_back': 'menu: voltar',
    'pause': 'abrir a pausa',
}


# ---------------------------------------------------------------- saída

def write_wav(path, samples, loop=False):
    """WAV PCM 16-bit mono. Com `loop`, grava o bloco 'smpl' (loop do
    começo ao fim), que o importador do Godot detecta."""
    data = np.clip(np.round(samples * 32767.0), -32768, 32767).astype('<i2').tobytes()
    chunks = [b'fmt ' + struct.pack('<IHHIIHH', 16, 1, 1, SR, SR * 2, 2, 16),
              b'data' + struct.pack('<I', len(data)) + data]
    if len(data) % 2:
        chunks[-1] += b'\0'
    if loop:
        frames = len(samples)
        smpl = struct.pack('<9I', 0, 0, int(1e9 / SR), 60, 0, 0, 0, 1, 0)
        smpl += struct.pack('<6I', 0, 0, 0, frames - 1, 0, 0)
        chunks.append(b'smpl' + struct.pack('<I', len(smpl)) + smpl)
    body = b'WAVE' + b''.join(chunks)
    with open(path, 'wb') as f:
        f.write(b'RIFF' + struct.pack('<I', len(body)) + body)


def recorded():
    """Sons feitos com gravações (tools/build_sfx_recorded.py). Eles mandam
    no lugar da receita sintetizada de mesmo id."""
    import build_sfx_recorded
    return build_sfx_recorded.RECORDED


def library_entries():
    """id → (mixagem, descrição) de todos os sons do jogo, na ordem."""
    rec = recorded()
    entries = {}
    for sound_id, (_, _, settings) in RECIPES.items():
        if sound_id in rec:
            entries[sound_id] = (rec[sound_id][1], rec[sound_id][2])
        else:
            entries[sound_id] = (settings, DESCRIPTIONS.get(sound_id, ''))
    for sound_id, (_, settings, desc) in rec.items():
        entries.setdefault(sound_id, (settings, desc))
    for sound_id in (*AURORA, *CASINO):
        entries[sound_id] = entries.pop(sound_id)
    return entries


def render(sound_id):
    recipe, seed, settings = RECIPES[sound_id]
    rng = np.random.default_rng(seed)
    return finish(recipe(rng), loop=settings.get('loop', False))


def write_library():
    """data/audio/sfx_library.tres: id → som + mixagem (lido pelo Audio)."""
    lines = []
    entries = library_entries()
    ids = list(entries)
    lines.append('[gd_resource type="Resource" script_class="SfxLibrary" format=3]\n')
    lines.append('[ext_resource type="Script" path="res://resources/sfx_library.gd" id="1_library"]')
    lines.append('[ext_resource type="Script" path="res://resources/sfx_data.gd" id="2_data"]')
    for i, sound_id in enumerate(ids):
        lines.append('[ext_resource type="AudioStream" path="%s/%s.wav" id="%d_%s"]'
                     % (RES_SFX_DIR, sound_id, i + 3, sound_id))
    lines.append('')
    for i, sound_id in enumerate(ids):
        settings = entries[sound_id][0]
        lines.append('[sub_resource type="Resource" id="Sfx_%s"]' % sound_id)
        lines.append('script = ExtResource("2_data")')
        lines.append('id = &"%s"' % sound_id)
        lines.append('stream = ExtResource("%d_%s")' % (i + 3, sound_id))
        lines.append('volume_db = %s' % repr(float(settings.get('volume_db', 0.0))))
        lines.append('max_voices = %d' % settings.get('max_voices', 4))
        lines.append('pitch_jitter = %s' % repr(float(settings.get('pitch_jitter', 0.04))))
        lines.append('ignore_pause = %s' % ('true' if settings.get('ignore_pause') else 'false'))
        lines.append('loop = %s' % ('true' if settings.get('loop') else 'false'))
        lines.append('')
    lines.append('[resource]')
    lines.append('script = ExtResource("1_library")')
    refs = ', '.join('SubResource("Sfx_%s")' % s for s in ids)
    lines.append('entries = Array[ExtResource("2_data")]([%s])' % refs)
    os.makedirs(os.path.dirname(LIBRARY_PATH), exist_ok=True)
    with open(LIBRARY_PATH, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines) + '\n')


def write_preview(sounds, path, sheet_path=None):
    gap = np.zeros(n_of(PREVIEW_GAP))
    parts, listing, cursor = [], [], 0.0
    entries = library_entries()
    for sound_id, samples in sounds:
        settings = entries[sound_id][0]
        # no jogo cada som toca com o volume da mixagem: a prévia também
        gain = 10 ** (settings.get('volume_db', 0.0) / 20.0)
        if settings.get('loop'):
            samples = np.tile(samples, 3)  # o loop soa 3 voltas
        dur = len(samples) / SR
        peak_db = 20 * math.log10(np.max(np.abs(samples)) + 1e-12)
        listing.append('%7.2f s  %-14s %5.2f s  pico %5.1f dBFS  mix %+5.1f dB  %s'
                       % (cursor, sound_id, dur, peak_db, settings.get('volume_db', 0.0),
                          entries[sound_id][1]))
        parts += [samples * gain, gap]
        cursor += dur + PREVIEW_GAP
    full = np.concatenate(parts)
    full *= (10 ** (PEAK_DB / 20.0)) / (np.max(np.abs(full)) + 1e-12)
    write_wav(path, full)
    text_path = os.path.splitext(path)[0] + '.txt'
    with open(text_path, 'w', encoding='utf-8') as f:
        f.write('Prévia dos efeitos sonoros (%s), com o volume da mixagem do jogo\n'
                'início  id             duração  pico (do arquivo)  mixagem  descrição\n' % os.path.basename(path))
        f.write('\n'.join(listing) + '\n')
    print('prévia: %s (%.1f s) + %s' % (path, len(full) / SR, text_path))
    if sheet_path:
        write_sheet(sounds, sheet_path)


def write_sheet(sounds, path):
    """Folha com forma de onda (com linhas de -1 dBFS) e espectrograma."""
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    cols = 4
    rows = math.ceil(len(sounds) / cols)
    fig, axes = plt.subplots(rows * 2, cols, figsize=(cols * 4.2, rows * 3.0),
                             gridspec_kw={'height_ratios': [1, 1.3] * rows})
    limit = 10 ** (PEAK_DB / 20.0)
    for index, (sound_id, samples) in enumerate(sounds):
        r, c = divmod(index, cols)
        ax_w, ax_s = axes[r * 2][c], axes[r * 2 + 1][c]
        t = np.arange(len(samples)) / SR
        peak = np.max(np.abs(samples))
        clipped = np.sum(np.abs(samples) >= 0.999)
        ax_w.plot(t, samples, lw=0.4, color='#c0392b')
        ax_w.axhline(limit, color='#888', lw=0.5, ls='--')
        ax_w.axhline(-limit, color='#888', lw=0.5, ls='--')
        ax_w.set_ylim(-1.05, 1.05)
        ax_w.set_xlim(0, t[-1])
        ax_w.set_title('%s  %.2fs  pico %.1f dBFS%s' % (sound_id, t[-1], 20 * math.log10(peak),
                                                      '  CLIP!' if clipped else ''), fontsize=8)
        ax_w.tick_params(labelsize=6)
        ax_s.specgram(samples, NFFT=512, Fs=SR, noverlap=384, cmap='magma', vmin=-120)
        ax_s.set_ylim(0, 12000)
        ax_s.tick_params(labelsize=6)
    for index in range(len(sounds), rows * cols):
        r, c = divmod(index, cols)
        axes[r * 2][c].axis('off')
        axes[r * 2 + 1][c].axis('off')
    fig.tight_layout()
    fig.savefig(path, dpi=70)
    print('folha: %s' % path)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('ids', nargs='*', help='sons a gerar (vazio = todos)')
    parser.add_argument('--preview', help='WAV com todos os sons em sequência')
    parser.add_argument('--sheet', help='PNG com forma de onda e espectrograma')
    args = parser.parse_args()
    # sons gravados saem do build_sfx_recorded.py (não são sobrescritos aqui)
    ids = args.ids or [i for i in RECIPES if i not in recorded()]
    unknown = [i for i in ids if i not in RECIPES]
    if unknown:
        sys.exit('sons desconhecidos: %s' % ', '.join(unknown))
    os.makedirs(OUT_DIR, exist_ok=True)
    rendered = []
    for sound_id in ids:
        samples = render(sound_id)
        write_wav(os.path.join(OUT_DIR, sound_id + '.wav'), samples, RECIPES[sound_id][2].get('loop', False))
        rendered.append((sound_id, samples))
        print('%-14s %5.2f s' % (sound_id, len(samples) / SR))
    write_library()
    if args.preview:
        write_preview(rendered, args.preview, args.sheet)
    elif args.sheet:
        write_sheet(rendered, args.sheet)


if __name__ == '__main__':
    main()
