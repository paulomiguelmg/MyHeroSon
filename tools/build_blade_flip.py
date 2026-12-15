"""Monta o golpe no ar do Miguel (slash_air): um MORTAL PARA A FRENTE com a
lâmina de energia esticada, que desenha um círculo de corte em volta dele.

Pedido do dono (dez/2026): "o ataque aéreo está muito girando em pé; ele
precisa dar um mortal para frente com a espada, e isso gerar um golpe
giratório".

Corpos: poses encolhidas da PixelLab (reference/hero/flip_bodies/, geradas
por gen_flip.py com o `edit-image-pixen` a partir de guias por código):
  tuck_1 = bem encolhido (joelhos no peito, braço reto à frente), o giro;
  tuck_3 = encolhido com o tronco mais em pé, o começo e o fim do mortal.
A espada cinza que a PixelLab desenhou é apagada (fica só o punho).

Por código:
  - o corpo gira em volta do centro (RotSprite: Scale2x 8x + giro + redução,
    sentido horário = cabeça indo para a frente e para baixo);
  - a lâmina sai da mão na linha do antebraço (núcleo branco, rosa, borda
    vermelha) e o comprimento se ajusta para a ponta cair num círculo de
    raio TIP_RADIUS em volta do centro (arco limpo);
  - o rastro segue a ponta pelo círculo: na frente branco/laranja e grosso,
    para trás vermelho e depois vermelho-escuro fino. No fim do giro o
    círculo está completo e vai sumindo.
  - o último quadro abre o corpo de volta para a pose de queda.

Saída: my-hero-son/assets/sprites/hero/hero_slash_air.png (quadros de
128x128 em faixa; o centro do giro fica em CENTER e os pés do herói em
FEET, como nos outros golpes de 128x128: com o Sprite centralizado e offset
(0, -32), a linha 96 cai na origem do herói). Também reescreve a animação
slash_air do data/forms/base_frames.tres e imprime o `hitbox_path` (centro
da lâmina em cada quadro do corte, em relação aos pés), que vai no
data/attacks/slash_air.tres.

Uso: python tools/build_blade_flip.py [--preview saida.png]
"""
import math
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_giraffe_rifle import rotate_pixel_art  # noqa: E402

REPO = Path(__file__).resolve().parent.parent
ROOT = REPO / 'my-hero-son'
HERO = ROOT / 'assets' / 'sprites' / 'hero'
BODIES = REPO / 'reference' / 'hero' / 'flip_bodies'
FRAMES_TRES = ROOT / 'data' / 'forms' / 'base_frames.tres'
ATTACK_TRES = ROOT / 'data' / 'attacks' / 'slash_air.tres'

FRAME = 128
FEET = (64, 96)            # origem do herói (pés) no quadro
CENTER = (64, 66)          # centro do giro: 30 px acima dos pés
FPS = 30.0

WHITE = (255, 255, 255, 255)
PINK = (255, 196, 186, 255)
ORANGE = (255, 150, 64, 255)
RED = (240, 36, 44, 255)
DARK_RED = (150, 12, 36, 255)

## Corpos encolhidos: arquivo, onde a espada da PixelLab começa (x >= é
## apagado), a mão (onde a lâmina nasce) e o centro do corpo, no quadro de
## 64x64. A lâmina segue o antebraço: reto à frente (0°) nos dois.
TUCKS = {
    'tuck_1': {'erase_x': 53, 'hand': (52.0, 32.0), 'center': (33.0, 31.0)},
    'tuck_3': {'erase_x': 51, 'hand': (50.0, 33.5), 'center': (32.0, 31.0)},
}
BLADE_ANGLE = 0.0
## Raio (px) do círculo da ponta da lâmina em volta do centro do giro.
TIP_RADIUS = 54.0
BLADE_HALF_WIDTH = 1.7
## Grossura (px) do rastro na frente (ponta atual) e no trecho mais antigo.
TRAIL_THICK = 8.0
TRAIL_THIN = 1.5

