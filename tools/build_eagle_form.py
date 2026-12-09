"""Monta os sprites da Forma Águia (Miguel com capacete de águia e asas).

Fontes (reference/hero_eagle/, geradas por gen_eagle_form.py; 4 gerações):
  - base_raw_7.png: pose base (edit-image-pixen a partir da pose do Tigre
    repintada por código). A PixelLab deixou o rosto de fora: `close_visor`
    fecha o capacete com um visor grafite e uma linha azul (pele -> visor).
  - run_out.png / moves_out.png: folhas repintadas (truque das folhas: pose
    base no 1º quadro + quadros do Miguel). A PixelLab repintou bem a
    armadura, mas errou a cabeça (cabelo ou capacete sem bico): o capacete
    da pose base é colado por cima de cada quadro (`put_helmet`), alinhado
    pelo rosto do quadro original do Miguel (frente do rosto e queixo).
  - actions_out.png: pose de planar (corpo inclinado) e tiro na parede.

Por código (cores da chefe Águia: grafite, dourado, branco, laranja, azul):
  - asas mecânicas de penas grafite com borda dourada, dobradas nas costas
    em todas as animações de movimento (como as da Forma Morcego) e
    abertas no planar (`glide`);
  - golpes de garras nos pés (talon_1..3 e talon_air): a perna da frente da
    pose base é articulada (coxa e canela giradas por RotSprite), garras
    douradas no pé e rastro dourado que segue as garras;
  - penas-lâmina do tiro (feather_small/medium/large) e brilho da pena.

Saídas: my-hero-son/assets/sprites/hero_eagle/hero_eagle_<anim>.png,
assets/sprites/effects/feather_<tamanho>.png, data/forms/eagle_form_frames.tres
e entities/projectiles/feather_shot_frames.tres (reescritos inteiros). Imprime o
caminho das garras de cada golpe (para o `hitbox_path` dos talon_*.tres) e a
boca de cada pose de tiro (para o `muzzle_offsets` do eagle_form.tres).

Uso: python tools/build_eagle_form.py [--sheet previa.png]
"""
import math
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_wing_attack as wa  # noqa: E402  (RotSprite e contorno)

REPO = os.path.join(HERE, '..')
SRC = os.path.join(REPO, 'reference', 'hero_eagle')
HERO = os.path.join(REPO, 'my-hero-son', 'assets', 'sprites', 'hero')
OUT = os.path.join(REPO, 'my-hero-son', 'assets', 'sprites', 'hero_eagle')
EFFECTS = os.path.join(REPO, 'my-hero-son', 'assets', 'sprites', 'effects')
FRAMES_TRES = os.path.join(REPO, 'my-hero-son', 'data', 'forms', 'eagle_form_frames.tres')
FEATHER_TRES = os.path.join(REPO, 'my-hero-son', 'entities', 'projectiles', 'feather_shot_frames.tres')
SIZE = 64
BIG = 128
## Linha dos pés nos quadros de 128x128 (como os golpes das outras Formas).
BIG_FEET = 96

# ---- Paleta -----------------------------------------------------------------
OUTLINE = (12, 12, 18, 255)
VISOR = [(30, 32, 44, 255), (46, 50, 66, 255), (70, 78, 100, 255)]
VISOR_GLOW = (60, 150, 230, 255)
FEATHER = (62, 64, 78, 255)
FEATHER_LIGHT = (104, 106, 122, 255)
FEATHER_DARK = (38, 40, 52, 255)
FEATHER_FAR = (46, 48, 60, 255)
ARM = (98, 100, 114, 255)
GOLD = (236, 186, 96, 255)
GOLD_DARK = (176, 120, 52, 255)
GOLD_LIGHT = (255, 230, 160, 255)
GOLD_CORE = (255, 250, 225, 255)
BLUE = (60, 150, 230, 255)
## Luva grafite (as mãos de pele do Miguel que sobraram).
GLOVE = [(112, 114, 128, 255), (80, 82, 96, 255)]
WHITE = (252, 250, 244, 255)

# ---- Capacete -----------------------------------------------------------------
## Última linha do capacete na pose base (abaixo vem o pescoço e o ombro).
HELMET_BOTTOM = 26


def is_skin(c: tuple) -> bool:
    """Pele do Miguel (rosto e mãos): clara e quente."""
    return c[3] > 0 and c[0] > 150 and c[0] - c[1] > 20 and c[2] >= 0.5 * c[0]


def is_hair(c: tuple) -> bool:
    """Cabelo castanho do Miguel (quente e escuro, nada de vermelho vivo)."""
    return c[3] > 0 and c[0] < 200 and c[0] - c[1] >= 8 and c[0] >= c[2] and c[1] > c[0] * 0.45 \
        and not is_skin(c)


def is_red(c: tuple) -> bool:
    """Vermelho do canhão e das linhas do Miguel (vira dourado na Águia)."""
    return c[3] > 0 and c[0] > 120 and c[0] > c[1] * 2.2 and c[0] > c[2] * 2.0


def face(im: Image.Image) -> tuple:
    """Rosto de um quadro olhando para a direita: (frente, queixo, trás).

    É o maior pedaço de pele na metade de cima (as mãos ficam de fora)."""
    px = im.load()
    w, h = im.size
    skin = {(x, y) for y in range(min(h, 37)) for x in range(w) if is_skin(px[x, y])}
    best: set = set()
    seen: set = set()
    for start in sorted(skin, key=lambda p: (p[1], p[0])):
        if start in seen:
            continue
        comp = {start}
        stack = [start]
        while stack:
            x, y = stack.pop()
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    q = (x + dx, y + dy)
                    if q in skin and q not in comp:
                        comp.add(q)
                        stack.append(q)
        seen |= comp
        if len(comp) > len(best):
            best = comp
    if not best:
        raise ValueError('quadro sem rosto')
    return max(p[0] for p in best), max(p[1] for p in best), min(p[0] for p in best), best


