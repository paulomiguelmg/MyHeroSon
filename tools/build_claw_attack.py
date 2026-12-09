"""Monta os golpes de garra laser da Forma Tigre (combo de 3 + giro no ar).

Combo (dez/2026, refeito a pedido do dono: "garras curtas, combo estranho e
super rápido"):
  1. claw_1: garra direita descendo, do alto, pela frente, até atrás;
  2. claw_2: a mesma garra volta subindo por baixo até o alto (os quadros do
     golpe 1 ao contrário: começa exatamente onde o 1 parou);
  3. claw_3: corte em X com as duas garras e avanço (o final, mais forte);
  ar: claw_air, cambalhota com a garra esticada (o corpo gira por RotSprite).

Corpos: poses da PixelLab em reference/hero_tiger/claw_bodies/ (poses-chave)
e claw_bodies/tweens/ (quadros do meio do animate-with-text-v3). Os quadros
de giro usam o pulo da Forma Tigre. O borrão amarelo da PixelLab vira âmbar.

Por código (cor de energia âmbar da Forma Tigre):
  - 3 garras de luz LONGAS em cada mão que ataca, saindo dos dedos na linha do
    antebraço (núcleo claro, borda âmbar), em TODOS os quadros, não só nos
    das pontas; na recuperação elas recolhem;
  - o rastro: 3 riscos paralelos que seguem as pontas das garras dos quadros
    anteriores, em arco em volta do ombro (o arco vem do ombro, nunca do pulso);
  - o X do golpe final.

Cada quadro da linha do tempo dura 1/FPS s; a duração da animação é igual à
`duration` do golpe (data/attacks/claw_*.tres), que o script confere.

Saídas (em my-hero-son/assets/sprites/hero_tiger/):
  hero_tiger_claw_1.png, _claw_2.png, _claw_3.png, _claw_air.png
  Quadros de 160x128 em faixa horizontal. O corpo de 96x64 fica em (32, 32):
  com o AnimatedSprite2D centralizado e offset (0, -32), os pés caem na
  origem do herói, como nos outros quadros.
Também reescreve as animações claw_* de data/forms/tiger_frames.tres e
imprime o caminho das garras (para o `hitbox_path` dos golpes).

Uso: python tools/build_claw_attack.py [--preview saida.png]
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
BODIES = REPO / 'reference' / 'hero_tiger' / 'claw_bodies'
OUT = ROOT / 'assets' / 'sprites' / 'hero_tiger'
FRAMES_TRES = ROOT / 'data' / 'forms' / 'tiger_frames.tres'

FRAME_W, FRAME_H = 160, 128
BODY_X, BODY_Y = 32, 32       # onde o corpo de 96x64 entra no quadro
FEET = (80, 96)               # origem do herói (pés) dentro do quadro
## Linha do chão: garras e rastro nunca passam daqui (no ar não há chão).
GROUND_Y = FEET[1]
_ground_y = GROUND_Y          # limite do golpe que está sendo montado

CORE = (255, 246, 214, 255)
MID = (255, 182, 56, 255)
EDGE = (226, 110, 24, 255)
DEEP = (150, 60, 18, 255)

## Garras: comprimento (px; antes eram 11), abertura entre elas (graus) e
## distância entre as bases (px).
CLAW_LENGTH = 26.0
CLAW_SPREAD = 7.0
CLAW_GAP = 2.2
## Quantos quadros para trás o rastro alcança.
TRAIL_FRAMES = 2

# ---------------------------------------------------------------------------
# Linhas do tempo. Cada quadro: (corpo, mãos, efeito).
#   corpo: 'nome' = pose-chave; 'idle' = 1º quadro do parado do jogo; 'tween:i' = claw_bodies/tweens/t_<tween>_<i>.png;
#          'air:graus' = pulo girado.
#   mãos: lista de (id, x, y, ângulo do antebraço em graus, tamanho 0..1),
#         x/y no corpo de 96x64; ângulo 0 = frente, 90 = baixo, -90 = cima.
#   efeito: None, 'trail' (rastro das garras) ou ('x', fase) no golpe final.
# ---------------------------------------------------------------------------
FPS = {'claw_1': 20.0, 'claw_2': 20.0, 'claw_3': 20.0, 'claw_air': 25.0}

# Garra direita descendo: prepara (punho no queixo -> alto), corta pela
# frente até atrás da perna de trás e volta ao parado.
CLAW_1 = [
    ('mid', [('r', 56, 24, -55, 0.6)], None),
    ('rdown:0', [('r', 62, 7, -42, 1.0)], None),
    ('rdown:0', [('r', 62, 7, -42, 1.0)], None),
    # corte (dano)
    ('rdown:1', [('r', 65, 17, 15, 1.0)], 'trail'),
    ('rdown:2', [('r', 64, 38, 70, 1.0)], 'trail'),
    ('rdown:3', [('r', 26, 40, 160, 1.0)], 'trail'),
    # recuperação (se emendar, o golpe 2 começa daqui)
    ('rdown:4', [('r', 19, 21, 186, 1.0)], 'trail'),
    ('rdown:6', [('r', 26, 25, 175, 0.8)], None),
    ('ldown:2', [('r', 27, 29, 160, 0.5)], None),
    ('ldown:3', [('r', 28, 41, 115, 0.2)], None),
]

# A mesma garra sobe por baixo até o alto (o golpe 1 ao contrário).
CLAW_2 = [
    ('rdown:5', [('r', 23, 20, 186, 1.0)], None),
    ('rdown:6', [('r', 26, 25, 178, 1.0)], None),
    ('rdown:6', [('r', 26, 25, 178, 1.0)], None),
    # corte (dano)
    ('rdown:3', [('r', 66, 42, 25, 1.0)], 'trail'),
    ('rdown:2', [('r', 63, 20, -35, 1.0)], 'trail'),
    ('rdown:1', [('r', 63, 12, -50, 1.0)], 'trail'),
    # recuperação (se emendar, o golpe 3 começa do alto)
    ('rdown:0', [('r', 62, 7, -42, 1.0)], 'trail'),
    ('rdown:0', [('r', 62, 7, -42, 0.8)], None),
    ('mid', [('r', 56, 24, -55, 0.5)], None),
    ('mid', [('r', 56, 24, -55, 0.2)], None),
]

# Corte em X: as duas mãos sobem, cruzam na frente e o Miguel avança.
CLAW_3 = [
    ('xcut:1', [('r', 62, 7, -42, 1.0)], None),
    ('xcut:2', [('r', 66, 13, -62, 1.0)], None),
    ('xcut:2', [('r', 66, 13, -62, 1.0)], None),
    ('xcut:2', [('r', 66, 13, -62, 1.0)], None),
    # corte (dano)
    ('xcut:3', [], ('x', 0)),
    ('xcut:6', [('r', 79, 35, 4, 1.0), ('l', 67, 41, 22, 1.0)], ('x', 1)),
    ('xcut:6', [('r', 79, 35, 4, 1.0), ('l', 67, 41, 22, 1.0)], ('x', 2)),
    # recuperação
    ('xcut:6', [('r', 79, 35, 4, 1.0), ('l', 67, 41, 22, 1.0)], ('x', 3)),
    ('xcut:6', [('r', 79, 35, 4, 0.8), ('l', 67, 41, 22, 0.8)], ('x', 4)),
    ('thrust', [('r', 70, 37, 0, 0.5)], None),
    ('thrust', [('r', 70, 37, 0, 0.2)], None),
    ('idle', [], None),          # o parado do jogo: emenda sem pulo
]

## Giro no ar: o corpo do pulo gira em volta de AIR_PIVOT (no corpo de 96x64).
AIR_BODY = ('jump', 1)
AIR_PIVOT = (48, 34)
AIR_HAND = (62, 24, -40)       # mão da frente no quadro do pulo (antes de girar)
AIR_ANGLES = [0, 40, 80, 120, 160, 200, 240, 280, 320]

# Centro do arco de cada golpe (ombro), no corpo de 96x64.
PIVOTS = {'claw_1': (46, 24), 'claw_2': (46, 24), 'claw_3': (50, 26), 'claw_air': AIR_PIVOT}


def _air_timeline() -> list:
    out = []
    for i, angle in enumerate(AIR_ANGLES):
        hx, hy, ha = _rotate_point(AIR_HAND[:2], AIR_PIVOT, angle) + (AIR_HAND[2] + angle,)
        out.append((f'air:{angle}', [('r', hx, hy, ha, 1.0)], 'trail' if i > 0 else None))
    return out


def _rotate_point(p, pivot, degrees: float) -> tuple:
    a = math.radians(degrees)
    dx, dy = p[0] - pivot[0], p[1] - pivot[1]
    return (pivot[0] + dx * math.cos(a) - dy * math.sin(a),
            pivot[1] + dx * math.sin(a) + dy * math.cos(a))


TIMELINES = {'claw_1': CLAW_1, 'claw_2': CLAW_2, 'claw_3': CLAW_3, 'claw_air': _air_timeline()}

## Borrão de movimento da PixelLab (amarelo puro) -> âmbar das garras.


def _is_smear(p: tuple) -> bool:
    return p[3] > 0 and p[0] > 220 and p[1] > 190 and p[2] < 100


def _amber_smear(body: Image.Image) -> Image.Image:
    """Borda escura, meio âmbar, miolo claro (2 px para dentro)."""
    out = body.copy()
    w, h = body.size
    smear = {(x, y) for y in range(h) for x in range(w) if _is_smear(body.getpixel((x, y)))}
    for x, y in smear:
        depth = 0
        for r in (1, 2):
            if all((x + dx, y + dy) in smear for dx in (-r, 0, r) for dy in (-r, 0, r)):
                depth = r
        out.putpixel((x, y), CORE if depth == 2 else (MID if depth == 1 else EDGE))
    return out


_air_cache: dict = {}


def _load_body(source: str) -> Image.Image:
    if source.startswith('air:'):
        angle = float(source.split(':')[1])
        if angle not in _air_cache:
            sheet = Image.open(OUT / f'hero_tiger_{AIR_BODY[0]}.png').convert('RGBA')
            frame = sheet.crop((AIR_BODY[1] * 64, 0, AIR_BODY[1] * 64 + 64, 64))
            body = Image.new('RGBA', (96, 64))
            body.alpha_composite(frame, (16, 0))
            # Gira num quadrado grande em volta do pivô (nada sai cortado).
            square = Image.new('RGBA', (96, 96))
            square.alpha_composite(body, (48 - AIR_PIVOT[0], 48 - AIR_PIVOT[1]))
            _air_cache[angle] = square if angle == 0 else rotate_pixel_art(square, angle)
        return _air_cache[angle]
    if source == 'idle':
        sheet = Image.open(OUT / 'hero_tiger_idle.png').convert('RGBA')
        body = Image.new('RGBA', (96, 64))
        body.alpha_composite(sheet.crop((0, 0, 64, 64)), (16, 0))
        return body
    if ':' in source:
        tween, index = source.split(':')
        path = BODIES / 'tweens' / f't_{tween}_{index}.png'
    else:
        path = BODIES / f'{source}.png'
    return _amber_smear(Image.open(path).convert('RGBA'))


def _claw_lines(hand: tuple, angle: float, length: float) -> list:
    """As 3 garras: lista de (base, ponta) em coordenadas do quadro."""
    base = math.radians(angle)
    px, py = -math.sin(base), math.cos(base)  # perpendicular
    lines = []
    for k in (-1, 0, 1):
        a = base + math.radians(CLAW_SPREAD * k)
        sx, sy = hand[0] + px * CLAW_GAP * k, hand[1] + py * CLAW_GAP * k
        lines.append(((sx, sy), (sx + math.cos(a) * length, sy + math.sin(a) * length)))
    return lines


def _put(px, x: int, y: int, color: tuple, keep_core: bool = True) -> None:
    if not (0 <= x < FRAME_W and 0 <= y < _ground_y):
        return
    if keep_core and px[x, y] == CORE and color != CORE:
        return
    px[x, y] = color


def _draw_claws(frame: Image.Image, hand: tuple, angle: float, length: float) -> None:
    """Garras finas e retas: núcleo claro, borda âmbar, ponta âmbar afinando."""
    if length < 1.0:
        return
    px = frame.load()
    for (sx, sy), (ex, ey) in _claw_lines(hand, angle, length):
        dx, dy = ex - sx, ey - sy
        nx, ny = -dy / length, dx / length
        steps = int(length * 3)
        for s in range(steps + 1):
            t = s / steps
            x, y = sx + dx * t, sy + dy * t
            near_tip = t * length > length - 4
            if not near_tip:
                for side in (1, -1):
                    _put(px, round(x + nx * side), round(y + ny * side), EDGE)
            _put(px, round(x), round(y), MID if near_tip else CORE, keep_core=False)


def _polar(pivot, point) -> tuple:
    return math.atan2(point[1] - pivot[1], point[0] - pivot[0]), math.dist(pivot, point)


def _draw_trail(frame: Image.Image, pivot, tracks: list) -> None:
    """Rastro: para cada garra, um risco em arco (em volta do ombro) pelas
    pontas dos quadros anteriores até a atual. Mais forte perto da garra."""
    px = frame.load()
    for track in tracks:  # pontas de uma garra, da mais antiga para a atual
        total = len(track) - 1
        for seg, (a, b) in enumerate(zip(track, track[1:])):
            aa, ar = _polar(pivot, a)
            ba, br = _polar(pivot, b)
            diff = (ba - aa + math.pi) % (2 * math.pi) - math.pi
            n = max(int(abs(diff) * max(ar, br) * 2), int(math.dist(a, b) * 2), 2)
            for i in range(n + 1):
                t = i / n
                ang, r = aa + diff * t, ar + (br - ar) * t
                # Nada passa do chão: perto dele o arco achata.
                if math.sin(ang) > 0.0:
                    r = min(r, (_ground_y - 2 - pivot[1]) / math.sin(ang))
                x = pivot[0] + math.cos(ang) * r
                y = pivot[1] + math.sin(ang) * r
                # força 0..1: 1 na ponta atual, cai para trás
                strength = (seg + t) / total if total else 1.0
                if strength > 0.66:
                    core, edge = CORE, MID
                elif strength > 0.33:
                    core, edge = MID, EDGE
                else:
                    core, edge = EDGE, DEEP
                _put(px, round(x), round(y), core, keep_core=False)
                # borda para fora (do lado de quem está longe do ombro)
                ox, oy = math.cos(ang), math.sin(ang)
                _put(px, round(x + ox), round(y + oy), edge)
                if strength > 0.5:
                    _put(px, round(x - ox), round(y - oy), edge)


## X do golpe final: dois feixes de 3 riscos que se cruzam na frente do
## Miguel. (início, fim) do risco central de cada feixe, no corpo de 96x64.
X_CUTS = [((56, 6), (94, 58)), ((94, 6), (56, 58))]
# Por fase: (quanto do risco já apareceu, de onde ele começa a sumir, cores)
X_STEPS = [(0.55, 0.0, (CORE, MID)), (1.0, 0.0, (CORE, MID)), (1.0, 0.25, (CORE, MID)),
           (1.0, 0.55, (MID, EDGE)), (1.0, 0.85, (EDGE, DEEP))]
X_SPACING = 4.5


def _draw_x(frame: Image.Image, phase: int) -> None:
    head, tail, (core, edge) = X_STEPS[phase]
    px = frame.load()
    for (x0, y0), (x1, y1) in X_CUTS:
        x0, y0, x1, y1 = x0 + BODY_X, y0 + BODY_Y, x1 + BODY_X, y1 + BODY_Y
        dx, dy = x1 - x0, y1 - y0
        length = math.hypot(dx, dy)
        nx, ny = -dy / length, dx / length
        for k in (-1, 0, 1):
            n = int(length * 3)
            for s in range(n + 1):
                t = s / n
                if not (tail <= t <= head):
                    continue
                # os riscos afinam nas pontas
                x = x0 + dx * t + nx * X_SPACING * k
                y = y0 + dy * t + ny * X_SPACING * k
                _put(px, round(x), round(y), core, keep_core=False)
                if 0.12 < t < 0.88:
                    _put(px, round(x + nx), round(y + ny), edge)


def _hand_in_frame(hand: tuple) -> tuple:
    return hand[1] + BODY_X, hand[2] + BODY_Y


def _tips(hand: tuple) -> list:
    hx, hy = _hand_in_frame(hand)
    return [end for _, end in _claw_lines((hx, hy), hand[3], CLAW_LENGTH * hand[4])]


def build(name: str) -> tuple[Image.Image, list]:
    """Monta a faixa do golpe. Devolve a imagem e, por quadro, o centro das
    garras de cada mão (em relação aos pés, olhando para a direita)."""
    global _ground_y
    _ground_y = FRAME_H if name == 'claw_air' else GROUND_Y
    timeline = TIMELINES[name]
    pivot = (PIVOTS[name][0] + BODY_X, PIVOTS[name][1] + BODY_Y)
    out = Image.new('RGBA', (FRAME_W * len(timeline), FRAME_H))
    centers = []
    for i, (source, hands, fx) in enumerate(timeline):
        frame = Image.new('RGBA', (FRAME_W, FRAME_H))
        body = _load_body(source)
        if source.startswith('air:'):
            frame.alpha_composite(body, (pivot[0] - 48, pivot[1] - 48))
        else:
            frame.alpha_composite(body, (BODY_X, BODY_Y))
        if fx == 'trail':
            for hand in hands:
                tracks = [[] for _ in range(3)]
                for back in range(TRAIL_FRAMES, 0, -1):
                    if i - back < 0:
                        continue
                    for old in timeline[i - back][1]:
                        if old[0] == hand[0] and old[4] > 0.0:
                            for k, tip in enumerate(_tips(old)):
                                tracks[k].append(tip)
                for k, tip in enumerate(_tips(hand)):
                    tracks[k].append(tip)
                _draw_trail(frame, pivot, [t for t in tracks if len(t) > 1])
        if isinstance(fx, tuple) and fx[0] == 'x':
            _draw_x(frame, fx[1])
        frame_centers = []
        for hand in hands:
            hx, hy = _hand_in_frame(hand)
            _draw_claws(frame, (hx, hy), hand[3], CLAW_LENGTH * hand[4])
            mid = _claw_lines((hx, hy), hand[3], CLAW_LENGTH * hand[4] * 0.5)[1][1]
            frame_centers.append((round(mid[0] - FEET[0]), round(mid[1] - FEET[1])))
        centers.append(frame_centers)
        out.paste(frame, (i * FRAME_W, 0))
    return out, centers


def write_frames_tres(counts: dict) -> None:
    """Reescreve as animações claw_* do SpriteFrames da Forma Tigre."""
    text = FRAMES_TRES.read_text()
    # Tira as texturas e animações claw_* antigas.
    text = re.sub(r'\[ext_resource type="Texture2D" path="res://assets/sprites/hero_tiger/'
                  r'hero_tiger_claw_\w+\.png" id="\w+"\]\n', '', text)
    text = re.sub(r'\[sub_resource type="AtlasTexture" id="AtlasTexture_claw_\w+"\]\n'
                  r'atlas = ExtResource\("\w+"\)\nregion = Rect2\([^)]*\)\n\n', '', text)
    text = re.sub(r', \{\n"frames": \[[^\]]*?\],\n"loop": false,\n"name": &"claw_\w+",\n'
                  r'"speed": [\d.]+\n\}', '', text, flags=re.S)
    ext_lines, subs, anims = [], [], []
    for n, (name, count) in enumerate(counts.items()):
        ext_id = f'{20 + n}_{name}'
        ext_lines.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/hero_tiger/'
                         f'hero_tiger_{name}.png" id="{ext_id}"]\n')
        frames = []
        for i in range(count):
            sub_id = f'AtlasTexture_{name}_{i}'
            subs.append(f'[sub_resource type="AtlasTexture" id="{sub_id}"]\n'
                        f'atlas = ExtResource("{ext_id}")\n'
                        f'region = Rect2({i * FRAME_W}, 0, {FRAME_W}, {FRAME_H})\n\n')
            frames.append('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % sub_id)
        anims.append(', {\n"frames": [%s],\n"loop": false,\n"name": &"%s",\n"speed": %s\n}'
                     % (', '.join(frames), name, FPS[name]))
    head_end = text.index('\n\n[sub_resource')
    text = text[:head_end] + '\n' + ''.join(ext_lines).rstrip('\n') + text[head_end:]
    res_at = text.index('[resource]')
    text = text[:res_at] + ''.join(subs) + text[res_at:]
    text = text.rstrip()
    assert text.endswith('}]')
    text = text[:-1] + ''.join(anims) + ']\n'
    FRAMES_TRES.write_text(text)


def _check_durations(counts: dict) -> None:
    """A animação precisa durar o golpe inteiro (nem congela, nem corta)."""
    for name, count in counts.items():
        tres = ROOT / 'data' / 'attacks' / f'{name}.tres'
        match = re.search(r'duration = ([\d.]+)', tres.read_text())
        if match is None:
            continue
        anim = count / FPS[name]
        attack = float(match.group(1))
        flag = 'ok' if abs(anim - attack) < 0.01 else 'DIFERENTE'
        print(f'  {name}: animação {anim:.3f} s, golpe {attack:.3f} s ({flag})')


def main() -> None:
    preview = sys.argv[sys.argv.index('--preview') + 1] if '--preview' in sys.argv else None
    counts = {}
    strips = []
    for name in TIMELINES:
        strip, centers = build(name)
        strip.save(OUT / f'hero_tiger_{name}.png')
        strips.append(strip)
        counts[name] = len(TIMELINES[name])
        print(f'{name}: {counts[name]} quadros a {FPS[name]:.0f} fps = {counts[name] / FPS[name]:.3f} s')
        for i, c in enumerate(centers):
            if TIMELINES[name][i][2]:
                print(f'  quadro {i}: centro das garras {c}')
    write_frames_tres(counts)
    _check_durations(counts)
    if preview:
        width = max(s.width for s in strips)
        sheet = Image.new('RGBA', (width, FRAME_H * len(strips)), (40, 44, 60, 255))
        draw = ImageDraw.Draw(sheet)
        for row, strip in enumerate(strips):
            for i in range(strip.width // FRAME_W):
                if i % 2:
                    draw.rectangle([i * FRAME_W, row * FRAME_H, (i + 1) * FRAME_W - 1,
                                    (row + 1) * FRAME_H - 1], fill=(52, 56, 76, 255))
            draw.line([(0, row * FRAME_H + FEET[1]), (width, row * FRAME_H + FEET[1])],
                      fill=(90, 90, 120, 255))
        for row, strip in enumerate(strips):
            sheet.alpha_composite(strip, (0, row * FRAME_H))
        sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(preview)


if __name__ == '__main__':
    main()