# Linha do tempo, 1 quadro = 1/FPS s:
# (corpo, giro em graus horários, tamanho da lâmina 0..1, rastro)
#   rastro: None, 'cut' (segue a ponta desde o começo do corte) ou
#           ('fade', força) depois do giro (círculo completo sumindo).
TIMELINE = [
    ('tuck_3', -20, 0.55, None),      # junta o corpo, a lâmina acende
    ('tuck_1', 25, 1.0, 'cut'),       # corte (dano): frente
    ('tuck_1', 70, 1.0, 'cut'),       # embaixo
    ('tuck_1', 115, 1.0, 'cut'),
    ('tuck_1', 160, 1.0, 'cut'),      # atrás
    ('tuck_1', 205, 1.0, 'cut'),
    ('tuck_1', 250, 1.0, 'cut'),      # em cima
    ('tuck_1', 295, 1.0, 'cut'),
    ('tuck_1', 340, 1.0, 'cut'),      # de volta à frente: círculo completo
    ('tuck_3', 380, 0.5, ('fade', 0.7)),   # termina o giro, lâmina recolhendo
    ('fall', 0, 0.0, ('fade', 0.3)),       # abre o corpo para a queda
]


def _load_tuck(name: str) -> Image.Image:
    """Corpo encolhido sem a espada cinza da PixelLab."""
    body = Image.open(BODIES / f'{name}.png').convert('RGBA')
    px = body.load()
    for y in range(body.height):
        for x in range(TUCKS[name]['erase_x'], body.width):
            px[x, y] = (0, 0, 0, 0)
    return _drop_specks(body)


def _drop_specks(im: Image.Image, min_size: int = 6) -> Image.Image:
    """Tira pedacinhos soltos (restos da espada)."""
    px = im.load()
    w, h = im.size
    seen = set()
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
                    px[q] = (0, 0, 0, 0)
    return im


def _rotate_point(p: tuple, degrees: float) -> tuple:
    """Gira `p` (relativo ao centro) no sentido horário da tela."""
    a = math.radians(degrees)
    return (p[0] * math.cos(a) - p[1] * math.sin(a), p[0] * math.sin(a) + p[1] * math.cos(a))


def _body_layer(name: str, degrees: float) -> tuple:
    """Corpo girado no quadro de 128x128 e a mão (no quadro) depois do giro."""
    frame = Image.new('RGBA', (FRAME, FRAME))
    if name == 'fall':
        sheet = Image.open(HERO / 'hero_fall.png').convert('RGBA')
        frame.alpha_composite(sheet.crop((0, 0, 64, 64)), (FEET[0] - 32, FEET[1] - 64))
        return frame, None
    spec = TUCKS[name]
    body = _load_tuck(name)
    cx, cy = spec['center']
    # Quadrado de 96x96 com o centro do corpo no meio (nada sai cortado).
    square = Image.new('RGBA', (96, 96))
    square.alpha_composite(body, (48 - round(cx), 48 - round(cy)))
    spun = square if abs(degrees % 360) < 0.01 else rotate_pixel_art(square, degrees)
    frame.alpha_composite(spun, (CENTER[0] - 48, CENTER[1] - 48))
    hx, hy = spec['hand']
    rel = _rotate_point((hx - round(cx), hy - round(cy)), degrees)
    return frame, (CENTER[0] + rel[0], CENTER[1] + rel[1])


def _blade_length(hand: tuple, angle: float) -> float:
    """Comprimento para a ponta cair no círculo TIP_RADIUS (arco limpo)."""
    ux, uy = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    dx, dy = hand[0] - CENTER[0], hand[1] - CENTER[1]
    along = dx * ux + dy * uy
    disc = along * along - (dx * dx + dy * dy) + TIP_RADIUS * TIP_RADIUS
    return -along + math.sqrt(max(disc, 0.0))


