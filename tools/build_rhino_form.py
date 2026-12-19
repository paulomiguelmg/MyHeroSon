"""Monta os sprites da Forma Rinoceronte (Miguel brutamontes, bem bombado).

Fontes (reference/hero_rhino/, gen_rhino_form.py): o capacete vem da pose
base da PixelLab (base_raw_11.png: capacete branco fechado com chifre para
cima e visor laranja), reduzido por moda de área. As tentativas de corpo
"bombado" pela PixelLab (base2_raw_7, base3_raw_5/9) só copiavam a guia, então o
corpo é um boneco articulado desenhado por código. Silhueta de gorila, como
o chefe Rinoceronte: tronco em V curvado para a frente com corcunda, peito
largo em placas brancas (costuras grafite, luz laranja), ombreira pequena
em cima do ombro, braços longos e grossos (o punho chega perto do joelho)
com manopla branca em placas e punho grafite grande; o braço da frente fica
na frente do corpo e o de trás sai um tom mais escuro. Cintura fina e pernas
grossas com joelheira. Cada parte é sombreada como pixel art (luz de cima à
esquerda, contorno de 1 px). Assim a silhueta fica igual em todos os quadros
e qualquer pose sai de ângulos.

Animações: movimentos (idle, run, jump, fall, dash, wall_slide, wall_jump,
hurt), investida (`charge`, cabeça baixa com o chifre à frente), tiro com o
braço esticado (shoot, shoot_air, shoot_run, shoot_wall), socos (punch_1
direto, punch_2 gancho, punch_3 soco no chão) com rastro laranja do punho e
a pancada no chão (punch_air: ergue os punhos no ar e cai com eles para
baixo; punch_slam: impacto agachado, recuperação e levanta). Efeitos: broca
do tiro (drill_small/medium/large), brilho da broca (drill_flash), impacto
do soco (rhino_impact), a onda do soco no chão (rhino_wave) e, da pancada,
o impacto grande (rhino_slam_impact) e a onda maior (rhino_slam_wave).

Braços (pedido do dono: "o peito é tão largo que o braço mal passa"): tronco
mais estreito de lado, volume nos ombros, braço inteiro de aço (valor médio,
nem branco como o peito nem grafite como as pernas) e punho grande grafite
com capa branca nos nós dos dedos, polegar e placa com luz laranja.

Quadros: movimentos 96x112 (pés na linha 88) e golpes 128x128 (pés na
linha 96): o centro de todo quadro fica 32 px acima dos pés, como nas outras
Formas, então o offset do Sprite do Player não muda.

Uso: python tools/build_rhino_form.py [--sheet previa.png]
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, '..')
SRC = os.path.join(REPO, 'reference', 'hero_rhino')
GAME = os.path.join(REPO, 'my-hero-son')
OUT = os.path.join(GAME, 'assets', 'sprites', 'hero_rhino')
EFFECTS = os.path.join(GAME, 'assets', 'sprites', 'effects')
FRAMES_TRES = os.path.join(GAME, 'data', 'forms', 'rhino_form_frames.tres')

MOVE_W, MOVE_H, MOVE_FEET = 96, 112, 88
BIG, BIG_FEET = 128, 96

# ---- Paleta (a do chefe Rinoceronte: branco, grafite e laranja) -------------
OUTLINE = (14, 14, 20, 255)
WHITE = [(124, 130, 142, 255), (172, 178, 188, 255), (216, 220, 226, 255), (246, 246, 242, 255)]
GRAPHITE = [(34, 36, 46, 255), (52, 55, 67, 255), (74, 78, 92, 255), (104, 108, 124, 255)]
ORANGE = [(176, 78, 18, 255), (240, 128, 28, 255), (255, 186, 80, 255), (255, 236, 190, 255)]
## Aço médio das manoplas: valor entre o grafite e o branco, para o braço
## nunca sumir em cima do peito branco nem das pernas grafite.
STEEL = [(44, 48, 62, 255), (70, 76, 94, 255), (98, 106, 126, 255), (136, 144, 162, 255)]


def darker(ramp: list) -> list:
    """Rampa um degrau mais escura (partes de trás)."""
    return [ramp[0]] + ramp[:-1]


# ---- Formas básicas ------------------------------------------------------------
class Canvas:
    """Quadro onde as partes são desenhadas. Coordenadas do "mundo": origem
    nos pés, y para baixo; o pixel (px, py) tem centro em
    (px + 0.5 - cx, py + 0.5 - feet)."""

    def __init__(self, w: int, h: int, feet: int):
        self.w, self.h = w, h
        self.cx, self.feet = w // 2, feet
        self.img = np.zeros((h, w, 4), np.uint8)
        ys, xs = np.mgrid[0:h, 0:w]
        self.X = xs + 0.5 - self.cx
        self.Y = ys + 0.5 - feet

    def image(self) -> Image.Image:
        return Image.fromarray(self.img)


def seg_dist(X, Y, a, b):
    """Distância de cada pixel ao segmento a-b e a posição ao longo dele (0-1)."""
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    length2 = dx * dx + dy * dy or 1e-6
    t = np.clip(((X - ax) * dx + (Y - ay) * dy) / length2, 0.0, 1.0)
    px, py = ax + t * dx, ay + t * dy
    return np.hypot(X - px, Y - py), t


def capsule(cv: Canvas, a, b, r0: float, r1: float = None):
    r1 = r0 if r1 is None else r1
    d, t = seg_dist(cv.X, cv.Y, a, b)
    return d <= r0 + (r1 - r0) * t


def ellipse(cv: Canvas, c, rx: float, ry: float, angle: float = 0.0):
    ca, sa = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    x, y = cv.X - c[0], cv.Y - c[1]
    u, v = x * ca + y * sa, -x * sa + y * ca
    return (u / rx) ** 2 + (v / ry) ** 2 <= 1.0


def polygon(cv: Canvas, pts):
    """Pixels com centro dentro do polígono (regra par-ímpar)."""
    inside = np.zeros(cv.X.shape, bool)
    n = len(pts)
    for i in range(n):
        x0, y0 = pts[i]
        x1, y1 = pts[(i + 1) % n]
        cond = (y0 > cv.Y) != (y1 > cv.Y)
        with np.errstate(divide='ignore', invalid='ignore'):
            xint = x0 + (cv.Y - y0) * (x1 - x0) / (y1 - y0)
        inside ^= cond & (cv.X < xint)
    return inside


def rounded_box(cv: Canvas, c, w: float, h: float, angle: float = 0.0, r: float = 2.0):
    """Caixa de cantos arredondados centrada em `c`, girada `angle` graus."""
    ca, sa = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    x, y = cv.X - c[0], cv.Y - c[1]
    u, v = np.abs(x * ca + y * sa), np.abs(-x * sa + y * ca)
    qx, qy = np.maximum(u - (w / 2 - r), 0), np.maximum(v - (h / 2 - r), 0)
    return (u <= w / 2) & (v <= h / 2) & (np.hypot(qx, qy) <= r)


def shift(mask, dx: int, dy: int):
    out = np.zeros_like(mask)
    h, w = mask.shape
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    out[yd, xd] = mask[ys, xs]
    return out


def shade(mask, ramp: list, flat: int = 2):
    """Cor de cada pixel da parte: luz de cima à esquerda (borda de cima e
    da esquerda mais clara), sombra embaixo e à direita, miolo `flat`."""
    level = np.full(mask.shape, flat, int)
    out_up = mask & ~shift(mask, 0, 1)      # vizinho de cima está fora
    out_left = mask & ~shift(mask, 1, 0)
    out_down = mask & ~shift(mask, 0, -1)
    out_right = mask & ~shift(mask, -1, 0)
    out_down2 = mask & ~shift(mask, 0, -2)
    out_right2 = mask & ~shift(mask, -2, 0)
    level[out_down2 | out_right2] = flat - 1
    level[out_down | out_right] = flat - 1
    level[(out_down & out_right) | (out_down & ~shift(mask, 0, -3))] = flat - 2
    level[out_up | out_left] = flat + 1
    level = np.clip(level, 0, len(ramp) - 1)
    colors = np.array(ramp, np.uint8)
    return colors[level]


def paint(cv: Canvas, mask, ramp: list, flat: int = 2, outline: bool = True) -> None:
    """Desenha uma parte sombreada com contorno por cima do quadro."""
    if not mask.any():
        return
    color = shade(mask, ramp, flat)
    if outline:
        ring = (shift(mask, 1, 0) | shift(mask, -1, 0) | shift(mask, 0, 1) | shift(mask, 0, -1)) & ~mask
        cv.img[ring] = OUTLINE
    cv.img[mask] = color[mask]


def dot(cv: Canvas, p, color, r: float = 0.6) -> None:
    m = np.hypot(cv.X - p[0], cv.Y - p[1]) <= r
    cv.img[m] = color


def line(cv: Canvas, a, b, color, width: float = 0.6, clip=None) -> None:
    d, _t = seg_dist(cv.X, cv.Y, a, b)
    m = d <= width
    if clip is not None:
        m &= clip
    cv.img[m] = color


# ---- Capacete (da PixelLab) ----------------------------------------------------
HELMET_ROWS = 37
HELMET_SCALE = 0.8
## Ponto de apoio do capacete reduzido (queixo/frente do pescoço), em pixels
## da imagem reduzida: fica preso no topo do tronco.
HELMET_ANCHOR = (17, 27)


def area_downscale(im: Image.Image, f: float) -> Image.Image:
    """Reduz pixel art por moda de área (o contorno escuro ganha com 40%)."""
    src = np.array(im).astype(int)
    h, w = src.shape[:2]
    nw, nh = round(w * f), round(h * f)
    out = np.zeros((nh, nw, 4), np.uint8)
    step = 1.0 / f
    for v in range(nh):
        for u in range(nw):
            x0, x1, y0, y1 = u * step, (u + 1) * step, v * step, (v + 1) * step
            cover = {}
            area = dark = 0.0
            for sy in range(int(y0), min(int(math.ceil(y1)), h)):
                wy = min(y1, sy + 1) - max(y0, sy)
                for sx in range(int(x0), min(int(math.ceil(x1)), w)):
                    wx = min(x1, sx + 1) - max(x0, sx)
                    c = tuple(src[sy, sx])
                    if c[3] < 128 or wx <= 0 or wy <= 0:
                        continue
                    k = wx * wy
                    area += k
                    if sum(c[:3]) < 90:
                        dark += k
                    accent = c[0] > 150 and c[0] - c[2] > 80
                    cover[c] = cover.get(c, 0.0) + k * (1.5 if accent else 1.0)
            if area < 0.5 * step * step:
                continue
            if dark >= 0.4 * area:
                cover = {c: k for c, k in cover.items() if sum(c[:3]) < 90}
            out[v, u] = max(cover, key=cover.get)
    return Image.fromarray(out)


def load_helmet() -> Image.Image:
    base = Image.open(os.path.join(SRC, 'base_raw_11.png')).convert('RGBA')
    helmet = Image.new('RGBA', (base.width, HELMET_ROWS))
    bp, hp = base.load(), helmet.load()
    for y in range(HELMET_ROWS):
        for x in range(base.width):
            # Tudo até a linha 34 e o queixo (linhas 35-36 da coluna 41 em diante).
            if y <= 34 or x >= 41:
                c = bp[x, y]
                # Armadura quase preta da PixelLab -> grafite (o contorno fica).
                if c[3] and sum(c[:3]) < 60 and _inner(bp, x, y, base.size):
                    c = GRAPHITE[0]
                hp[x, y] = c
    box = helmet.getbbox()
    helmet = helmet.crop(box)
    return area_downscale(helmet, HELMET_SCALE)


def _inner(px, x: int, y: int, size: tuple) -> bool:
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if not (0 <= nx < size[0] and 0 <= ny < size[1]) or px[nx, ny][3] == 0:
            return False
    return True


HELMET = None


def helmet_image() -> Image.Image:
    global HELMET
    if HELMET is None:
        HELMET = load_helmet()
    return HELMET


# ---- Boneco articulado ---------------------------------------------------------
def pt(origin, angle: float, dist: float) -> tuple:
    a = math.radians(angle)
    return origin[0] + math.cos(a) * dist, origin[1] + math.sin(a) * dist


def rot(p, pivot, angle: float) -> tuple:
    """Gira `p` em volta de `pivot` (graus, sentido horário na tela)."""
    a = math.radians(angle)
    x, y = p[0] - pivot[0], p[1] - pivot[1]
    return pivot[0] + x * math.cos(a) - y * math.sin(a), pivot[1] + x * math.sin(a) + y * math.cos(a)


## Medidas do corpo (px, em pé, olhando para a direita, origem nos pés).
## Silhueta de gorila, como o chefe: tronco em V curvado para a frente,
## barriga curta, peito largo de placas brancas, ombros altos e braços
## longos (o punho chega perto do joelho com o braço solto).
HIP_Y = -26.0
HIP_FRONT = (3.0, HIP_Y)
HIP_BACK = (-5.0, HIP_Y)
THIGH = 11.0
SHIN = 10.0
ANKLE_UP = 5.0          # tornozelo acima da sola
SHOULDER = (1.0, -48.0)
SHOULDER_BACK = (-8.0, -50.0)
UPPER_ARM = 14.0
FOREARM = 12.0
FIST_DIST = 6.5         # do pulso ao centro do punho
FIST_LEN = 13.0         # punho: comprimento (na linha do antebraço)
FIST_WIDTH = 13.0       # punho: largura
TORSO_PIVOT = (0.0, HIP_Y)
## Ângulos em graus: 0 = para a direita, 90 = para baixo.
REST = {
    'lean': 0.0, 'dx': 0.0, 'dy': 0.0, 'head_dx': 0.0, 'head_dy': 0.0, 'head_tilt': 0.0,
    'front_leg': (80.0, 98.0), 'back_leg': (102.0, 86.0),
    'arm': (58.0, 70.0), 'back_arm': (108.0, 94.0),
    'fist_open': False, 'ground': True, 'glow': False, 'reach': 1.0, 'twist': 0.0,
}


def pose(**kw) -> dict:
    p = dict(REST)
    p.update(kw)
    return p


def leg_points(hip, angles) -> tuple:
    knee = pt(hip, angles[0], THIGH)
    ankle = pt(knee, angles[1], SHIN)
    return knee, ankle


def draw_leg(cv: Canvas, hip, angles, back: bool) -> None:
    gr = darker(GRAPHITE) if back else GRAPHITE
    wh = darker(WHITE) if back else WHITE
    knee, ankle = leg_points(hip, angles)
    # Bota: sola reta (anda no chão) com bico grande e luz laranja.
    sole = ankle[1] + ANKLE_UP
    boot = polygon(cv, [(ankle[0] - 5.5, ankle[1] - 1.5), (ankle[0] + 4.5, ankle[1] - 1.5),
                        (ankle[0] + 10.0, sole - 3.0), (ankle[0] + 10.0, sole), (ankle[0] - 6.5, sole)])
    paint(cv, boot, gr, 2)
    line(cv, (ankle[0] - 6, sole - 0.6), (ankle[0] + 9.5, sole - 0.6), gr[0], 0.5, boot)
    if not back:
        dot(cv, (ankle[0] + 5.5, sole - 2.6), ORANGE[1], 0.7)
    paint(cv, capsule(cv, knee, ankle, 4.8, 4.4), gr, 2)
    # Caneleira branca na frente da canela.
    shin_dir = math.degrees(math.atan2(ankle[1] - knee[1], ankle[0] - knee[0]))
    guard_c = pt(pt(knee, shin_dir, SHIN * 0.5), shin_dir - 90, 2.2)
    paint(cv, rounded_box(cv, guard_c, SHIN * 0.75, 4.0, shin_dir, 1.5), wh, 2)
    paint(cv, capsule(cv, hip, knee, 6.4, 5.2), gr, 2)
    paint(cv, ellipse(cv, knee, 4.6, 4.2), wh, 2)


def arm_points(shoulder, angles, reach: float = 1.0) -> tuple:
    elbow = pt(shoulder, angles[0], UPPER_ARM)
    wrist = pt(elbow, angles[1], FOREARM * reach)
    fist = pt(wrist, angles[1], FIST_DIST)
    return elbow, wrist, fist


def inner_of(mask):
    """Miolo da parte (sem a borda de 1 px)."""
    return mask & shift(mask, 1, 0) & shift(mask, -1, 0) & shift(mask, 0, 1) & shift(mask, 0, -1)


def draw_arm(cv: Canvas, shoulder, angles, back: bool, fist_open: bool = False, reach: float = 1.0) -> tuple:
    """Braço longo de brutamontes: deltoide e bíceps de aço grossos,
    cotovelo branco, manopla de aço (valor médio, nunca branco como o peito)
    com faixa laranja no pulso e punho novo (ver `draw_fist`). O braço de
    trás sai um degrau mais escuro. Devolve a posição do punho."""
    gr = darker(GRAPHITE) if back else GRAPHITE
    st = darker(STEEL) if back else STEEL
    wh = darker(WHITE) if back else WHITE
    lit = ORANGE[0] if back else ORANGE[1]
    elbow, wrist, fist = arm_points(shoulder, angles, reach)
    a0, a1 = angles
    # Deltoide grande (o volume fica no ombro, não no peito) e bíceps.
    paint(cv, ellipse(cv, pt(shoulder, a0, 1.5), 6.4, 5.6, a0) | capsule(cv, shoulder, elbow, 5.4, 4.6), st, 2)
    # Faixa grafite no meio do bíceps (junta da armadura).
    mid = pt(shoulder, a0, UPPER_ARM * 0.55)
    line(cv, pt(mid, a0 - 90, 6), pt(mid, a0 + 90, 6), gr[1], 0.6,
         inner_of(capsule(cv, shoulder, elbow, 5.4, 4.6)))
    # Manopla: cone de aço que alarga até o pulso.
    length = FOREARM * reach
    gauntlet = capsule(cv, pt(elbow, a1, 1.0), wrist, 4.6, 6.0)
    paint(cv, gauntlet, st, 2)
    inner = inner_of(gauntlet)
    c = pt(elbow, a1, length * 0.42)
    line(cv, pt(c, a1 - 90, 7), pt(c, a1 + 90, 7), st[0], 0.5, inner)
    # Faixa laranja perto do pulso (detalhe da placa da manopla).
    c = pt(elbow, a1, length * 0.8)
    line(cv, pt(c, a1 - 90, 8), pt(c, a1 + 90, 8), OUTLINE, 1.1, inner)
    line(cv, pt(c, a1 - 90, 8), pt(c, a1 + 90, 8), lit, 0.55, inner)
    paint(cv, ellipse(cv, elbow, 3.8, 3.8), wh, 2)
    dot(cv, elbow, gr[1], 0.9)
    draw_fist(cv, wrist, a1, back, fist_open)
    return fist


def draw_fist(cv: Canvas, wrist, a1: float, back: bool, fist_open: bool = False) -> None:
    """Punho fechado grande, visto de lado: mão grafite escura, capa branca
    dos nós dos dedos na frente (com os quatro nós marcados na silhueta e
    os vãos entre os dedos), dedos dobrados riscados por baixo, costas da
    mão em placa com luz laranja e polegar de aço claro cruzando os dedos.
    Grafite escuro + capa branca: destaca no peito branco e nas pernas."""
    gr = darker(GRAPHITE) if back else GRAPHITE
    st = darker(STEEL) if back else STEEL
    wh = darker(WHITE) if back else WHITE
    lit = ORANGE[0] if back else ORANGE[1]
    L = FIST_LEN - (1.5 if fist_open else 0.0)
    W = FIST_WIDTH
    c = pt(wrist, a1, FIST_DIST)
    box = rounded_box(cv, c, L, W, a1, 3.0)
    # Nós dos dedos: capa branca na frente com quatro calombos pequenos.
    front = pt(c, a1, L / 2 - 2.0)
    cap = rounded_box(cv, front, 4.0, W, a1, 1.5) & box
    for k in (-4.5, -1.5, 1.5, 4.5):
        cap |= ellipse(cv, pt(pt(front, a1 + 90, k), a1, 1.0), 1.9, 1.5, a1 + 90)
    paint(cv, box | cap, gr, 2)
    cv.img[cap] = shade(cap, wh, 2)[cap]
    for k in (-3.0, 0.0, 3.0):
        q = pt(front, a1 + 90, k)
        line(cv, pt(q, a1, 2.5), pt(q, a1, -0.8), gr[1], 0.45, cap)
    # Dedos dobrados: riscos atrás da capa, do lado de baixo do punho.
    for k in (0.5, 3.5):
        q = pt(pt(c, a1, -0.5), a1 + 90, k)
        line(cv, pt(q, a1, 2.2), pt(q, a1, -1.8), OUTLINE, 0.45, inner_of(box) & ~cap)
    # Costas da mão: placa com luz laranja.
    plate_c = pt(c, a1, -L / 2 + 3.0)
    plate = rounded_box(cv, plate_c, 3.6, W - 4.0, a1, 1.2) & inner_of(box)
    cv.img[plate] = shade(plate, gr, 3)[plate]
    dot(cv, plate_c, OUTLINE, 1.3)
    dot(cv, plate_c, lit, 0.8)
    # Polegar de aço claro cruzando os dedos do lado de cima.
    t0 = pt(pt(c, a1, -L / 2 + 3.0), a1 - 90, W / 2 - 2.2)
    t1 = pt(pt(c, a1, L / 2 - 4.0), a1 - 90, W / 2 - 4.5)
    paint(cv, capsule(cv, t0, t1, 2.2, 1.9), [st[1], st[2], st[3], WHITE[1]], 2)


def draw_torso(cv: Canvas, lean: float, off) -> None:
    """Tronco em V visto de lado, mais estreito que antes: o volume vai para
    os ombros e os braços (que passam bem à frente e atrás dele)."""
    def P(x, y):
        q = rot((x, y), TORSO_PIVOT, lean)
        return q[0] + off[0], q[1] + off[1]

    def poly(pts):
        return polygon(cv, [P(x, y) for x, y in pts])

    # Cinto e quadril.
    belt = rounded_box(cv, P(-1, -27), 19, 8, lean, 2.5)
    paint(cv, belt, GRAPHITE, 1)
    dot(cv, P(6, -27), ORANGE[1], 1.0)
    # Barriga curta (cintura bem mais fina que o peito: tronco em V).
    paint(cv, poly([(-8, -30), (7, -30), (8, -35), (-10, -35)]), GRAPHITE, 2)
    # Costas e corcunda (massa grafite atrás da cabeça).
    back = poly([(-10, -32), (-14, -43), (-13, -52), (-7, -58), (2, -59), (9, -53), (10, -34)])
    paint(cv, back, GRAPHITE, 2)
    # Placa branca das costas/ombros, com listras grafite (como o chefe).
    upper = poly([(-13, -46), (-12, -53), (-7, -57.5), (0, -58), (-3, -51), (-8, -45)]) & back
    cv.img[upper] = shade(upper, WHITE, 2)[upper]
    line(cv, P(-12, -50), P(-4, -55), GRAPHITE[1], 0.5, upper)
    line(cv, P(-11, -46.5), P(-4, -52), GRAPHITE[1], 0.5, upper)
    # Peito em placas brancas (mais estreito), costuras grafite e luz laranja.
    chest = poly([(-1, -32), (8, -32), (12.5, -39), (12.5, -46), (8, -52), (1, -51), (-2, -42)])
    paint(cv, chest, WHITE, 2)
    inner = inner_of(chest)
    line(cv, P(-2, -37.5), P(13, -37.5), GRAPHITE[2], 0.55, inner)
    line(cv, P(-2, -44.5), P(13, -44.5), GRAPHITE[2], 0.55, inner)
    dot(cv, P(9, -41), OUTLINE, 1.5)
    dot(cv, P(9, -41), ORANGE[1], 1.0)
    dot(cv, P(8.6, -41.4), ORANGE[2], 0.4)
    # Abdômen em placas.
    for y in (-31.6, -33.6):
        line(cv, P(-7, y), P(7, y), GRAPHITE[1], 0.45)


def draw_pad(cv: Canvas, shoulder, lean: float) -> None:
    """Ombreira pequena em cima do ombro (branca, faixa grafite e luz laranja):
    marca o ombro alto sem tampar o peito nem o braço."""
    c = pt(shoulder, -90 + lean, 3.2)
    pad = ellipse(cv, c, 7.2, 4.6, lean)
    paint(cv, pad, WHITE, 2)
    band = pad & ~ellipse(cv, (c[0], c[1] - 1.6), 7.2, 4.6, lean)
    cv.img[band & shift(pad, 0, -1)] = GRAPHITE[2]
    dot(cv, pt(c, -90 + lean, 1.2), OUTLINE, 1.3)
    dot(cv, pt(c, -90 + lean, 1.2), ORANGE[1], 0.8)


def paste_helmet(cv: Canvas, at, tilt: float) -> None:
    h = helmet_image()
    if abs(tilt) > 0.5:
        sys.path.insert(0, HERE)
        import build_wing_attack as wa
        pad = 8
        canvas = Image.new('RGBA', (h.width + pad * 2, h.height + pad * 2))
        canvas.alpha_composite(h, (pad, pad))
        # Gira em volta do ponto de apoio (queixo).
        big = Image.new('RGBA', (canvas.width * 2, canvas.height * 2))
        ax, ay = HELMET_ANCHOR[0] + pad, HELMET_ANCHOR[1] + pad
        big.alpha_composite(canvas, (canvas.width - ax, canvas.height - ay))
        big = wa.rotate_pixel_art(big, tilt)
        h = big
        anchor = (canvas.width, canvas.height)
    else:
        anchor = HELMET_ANCHOR
    x = round(at[0] + cv.cx - anchor[0])
    y = round(at[1] + cv.feet - anchor[1])
    layer = Image.new('RGBA', (cv.w, cv.h))
    layer.alpha_composite(h, (max(x, 0), max(y, 0)), (max(-x, 0), max(-y, 0)))
    arr = np.array(layer)
    m = arr[..., 3] > 0
    cv.img[m] = arr[m]


## Pescoço (ponto de apoio do capacete) no tronco em pé: a cabeça fica à
## frente e um pouco abaixo da corcunda, como um gorila.
NECK = (10.0, -48.0)


def render(p: dict, w: int = MOVE_W, h: int = MOVE_H, feet: int = MOVE_FEET, extra=None) -> tuple:
    """Desenha uma pose. Devolve (imagem, pontos: punho, punho de trás)."""
    cv = Canvas(w, h, feet)
    off = [p['dx'], p['dy']]
    if p['ground']:
        # Pé mais baixo encostado no chão (y = 0).
        _k, a1 = leg_points(HIP_FRONT, p['front_leg'])
        _k, a2 = leg_points(HIP_BACK, p['back_leg'])
        off[1] = -(max(a1[1], a2[1]) + ANKLE_UP) - 1 + p['dy']  # contorno da sola na última linha
    lean = p['lean']

    def T(q):
        r = rot(q, TORSO_PIVOT, lean)
        return r[0] + off[0], r[1] + off[1]

    hip_f = (HIP_FRONT[0] + off[0], HIP_FRONT[1] + off[1])
    hip_b = (HIP_BACK[0] + off[0], HIP_BACK[1] + off[1])
    # Giro dos ombros (`twist`, px): no soco o ombro da frente vai à frente
    # e o de trás recua, então o arco vem do ombro e do tronco.
    shoulder = T((SHOULDER[0] + p['twist'], SHOULDER[1] + abs(p['twist']) * 0.15))
    shoulder_b = T((SHOULDER_BACK[0] - p['twist'] * 0.6, SHOULDER_BACK[1]))
    neck = T(NECK)
    points = {}
    points['back_fist'] = draw_arm(cv, shoulder_b, p['back_arm'], True, False, p['reach'])
    draw_leg(cv, hip_b, p['back_leg'], True)
    draw_torso(cv, lean, off)
    draw_leg(cv, hip_f, p['front_leg'], False)
    paste_helmet(cv, (neck[0] + p['head_dx'], neck[1] + p['head_dy']), lean + p['head_tilt'])
    if extra:
        extra(cv, points)
    points['fist'] = draw_arm(cv, shoulder, p['arm'], False, p['fist_open'], p['reach'])
    draw_pad(cv, shoulder, lean)
    points['shoulder'] = shoulder
    return cv.image(), points


# ---- Animações de movimento -----------------------------------------------------------
## Braços soltos no idle (ombro, cotovelo em graus) e balanço (graus).
## O da frente pende ao lado do corpo e o antebraço vai um pouco à frente
## (cotovelo meio dobrado): o punho fica logo à frente do joelho, sem
## cruzar a barriga nem a coxa (pedido do dono: "os braços estão meio
## estranhos"). O de trás pende atrás da perna de trás e aparece um pouco.
IDLE_ARM = (72.0, 62.0)
IDLE_BACK_ARM = (102.0, 92.0)
IDLE_ARM_SWAY = (2.0, 3.0)


def idle() -> list:
    """Respiração de gorila (4 quadros): o tronco sobe e desce e os braços
    longos balançam de leve, soltos ao lado do corpo."""
    frames = []
    for i in range(4):
        s = math.sin(2 * math.pi * i / 4)
        sink = 1 if i in (1, 2) else 0
        arm = (IDLE_ARM[0] + IDLE_ARM_SWAY[0] * s, IDLE_ARM[1] + IDLE_ARM_SWAY[1] * s)
        back_arm = (IDLE_BACK_ARM[0] - IDLE_ARM_SWAY[0] * s, IDLE_BACK_ARM[1] - IDLE_ARM_SWAY[1] * s)
        frames.append(render(pose(
            lean=5, arm=arm, back_arm=back_arm,
            front_leg=(80 - 3 * sink, 98 + 5 * sink), back_leg=(102 + 3 * sink, 86 - 3 * sink)))[0])
    return frames


def run_pose(i: int, n: int = 8, arm=None) -> dict:
    """Corrida de gorila: tronco inclinado e braços longos alternando com
    amplitude grande (um vai à frente quando o outro vai atrás)."""
    phi = 2 * math.pi * i / n

    def leg(ph):
        thigh = 90 - 34 * math.sin(ph)
        bend = 12 + 46 * max(0.0, math.sin(ph + 1.9))
        return thigh, thigh + bend

    swing = 56 * math.sin(phi)
    near = arm if arm else (88 + swing, 70 + swing * 0.8)
    far = (92 - swing, 76 - swing * 0.8)
    return pose(lean=10, front_leg=leg(phi), back_leg=leg(phi + math.pi), arm=near,
                back_arm=far, dy=-abs(math.cos(phi)) * 1.5)


def run() -> list:
    return [render(run_pose(i))[0] for i in range(8)]


def jump() -> list:
    return [render(pose(ground=False, dy=-2, lean=-4, front_leg=(62, 110), back_leg=(96, 100),
                        arm=(30, -40), back_arm=(-140, -100)))[0],
            render(pose(ground=False, dy=-4, lean=-2, front_leg=(58, 116), back_leg=(92, 108),
                        arm=(10, -60), back_arm=(-150, -110)))[0]]


def fall() -> list:
    return [render(pose(ground=False, dy=-3, lean=4, front_leg=(78, 100), back_leg=(104, 96),
                        arm=(20, 50), back_arm=(160, 120)))[0],
            render(pose(ground=False, dy=-3, lean=4, front_leg=(80, 102), back_leg=(106, 98),
                        arm=(14, 42), back_arm=(166, 128)))[0]]


def dash() -> list:
    p = dict(lean=22, front_leg=(48, 92), back_leg=(126, 118), arm=(150, 120), back_arm=(160, 130))
    return [render(pose(**p))[0], render(pose(**dict(p, lean=24, arm=(154, 124))))[0]]


def charge() -> list:
    """Investida: corpo bem inclinado, cabeça baixa (chifre à frente) e os
    braços longos jogados para trás e para baixo."""
    frames = []
    for i in range(4):
        rp = run_pose(i * 2, 8)
        sw = 6 * math.sin(math.pi * i / 2)
        frames.append(render(pose(lean=30, head_tilt=22, head_dx=3, head_dy=4,
                                  front_leg=rp['front_leg'], back_leg=rp['back_leg'],
                                  arm=(150 + sw, 125 + sw), back_arm=(160 - sw, 135 - sw), dy=rp['dy']))[0])
    return frames


## Parede de trás no wall_slide: borda de trás da colisão (corpo 22 px).
WALL_X = -11.0


def wall_slide() -> list:
    """Costas na parede (à esquerda), olhando para fora; a mão de trás desce
    raspando a parede e o pé de trás encosta nela."""
    p = pose(ground=False, dy=-4, lean=-6, front_leg=(70, 104), back_leg=(116, 92),
             arm=(40, -20), back_arm=(104, 94))
    return [render(p)[0], render(dict(p, dy=-3))[0]]


def wall_jump() -> list:
    return [render(pose(ground=False, dy=-3, lean=-10, front_leg=(50, 100), back_leg=(120, 140),
                        arm=(-10, -50), back_arm=(170, 150)))[0],
            render(pose(ground=False, dy=-4, lean=-4, front_leg=(60, 108), back_leg=(110, 130),
                        arm=(10, -30), back_arm=(160, 140)))[0]]


def hurt() -> list:
    return [render(pose(lean=-14, head_tilt=-10, front_leg=(80, 100), back_leg=(104, 92),
                        arm=(140, 105), back_arm=(178, 140)))[0],
            render(pose(lean=-8, head_tilt=-6, front_leg=(84, 98), back_leg=(100, 94),
                        arm=(132, 98), back_arm=(170, 132)))[0]]


# ---- Tiro (braço esticado; a broca sai do punho) ------------------------------------
SHOOT_ARM = (14.0, 4.0)
SHOOT_BACK_ARM = (100.0, 60.0)
MUZZLE_AHEAD = 6.0


def shoot_pose() -> dict:
    return pose(arm=SHOOT_ARM, back_arm=SHOOT_BACK_ARM, lean=-2)


def shoot_air_pose() -> dict:
    return pose(ground=False, dy=-3, lean=-2, front_leg=(62, 110), back_leg=(96, 100),
                arm=SHOOT_ARM, back_arm=(-140, -100))


def shoot_wall_pose() -> dict:
    return pose(ground=False, dy=-4, lean=-6, front_leg=(70, 104), back_leg=(116, 92),
                arm=SHOOT_ARM, back_arm=(104, 94))


def shoot() -> list:
    a = render(shoot_pose())[0]
    b = render(dict(shoot_pose(), dx=-1))[0]
    return [b, a]


def shoot_air() -> list:
    base = shoot_air_pose()
    return [render(dict(base, dx=-1))[0], render(base)[0]]


def shoot_run() -> list:
    return [render(run_pose(i, arm=SHOOT_ARM))[0] for i in range(8)]


def shoot_wall() -> list:
    base = shoot_wall_pose()
    return [render(dict(base, dx=-1))[0], render(base)[0]]


# ---- Socos --------------------------------------------------------------------
def trail(cv: Canvas, points: list, width: float = 6.0) -> None:
    """Rastro laranja do punho: os pontos vão do mais antigo ao mais novo;
    fica mais largo e mais claro perto do punho."""
    n = len(points)
    for k in range(n - 1):
        t = (k + 1) / (n - 1)
        a, b = points[k], points[k + 1]
        w = 1.0 + (width - 1.0) * t
        d, _ = seg_dist(cv.X, cv.Y, a, b)
        outer = d <= w
        inner = d <= w * 0.55
        core = d <= w * 0.25
        cv.img[outer] = ORANGE[0] if t < 0.5 else ORANGE[1]
        cv.img[inner] = ORANGE[1] if t < 0.5 else ORANGE[2]
        cv.img[core] = ORANGE[3]


def fist_of(p: dict) -> tuple:
    _img, pts = render(p, BIG, BIG, BIG_FEET)
    return pts['fist']


def lerp_pose(p0: dict, p1: dict, t: float) -> dict:
    """Pose no meio do caminho entre duas poses-chave (ângulos e posições)."""
    out = dict(p1)
    for k, v in p1.items():
        v0 = p0[k]
        if isinstance(v, tuple):
            out[k] = tuple(a + (b - a) * t for a, b in zip(v0, v))
        elif isinstance(v, float) or isinstance(v, int) and not isinstance(v, bool):
            out[k] = v0 + (v - v0) * t
    return out


def arc(p0: dict, p1: dict, steps: int = 6) -> list:
    """Caminho do punho de uma pose-chave até a outra (arco, não reta)."""
    return [fist_of(lerp_pose(p0, p1, i / steps)) for i in range(steps + 1)]


def attack_frames(keys: list) -> list:
    """Golpe a partir de uma lista de (pose, quadros, rastro?). O rastro do
    punho segue o arco desde a pose-chave anterior e vai encolhendo nos
    quadros em que a pose se repete."""
    frames = []
    prev = None
    prev_arc = []
    for p, count, with_trail in keys:
        path = (prev_arc[-4:] + arc(prev, p)[1:]) if (with_trail and prev is not None) else []
        for c in range(count):
            keep = path[int(len(path) * c / count):] if path else []

            def extra(cv, _pts, keep=keep):
                if len(keep) >= 2:
                    trail(cv, keep)
            img, _pts = render(p, BIG, BIG, BIG_FEET, extra)
            frames.append(img)
        prev_arc = path if with_trail else []
        prev = p
    return frames


## Poses-chave dos socos (cada golpe começa onde o anterior terminou).
## `twist` gira os ombros: o da frente vai à frente no soco (o arco vem do
## ombro e do tronco) e recua na preparação.
GUARD = pose(arm=(100, 10), back_arm=(96, 30), lean=6)
JAB_WIND = pose(arm=(170, 60), back_arm=(60, -10), lean=-6, twist=-3, front_leg=(80, 94), back_leg=(104, 96))
JAB_MID = pose(arm=(70, 0), back_arm=(100, 40), lean=6, twist=2, front_leg=(70, 92), back_leg=(110, 104))
JAB = pose(arm=(14, 4), back_arm=(140, 80), lean=14, twist=5, reach=1.12, head_dy=-2,
           front_leg=(62, 90), back_leg=(118, 112))
UPPER_WIND = pose(arm=(120, 95), back_arm=(80, 10), lean=12, twist=-3, front_leg=(56, 112), back_leg=(122, 112))
UPPER_MID = pose(arm=(40, 10), back_arm=(110, 50), lean=4, twist=2, front_leg=(66, 100), back_leg=(114, 104))
UPPER = pose(arm=(-16, -54), back_arm=(140, 90), lean=-10, twist=4, reach=1.08, head_tilt=-6,
             front_leg=(76, 96), back_leg=(106, 98))
SLAM_RAISE = pose(arm=(-125, -100), back_arm=(-135, -108), lean=-15, head_tilt=-4, front_leg=(80, 96), back_leg=(102, 96))
SLAM_MID = pose(arm=(-40, 0), back_arm=(-50, -10), lean=10, twist=2, front_leg=(64, 110), back_leg=(118, 110))
SLAM = pose(arm=(32, 80), back_arm=(40, 84), lean=38, twist=3, head_tilt=-12, front_leg=(10, 95),
            back_leg=(105, 165), reach=0.95)
## Pancada no chão (golpe no ar): ergue os dois punhos juntos acima da
## cabeça parado no ar, cai na vertical com os punhos para baixo, bate no
## chão agachado com os dois punhos e fica um tempo travado (recuperação).
POUND_START = pose(ground=False, dy=-3, lean=4, front_leg=(78, 100), back_leg=(104, 96),
                   arm=(20, 50), back_arm=(160, 120))
POUND_UP = pose(ground=False, dy=-2, lean=-8, head_tilt=-4, arm=(-100, -78), back_arm=(-108, -86),
                front_leg=(55, 125), back_leg=(80, 140))
POUND_MID = pose(ground=False, dy=-8, lean=2, arm=(-10, 40), back_arm=(-20, 30),
                 front_leg=(50, 120), back_leg=(80, 135))
POUND_FALL = pose(ground=False, dy=-6, lean=10, twist=2, arm=(72, 90), back_arm=(78, 94), reach=1.1,
                  front_leg=(40, 118), back_leg=(72, 132))
POUND_HIT = pose(arm=(30, 84), back_arm=(38, 88), lean=36, twist=3, head_tilt=-12, reach=1.0,
                 front_leg=(4, 98), back_leg=(108, 168))
POUND_HOLD = pose(arm=(30, 84), back_arm=(38, 88), lean=33, twist=3, head_tilt=-10, reach=1.0,
                  front_leg=(8, 96), back_leg=(106, 166))
POUND_RISE = pose(arm=(80, 60), back_arm=(84, 66), lean=16, head_tilt=-4, front_leg=(50, 106), back_leg=(110, 120))


def punches() -> dict:
    hold = [(POUND_HOLD if k % 2 else POUND_HIT, 1, False) for k in range(7)]
    return {
        # Direto: puxa o punho para trás, avança e soca (dano no quadro 4).
        'punch_1': attack_frames([(GUARD, 1, False), (JAB_WIND, 3, False), (JAB_MID, 1, True),
                                  (JAB, 4, True), (JAB, 2, False), (JAB_MID, 1, False)]),
        # Gancho: abaixa e sobe o punho por baixo, termina com o punho no alto.
        'punch_2': attack_frames([(JAB_MID, 1, False), (UPPER_WIND, 3, False), (UPPER_MID, 1, True),
                                  (UPPER, 4, True), (UPPER, 3, False)]),
        # Soco no chão: punhos no alto e soca o chão (onda), levanta devagar.
        'punch_3': attack_frames([(UPPER, 1, False), (SLAM_RAISE, 4, False), (SLAM_MID, 1, True),
                                  (SLAM, 6, True), (SLAM, 2, False), (SLAM_MID, 2, False)]),
        # Pancada no chão, parte no ar (20 FPS): ergue os punhos parado no ar
        # (4 quadros = `air_hang_time`) e desce com os punhos para baixo
        # (o último quadro fica até tocar o chão).
        'punch_air': attack_frames([(POUND_START, 1, False), (POUND_UP, 3, False), (POUND_MID, 1, True),
                                    (POUND_FALL, 3, True)]),
        # Pancada no chão, impacto (10 FPS): bate agachado com os dois punhos,
        # fica travado (respira) e levanta no fim.
        'punch_slam': attack_frames([(POUND_FALL, 0, False), (POUND_HIT, 1, True)] + hold
                                    + [(lerp_pose(POUND_HIT, POUND_RISE, 0.5), 1, False), (POUND_RISE, 1, False),
                                       (GUARD, 1, False)]),
    }


def fist_path(p: dict) -> tuple:
    """Punho em relação aos pés (para o hitbox_path e o muzzle_offsets)."""
    f = fist_of(p)
    return round(f[0]), round(f[1])


# ---- Efeitos ----------------------------------------------------------------------------
def drill(length: int, radius: float, phase: int, glow: bool) -> Image.Image:
    """Broca giratória olhando para a direita: cone branco com espiral
    laranja (a fase da espiral gira entre os quadros) e base grafite."""
    w, h = length + 6, int(radius * 2) + 5
    cv = Canvas(w, h, h // 2)
    cv.cx = 0
    cv.X = np.mgrid[0:h, 0:w][1] + 0.5
    cv.Y = np.mgrid[0:h, 0:w][0] + 0.5 - h / 2
    base_x = 4.0
    cone = polygon(cv, [(base_x, -radius), (base_x + length, 0.0), (base_x, radius)])
    paint(cv, cone, WHITE, 2)
    # Espiral: faixas laranja inclinadas que andam com a fase.
    stripe = ((cv.X * 1.0 + cv.Y * 0.9 + phase * 2.0) % 5.0) < 1.6
    cv.img[cone & stripe & shift(cone, 1, 0) & shift(cone, 0, 1) & shift(cone, 0, -1)] = ORANGE[1]
    collar = rounded_box(cv, (base_x - 1.0, 0.0), 4.0, radius * 2 + 2, 0.0, 1.0)
    paint(cv, collar, GRAPHITE, 2)
    dot(cv, (base_x - 1.0, 0.0), ORANGE[2] if glow else ORANGE[1], 0.8)
    img = cv.image()
    if glow:
        halo = Image.new('RGBA', img.size)
        hp = halo.load()
        ip = img.load()
        for y in range(img.height):
            for x in range(img.width):
                if ip[x, y][3] == 0 and any(0 <= x + dx < img.width and 0 <= y + dy < img.height
                                            and ip[x + dx, y + dy][3] and ip[x + dx, y + dy] != OUTLINE
                                            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    hp[x, y] = (255, 160, 60, 140)
        halo.alpha_composite(img)
        img = halo
    return img


DRILLS = {'small': (18, 5.0, False), 'medium': (24, 7.0, True), 'large': (34, 10.0, True)}
DRILL_FRAMES = 4


def drill_strips() -> dict:
    strips = {}
    for name, (length, radius, glow) in DRILLS.items():
        frames = [drill(length, radius, k, glow) for k in range(DRILL_FRAMES)]
        w, h = frames[0].size
        strip = Image.new('RGBA', (w * DRILL_FRAMES, h))
        for k, f in enumerate(frames):
            strip.alpha_composite(f, (k * w, 0))
        strips[name] = strip
    return strips


def burst(size: int, frames: int, rays: int, color_core, color_mid, color_out, ring: bool) -> Image.Image:
    """Estrela de impacto que abre e some (quadros em faixa)."""
    strip = Image.new('RGBA', (size * frames, size))
    for k in range(frames):
        t = (k + 1) / frames
        im = Image.new('RGBA', (size, size))
        d = ImageDraw.Draw(im)
        c = size / 2
        r_out = c * (0.45 + 0.55 * t)
        r_in = r_out * 0.35
        for i in range(rays):
            a = 2 * math.pi * i / rays + (0.3 if k % 2 else 0)
            tip = (c + math.cos(a) * r_out, c + math.sin(a) * r_out)
            s1 = (c + math.cos(a + 0.35) * r_in, c + math.sin(a + 0.35) * r_in)
            s2 = (c + math.cos(a - 0.35) * r_in, c + math.sin(a - 0.35) * r_in)
            d.polygon([s1, tip, s2], fill=color_out if t > 0.6 else color_mid)
        if t < 0.8:
            d.ellipse((c - r_in, c - r_in, c + r_in, c + r_in), fill=color_mid)
            d.ellipse((c - r_in * 0.5, c - r_in * 0.5, c + r_in * 0.5, c + r_in * 0.5), fill=color_core)
        if ring and t > 0.4:
            d.ellipse((c - r_out, c - r_out, c + r_out, c + r_out), outline=color_mid, width=1)
        strip.alpha_composite(im, (k * size, 0))
    return strip


def wave_strip(w: int = 28, h: int = 24, crest_base: float = 15.0) -> Image.Image:
    """Onda do soco no chão: crista laranja que sobe do chão com pedrinhas
    (4 quadros w x h, a origem fica no meio da borda de baixo; olha para a
    direita). A da pancada no chão é a mesma, maior."""
    n = 4
    k_x = (w - 4) / 24.0
    strip = Image.new('RGBA', (w * n, h))
    for k in range(n):
        cv = Canvas(w, h, h)
        crest = crest_base + (k % 2) * 2 * k_x
        body = polygon(cv, [(-12 * k_x, 0), (-6 * k_x, -crest * 0.6), (2 * k_x, -crest),
                            (8 * k_x, -crest * 0.55), (13 * k_x, 0)])
        paint(cv, body, ORANGE, 2)
        inner = polygon(cv, [(-6 * k_x, 0), (-1 * k_x, -crest * 0.55), (3 * k_x, -crest * 0.75), (7 * k_x, 0)])
        cv.img[inner & body] = ORANGE[3]
        for j, (x, y) in enumerate([(-10, -3), (9, -5), (-4, -9)]):
            dot(cv, ((x + (k * 2 + j) % 3 - 1) * k_x, (y - k) * k_x), GRAPHITE[2], 1.0 * k_x)
        strip.alpha_composite(cv.image(), (k * w, 0))
    return strip


SLAM_FX_W, SLAM_FX_H, SLAM_FX_FRAMES = 112, 48, 7


def slam_impact_strip() -> Image.Image:
    """Impacto da pancada no chão (quadros 112x48, origem no meio da borda
    de baixo): nuvens de poeira que se espalham para os dois lados e somem,
    e por cima o clarão laranja em leque saindo do chão e rachaduras acesas."""
    w, h, n = SLAM_FX_W, SLAM_FX_H, SLAM_FX_FRAMES
    strip = Image.new('RGBA', (w * n, h))
    dust = [GRAPHITE[3], (138, 140, 150, 255), (170, 170, 176, 255)]
    for k in range(n):
        t = k / (n - 1)
        cv = Canvas(w, h, h)
        # Poeira: bolotas que vão para os lados, sobem um pouco e somem.
        if k >= 1:
            for side in (-1, 1):
                for j, (dx, dy, rr) in enumerate(((9, -7, 9), (21, -9, 8), (33, -6, 7), (44, -4, 5))):
                    life = 1.0 - t * (0.55 + 0.1 * j)
                    if life <= 0.12:
                        continue
                    cx = side * (dx + 14 * t)
                    cy = dy - 8 * t
                    rad = rr * (0.6 + 0.6 * life)
                    blob = ellipse(cv, (cx, cy), rad, rad * 0.85) & (cv.Y <= 0)
                    paint(cv, blob, dust, 1, outline=False)
        # Leque de raios para cima (só nos primeiros quadros).
        if k <= 3:
            r = 14 + 26 * (k / 3)
            fan = np.zeros(cv.X.shape, bool)
            core = np.zeros(cv.X.shape, bool)
            for i in range(7):
                a = math.radians(-160 + 140 * i / 6)
                tip = (math.cos(a) * r, math.sin(a) * r * 0.85)
                fan |= polygon(cv, [(-3.0, 0.0), tip, (3.0, 0.0)])
            core |= ellipse(cv, (0, 0), 9 - 2 * k, 6 - k)
            fan &= cv.Y <= 0
            cv.img[fan] = ORANGE[1] if k < 2 else ORANGE[0]
            cv.img[fan & (np.hypot(cv.X, cv.Y) < r * 0.55)] = ORANGE[2]
            if k < 3:
                cv.img[core & (cv.Y <= 0)] = ORANGE[3]
        # Rachaduras acesas no chão.
        if k <= 4:
            glow = ORANGE[2] if k < 2 else ORANGE[1] if k < 4 else ORANGE[0]
            for side in (-1, 1):
                for j, (x0, x1, y1) in enumerate(((4, 20, -1), (14, 34, -2), (26, 46, -1))):
                    if x1 * (0.5 + 0.5 * min(1.0, k / 2)) > x0:
                        line(cv, (side * x0, -0.5), (side * x1 * (0.5 + 0.5 * min(1.0, k / 2)), y1 + 0.5), glow, 0.5)
        strip.alpha_composite(cv.image(), (k * w, 0))
    return strip


# ---- Saída ------------------------------------------------------------------------------
## Animação -> (FPS, repete).
ANIMS = {
    'idle': (4.0, True), 'run': (12.0, True), 'jump': (10.0, False), 'fall': (8.0, True),
    'dash': (12.0, True), 'charge': (14.0, True), 'wall_slide': (5.0, False), 'wall_jump': (10.0, False),
    'hurt': (12.0, False), 'shoot': (12.0, False), 'shoot_air': (12.0, False), 'shoot_wall': (12.0, False),
    'shoot_run': (12.0, True), 'punch_1': (20.0, False), 'punch_2': (20.0, False),
    'punch_3': (20.0, False), 'punch_air': (20.0, False), 'punch_slam': (10.0, False),
}


def build_all() -> dict:
    built = {'idle': idle(), 'run': run(), 'jump': jump(), 'fall': fall(), 'dash': dash(),
             'charge': charge(), 'wall_slide': wall_slide(), 'wall_jump': wall_jump(), 'hurt': hurt(),
             'shoot': shoot(), 'shoot_air': shoot_air(), 'shoot_wall': shoot_wall(), 'shoot_run': shoot_run()}
    built.update(punches())
    return built


def save_strip(path: str, frames: list) -> None:
    strip = Image.new('RGBA', (frames[0].width * len(frames), frames[0].height))
    for i, f in enumerate(frames):
        strip.alpha_composite(f, (i * f.width, 0))
    strip.save(path)


def write_frames_tres(built: dict) -> None:
    lines = ['[gd_resource type="SpriteFrames" format=3]', '']
    for k, name in enumerate(ANIMS):
        lines.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/hero_rhino/hero_rhino_{name}.png" '
                     f'id="{k + 1}_{name}"]')
    lines.append('')
    for k, name in enumerate(ANIMS):
        frames = built[name]
        w, h = frames[0].size
        for i in range(len(frames)):
            lines += [f'[sub_resource type="AtlasTexture" id="{name}_{i}"]',
                      f'atlas = ExtResource("{k + 1}_{name}")',
                      f'region = Rect2({i * w}, 0, {w}, {h})', '']
    anims = []
    for name, (fps, loop) in ANIMS.items():
        frames = ', '.join('{\n"duration": 1.0,\n"texture": SubResource("%s_%d")\n}' % (name, i)
                           for i in range(len(built[name])))
        anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
                     % (frames, 'true' if loop else 'false', name, fps))
    lines.append('[resource]')
    lines.append('animations = [' + ', '.join(anims) + ']')
    with open(FRAMES_TRES, 'w') as f:
        f.write('\n'.join(lines) + '\n')
    print('rhino_form_frames.tres reescrito')


def save_sheet(built: dict, path: str) -> None:
    """Prévia: todas as animações, uma por linha, pés na mesma linha."""
    cols = max(len(f) for f in built.values())
    sheet = Image.new('RGBA', (cols * BIG, len(built) * BIG), (52, 58, 84, 255))
    d = ImageDraw.Draw(sheet)
    for row, (name, frames) in enumerate(built.items()):
        for col, f in enumerate(frames):
            x0 = col * BIG + (BIG - f.width) // 2
            y0 = row * BIG + BIG_FEET - (f.height // 2 + 32)
            sheet.alpha_composite(f, (x0, y0))
        d.line([(0, row * BIG + BIG_FEET), (sheet.width, row * BIG + BIG_FEET)], fill=(80, 90, 120, 255))
        d.text((2, row * BIG + 2), name, fill=(255, 255, 255, 255))
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(path)


def write_effect_frames(path: str, anims: list) -> None:
    """SpriteFrames de efeitos em faixa: lista de (nome, png, quadros, fps, repete)."""
    lines = ['[gd_resource type="SpriteFrames" format=3]', '']
    for k, (_name, png, _n, _fps, _loop) in enumerate(anims):
        lines.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/effects/{png}" id="{k + 1}_tex"]')
    lines.append('')
    blocks = []
    for k, (name, png, count, fps, loop) in enumerate(anims):
        im = Image.open(os.path.join(EFFECTS, png))
        w, h = im.width // count, im.height
        for i in range(count):
            lines += [f'[sub_resource type="AtlasTexture" id="{name}_{i}"]', f'atlas = ExtResource("{k + 1}_tex")',
                      f'region = Rect2({i * w}, 0, {w}, {h})', '']
        frames = ', '.join('{"duration": 1.0, "texture": SubResource("%s_%d")}' % (name, i) for i in range(count))
        blocks.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
                      % (frames, 'true' if loop else 'false', name, fps))
    lines.append('[resource]')
    lines.append('animations = [' + ', '.join(blocks) + ']')
    with open(path, 'w') as f:
        f.write('\n'.join(lines) + '\n')


def main() -> None:
    built = build_all()
    os.makedirs(OUT, exist_ok=True)
    for name in ANIMS:
        save_strip(os.path.join(OUT, f'hero_rhino_{name}.png'), built[name])
        print(f'{name}: {len(built[name])} quadros {built[name][0].width}x{built[name][0].height}')
    for name, strip in drill_strips().items():
        strip.save(os.path.join(EFFECTS, f'drill_{name}.png'))
        print(f'drill_{name}: {DRILL_FRAMES} quadros {strip.width // DRILL_FRAMES}x{strip.height}')
    burst(24, 4, 8, ORANGE[3], ORANGE[2], ORANGE[1], True).save(os.path.join(EFFECTS, 'rhino_impact.png'))
    burst(20, 3, 6, ORANGE[3], ORANGE[2], ORANGE[1], False).save(os.path.join(EFFECTS, 'drill_flash.png'))
    wave_strip().save(os.path.join(EFFECTS, 'rhino_wave.png'))
    wave_strip(44, 36, 26.0).save(os.path.join(EFFECTS, 'rhino_slam_wave.png'))
    slam_impact_strip().save(os.path.join(EFFECTS, 'rhino_slam_impact.png'))
    write_frames_tres(built)
    write_effect_frames(os.path.join(GAME, 'entities', 'projectiles', 'drill_shot_frames.tres'),
                        [(n, f'drill_{n}.png', DRILL_FRAMES, 20.0, True) for n in DRILLS])
    write_effect_frames(os.path.join(GAME, 'entities', 'effects', 'drill_flash_frames.tres'),
                        [('default', 'drill_flash.png', 3, 24.0, False)])
    write_effect_frames(os.path.join(GAME, 'entities', 'effects', 'rhino_impact_frames.tres'),
                        [('default', 'rhino_impact.png', 4, 20.0, False)])
    write_effect_frames(os.path.join(GAME, 'entities', 'projectiles', 'rhino_wave_frames.tres'),
                        [('default', 'rhino_wave.png', 4, 14.0, True)])
    write_effect_frames(os.path.join(GAME, 'entities', 'projectiles', 'rhino_slam_wave_frames.tres'),
                        [('default', 'rhino_slam_wave.png', 4, 14.0, True)])
    write_effect_frames(os.path.join(GAME, 'entities', 'effects', 'rhino_slam_impact_frames.tres'),
                        [('default', 'rhino_slam_impact.png', SLAM_FX_FRAMES, 14.0, False)])
    # Medidas para os .tres dos socos (hitbox_path) e do tiro (muzzle_offsets).
    for name, p in (('JAB_MID', JAB_MID), ('JAB', JAB), ('UPPER_MID', UPPER_MID), ('UPPER', UPPER),
                    ('SLAM_MID', SLAM_MID), ('SLAM', SLAM), ('POUND_FALL', POUND_FALL), ('POUND_HIT', POUND_HIT)):
        print(f'punho {name}: {fist_path(p)}')
    # Boca da broca: frente do punho esticado (MUZZLE_AHEAD px à frente do centro).
    for name, p in (('shoot', shoot_pose()), ('shoot_air', shoot_air_pose()),
                    ('shoot_run', run_pose(0, arm=SHOOT_ARM)), ('shoot_wall', shoot_wall_pose())):
        f = pt(fist_of(p), SHOOT_ARM[1], MUZZLE_AHEAD)
        print(f'boca {name}: ({round(f[0])}, {round(f[1])})')
    if '--sheet' in sys.argv:
        save_sheet(built, sys.argv[sys.argv.index('--sheet') + 1])


if __name__ == '__main__':
    main()
