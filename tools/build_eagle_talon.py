"""Monta os chutes com garras da Forma Águia (talon_1..3 e talon_air).

Refeitos em dez/2026 (o dono: "zero fluidez"). A versão antiga girava só a
perna da pose parada por RotSprite: perna fina, pequena e dura. Agora o corpo
inteiro vem da PixelLab (reference/hero_eagle/talon_bodies/, gerados por
gen_talon.py): poses-chave pelo `edit-image-pixen` e quadros do meio pelo
`animate-with-text-v3` com 1º e último quadro, com os golpes ENCADEADOS
(cada um começa na pose em que o anterior parou):

  talon_1  chute frontal: ergue o joelho e estica a perna na altura do peito
           (t1: parado -> chute); recolhe para o joelho erguido.
  talon_2  chute alto em arco: do joelho erguido a perna sobe por cima da
           cabeça (t2) e desce cortando até pisar em base larga (t3).
  talon_3  voadora: agacha e salta com as asas batendo (t4: base larga ->
           encolhido no ar), estica a voadora no ar e pousa no chute (t5) e
           volta ao parado (t1 ao contrário).
  ar       mergulho de garras: do encolhido estica as pernas para baixo e para
           a frente (t6) e segue mergulhando com as asas para cima.

Por código (mesmas cores e asas do build_eagle_form.py):
  - limpeza (restos da folha), laranja da PixelLab -> dourado da Águia;
  - capacete da pose base colado em todos os quadros (girado pela inclinação
    da cabeça), para o rosto não "ferver" entre quadros;
  - asas mecânicas que ajudam o movimento: abrem para equilibrar o chute,
    abrem por cima da cabeça no chute alto, batem para baixo no salto da
    voadora e ficam para cima e para trás no mergulho;
  - rastro dourado que segue a ponta do pé (curva lisa pelos quadros);
  - caminho das garras (`hitbox_path`) e o centro do mergulho.

Os quadros são de 128x128 com os pés na linha 95 (a origem do herói fica no
meio da borda de baixo do corpo, como nos outros golpes).

Uso: importado pelo build_eagle_form.py (`build_attacks`). Sozinho:
  python tools/build_eagle_talon.py --sheet previa.png [--debug]
"""
import math
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_eagle_form as ef  # noqa: E402