def _draw_blade(frame: Image.Image, hand: tuple, angle: float, length: float) -> None:
    """Núcleo branco, rosa e borda vermelha; a ponta afina."""
    if length < 1.0:
        return
    px = frame.load()
    ux, uy = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    reach = int(length) + 3
    for y in range(int(hand[1]) - reach, int(hand[1]) + reach + 1):
        for x in range(int(hand[0]) - reach, int(hand[0]) + reach + 1):
            if not (0 <= x < FRAME and 0 <= y < FRAME):
                continue
            dx, dy = x + 0.5 - hand[0], y + 0.5 - hand[1]
            t = dx * ux + dy * uy
            d = abs(-dx * uy + dy * ux)
            if t < 0.5 or t > length:
                continue
            tip = min(1.0, (length - t) / 6.0)
            half = BLADE_HALF_WIDTH * (0.35 + 0.65 * tip)
            if d > half:
                continue
            px[x, y] = WHITE if d < half * 0.35 else (PINK if d < half * 0.7 else RED)


def _rank(color: tuple) -> int:
    return {DARK_RED: 0, RED: 1, ORANGE: 2, PINK: 3, WHITE: 4}[color]


def _draw_arc(frame: Image.Image, start: float, end: float, fade: float = 1.0) -> None:
    """Rastro em arco pelo círculo da ponta, de `start` (mais antigo) até
    `end` (a ponta agora), em graus. A faixa cresce para dentro (para o
    centro): grossa e clara perto da ponta, fina e escura no fim."""
    if end <= start:
        return
    px = frame.load()
    painted: dict = {}
    span = end - start
    steps = max(16, int(math.radians(span) * TIP_RADIUS * 3))
    for k in range(steps + 1):
        s = k / steps                       # 0 = mais antigo, 1 = ponta
        a = math.radians(start + span * s)
        # Perto da ponta (últimos 60°) é grosso; depois afina até o fim.
        recent = max(0.0, 1.0 - (end - (start + span * s)) / 120.0)
        thick = (TRAIL_THIN + (TRAIL_THICK - TRAIL_THIN) * recent ** 1.5) * fade
        d = 0.0
        while d <= thick:
            r = TIP_RADIUS - d
            x = round(CENTER[0] + math.cos(a) * r - 0.5)
            y = round(CENTER[1] + math.sin(a) * r - 0.5)
            if 0 <= x < FRAME and 0 <= y < FRAME:
                u = d / max(thick, 0.01)    # 0 = borda de fora
                if fade < 0.95:
                    color = RED if fade > 0.5 and u < 0.5 else DARK_RED
                elif recent > 0.66:
                    color = WHITE if 0.2 < u < 0.55 else (ORANGE if u < 0.8 else RED)
                elif recent > 0.3:
                    color = ORANGE if u < 0.35 else (RED if u < 0.8 else DARK_RED)
                elif recent > 0.0:
                    color = RED if u < 0.5 else DARK_RED
                else:
                    color = DARK_RED
                old = painted.get((x, y))
                if old is None or _rank(color) > _rank(old):
                    painted[(x, y)] = color
            d += 0.5
    for (x, y), c in painted.items():
        px[x, y] = c


def build() -> tuple:
    """Monta a faixa. Devolve a imagem e o centro da lâmina (em relação aos
    pés) de cada quadro do corte."""
    out = Image.new('RGBA', (FRAME * len(TIMELINE), FRAME))
    cut_start = None
    centers = []
    last_cut = None
    for i, (body, degrees, size, trail) in enumerate(TIMELINE):
        frame = Image.new('RGBA', (FRAME, FRAME))
        layer, hand = _body_layer(body, degrees)
        angle = BLADE_ANGLE + degrees
        # 1. rastro (atrás do corpo)
        if trail == 'cut':
            if cut_start is None:
                # o corte começa um pouco antes da ponta do 1º quadro
                cut_start = angle - 40.0
            _draw_arc(frame, cut_start, angle)
            last_cut = angle
        elif isinstance(trail, tuple) and last_cut is not None:
            _draw_arc(frame, last_cut - 360.0 + 10.0, last_cut, trail[1])
        # 2. corpo
        frame.alpha_composite(layer)
        # 3. lâmina por cima (braço da frente)
        if hand is not None and size > 0.0:
            length = _blade_length(hand, angle) * size
            _draw_blade(frame, hand, angle, length)
            if trail == 'cut':
                mid = TIP_RADIUS * 0.68
                a = math.radians(angle)
                cx = CENTER[0] + math.cos(a) * mid - FEET[0]
                cy = CENTER[1] + math.sin(a) * mid - FEET[1]
                centers.append((round(cx), round(cy)))
        out.paste(frame, (i * FRAME, 0))
    return out, centers