def close_visor(im: Image.Image, glow: bool = True) -> Image.Image:
    """Pinta a pele que sobrou (rosto) como o visor do capacete fechado.

    Cada linha com pele é preenchida entre o primeiro e o último pixel de pele
    (pega olhos e boca no meio). As 2 primeiras linhas do visor têm reflexo
    e a 4ª ganha a linha azul (o "olho" do visor), se o visor for largo."""
    out = im.copy()
    px = out.load()
    rows = []
    for y in range(out.height):
        xs = [x for x in range(out.width) if is_skin(px[x, y]) and y < 40]
        if xs:
            rows.append((y, min(xs), max(xs)))
    if not rows:
        return out
    top = rows[0][0]
    for y, x0, x1 in rows:
        for x in range(x0, x1 + 1):
            if px[x, y][3] == 0:
                continue
            k = 0
            if y - top <= 1:
                k = 2 if x - x0 < 4 else 1
            elif y - top <= 3:
                k = 1
            px[x, y] = VISOR[k]
        if glow and y - top == 3 and x1 - x0 >= 6:
            for x in range(x0 + 3, x1 + 1):
                px[x, y] = VISOR_GLOW
    return out


def _load(name: str) -> Image.Image:
    return Image.open(os.path.join(SRC, name)).convert('RGBA')


BASE_RAW = _load('base_raw_7.png')
## Rosto da pose base da PixelLab (antes de fechar o visor): âncora do capacete.
BASE_FACE = face(BASE_RAW)[:3]
BASE = close_visor(BASE_RAW)
HELMET = BASE.crop((0, 0, SIZE, HELMET_BOTTOM + 1))


def _neighbors(p: tuple):
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            if dx or dy:
                yield p[0] + dx, p[1] + dy


def put_helmet(out: Image.Image, src: Image.Image, fix: tuple = (0, 0)) -> Image.Image:
    """Troca a cabeça de `out` pelo capacete da pose base (olhando para a
    direita). O lugar vem do rosto do quadro original do Miguel (`src`):
    frente do rosto e queixo; `fix` corrige à mão quando precisa."""
    front, chin, _back, comp = face(src)
    spx = src.load()
    w, h = src.size
    head = set(comp)
    head |= {(x, y) for y in range(min(h, chin + 2)) for x in range(w) if is_hair(spx[x, y])}
    # Contorno escuro em volta do cabelo e do rosto também sai.
    ring = set()
    for p in head:
        for q in _neighbors(p):
            if 0 <= q[0] < w and 0 <= q[1] < h and q not in head and sum(spx[q][:3]) < 90 \
                    and spx[q][3] and q[1] <= chin + 1:
                ring.add(q)
    head |= ring
    result = out.copy()
    opx = result.load()
    for x, y in head:
        if 0 <= x < result.width and 0 <= y < result.height:
            opx[x, y] = (0, 0, 0, 0)
    # O que a PixelLab desenhou na cabeça (cabelo, pele, capacete sem bico).
    for y in range(min(result.height, chin + 2)):
        for x in range(result.width):
            c = opx[x, y]
            if c[3] and (is_hair(c) or is_skin(c) or (min(c[:3]) > 150 and y < chin - 2)):
                opx[x, y] = (0, 0, 0, 0)
    # Restos soltos de contorno (sem vizinho colorido) somem.
    for y in range(min(result.height, chin + 2)):
        for x in range(result.width):
            c = opx[x, y]
            if c[3] and sum(c[:3]) < 60:
                solid = any(0 <= q[0] < result.width and 0 <= q[1] < result.height
                            and opx[q][3] and sum(opx[q][:3]) >= 60 for q in _neighbors((x, y)))
                if not solid:
                    opx[x, y] = (0, 0, 0, 0)
    dx = front - BASE_FACE[0] + fix[0]
    dy = chin - BASE_FACE[1] + fix[1]
    layer = Image.new('RGBA', result.size)
    layer.alpha_composite(HELMET, (max(dx, 0), max(dy, 0)), (max(-dx, 0), max(-dy, 0)))
    result.alpha_composite(layer)
    return result


def is_orange_line(c: tuple) -> bool:
    """Linhas laranja que a PixelLab pintou na armadura (viram dourado)."""
    return c[3] > 0 and c[0] > 120 and c[2] < 100 and c[0] - c[1] > 40 and c[1] > c[2]


def recolor_body(im: Image.Image, below: int) -> Image.Image:
    """Vermelho do canhão do Miguel vira dourado; abaixo da linha `below` (o
    queixo), o laranja das linhas também e as mãos de pele viram luva grafite."""
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            c = px[x, y]
            lum = sum(c[:3]) / 3
            if y < below and not is_red(c):
                continue  # cabeça: o bico laranja e o rosto ficam
            if is_red(c) or is_orange_line(c):
                px[x, y] = GOLD_LIGHT if lum > 170 else GOLD if lum > 105 else GOLD_DARK
            elif is_skin(c):
                px[x, y] = GLOVE[0] if lum > 190 else GLOVE[1]
    return out


# ---- Asas ---------------------------------------------------------------------
def _pt(origin: tuple, angle: float, dist: float) -> tuple:
    a = math.radians(angle)
    return origin[0] + math.cos(a) * dist, origin[1] + math.sin(a) * dist


def _r(p: tuple) -> tuple:
    return round(p[0]), round(p[1])