BODIES = os.path.join(HERE, '..', 'reference', 'hero_eagle', 'talon_bodies')
CELL = 96
FRAME = 128
## Onde a célula de 96x96 da PixelLab entra no quadro de 128x128 (pés na
## linha 95 nos dois).
CELL_AT = (24, 0)
## Origem do herói (pés) no quadro.
FEET = (FRAME // 2, 96)
FPS = 20.0

# ---- Cores ----------------------------------------------------------------------
GOLD_LIGHT = ef.GOLD_LIGHT
GOLD = ef.GOLD
GOLD_DARK = ef.GOLD_DARK
GOLD_CORE = ef.GOLD_CORE


def _is_white(c: tuple) -> bool:
    return c[3] > 0 and min(c[:3]) > 175 and max(c[:3]) - min(c[:3]) < 70


def _is_beak(c: tuple) -> bool:
    return c[3] > 0 and c[0] > 200 and c[2] < 70 and 110 < c[1] < 200


def _is_warm(c: tuple) -> bool:
    """Laranja/amarelo das linhas da armadura e dos borrões de movimento."""
    return c[3] > 0 and c[0] > 110 and c[0] - c[2] > 70 and c[0] >= c[1]


def _gold(c: tuple) -> tuple:
    lum = (c[0] * 0.5 + c[1] * 0.4 + c[2] * 0.1)
    if lum > 205:
        return GOLD_LIGHT
    if lum > 140:
        return GOLD
    return GOLD_DARK


def clean(im: Image.Image, min_size: int = 25) -> Image.Image:
    """Tira pedacinhos soltos (restos de célula vizinha, poeira da PixelLab)."""
    px = im.load()
    w, h = im.size
    seen = set()
    out = im.copy()
    opx = out.load()
    for y in range(h):
        for x in range(w):
            if (x, y) in seen or not px[x, y][3]:
                continue
            comp = [(x, y)]
            seen.add((x, y))
            k = 0
            while k < len(comp):
                cx, cy = comp[k]
                k += 1
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        q = (cx + dx, cy + dy)
                        if 0 <= q[0] < w and 0 <= q[1] < h and q not in seen and px[q][3]:
                            seen.add(q)
                            comp.append(q)
            if len(comp) < min_size:
                for q in comp:
                    opx[q] = (0, 0, 0, 0)
    return out


# ---- Capacete -------------------------------------------------------------------
def helmet_info(im: Image.Image) -> tuple:
    """(centro do branco do capacete, ângulo centro -> bico em graus da tela,
    caixa do capacete)."""
    px = im.load()
    w, h = im.size
    whites = [(x, y) for y in range(h) for x in range(w) if _is_white(px[x, y])]
    cx = sum(p[0] for p in whites) / len(whites)
    cy = sum(p[1] for p in whites) / len(whites)
    x0 = min(p[0] for p in whites) - 3
    x1 = max(p[0] for p in whites) + 10
    y0 = min(p[1] for p in whites) - 3
    y1 = max(p[1] for p in whites) + 3
    beak = [(x, y) for y in range(max(y0, 0), min(y1, h)) for x in range(max(x0, 0), min(x1, w))
            if _is_beak(px[x, y]) and math.hypot(x - cx, y - cy) < 18]
    bx = sum(p[0] for p in beak) / len(beak)
    by = sum(p[1] for p in beak) / len(beak)
    return (cx, cy), math.degrees(math.atan2(by - cy, bx - cx)), (x0, y0, x1, y1)


def _official_helmet() -> tuple:
    """Capacete da pose base (camada do tamanho da célula) e os dados dele."""
    still = ef.still_body()
    layer = Image.new('RGBA', (CELL, CELL))
    head = still.crop((0, 0, ef.SIZE, ef.HELMET_BOTTOM + 1))
    layer.alpha_composite(head, (8, 32))
    center, angle, _box = helmet_info(layer)
    return layer, center, angle


HELMET, HELMET_CENTER, HELMET_ANGLE = _official_helmet()
## Ombro de trás (raiz das asas) da pose parada, na célula de 96x96.
BASE_ROOT = (ef.IDLE_ROOT[0] + 8, ef.IDLE_ROOT[1] + 32)


def put_helmet(body: Image.Image, fix: tuple = (0, 0)) -> tuple:
    """Troca o capacete do quadro pelo da pose base, girado pela inclinação
    da cabeça. Devolve (quadro, inclinação em graus anti-horários, centro)."""
    center, angle, box = helmet_info(body)
    lean = HELMET_ANGLE - angle
    out = body.copy()
    px = out.load()
    # Apaga o capacete gerado (branco, bico e brilho azul) antes de colar.
    for y in range(max(box[1], 0), min(box[3] + 1, CELL)):
        for x in range(max(box[0], 0), min(box[2] + 1, CELL)):
            c = px[x, y]
            if _is_white(c) or _is_beak(c) or (c[3] and c[2] > c[0] + 80):
                px[x, y] = (0, 0, 0, 0)
    spun = ef.rotate_about(HELMET, lean, HELMET_CENTER)
    dx = round(center[0] - HELMET_CENTER[0]) + fix[0]
    dy = round(center[1] - HELMET_CENTER[1]) + fix[1]
    layer = Image.new('RGBA', (CELL, CELL))
    layer.alpha_composite(spun, (max(dx, 0), max(dy, 0)), (max(-dx, 0), max(-dy, 0)))
    # Pixels soltos do capacete antigo que sobraram fora do novo somem.
    lpx = layer.load()
    for y in range(max(box[1], 0), min(box[3] + 1, CELL)):
        for x in range(max(box[0], 0), min(box[2] + 1, CELL)):
            if lpx[x, y][3] or not px[x, y][3]:
                continue
            near = sum(1 for ddx in (-1, 0, 1) for ddy in (-1, 0, 1)
                       if 0 <= x + ddx < CELL and 0 <= y + ddy < CELL and px[x + ddx, y + ddy][3])
            if near <= 3 and y < center[1] + 6:
                px[x, y] = (0, 0, 0, 0)
    out.alpha_composite(layer)
    return out, lean, (center[0] + fix[0], center[1] + fix[1])


def drop_smears(im: Image.Image, min_size: int = 10, open_ratio: float = 0.6) -> Image.Image:
    """Tira os borrões de movimento da PixelLab (manchas douradas soltas, sem
    contorno): o rastro e o fogo do golpe são desenhados por código."""
    out = im.copy()
    px = out.load()
    w, h = out.size
    gold = {GOLD_LIGHT, GOLD, GOLD_DARK}
    seen = set()
    for y in range(h):
        for x in range(w):
            if (x, y) in seen or px[x, y] not in gold:
                continue
            comp = [(x, y)]
            seen.add((x, y))
            border_open = border = 0
            k = 0
            while k < len(comp):
                cx, cy = comp[k]
                k += 1
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    q = (cx + dx, cy + dy)
                    if not (0 <= q[0] < w and 0 <= q[1] < h):
                        continue
                    c = px[q]
                    if c in gold:
                        if q not in seen:
                            seen.add(q)
                            comp.append(q)
                    else:
                        border += 1
                        border_open += c[3] == 0
            if len(comp) >= min_size and border and border_open / border > open_ratio:
                for q in comp:
                    px[q] = (0, 0, 0, 0)
    return out


def recolor(im: Image.Image, keep_box: tuple) -> Image.Image:
    """Laranja da PixelLab vira o dourado da Águia (fora do capacete)."""
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            if keep_box[0] <= x <= keep_box[2] and keep_box[1] <= y <= keep_box[3]:
                continue
            c = px[x, y]
            if _is_warm(c):
                px[x, y] = _gold(c)
    return out


# ---- Asas -------------------------------------------------------------------------
## Posições das asas (mesmo desenho do build_eagle_form.wing): dobradas,
## meio abertas (equilíbrio), abertas para cima e para trás (chute alto e
## mergulho), abertas (planar) e varridas para baixo (depois da batida).
WINGS = {
    'fold': (ef.FOLDED, ef.FOLDED),
    'half': ({'arm': -138, 'arm_len': 13, 'd0': 100, 'd1': 158, 'l0': 11, 'l1': 25, 'n': 7},
             {'arm': -118, 'arm_len': 12, 'd0': 118, 'd1': 172, 'l0': 10, 'l1': 22, 'n': 6}),
    'open': (ef.OPEN, ef.OPEN_FAR),
    'up': (ef.DIVE_WINGS, ef.DIVE_WINGS_FAR),
    'high': ({'arm': -84, 'arm_len': 14, 'd0': 205, 'd1': 268, 'l0': 11, 'l1': 25, 'n': 7},
             {'arm': -72, 'arm_len': 12, 'd0': 218, 'd1': 276, 'l0': 10, 'l1': 22, 'n': 6}),
    'down': ({'arm': 172, 'arm_len': 15, 'd0': 92, 'd1': 140, 'l0': 11, 'l1': 25, 'n': 8},
             {'arm': -170, 'arm_len': 13, 'd0': 110, 'd1': 160, 'l0': 10, 'l1': 22, 'n': 7}),
}


def _blend(a: dict, b: dict, t: float) -> dict:
    out = {}
    for key in set(a) | set(b):
        va = a.get(key, b.get(key))
        vb = b.get(key, a.get(key))
        if key == 'arm':
            # Ângulo pelo caminho mais curto.
            diff = (vb - va + 180) % 360 - 180
            out[key] = va + diff * t
        else:
            out[key] = va + (vb - va) * t
    out['n'] = round(out['n'])
    return out


def wing_pair(spec: tuple, lean: float) -> tuple:
    """(asa de perto, asa de longe) de uma posição ('de', 'para', t) girada
    junto com o corpo (`lean` graus anti-horários)."""
    a, b, t = spec
    pair = []
    for k in range(2):
        w = _blend(WINGS[a][k], WINGS[b][k], t)
        pair.append(ef.swayed(w, -lean))
    return tuple(pair)


# ---- Linhas do tempo -------------------------------------------------------------
## Cada quadro: corpo (arquivo em talon_bodies/), dx/dy (ajuste no quadro;
## dy negativo = sobe), asas ('de', 'para', t), `tip` = direção (graus da
## tela) em que se procura a ponta do pé que chuta (o pixel mais longe nessa
## direção), `trail` = desenha o rastro até aqui, `hit` = ponto do caminho
## da área de dano.
def F(body, wings=('fold', 'fold', 0.0), dx=0, dy=0, tip=None, trail=False, hit=False, ground=True,
      helmet_fix=(0, 0), rot=0.0, streak=0, fire=None):
    return {'body': body, 'wings': wings, 'dx': dx, 'dy': dy, 'tip': tip, 'trail': trail, 'hit': hit,
            'ground': ground, 'helmet_fix': helmet_fix, 'rot': rot, 'streak': streak, 'fire': fire}


## Direção do mergulho (graus da tela), a mesma do `air_velocity` do
## talon_air.tres (140, 400): para baixo e um pouco para a frente.
DIVE_DIR = math.degrees(math.atan2(400, 140))
## Direção do fogo no pé: entre o movimento e a linha da perna do chute (o
## cone de chama sai pela perna, como a frente de uma nave em reentrada).
FIRE_DIR = (DIVE_DIR + 40) / 2
## Direção (graus da tela) dos riscos de velocidade: contrária ao mergulho
## (air_velocity do talon_air.tres = para baixo e para a frente).
DIVE_STREAK_DIR = -110
## Inclinação (graus anti-horários) do corpo no mergulho: deita um pouco para
## trás, com a perna do chute na frente (mais "flecha").
DIVE_LEAN = 10

TIMELINES = {
    # Chute frontal: 3 de preparo (joelho sobe, asas começam a abrir), 3 de
    # corte (a perna estica e varre de cima até a altura do peito) e 2 de
    # volta ao joelho erguido (onde o golpe 2 começa).
    'talon_1': [
        F('tweens/t1_2', ('fold', 'half', 0.1)),
        F('tweens/t1_3', ('fold', 'half', 0.3), tip=35),
        F('tweens/t1_4', ('fold', 'half', 0.5), tip=-20),
        F('tweens/t1_5', ('fold', 'half', 0.8), tip=-40, trail=True, hit=True),
        F('tweens/t1_6', ('fold', 'half', 1.0), tip=-5, trail=True, hit=True),
        F('tweens/t1_6', ('fold', 'half', 0.9), tip=-5, trail=True, hit=True),
        F('tweens/t1_4', ('fold', 'half', 0.6), tip=-20),
        F('tweens/t1_3', ('fold', 'half', 0.4)),
    ],
    # Chute alto em arco: do joelho erguido a perna sobe por cima da cabeça
    # (asas abrem para trás e para cima, equilibrando) e desce cortando até
    # pisar em base larga (asas varrem para baixo e dobram).
    'talon_2': [
        F('tweens/t2_1', ('half', 'half', 0.0)),
        F('tweens/t2_2', ('half', 'high', 0.3), tip=-75),
        F('tweens/t2_3', ('half', 'high', 0.6), tip=-45, trail=True),
        F('tweens/t2_4', ('half', 'high', 1.0), tip=-80, trail=True, hit=True),
        F('tweens/t3_1', ('high', 'open', 0.5), tip=-40, trail=True, hit=True),
        F('tweens/t3_2', ('open', 'down', 0.4), tip=0, trail=True, hit=True),
        F('tweens/t3_3', ('open', 'down', 1.0), tip=30, trail=True, hit=True),
        F('tweens/t3_4', ('down', 'fold', 0.4), dx=-2),
        F('tweens/t3_5', ('down', 'fold', 0.75), dx=-4),
        F('tweens/t3_6', ('down', 'fold', 1.0), dx=-6),
    ],
    # Voadora: agacha com as asas subindo, bate as asas para baixo e salta
    # encolhido, estica a voadora no ar (asas abertas para trás), pousa no
    # chute e volta ao parado (t1 ao contrário).
    'talon_3': [
        F('tweens/t4_1', ('fold', 'up', 0.4), dx=-6),
        F('tweens/t4_2', ('fold', 'up', 0.9), dx=-6),
        F('tweens/t4_3', ('up', 'down', 0.5), dx=-5, dy=-3, ground=False),
        F('tweens/t4_4', ('up', 'down', 1.0), dx=-4, dy=-8, ground=False),
        F('tweens/t5_3', ('down', 'open', 0.6), dx=-2, dy=-14, tip=0, trail=True, ground=False,
          fire=(0, 0.3)),
        F('tweens/t5_4', ('down', 'open', 1.0), dx=-1, dy=-12, tip=-25, trail=True, hit=True, ground=False,
          fire=(-30, 0.65)),
        F('tweens/t5_5', ('open', 'half', 0.3), dy=-7, tip=-15, trail=True, hit=True, ground=False,
          fire=(-20, 0.8)),
        F('tweens/t5_6', ('open', 'half', 0.6), dy=-3, tip=-5, trail=True, hit=True, ground=False,
          fire=(-8, 0.7)),
        F('tweens/t5_6', ('open', 'half', 1.0), tip=-5, trail=True, hit=True, fire=(0, 0.4)),
        F('tweens/t1_4', ('half', 'fold', 0.4), tip=-20),
        F('tweens/t1_2', ('half', 'fold', 0.8)),
        F('tweens/t1_1', ('half', 'fold', 1.0)),
    ],
    # Os quadros do mergulho também ficam com o pé mais baixo na linha dos
    # pés (a garra é o que toca o chão e o alvo).
    # Mergulho ("chute de reentrada"): do encolhido estica a perna do chute
    # em diagonal para baixo e para a frente, a outra fica dobrada; as asas
    # sobem e ficam para trás e o pé entra em brasa (`fire` = direção do
    # movimento e força), crescendo enquanto desce.
    'talon_air': [
        F('tweens/t6_0', ('fold', 'up', 0.5)),
        F('tweens/t6_1', ('fold', 'up', 0.9), tip=40, fire=(FIRE_DIR, 0.2)),
        F('tweens/t6_2', ('up', 'up', 0.0), tip=40, streak=1, fire=(FIRE_DIR, 0.45), rot=DIVE_LEAN / 2),
    ] + [F('tweens/t6_3', ('up', 'down' if k % 2 else 'open', 0.15), tip=40, hit=True, rot=DIVE_LEAN,
           streak=2 + k % 2, fire=(FIRE_DIR, min(0.65 + 0.1 * k, 1.15) + 0.06 * (k % 2)))
         for k in range(9)],
}

# ---- Pé em brasa (reentrada na atmosfera) ----------------------------------------
## Cores do plasma, da ponta (mais quente) para o fim do cone.
PLASMA_CORE = (255, 252, 236)
PLASMA_HOT = (255, 226, 130)
PLASMA_MID = (250, 176, 60)
PLASMA_OUT = (232, 112, 26)
PLASMA_DEEP = (170, 62, 18)


def _noise(*keys: int) -> float:
    """Ruído fixo (0..1) por posição e quadro: o fogo tremula, mas o mesmo
    quadro sai sempre igual."""
    h = 2166136261
    for k in keys:
        h = ((h ^ (k & 0xFFFFFFFF)) * 16777619) & 0xFFFFFFFF
    return (h % 1000) / 1000.0


def plasma(frame: Image.Image, tip: tuple, travel: float, power: float, phase: int) -> None:
    """Efeito de reentrada na ponta do pé (por código, somado por cima):
    escudo de calor branco-amarelo na frente do pé (núcleo e arco de choque),
    cone de chama dourada/laranja abrindo para trás, contra o movimento, e
    faíscas saindo do rastro. `travel` = direção do movimento (graus da tela),
    `power` 0..1,2 = tamanho e força (cresce enquanto desce), `phase` =
    quadro (a chama tremula)."""
    if power <= 0.0:
        return
    ux, uy = math.cos(math.radians(travel)), math.sin(math.radians(travel))
    bx, by = -ux, -uy          # para trás
    px_, py_ = -uy, ux         # perpendicular
    length = 8.0 + 20.0 * power
    spread = 2.0 + 6.0 * power
    shield = 2.5 + 2.5 * power
    reach = int(length + spread + 8)
    colors = {}
    for y in range(int(tip[1]) - reach, int(tip[1]) + reach + 1):
        for x in range(int(tip[0]) - reach, int(tip[0]) + reach + 1):
            dx, dy = x - tip[0], y - tip[1]
            back = dx * bx + dy * by
            side = dx * px_ + dy * py_
            dist = math.hypot(dx, dy)
            c = None
            if back <= 0.5:
                # Frente do pé: núcleo e arco de choque (o "escudo" queimando).
                if dist <= shield * 0.55:
                    c = PLASMA_CORE
                elif dist <= shield:
                    c = PLASMA_HOT
                elif dist <= shield + 1.3 and abs(side) <= shield + 0.5:
                    c = PLASMA_MID
            else:
                jag = (_noise(phase, round(back)) - 0.5) * 2.4 * power
                end = length * (0.85 + 0.3 * _noise(phase, 7, round(side)))
                if back > end:
                    continue
                half = 0.8 * shield + spread * (back / length) ** 0.75 + jag
                if abs(side) > half:
                    continue
                t_len = back / end
                t_side = abs(side) / max(half, 0.5)
                if t_len < 0.3 and t_side < 0.5:
                    c = PLASMA_CORE
                elif t_len < 0.5 and t_side < 0.7:
                    c = PLASMA_HOT
                elif t_len < 0.75 and t_side < 0.85:
                    c = PLASMA_MID
                elif t_len < 0.92:
                    c = PLASMA_OUT
                elif (x + y + phase) % 2 == 0:
                    c = PLASMA_DEEP
            if c is not None:
                colors[(x, y)] = c
    # Faíscas e calor saindo do rastro (pixels soltos e riscos curtos).
    for k in range(int(3 + 6 * power)):
        r1, r2, r3 = _noise(phase, k, 1), _noise(phase, k, 2), _noise(phase, k, 3)
        back = length * (0.4 + 0.9 * r1)
        side = (r2 - 0.5) * (spread * 2.6 + 4)
        sx = tip[0] + bx * back + px_ * side
        sy = tip[1] + by * back + py_ * side
        colors[(round(sx), round(sy))] = PLASMA_HOT if r3 > 0.5 else PLASMA_MID
        if r3 > 0.7:
            colors[(round(sx + bx * 1.5), round(sy + by * 1.5))] = PLASMA_OUT
    fpx = frame.load()
    w, h = frame.size
    for (x, y), c in colors.items():
        if not (0 <= x < w and 0 <= y < h):
            continue
        base = fpx[x, y]
        if base[3]:
            # Somado (luz por cima da armadura).
            fpx[x, y] = (min(base[0] + c[0], 255), min(base[1] + c[1], 255), min(base[2] + c[2], 255), 255)
        else:
            fpx[x, y] = c + (255,)


def dive_streaks(frame: Image.Image, hip: tuple, phase: int) -> None:
    """Riscos de velocidade dourados saindo das costas, contra o mergulho."""
    layer = Image.new('RGBA', frame.size)
    d = ImageDraw.Draw(layer)
    for k, (ox, oy, length) in enumerate([(-8, -4, 12), (-14, -18, 9), (-4, 8, 8)]):
        gap = ((k + phase) % 2) * 3
        start = (hip[0] + ox, hip[1] + oy)
        a = ef._pt(start, DIVE_STREAK_DIR, gap)
        b = ef._pt(start, DIVE_STREAK_DIR, gap + length)
        d.line([ef._r(a), ef._r(b)], fill=GOLD if k == 0 else GOLD_DARK, width=1)
    layer.alpha_composite(frame)
    frame.paste(layer)


## Passos de interpolação entre dois quadros (rastro liso) e quantos quadros
## para trás o rastro alcança.
TRAIL_STEPS = 6
TRAIL_FRAMES = 3


def _load(name: str) -> Image.Image:
    return clean(Image.open(os.path.join(BODIES, name + '.png')).convert('RGBA'))


_CACHE: dict = {}


def body_frame(name: str, helmet_fix: tuple) -> tuple:
    """Corpo pronto (célula 96x96): limpo, capacete colado e dourado."""
    key = (name, helmet_fix)
    if key not in _CACHE:
        raw = _load(name)
        _center, _angle, box = helmet_info(raw)
        body, lean, center = put_helmet(raw, helmet_fix)
        body = drop_smears(recolor(body, (box[0] - 2, box[1] - 2, box[2], box[3])))
        _CACHE[key] = (body, lean, center)
    return _CACHE[key]


def _shift(im: Image.Image, dx: int, dy: int, size: tuple) -> Image.Image:
    out = Image.new('RGBA', size)
    out.alpha_composite(im, (max(dx, 0), max(dy, 0)), (max(-dx, 0), max(-dy, 0)))
    return out


def find_tip(body: Image.Image, direction: float) -> tuple:
    """Ponta do pé que chuta: o pixel do corpo mais longe na direção dada,
    procurando só abaixo da cabeça."""
    px = body.load()
    a = math.radians(direction)
    ux, uy = math.cos(a), math.sin(a)
    best = None
    for y in range(body.height):
        for x in range(body.width):
            if px[x, y][3] and not _is_white(px[x, y]):
                s = x * ux + y * uy
                if best is None or s > best[0]:
                    best = (s, x, y)
    return best[1], best[2]


## Quadril da pose parada em relação ao centro do capacete (pivô do arco do
## rastro: o arco vem do quadril, nunca do pé).
HIP_FROM_HELMET = (42 - HELMET_CENTER[0], 78 - HELMET_CENTER[1])
## O tronco inclina menos que a cabeça: fração da inclinação da cabeça usada
## nas asas e no ombro.
BODY_LEAN = 0.6


def _arc(points: list, pivot: tuple, steps: int) -> list:
    """Rastro em arco: entre duas pontas seguidas, ângulo e distância em volta
    do quadril mudam aos poucos (curva, não reta)."""
    out = []
    for a, b in zip(points, points[1:]):
        aa = math.atan2(a[1] - pivot[1], a[0] - pivot[0])
        ab = math.atan2(b[1] - pivot[1], b[0] - pivot[0])
        diff = (ab - aa + math.pi) % (2 * math.pi) - math.pi
        ra = math.hypot(a[0] - pivot[0], a[1] - pivot[1])
        rb = math.hypot(b[0] - pivot[0], b[1] - pivot[1])
        for s in range(steps):
            t = s / steps
            ang = aa + diff * t
            r = ra + (rb - ra) * t
            out.append((pivot[0] + math.cos(ang) * r, pivot[1] + math.sin(ang) * r))
    out.append(points[-1])
    return out


def draw_trail(frame: Image.Image, points: list, ground: bool) -> None:
    """Rastro dourado atrás do corpo: fino e pontilhado no começo, grosso e
    claro perto da ponta (agora). Nunca passa do chão."""
    if len(points) < 2:
        return
    layer = Image.new('RGBA', frame.size)
    d = ImageDraw.Draw(layer)
    n = len(points) - 1
    for k in range(n):
        t = (k + 1) / n
        a, b = ef._r(points[k]), ef._r(points[k + 1])
        if t < 0.3:
            if k % 2 == 0:
                d.line([a, b], fill=GOLD_DARK, width=1)
        elif t < 0.6:
            d.line([a, b], fill=GOLD_DARK, width=2)
            d.line([a, b], fill=GOLD, width=1)
        else:
            d.line([a, b], fill=GOLD, width=4)
            d.line([a, b], fill=GOLD_LIGHT, width=2)
            if t > 0.85:
                d.line([a, b], fill=GOLD_CORE, width=1)
    if ground:
        layer.paste((0, 0, 0, 0), (0, FEET[1], frame.width, frame.height))
    layer.alpha_composite(frame)
    frame.paste(layer)


## Onde fica o centro da área de dano, do quadril (0) até a ponta do pé (1).
HIT_REACH = 0.7
## Pontas do pé de cada quadro do corte (para o `hitbox_path`) e o ponto do
## mergulho (para o `hitbox_offset` do talon_air), em relação aos pés.
TALON_PATHS: dict = {}
## Raiz das asas usada em cada quadro (para a prévia com --debug).
ROOTS: dict = {}


def build_attack(name: str) -> list:
    timeline = TIMELINES[name]
    frames = []
    tips = []
    path = []
    for k, spec in enumerate(timeline):
        body, lean, center = body_frame(spec['body'], spec['helmet_fix'])
        dy = spec['dy']
        if spec['ground']:
            dy += 95 - (body.getbbox()[3] - 1)
        ox, oy = CELL_AT[0] + spec['dx'], CELL_AT[1] + dy
        placed = _shift(body, ox, oy, (FRAME, FRAME))
        # Raiz das asas: o ombro da pose parada, levado pelo capacete (centro
        # e inclinação).
        body_lean = lean * BODY_LEAN
        rel = ef.rot_point(BASE_ROOT, HELMET_CENTER, body_lean)
        root = (rel[0] - HELMET_CENTER[0] + center[0] + ox, rel[1] - HELMET_CENTER[1] + center[1] + oy)
        root = ef._r(root)
        ROOTS[(name, k)] = root
        near, far = wing_pair(spec['wings'], body_lean)
        hip = ef.rot_point((HELMET_CENTER[0] + HIP_FROM_HELMET[0], HELMET_CENTER[1] + HIP_FROM_HELMET[1]),
                           HELMET_CENTER, body_lean)
        hip = (hip[0] - HELMET_CENTER[0] + center[0] + ox, hip[1] - HELMET_CENTER[1] + center[1] + oy)
        frame = ef.with_wings(placed, root, near, far)
        tip = None
        if spec['tip'] is not None:
            t = find_tip(body, spec['tip'])
            tip = (t[0] + ox, t[1] + oy)
        if spec['rot']:
            frame = ef.rotate_about(frame, spec['rot'], hip)
            if tip is not None:
                tip = ef.rot_point(tip, hip, spec['rot'])
        if spec['streak']:
            dive_streaks(frame, hip, spec['streak'])
        if spec['fire'] and tip is not None:
            plasma(frame, tip, spec['fire'][0], spec['fire'][1], k)
        tips.append(tip)
        if spec['trail']:
            recent = [p for p in tips[max(k - TRAIL_FRAMES, 0):k + 1] if p is not None]
            draw_trail(frame, _arc(recent, hip, TRAIL_STEPS), spec['ground'] or name != 'talon_3')
        if spec['hit'] and tip is not None:
            # Centro da área de dano: a 70% do caminho do quadril até a ponta
            # do pé (a área cobre a perna inteira, não só a ponta).
            reach = (hip[0] + (tip[0] - hip[0]) * HIT_REACH, hip[1] + (tip[1] - hip[1]) * HIT_REACH)
            path.append((round(reach[0] - FEET[0]), round(reach[1] - FEET[1])))
        frames.append(frame)
    TALON_PATHS[name] = path
    return frames


def build_attacks() -> dict:
    return {name: build_attack(name) for name in TIMELINES}


def save_sheet(built: dict, path: str, scale: int = 3) -> None:
    """Prévia: cada golpe numa linha, todos os quadros em sequência."""
    cols = max(len(f) for f in built.values())
    sheet = Image.new('RGBA', (cols * FRAME, len(built) * FRAME), (52, 58, 84, 255))
    d = ImageDraw.Draw(sheet)
    for row, (name, frames) in enumerate(built.items()):
        for col, f in enumerate(frames):
            sheet.alpha_composite(f, (col * FRAME, row * FRAME))
            if '--debug' in sys.argv:
                root = ROOTS.get((name, col))
                if root:
                    d.point((col * FRAME + root[0], row * FRAME + root[1]), fill=(0, 255, 0, 255))
        d.line([(0, row * FRAME + FEET[1]), (sheet.width, row * FRAME + FEET[1])], fill=(80, 90, 120, 255))
        for col in range(1, cols):
            d.line([(col * FRAME, row * FRAME), (col * FRAME, row * FRAME + FRAME)], fill=(62, 68, 96, 255))
    sheet.resize((sheet.width * scale, sheet.height * scale), Image.NEAREST).save(path)


if __name__ == '__main__':
    result = build_attacks()
    for attack, pts in TALON_PATHS.items():
        print(f'garras {attack}: ' + ', '.join(f'{x}, {y}' for x, y in pts))
    if '--sheet' in sys.argv:
        save_sheet(result, sys.argv[sys.argv.index('--sheet') + 1])