def write_frames_tres(count: int) -> None:
    """Reescreve a animação slash_air do SpriteFrames da Forma base."""
    text = FRAMES_TRES.read_text()
    ext = re.search(r'\[ext_resource type="Texture2D" path="res://assets/sprites/hero/'
                    r'hero_slash_air\.png" id="(\w+)"\]', text).group(1)
    text = re.sub(r'\[sub_resource type="AtlasTexture" id="AtlasTexture_slash_air_\d+"\]\n'
                  r'atlas = ExtResource\("\w+"\)\nregion = Rect2\([^)]*\)\n\n', '', text)
    text = re.sub(r', \{\n"frames": \[[^\]]*?\],\n"loop": (?:true|false),\n"name": &"slash_air",\n'
                  r'"speed": [\d.]+\n\}', '', text, flags=re.S)
    subs, frames = [], []
    for i in range(count):
        sub_id = f'AtlasTexture_slash_air_{i}'
        subs.append(f'[sub_resource type="AtlasTexture" id="{sub_id}"]\n'
                    f'atlas = ExtResource("{ext}")\n'
                    f'region = Rect2({i * FRAME}, 0, {FRAME}, {FRAME})\n\n')
        frames.append('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % sub_id)
    res_at = text.index('[resource]')
    text = text[:res_at] + ''.join(subs) + text[res_at:]
    text = text.rstrip()
    assert text.endswith('}]')
    anim = (', {\n"frames": [%s],\n"loop": false,\n"name": &"slash_air",\n"speed": %s\n}'
            % (', '.join(frames), FPS))
    text = text[:-1] + anim + ']\n'
    FRAMES_TRES.write_text(text)


def _check_duration(count: int) -> None:
    """A animação precisa durar o golpe inteiro (nem congela, nem corta)."""
    match = re.search(r'\nduration = ([\d.]+)', ATTACK_TRES.read_text())
    anim = count / FPS
    if match:
        attack = float(match.group(1))
        flag = 'ok' if abs(anim - attack) < 0.01 else 'DIFERENTE'
        print(f'  animação {anim:.3f} s, golpe {attack:.3f} s ({flag})')


def preview(strip: Image.Image, path: str) -> None:
    """Folha de conferência: o golpe antigo (em cima, se existir no git) e o
    novo, com o chão (linha dos pés) e o círculo da ponta marcados."""
    count = strip.width // FRAME
    sheet = Image.new('RGBA', (strip.width, FRAME), (40, 44, 60, 255))
    draw = ImageDraw.Draw(sheet)
    for i in range(count):
        if i % 2:
            draw.rectangle([i * FRAME, 0, (i + 1) * FRAME - 1, FRAME - 1], fill=(48, 52, 70, 255))
        draw.line([(i * FRAME, FEET[1]), ((i + 1) * FRAME - 1, FEET[1])], fill=(80, 84, 110, 255))
    sheet.alpha_composite(strip)
    sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save(path)


def main() -> None:
    strip, centers = build()
    strip.save(HERO / 'hero_slash_air.png')
    count = len(TIMELINE)
    print(f'slash_air: {count} quadros a {FPS:.0f} fps = {count / FPS:.3f} s')
    print('hitbox_path = PackedVector2Array(%s)' % ', '.join(f'{x}, {y}' for x, y in centers))
    write_frames_tres(count)
    _check_duration(count)
    if '--preview' in sys.argv:
        preview(strip, sys.argv[sys.argv.index('--preview') + 1])


if __name__ == '__main__':
    main()