def wing(root: tuple, w: dict, size: tuple, far: bool = False) -> Image.Image:
    """Asa mecânica de águia: braço (grafite com faixa dourada e junta azul)
    do ombro até o pulso e penas grafite em leque presas ao longo do braço.
    As penas perto do pulso (primárias) são as mais longas e ficam por cima.
    `w`: arm (ângulo do braço), arm_len, d0/d1 (direção da 1ª e da última
    pena), l0/l1 (comprimento da 1ª e da última), n (quantas penas)."""
    layer = Image.new('RGBA', size)
    d = ImageDraw.Draw(layer)
    wrist = _pt(root, w['arm'], w['arm_len'])
    n = w.get('n', 6)
    fill = FEATHER_FAR if far else FEATHER
    light = FEATHER if far else FEATHER_LIGHT
    # Penas, da mais perto do ombro (embaixo) até a do pulso (por cima).
    for i in range(n):
        t = i / (n - 1)
        start = (root[0] + (wrist[0] - root[0]) * (0.1 + 0.9 * t),
                 root[1] + (wrist[1] - root[1]) * (0.1 + 0.9 * t))
        angle = w['d0'] + (w['d1'] - w['d0']) * t
        length = w['l0'] + (w['l1'] - w['l0']) * t
        perp = angle + 90
        half = w.get('half', 2.0)
        tip = _pt(start, angle, length)
        mid = _pt(start, angle, length * 0.7)
        poly = [_pt(start, perp, half), _pt(mid, perp, half), tip,
                _pt(mid, perp, -half), _pt(start, perp, -half)]
        d.polygon([_r(p) for p in poly], fill=fill, outline=FEATHER_DARK)
        # Haste clara no meio da pena (lê como pena, não como chapa).
        d.line([_r(_pt(start, angle, 2)), _r(_pt(start, angle, length * 0.8))], fill=light, width=1)
    # Placa do braço (coberteiras): grafite clara com a borda dourada por cima
    # e a junta azul no pulso.
    plate = [_pt(root, w['arm'] + 90, 2), _pt(wrist, w['arm'] + 90, 2.5),
             _pt(wrist, w['arm'] - 90, 1.5), _pt(root, w['arm'] - 90, 1.5)]
    d.polygon([_r(p) for p in plate], fill=ARM if not far else FEATHER_FAR)
    if not far:
        d.line([_r(_pt(root, w['arm'] - 90, 1.5)), _r(_pt(wrist, w['arm'] - 90, 1.5))], fill=GOLD, width=1)
        d.line([_r(_pt(root, w['arm'] + 90, 2)), _r(_pt(wrist, w['arm'] + 90, 2.5))], fill=GOLD_DARK, width=1)
        d.point(_r(wrist), fill=BLUE)
    return outline(layer)


def outline(layer: Image.Image) -> Image.Image:
    """Contorno de 1 px (4 vizinhos) em volta do que foi desenhado."""
    out = layer.copy()
    src = layer.load()
    dst = out.load()
    w, h = layer.size
    for y in range(h):
        for x in range(w):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3]:
                    dst[x, y] = OUTLINE
                    break
    return out


## Asa dobrada nas costas: o braço sobe um pouco para trás do ombro e as
## penas descem coladas às costas, inclinadas para trás.
FOLDED = {'arm': -112, 'arm_len': 9, 'd0': 88, 'd1': 116, 'l0': 12, 'l1': 27, 'n': 5, 'half': 1.8}
## A asa do outro lado aparece um pouco atrás e acima (mais escura).
FAR_SHIFT = (-3, -1)
## Asa aberta no planar: braço para trás e um pouco para cima, penas em leque.
OPEN = {'arm': -158, 'arm_len': 17, 'd0': 118, 'd1': 192, 'l0': 11, 'l1': 25, 'n': 8}
OPEN_FAR = {'arm': -128, 'arm_len': 15, 'd0': 150, 'd1': 214, 'l0': 10, 'l1': 22, 'n': 7}


def with_wings(body: Image.Image, root: tuple, near: dict, far: dict = None,
               far_shift: tuple = FAR_SHIFT, clip_left: int = -1) -> Image.Image:
    """Corpo com as asas atrás (a de longe primeiro)."""
    out = Image.new('RGBA', body.size)
    if far is not None:
        out.alpha_composite(wing((root[0] + far_shift[0], root[1] + far_shift[1]), far, body.size, True))
    out.alpha_composite(wing(root, near, body.size))
    if clip_left >= 0:
        out.paste((0, 0, 0, 0), (0, 0, clip_left, body.height))
    out.alpha_composite(body)
    return out


def swayed(w: dict, sway: float) -> dict:
    s = dict(w)
    for key in ('arm', 'd0', 'd1'):
        s[key] += sway
    return s


# ---- Quadros de movimento -----------------------------------------------------
def cells(im: Image.Image, cols: int, n: int, w: int = SIZE, h: int = SIZE) -> list:
    return [im.crop(((k % cols) * w, (k // cols) * h, (k % cols) * w + w, (k // cols) * h + h)) for k in range(n)]


def align(new: Image.Image, ref: Image.Image) -> Image.Image:
    """Pés na mesma linha do quadro original do Miguel."""
    dy = ref.getbbox()[3] - new.getbbox()[3]
    out = Image.new('RGBA', new.size)
    out.alpha_composite(new, (0, max(dy, 0)), (0, max(-dy, 0)))
    return out


## Ombro de trás (raiz das asas) em relação ao rosto do quadro original:
## `ROOT_BACK` px atrás da nuca e `ROOT_DOWN` px abaixo do queixo.
ROOT_BACK = 9
ROOT_DOWN = 3
## Ajustes à mão (dx, dy) do capacete e do ombro, por animação e quadro.
HELMET_FIX = {}
ROOT_FIX = {}
## Balanço das asas (graus) em cada quadro.
SWAY = {
    'run': [0, -3, -5, -3, 0, -3, -5, -3],
    'shoot_run': [0, -3, -5, -3, 0, -3, -5, -3],
    'jump': [6, 8],
    'fall': [-6, -8],
    'wall_jump': [14, 18],
    'hurt': [10, 14],
    'dash': [40],
}
## Desenhos que olham para a esquerda (as costas ficam à direita).
FACING_LEFT = {'wall_slide'}
## Costas encostadas na parede: a asa não passa da borda de trás do corpo.
CLIP_BACK = {'wall_slide', 'shoot_wall'}
## Animações de movimento (64x64; shoot_wall e shoot_run têm 96x64) e de onde vêm.
MOVES_ORDER = ['jump', 'jump', 'fall', 'fall', 'wall_jump', 'wall_jump', 'hurt', 'hurt',
               'dash', 'wall_slide', 'shoot', 'shoot_air']
ROOTS_USED = {}


def process(name: str, index: int, out: Image.Image, src: Image.Image) -> tuple:
    """Quadro repintado -> capacete da Águia e sem vermelho, ainda sem asas.
    Devolve (corpo, ombro de trás) olhando para a direita."""
    if name in FACING_LEFT:
        out = out.transpose(Image.FLIP_LEFT_RIGHT)
        src = src.transpose(Image.FLIP_LEFT_RIGHT)
    out = align(out, src)
    front, chin, back, _ = face(src)
    out = recolor_body(out, chin + 2)
    body = put_helmet(out, src, HELMET_FIX.get(name, {}).get(index, (0, 0)))
    fix = ROOT_FIX.get(name, {}).get(index, (0, 0))
    return body, (back - ROOT_BACK + fix[0], chin + ROOT_DOWN + fix[1])


def finish_frame(name: str, index: int, body: Image.Image, root: tuple) -> Image.Image:
    """Põe as asas dobradas atrás do corpo (e desvira os desenhos para a esquerda)."""
    sways = SWAY.get(name, [])
    sway = sways[index] if index < len(sways) else 0
    clip = body.getbbox()[0] if name in CLIP_BACK else -1
    frame = with_wings(body, root, swayed(FOLDED, sway), swayed(FOLDED, sway), clip_left=clip)
    if name in FACING_LEFT:
        frame = frame.transpose(Image.FLIP_LEFT_RIGHT)
        root = (frame.width - 1 - root[0], root[1])
    ROOTS_USED[(name, index)] = root
    return frame


def hero_frames(name: str, w: int = SIZE) -> list:
    strip = Image.open(os.path.join(HERO, f'hero_{name}.png')).convert('RGBA')
    return [strip.crop((i * w, 0, i * w + w, SIZE)) for i in range(strip.width // w)]


## Ombro de trás e quadril da pose base.
IDLE_ROOT = (BASE_FACE[2] - ROOT_BACK, BASE_FACE[1] + ROOT_DOWN)
IDLE_HIP = 40
## Cintura da corrida: o tiro correndo usa o tronco da pose de tiro em cima
## dela e as pernas da corrida embaixo.
RUN_HIP = 40
## Largura dos quadros com o braço esticado (tiro na parede e correndo).
WIDE = 96


def still_body() -> Image.Image:
    """Pose parada sem asas: a pose base repintada na folha da corrida (com as
    mesmas linhas douradas dos outros quadros) e o capacete da base."""
    still = cells(_load('run_out.png'), 3, 1)[0]
    return put_helmet(recolor_body(align(still, BASE_RAW), BASE_FACE[1] + 2), BASE_RAW)


def build_moves() -> dict:
    built = {}
    bodies = {}
    run_out = cells(_load('run_out.png'), 3, 9)[1:]
    for i, (o, s) in enumerate(zip(run_out, hero_frames('run'))):
        bodies[('run', i)] = (process('run', i, o, s), face(s))
    moves_out = cells(_load('moves_out.png'), 4, 13)[1:]
    moves_src = cells(_load('moves_in.png'), 4, 13)[1:]
    for k, name in enumerate(MOVES_ORDER):
        index = MOVES_ORDER[:k].count(name)
        src = moves_src[k]
        if name in FACING_LEFT:
            src = src.transpose(Image.FLIP_LEFT_RIGHT)
        bodies[(name, index)] = (process(name, index, moves_out[k], moves_src[k]), face(src))
    actions_out = cells(_load('actions_out.png'), 2, 6, WIDE, SIZE)
    actions_src = cells(_load('actions_in.png'), 2, 6, WIDE, SIZE)
    bodies[('shoot_wall', 0)] = (process('shoot_wall', 0, actions_out[5], actions_src[5]), None)
    for (name, index), ((body, root), _face) in bodies.items():
        built.setdefault(name, []).append(finish_frame(name, index, body, root))
    # Tiro correndo: tronco da pose de tiro (deslocado com o rosto) em cima
    # das pernas da corrida, num quadro mais largo para caber o braço.
    (shoot_body, _root), shoot_face = bodies[('shoot', 0)]
    pad = (WIDE - SIZE) // 2
    frames = []
    for i in range(8):
        (run_body, root), run_face = bodies[('run', i)]
        dx, dy = run_face[0] - shoot_face[0], run_face[1] - shoot_face[1]
        mixed = Image.new('RGBA', (WIDE, SIZE))
        mixed.alpha_composite(run_body.crop((0, RUN_HIP, SIZE, SIZE)), (pad, RUN_HIP))
        torso = Image.new('RGBA', (WIDE, SIZE))
        torso.alpha_composite(shoot_body.crop((0, 0, SIZE, RUN_HIP)), (pad + dx, max(dy, 0)), (0, max(-dy, 0)))
        torso.paste((0, 0, 0, 0), (0, RUN_HIP, WIDE, SIZE))
        mixed.alpha_composite(torso)
        frames.append(finish_frame('shoot_run', i, mixed, (root[0] + pad, root[1])))
    built['shoot_run'] = frames
    # Parado: respiração (corpo acima do quadril 1 px abaixo).
    still = still_body()
    breath = still.copy()
    top = still.crop((0, 0, SIZE, IDLE_HIP))
    breath.paste((0, 0, 0, 0), (0, 0, SIZE, IDLE_HIP + 1))
    breath.alpha_composite(top, (0, 1))
    built['idle'] = [with_wings(still, IDLE_ROOT, FOLDED, FOLDED),
                     with_wings(breath, (IDLE_ROOT[0], IDLE_ROOT[1] + 1), FOLDED, FOLDED)]
    built['glide'] = build_glide(actions_out[4])
    return built


# ---- Planar -------------------------------------------------------------------
## Onde o corpo de planar (96x64) entra no quadro de 128x128.
GLIDE_AT = (16, 34)
## A guia do planar é a pose base girada 30° (sentido horário) em volta de
## (32, 40) e colada em (16, -4) da célula: o ombro vai junto.
GLIDE_TILT = 30
GLIDE_GUIDE_AT = (16, -4)
## Batida leve das asas abertas (graus) em cada quadro do planar.
GLIDE_FLAP = [0, 5, 8, 4]


def rot_point(p: tuple, pivot: tuple, ccw: float) -> tuple:
    """Gira um ponto em volta de `pivot` (graus no sentido anti-horário da tela)."""
    a = math.radians(ccw)
    dx, dy = p[0] - pivot[0], p[1] - pivot[1]
    return pivot[0] + dx * math.cos(a) + dy * math.sin(a), pivot[1] - dx * math.sin(a) + dy * math.cos(a)


def build_glide(cell: Image.Image) -> list:
    body = Image.new('RGBA', (BIG, BIG))
    body.alpha_composite(recolor_body(cell, 0), GLIDE_AT)
    root = rot_point(IDLE_ROOT, (32, 40), -GLIDE_TILT)
    root = _r((root[0] + GLIDE_GUIDE_AT[0] + GLIDE_AT[0], root[1] + GLIDE_GUIDE_AT[1] + GLIDE_AT[1]))
    frames = []
    for i, flap in enumerate(GLIDE_FLAP):
        frames.append(with_wings(body, root, swayed(OPEN, flap), swayed(OPEN_FAR, flap), far_shift=(1, -2)))
        ROOTS_USED[('glide', i)] = root
    return frames


# ---- Golpes: garras nos pés ---------------------------------------------------
## Pose parada no quadro de 128x128 (pés na linha 95, centro em x 64).
BODY_AT = (32, 32)
## Pontos da perna da frente na pose parada (quadro de 64x64): quadril,
## joelho e ponta do pé; e onde a perna é cortada.
HIP = (37, 46)
KNEE = (37, 53)
TOE = (42, 61)
FRONT_LEG_X = 34
HIP_Y = 45
KNEE_Y = 53
GROUND_ROW = BODY_AT[1] + SIZE - 1
## Centro do giro do chute giratório (meio do corpo).
SPIN_CENTER = (64, 72)


def _f(p: tuple) -> tuple:
    """Ponto da pose parada (64x64) no quadro de 128x128."""
    return p[0] + BODY_AT[0], p[1] + BODY_AT[1]


def rotate_about(im: Image.Image, ccw: float, pivot: tuple) -> Image.Image:
    """RotSprite em volta de `pivot` (graus anti-horários)."""
    if abs(ccw) < 0.01:
        return im.copy()
    w, h = im.size
    box = im.getbbox()
    if box is None:
        return im.copy()
    half = int(max(math.hypot(x - pivot[0], y - pivot[1])
                   for x in (box[0], box[2]) for y in (box[1], box[3]))) + 3
    side = half * 2
    # Só a parte desenhada vai para o RotSprite (bem mais rápido).
    canvas = Image.new('RGBA', (side, side))
    ox, oy = half - round(pivot[0]), half - round(pivot[1])
    canvas.alpha_composite(im.crop(box), (box[0] + ox, box[1] + oy))
    spun = wa.rotate_pixel_art(canvas, -ccw)
    out = Image.new('RGBA', (w, h))
    out.alpha_composite(spun, (max(-ox, 0), max(-oy, 0)), (max(ox, 0), max(oy, 0)))
    return out


def _parts(still: Image.Image) -> dict:
    """Separa a pose parada em tronco, perna de trás, coxa e canela (128x128)."""
    parts = {k: Image.new('RGBA', (BIG, BIG)) for k in ('upper', 'back', 'thigh', 'shin')}
    px = still.load()
    for y in range(SIZE):
        for x in range(SIZE):
            c = px[x, y]
            if not c[3]:
                continue
            if y < HIP_Y:
                key = 'upper'
            elif x < FRONT_LEG_X:
                key = 'back'
            elif y < KNEE_Y:
                key = 'thigh'
            else:
                key = 'shin'
            parts[key].putpixel(_f((x, y)), c)
    return parts


def leg_geometry(thigh: float, shin: float) -> tuple:
    """Joelho e ponta do pé (no quadro 128) para a coxa e a canela giradas
    (graus anti-horários a partir da perna pendurada: + = para a frente)."""
    knee = rot_point(_f(KNEE), _f(HIP), thigh)
    toe = rot_point(_f(TOE), _f(KNEE), shin)
    return knee, (toe[0] + knee[0] - _f(KNEE)[0], toe[1] + knee[1] - _f(KNEE)[1])


def toe_point(pose: dict) -> tuple:
    _knee, toe = leg_geometry(pose['thigh'], pose['shin'])
    q = rot_point(toe, SPIN_CENTER, pose.get('spin', 0.0))
    return q[0], q[1] - pose.get('lift', 0.0)


def draw_claws(frame: Image.Image, toe: tuple, foot_dir: float) -> None:
    """Três garras douradas curvas saindo da ponta do pé (com contorno)."""
    layer = Image.new('RGBA', frame.size)
    d = ImageDraw.Draw(layer)
    for k, spread in enumerate((-35, 0, 35)):
        base = _pt(toe, foot_dir + spread - 90, 1.5 * (k - 1))
        mid = _pt(base, foot_dir + spread * 0.5, 4)
        tip = _pt(mid, foot_dir + spread * 0.5 + 50, 4)
        d.line([_r(base), _r(mid), _r(tip)], fill=GOLD, width=2)
        d.line([_r(mid), _r(tip)], fill=GOLD_LIGHT, width=1)
        d.point(_r(tip), fill=GOLD_CORE)
    frame.alpha_composite(outline(layer))


def leg_pose(parts: dict, pose: dict) -> Image.Image:
    """Monta um quadro de golpe: asas + perna de trás + tronco (inclinado
    `lean`) + coxa e canela giradas + garras; depois gira o quadro inteiro
    `spin` graus em volta do meio do corpo e sobe `lift` px."""
    hip = _f(HIP)
    wings_spec = pose.get('wings', FOLDED)
    upper = with_wings(parts['upper'], _f(IDLE_ROOT), wings_spec, pose.get('far', wings_spec),
                       far_shift=pose.get('far_shift', FAR_SHIFT))
    frame = Image.new('RGBA', (BIG, BIG))
    frame.alpha_composite(parts['back'])
    frame.alpha_composite(rotate_about(upper, pose.get('lean', 0.0), hip))
    knee, toe = leg_geometry(pose['thigh'], pose['shin'])
    frame.alpha_composite(rotate_about(parts['thigh'], pose['thigh'], hip))
    shin = rotate_about(parts['shin'], pose['shin'], _f(KNEE))
    kx, ky = round(knee[0] - _f(KNEE)[0]), round(knee[1] - _f(KNEE)[1])
    moved = Image.new('RGBA', (BIG, BIG))
    moved.alpha_composite(shin, (max(kx, 0), max(ky, 0)), (max(-kx, 0), max(-ky, 0)))
    frame.alpha_composite(moved)
    draw_claws(frame, toe, -pose['shin'])
    if pose.get('spin', 0.0):
        frame = rotate_about(frame, pose['spin'], SPIN_CENTER)
    lift = round(pose.get('lift', 0.0))
    if lift:
        moved = Image.new('RGBA', (BIG, BIG))
        moved.alpha_composite(frame, (0, max(-lift, 0)), (0, max(lift, 0)))
        frame = moved
    return frame


def _lerp_pose(a: dict, b: dict, t: float) -> dict:
    return {k: a.get(k, 0.0) + (b.get(k, 0.0) - a.get(k, 0.0)) * t
            for k in ('thigh', 'shin', 'lean', 'spin', 'lift')}


def draw_trail(frame: Image.Image, points: list, ground) -> None:
    """Rastro dourado seguindo as garras (atrás do corpo): fino e pontilhado
    no começo, grosso e claro perto da ponta (agora)."""
    if len(points) < 2:
        return
    layer = Image.new('RGBA', frame.size)
    d = ImageDraw.Draw(layer)
    n = len(points) - 1
    for k in range(n):
        t = (k + 1) / n
        a, b = _r(points[k]), _r(points[k + 1])
        if t < 0.3:
            if k % 2 == 0:
                d.line([a, b], fill=GOLD_DARK, width=1)
        elif t < 0.65:
            d.line([a, b], fill=GOLD, width=2)
        else:
            d.line([a, b], fill=GOLD, width=4)
            d.line([a, b], fill=GOLD_LIGHT, width=2)
            if t > 0.85:
                d.line([a, b], fill=GOLD_CORE, width=1)
    if ground is not None:
        layer.paste((0, 0, 0, 0), (0, ground + 1, frame.width, frame.height))
    layer.alpha_composite(frame)
    frame.paste(layer)


## Linhas do tempo dos golpes (20 FPS; o mergulho toca a 10). Cada quadro é
## uma pose: coxa e canela (graus para a frente), inclinação do tronco
## (lean), giro do quadro inteiro (spin) e subida (lift). `trail` = o rastro
## segue as garras desde o começo do corte até este quadro. Cada golpe começa
## na pose em que o anterior terminou (o joelho meio erguido, CHAMBER).
CHAMBER = {'thigh': 40, 'shin': 10, 'lean': 3}
TIMELINES = {
    # Chute frontal: ergue o joelho e estica as garras em arco para a frente.
    'talon_1': [
        {'thigh': 15, 'shin': 5, 'lean': 1},
        {'thigh': 60, 'shin': 12, 'lean': 4},
        {'thigh': 82, 'shin': 45, 'lean': 7, 'trail': True},
        {'thigh': 84, 'shin': 92, 'lean': 10, 'trail': True},
        {'thigh': 80, 'shin': 97, 'lean': 10, 'trail': True},
        {'thigh': 80, 'shin': 94, 'lean': 10},
        {'thigh': 65, 'shin': 45, 'lean': 7},
        {'thigh': 48, 'shin': 16, 'lean': 4},
        CHAMBER,
    ],
    # Chute subindo: a perna desce para trás e sobe varrendo até o alto.
    'talon_2': [
        CHAMBER,
        {'thigh': 12, 'shin': -4, 'lean': 0},
        {'thigh': -12, 'shin': -16, 'lean': -2},
        {'thigh': 40, 'shin': 48, 'lean': 4, 'trail': True},
        {'thigh': 108, 'shin': 118, 'lean': 11, 'trail': True},
        {'thigh': 148, 'shin': 158, 'lean': 16, 'trail': True},
        {'thigh': 156, 'shin': 166, 'lean': 17, 'trail': True},
        {'thigh': 120, 'shin': 100, 'lean': 12},
        {'thigh': 70, 'shin': 38, 'lean': 6},
        CHAMBER,
    ],
    # Chute giratório: agacha, dá um mortal para trás com a perna esticada
    # (as garras desenham um círculo na frente e em cima) e pousa.
    'talon_3': [
        CHAMBER,
        {'thigh': 15, 'shin': 8, 'lean': 0, 'lift': -2},
        {'thigh': 30, 'shin': 20, 'lean': 0, 'lift': -3},
        {'thigh': 110, 'shin': 120, 'lean': 8, 'lift': 6, 'trail': True},
        {'thigh': 110, 'shin': 120, 'lean': 8, 'lift': 12, 'spin': 60, 'trail': True},
        {'thigh': 110, 'shin': 120, 'lean': 8, 'lift': 16, 'spin': 120, 'trail': True},
        {'thigh': 110, 'shin': 120, 'lean': 8, 'lift': 16, 'spin': 180, 'trail': True},
        {'thigh': 110, 'shin': 120, 'lean': 8, 'lift': 14, 'spin': 240, 'trail': True},
        {'thigh': 110, 'shin': 120, 'lean': 8, 'lift': 10, 'spin': 300, 'trail': True},
        {'thigh': 80, 'shin': 80, 'lean': 6, 'lift': 5, 'spin': 360},
        {'thigh': 30, 'shin': 12, 'lean': 2},
        {'thigh': 0, 'shin': 0, 'lean': 0},
    ],
}
## Mergulho de garras no ar (estilo "chute voador"): encolhe e estica a perna
## para baixo e para a frente, com as asas para cima e para trás.
DIVE_WINGS = {'arm': -112, 'arm_len': 14, 'd0': 150, 'd1': 236, 'l0': 10, 'l1': 24, 'n': 7}
DIVE_WINGS_FAR = {'arm': -95, 'arm_len': 12, 'd0': 170, 'd1': 250, 'l0': 9, 'l1': 21, 'n': 6}
TALON_AIR = [
    {'thigh': 70, 'shin': 15, 'lean': 4},
    {'thigh': 38, 'shin': 36, 'lean': 16, 'dive': True},
    {'thigh': 36, 'shin': 38, 'lean': 17, 'dive': True, 'streak': 1},
    {'thigh': 38, 'shin': 36, 'lean': 16, 'dive': True, 'streak': 2},
    {'thigh': 36, 'shin': 38, 'lean': 17, 'dive': True, 'streak': 1},
    {'thigh': 38, 'shin': 36, 'lean': 16, 'dive': True, 'streak': 2},
]
## Passos de interpolação entre dois quadros (rastro liso) e quantos quadros
## para trás o rastro alcança.
TRAIL_STEPS = 5
TRAIL_FRAMES = 3
## Pontas das garras nos quadros do corte (para o hitbox_path dos talon_*.tres).
TALON_PATHS = {}


def build_attack(name: str, timeline: list, parts: dict) -> list:
    frames = []
    path = []
    for k, pose in enumerate(timeline):
        frame = leg_pose(parts, pose)
        if pose.get('trail') and k > 0:
            first = max(k - TRAIL_FRAMES, 0)
            points = []
            for j in range(first, k):
                for s in range(TRAIL_STEPS):
                    points.append(toe_point(_lerp_pose(timeline[j], timeline[j + 1], s / TRAIL_STEPS)))
            points.append(toe_point(pose))
            draw_trail(frame, points, None if name == 'talon_3' else GROUND_ROW)
            toe = toe_point(pose)
            path.append((round(toe[0] - BIG // 2), round(toe[1] - BIG_FEET)))
        frames.append(frame)
    TALON_PATHS[name] = path
    return frames


def draw_streaks(frame: Image.Image, phase: int) -> None:
    """Riscos de velocidade dourados atrás do mergulho (para cima e para trás)."""
    layer = Image.new('RGBA', frame.size)
    d = ImageDraw.Draw(layer)
    for k, (x, y, length) in enumerate([(34, 72, 12), (40, 64, 16), (30, 82, 10)]):
        off = 3 if (k + phase) % 2 else 0
        a = (x - off, y - off * 2)
        d.line([_r(a), _r(_pt(a, -125, length))], fill=GOLD_DARK if k % 2 else GOLD, width=1)
    layer.alpha_composite(frame)
    frame.paste(layer)


def build_dive(parts: dict) -> list:
    frames = []
    for pose in TALON_AIR:
        spec = dict(pose)
        if pose.get('dive'):
            spec.update(wings=DIVE_WINGS, far=DIVE_WINGS_FAR, far_shift=(2, -1))
        frame = leg_pose(parts, spec)
        if pose.get('streak'):
            draw_streaks(frame, pose['streak'])
        frames.append(frame)
    toe = toe_point(TALON_AIR[-1])
    TALON_PATHS['talon_air'] = [(round(toe[0] - BIG // 2), round(toe[1] - BIG_FEET))]
    return frames


def build_attacks() -> dict:
    parts = _parts(still_body())
    built = {name: build_attack(name, timeline, parts) for name, timeline in TIMELINES.items()}
    built['talon_air'] = build_dive(parts)
    return built


# ---- Penas do tiro --------------------------------------------------------------
def feather_sprite(length: int, width: int, glow: bool, shimmer: bool) -> Image.Image:
    """Pena-lâmina apontando para a direita: corpo branco com a borda dourada,
    ponta afiada e haste; carregada, fica dourada com um rastro atrás."""
    w, h = length + 6, width + 4
    im = Image.new('RGBA', (w, h))
    d = ImageDraw.Draw(im)
    cy = h // 2
    tip = (w - 2, cy)
    body = [(5, cy - 1), (w * 0.45, cy - width / 2), (w * 0.8, cy - width / 4), tip,
            (w * 0.8, cy + width / 4), (w * 0.5, cy + width / 2 - 0.5), (6, cy + 1)]
    if glow:
        d.line([(1, cy), (w * 0.4, cy)], fill=GOLD_DARK, width=max(width - 3, 1))
        d.line([(0, cy), (w * 0.3, cy)], fill=GOLD, width=1)
    d.polygon([_r(p) for p in body], fill=GOLD_LIGHT if glow else WHITE, outline=GOLD)
    d.line([(3, cy), (w - 4, cy)], fill=GOLD if glow else GOLD_DARK, width=1)
    if shimmer:
        d.line([_r((w * 0.55, cy - 1)), (w - 5, cy - 1)], fill=GOLD_CORE, width=1)
    return outline(im)


## Tamanho de cada pena (comprimento, largura, carregada).
FEATHERS = {'small': (12, 5, False), 'medium': (16, 7, True), 'large': (20, 9, True)}


def build_feathers() -> dict:
    """Faixas de 2 quadros (brilho piscando) para cada tamanho de pena."""
    out = {}
    for name, (length, width, glow) in FEATHERS.items():
        frames = [feather_sprite(length, width, glow, s) for s in (False, True)]
        strip = Image.new('RGBA', (frames[0].width * 2, frames[0].height))
        for i, f in enumerate(frames):
            strip.alpha_composite(f, (i * f.width, 0))
        out[name] = strip
    return out


# ---- Saída ------------------------------------------------------------------------
## Animação -> (FPS, repete).
ANIMS = {
    'idle': (2.2, True), 'run': (14.0, True), 'jump': (10.0, False), 'fall': (8.0, True),
    'dash': (12.0, True), 'wall_slide': (5.0, False), 'wall_jump': (10.0, False),
    'hurt': (12.0, False), 'shoot': (5.0, False), 'shoot_air': (5.0, False),
    'shoot_wall': (5.0, False), 'shoot_run': (14.0, True), 'glide': (8.0, True),
    'talon_1': (20.0, False), 'talon_2': (20.0, False), 'talon_3': (20.0, False),
    'talon_air': (10.0, False),
}


def save_strip(name: str, frames: list) -> None:
    strip = Image.new('RGBA', (frames[0].width * len(frames), frames[0].height))
    for i, f in enumerate(frames):
        strip.alpha_composite(f, (i * f.width, 0))
    strip.save(os.path.join(OUT, f'hero_eagle_{name}.png'))
    print(f'{name}: {len(frames)} quadros {frames[0].width}x{frames[0].height}')


def write_frames_tres(built: dict) -> None:
    lines = ['[gd_resource type="SpriteFrames" format=3]', '']
    for k, name in enumerate(ANIMS):
        lines.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/hero_eagle/hero_eagle_{name}.png" '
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
    print('eagle_form_frames.tres reescrito')


def write_feather_frames(strips: dict) -> None:
    """SpriteFrames do tiro (small, medium, large; 2 quadros cada)."""
    lines = ['[gd_resource type="SpriteFrames" format=3]', '']
    for k, name in enumerate(strips):
        lines.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/effects/feather_{name}.png" '
                     f'id="{k + 1}_tex"]')
    lines.append('')
    for k, (name, strip) in enumerate(strips.items()):
        w, h = strip.width // 2, strip.height
        for i in range(2):
            lines += [f'[sub_resource type="AtlasTexture" id="{name}_{i}"]', f'atlas = ExtResource("{k + 1}_tex")',
                      f'region = Rect2({i * w}, 0, {w}, {h})', '']
    anims = []
    for name in strips:
        frames = ', '.join('{\n"duration": 1.0,\n"texture": SubResource("%s_%d")\n}' % (name, i) for i in range(2))
        anims.append('{\n"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": 12.0\n}' % (frames, name))
    lines.append('[resource]')
    lines.append('animations = [' + ', '.join(anims) + ']')
    with open(FEATHER_TRES, 'w') as f:
        f.write('\n'.join(lines) + '\n')
    print('feather_shot_frames.tres reescrito')


def muzzle_offsets(built: dict) -> None:
    """Ponta do braço esticado (o pixel mais à frente na altura do peito) de
    cada pose de tiro, em relação aos pés (para o muzzle_offsets)."""
    for name in ('shoot', 'shoot_air', 'shoot_wall', 'shoot_run'):
        f = built[name][0]
        px = f.load()
        best = None
        for y in range(24, 44):
            for x in range(f.width - 1, -1, -1):
                if px[x, y][3]:
                    if best is None or x > best[0]:
                        best = (x, y)
                    break
        print(f'boca {name}: Vector2({best[0] - f.width // 2 + 2}, {best[1] - SIZE})')


def save_sheet(built: dict, path: str) -> None:
    """Prévia: todas as animações, uma por linha, com os pés na mesma linha."""
    cols = max(len(f) for f in built.values())
    sheet = Image.new('RGBA', (cols * BIG, len(built) * BIG), (52, 58, 84, 255))
    d = ImageDraw.Draw(sheet)
    for row, (name, frames) in enumerate(built.items()):
        for col, f in enumerate(frames):
            x0 = col * BIG + (BIG - f.width) // 2
            y0 = row * BIG + (BIG_FEET - SIZE if f.height == SIZE else 0)
            sheet.alpha_composite(f, (x0, y0))
            root = ROOTS_USED.get((name, col))
            if root and '--debug' in sys.argv:
                d.point((x0 + root[0], y0 + root[1]), fill=(0, 255, 0, 255))
        d.line([(0, row * BIG + BIG_FEET), (sheet.width, row * BIG + BIG_FEET)], fill=(80, 90, 120, 255))
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(path)


def main() -> None:
    built = build_moves()
    built.update(build_attacks())
    os.makedirs(OUT, exist_ok=True)
    for name in ANIMS:
        save_strip(name, built[name])
    feathers = build_feathers()
    for name, strip in feathers.items():
        strip.save(os.path.join(EFFECTS, f'feather_{name}.png'))
        print(f'feather_{name}: 2 quadros {strip.width // 2}x{strip.height}')
    write_feather_frames(feathers)
    write_frames_tres(built)
    for name, path in TALON_PATHS.items():
        print(f'garras {name}: ' + ', '.join(f'{x}, {y}' for x, y in path))
    muzzle_offsets(built)
    if '--sheet' in sys.argv:
        save_sheet(built, sys.argv[sys.argv.index('--sheet') + 1])


if __name__ == '__main__':
    main()
