"""Monta os golpes "pescoço chicote" da Forma Girafa (combo de 3 + giro no ar).

A girafa briga batendo o pescoço ("necking"): o capacete de chifrinhos é a
cabeça do chicote. Tudo por código, menos duas poses do corpo:
  - corpos: a pose parada, o quadro da queda e duas poses da PixelLab
    (reference/hero_giraffe/neck_attack/pose_coil_raw.png = base firme e
    inclinada para trás; pose_lunge_raw.png = avanço para a cabeçada);
  - a cabeça (capacete) é sempre a da pose base, recortada e girada com o
    truque do RotSprite (a mesma de tools/build_giraffe_rifle.py), para o
    rosto ser idêntico em todos os quadros;
  - o pescoço é um tubo creme com manchas desenhado ao longo de uma curva que
    sai do tronco (o arco vem do corpo, nunca da cabeça) até a cabeça;
  - o rastro de energia (creme por fora, laranja por dentro) segue o caminho
    da cabeça nos quadros do golpe.

Saídas (em my-hero-son/assets/sprites/hero_giraffe/):
  hero_giraffe_neck_1.png, _neck_2.png, _neck_3.png, _neck_air.png
  Quadros de 192x160 em faixa horizontal. O corpo de 64x64 fica no meio
  (colunas 64..127, linhas 48..111): com o AnimatedSprite2D centralizado e
  offset (0, -32), os pés caem na origem do herói, como nos outros quadros.

Imprime também o centro da cabeça de cada quadro em relação aos pés (para
ajustar as áreas de dano em data/attacks/neck_*.tres).

Uso: python tools/build_giraffe_neck_attack.py [--preview saida.png]
"""
import math
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_giraffe_rifle import rotate_pixel_art  # noqa: E402

REPO = Path(__file__).resolve().parent.parent
ROOT = REPO / 'my-hero-son'
SPRITES = ROOT / 'assets/sprites/hero_giraffe'
POSES = REPO / 'reference/hero_giraffe/neck_attack'

FRAME_W, FRAME_H = 192, 160
# Onde o canvas de 96x64 dos corpos entra no quadro (pés na linha 112).
BODY_X, BODY_Y = 48, 48
FEET = (96, 112)            # origem do herói dentro do quadro

OUTLINE = (0, 0, 0, 255)
CREAM = (255, 239, 179, 255)
SHADE = (213, 180, 115, 255)
SPOT = (154, 60, 5, 255)
SPOT_DARK = (119, 46, 5, 255)
TRAIL_OUT = (255, 239, 179)   # creme (borda do rastro)
TRAIL_IN = (255, 140, 40)     # laranja (miolo do rastro)

NECK_RADIUS = 4.4           # raio do tubo com contorno (9 px de largura)
NECK_INNER = 3.4            # raio do creme (dentro do contorno)
NECK_SHADE = 1.6            # a sombra fica no lado de trás, perto da borda
# Manchas: (distância ao longo do pescoço desde a cabeça, deslocamento para
# o lado, largura, altura) — presas à cabeça, como no periscópio.
SPOTS = [(5, 0.5, 3.0, 3.0), (11, -1.0, 3.0, 2.5), (17, 1.0, 3.0, 3.0),
         (23, -0.5, 3.0, 3.0), (29, 1.0, 2.5, 3.0), (35, -1.0, 3.0, 3.0),
         (41, 0.5, 3.0, 2.5), (47, -1.0, 3.0, 3.0), (53, 1.0, 2.5, 3.0),
         (59, -0.5, 3.0, 3.0), (65, 1.0, 3.0, 2.5)]
# Inclinação máxima da cabeça nos golpes do chão (graus): mais que isso o
# visor vira para baixo e o rosto deixa de ser lido. O giro no ar não tem limite.
MAX_GROUND_TILT = 55

# Cabeça: a da pose parada, recortada seguindo o queixo (canvas de 96).
HEAD_SRC = 'idle'
HEAD_PIVOT = (48, 27)        # onde o pescoço entra embaixo do capacete
HEAD_CANVAS = 72             # quadrado em volta do pivô para girar


class Body:
    """Um corpo: imagem (canvas de 96x64), corte da cabeça e base do pescoço."""

    def __init__(self, image: Image.Image, cut_row: int, chin: dict[int, int],
                 neck_base: tuple[int, int], lean: float, dy: int = 0,
                 collar: tuple[int, int, int] | None = None) -> None:
        self.full = image
        self.cut_row = cut_row
        self.chin = chin
        self.dy = dy
        self.neck_base = (neck_base[0], neck_base[1] + dy)
        self.lean = lean          # graus: direção em que o pescoço sai do tronco
        self.collar = collar      # (linha, coluna inicial, final) do contorno da gola

    def is_head(self, x: int, y: int) -> bool:
        if y < self.cut_row:
            return True
        return y in self.chin and x >= self.chin[y]

    def split(self) -> tuple[Image.Image, Image.Image]:
        head = Image.new('RGBA', self.full.size)
        body = Image.new('RGBA', self.full.size)
        src, hp, bp = self.full.load(), head.load(), body.load()
        for y in range(self.full.height):
            for x in range(self.full.width):
                if self.is_head(x, y):
                    hp[x, y] = src[x, y]
                else:
                    bp[x, y] = src[x, y]
        if self.collar:
            row, start, end = self.collar
            for x in range(start, end):
                if src[x, row][3]:
                    bp[x, row] = OUTLINE
        if self.dy:
            moved = Image.new('RGBA', body.size)
            moved.alpha_composite(body, (0, self.dy))
            body = moved
        return head, body


def pad96(image: Image.Image) -> Image.Image:
    canvas = Image.new('RGBA', (96, 64))
    canvas.alpha_composite(image, ((96 - image.width) // 2, 0))
    return canvas


def load_bodies() -> dict[str, Body]:
    def frame(name: str, index: int = 0) -> Image.Image:
        sheet = Image.open(SPRITES / f'hero_giraffe_{name}.png').convert('RGBA')
        return pad96(sheet.crop((index * 64, 0, index * 64 + 64, 64)))

    coil = Image.open(POSES / 'pose_coil_raw.png').convert('RGBA')
    lunge = Image.open(POSES / 'pose_lunge_raw.png').convert('RGBA')
    return {
        # Pose parada (o queixo desce na frente; contorno da gola refeito).
        'idle': Body(frame('idle'), 27, {27: 50, 28: 50, 29: 52}, (48, 29), 0.0,
                     collar=(29, 52, 58)),
        # Base firme, tronco para trás: preparação dos chicotes.
        'coil': Body(coil, 26, {26: 50, 27: 50, 28: 50, 29: 52, 30: 52}, (50, 29),
                     -12.0, dy=1, collar=(30, 47, 52)),
        # Avanço com o tronco para a frente: o golpe.
        'lunge': Body(lunge, 26, {26: 47, 27: 48, 28: 50, 29: 52, 30: 54,
                                  31: 52, 32: 53, 33: 55}, (51, 31), 22.0, dy=1),
        # Quadro da queda: giro no ar.
        'air': Body(frame('fall'), 27, {27: 49, 28: 46, 29: 49}, (46, 28), 0.0),
    }


def bezier(p0, p1, p2, t: float) -> tuple[float, float]:
    u = 1.0 - t
    return (u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0],
            u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1])


def neck_curve(base, lean: float, tip, extra: float = 3.0) -> list[tuple[float, float]]:
    """Pontos do pescoço da base (no tronco) até um pouco além da ponta.

    Sai do tronco na direção `lean` (0 = para cima) e curva até a cabeça."""
    dist = math.dist(base, tip)
    rad = math.radians(lean)
    pull = dist * 0.45
    control = (base[0] + math.sin(rad) * pull, base[1] - math.cos(rad) * pull)
    steps = max(int(dist * 3), 2)
    pts = [bezier(base, control, tip, i / steps) for i in range(steps + 1)]
    # Entra alguns px embaixo do capacete (some atrás da cabeça).
    if len(pts) >= 2:
        (ax, ay), (bx, by) = pts[-2], pts[-1]
        length = math.hypot(bx - ax, by - ay) or 1.0
        for k in range(1, int(extra * 3) + 1):
            pts.append((bx + (bx - ax) / length * k / 3, by + (by - ay) / length * k / 3))
    # Para baixo do tronco também, para a raiz ficar coberta pela gola.
    return [(base[0], base[1] + 3)] + pts


def draw_neck(frame: Image.Image, pts: list[tuple[float, float]]) -> None:
    """Tubo creme com contorno, sombra no lado de trás e manchas."""
    if len(pts) < 2:
        return
    # Comprimento acumulado medido a partir da cabeça (manchas presas a ela).
    lengths = [0.0]
    for a, b in zip(pts, pts[1:]):
        lengths.append(lengths[-1] + math.dist(a, b))
    total = lengths[-1]
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    px = frame.load()
    for y in range(int(min(ys) - 6), int(max(ys) + 7)):
        for x in range(int(min(xs) - 6), int(max(xs) + 7)):
            if not (0 <= x < frame.width and 0 <= y < frame.height):
                continue
            cx, cy = x + 0.5, y + 0.5
            best, best_i = 1e9, 0
            for i, (qx, qy) in enumerate(pts):
                d = (qx - cx) ** 2 + (qy - cy) ** 2
                if d < best:
                    best, best_i = d, i
            dist = math.sqrt(best)
            if dist > NECK_RADIUS:
                continue
            if dist > NECK_INNER:
                px[x, y] = OUTLINE
                continue
            i0 = max(best_i - 1, 0)
            i1 = min(best_i + 1, len(pts) - 1)
            tx, ty = pts[i1][0] - pts[i0][0], pts[i1][1] - pts[i0][1]
            tl = math.hypot(tx, ty) or 1.0
            # Lado: positivo = à esquerda de quem anda da base para a cabeça
            # (com o pescoço em pé, é o lado de trás).
            side = (tx * (cy - pts[best_i][1]) - ty * (cx - pts[best_i][0])) / tl
            along = total - lengths[best_i]
            color = SHADE if side > NECK_INNER - NECK_SHADE - 0.6 else CREAM
            for s_along, s_side, w, h in SPOTS:
                if abs(along - s_along) <= h / 2 and abs(-side - s_side) <= w / 2:
                    color = SPOT_DARK if color == SHADE else SPOT
            px[x, y] = color


_head_cache: dict[float, Image.Image] = {}


def head_image(bodies: dict[str, Body], angle: float) -> Image.Image:
    """Capacete girado `angle` graus (0 = em pé, positivo = horário), com o
    pivô no centro de um quadrado de HEAD_CANVAS."""
    key = round(angle, 1)
    if key not in _head_cache:
        head, _ = bodies[HEAD_SRC].split()
        square = Image.new('RGBA', (HEAD_CANVAS, HEAD_CANVAS))
        half = HEAD_CANVAS // 2
        square.alpha_composite(head, (half - HEAD_PIVOT[0], half - HEAD_PIVOT[1]))
        _head_cache[key] = square if key == 0 else rotate_pixel_art(square, key)
    return _head_cache[key]


def head_center(tip, angle: float) -> tuple[float, float]:
    """Centro do capacete (12 px acima do pivô, girado)."""
    rad = math.radians(angle)
    return (tip[0] + math.sin(rad) * 12, tip[1] - math.cos(rad) * 12)


def polar(base, point) -> tuple[float, float]:
    return math.atan2(point[1] - base[1], point[0] - base[0]), math.dist(base, point)


def draw_trail(frame: Image.Image, base, points: list[tuple[float, float]]) -> None:
    """Rastro de energia pelo caminho da cabeça (em arco em volta da base do
    pescoço): mais grosso e forte perto da cabeça, some para trás."""
    if len(points) < 2:
        return
    samples: list[tuple[float, float]] = []
    for a, b in zip(points, points[1:]):
        aa, ar = polar(base, a)
        ba, br = polar(base, b)
        diff = (ba - aa + math.pi) % (2 * math.pi) - math.pi
        n = max(int(abs(diff) * max(ar, br) / 1.5), int(math.dist(a, b) / 1.5), 2)
        for i in range(n):
            t = i / n
            ang, r = aa + diff * t, ar + (br - ar) * t
            samples.append((base[0] + math.cos(ang) * r, base[1] + math.sin(ang) * r))
    samples.append(points[-1])
    px = frame.load()
    count = len(samples)
    for i, (sx, sy) in enumerate(samples):
        t = (i + 1) / count                  # 0 = cauda, 1 = cabeça
        radius = 1.0 + 6.0 * t
        for y in range(int(sy - radius - 1), int(sy + radius + 2)):
            for x in range(int(sx - radius - 1), int(sx + radius + 2)):
                if not (0 <= x < frame.width and 0 <= y < frame.height):
                    continue
                d = math.hypot(x + 0.5 - sx, y + 0.5 - sy)
                if d > radius:
                    continue
                inner = d < radius * 0.55
                rgb = TRAIL_IN if inner else TRAIL_OUT
                alpha = 255 if t > 0.35 else 170
                old = px[x, y]
                if old[3] and old[:3] == TRAIL_IN:
                    continue                 # o miolo não é coberto pela borda
                px[x, y] = (*rgb, alpha)


# Quadros: (corpo, ponta do pescoço em relação à base, ângulo da cabeça,
# rastro[, direção em que o pescoço sai do tronco, se não for a do corpo]). Ponta = pivô do capacete; ângulo 0 = cabeça em pé, 90 = chifres
# para a frente. O rastro liga a cabeça dos quadros anteriores (`trail` =
# quantos quadros para trás).
ATTACKS: dict[str, list[tuple]] = {
    # 1) Chicote por cima: puxa a cabeça para trás e a joga por cima, de
    #    cima para baixo, até a frente na altura do peito.
    'neck_1': [
        ('coil', (-8, -14), -30, 0),
        ('coil', (-14, -24), -40, 0),
        ('coil', (-6, -36), -10, 0),
        ('lunge', (18, -40), 35, 2),
        ('lunge', (42, -24), 75, 3),
        ('lunge', (50, -4), 105, 3),
        ('lunge', (48, 0), 110, 1),
        ('lunge', (40, -4), 100, 0),
        ('idle', (24, -10), 60, 0),
        ('idle', (10, -12), 25, 0),
    ],
    # 2) Chicote de baixo para cima: começa onde o 1 terminou (cabeça na
    #    frente), desce rente ao chão e sobe varrendo a frente.
    'neck_2': [
        ('lunge', (40, -2), 100, 0),
        ('coil', (34, 16), 130, 0, 70.0),
        ('coil', (26, 22), 140, 0, 80.0),
        ('lunge', (50, 10), 110, 2, 60.0),
        ('lunge', (50, -18), 70, 3),
        ('lunge', (36, -42), 30, 3),
        ('lunge', (20, -50), 10, 1),
        ('idle', (14, -44), 5, 0),
        ('idle', (8, -30), 0, 0),
        ('idle', (4, -16), 0, 0),
    ],
    # 3) Cabeçada: enrola o pescoço para trás, avança com o corpo e manda o
    #    capacete reto para a frente, chifres na frente. Depois recolhe.
    'neck_3': [
        ('coil', (2, -30), -15, 0),
        ('coil', (-10, -26), -45, 0),
        ('coil', (-18, -18), -65, 0),
        ('coil', (-20, -16), -70, 0),
        ('lunge', (30, -10), 85, 2),
        ('lunge', (58, -6), 90, 2),
        ('lunge', (62, -6), 90, 1),
        ('lunge', (62, -6), 90, 0),
        ('lunge', (46, -8), 80, 0),
        ('idle', (28, -12), 55, 0),
        ('idle', (12, -12), 20, 0),
        ('idle', (2, -6), 0, 0),
    ],
}
# 4) Giro no ar: a cabeça dá uma volta inteira em volta do corpo.
AIR_RADIUS = 30
AIR_STEPS = 8
ATTACKS['neck_air'] = [
    ('air', (round(math.sin(math.radians(a)) * AIR_RADIUS),
             round(-math.cos(math.radians(a)) * AIR_RADIUS * 0.9)), a, 2 if i else 0)
    for i, a in enumerate(range(30, 30 + 360 + 1, 360 // AIR_STEPS))
][:AIR_STEPS + 1]


def build_frame(bodies: dict[str, Body], key: str, tip_rel, angle: float,
                trail_pts: list[tuple[float, float]],
                lean: float | None = None) -> tuple[Image.Image, tuple[float, float]]:
    body = bodies[key]
    _, body_img = body.split()
    frame = Image.new('RGBA', (FRAME_W, FRAME_H))
    base = (body.neck_base[0] + BODY_X, body.neck_base[1] + BODY_Y)
    tip = (base[0] + tip_rel[0], base[1] + tip_rel[1])
    if trail_pts:
        draw_trail(frame, base, trail_pts + [head_center(tip, angle)])
    draw_neck(frame, neck_curve(base, body.lean if lean is None else lean, tip))
    frame.alpha_composite(body_img, (BODY_X, BODY_Y))
    head = head_image(bodies, angle)
    half = HEAD_CANVAS // 2
    frame.alpha_composite(head, (round(tip[0]) - half, round(tip[1]) - half))
    return frame, head_center(tip, angle)


def build_attack(bodies: dict[str, Body], name: str) -> Image.Image:
    frames = ATTACKS[name]
    strip = Image.new('RGBA', (FRAME_W * len(frames), FRAME_H))
    centers: list[tuple[float, float]] = []
    report = []
    for i, (key, tip_rel, angle, trail, *rest) in enumerate(frames):
        if key != 'air':
            angle = max(-MAX_GROUND_TILT, min(MAX_GROUND_TILT, angle))
        trail_pts = centers[max(0, i - trail):i] if trail else []
        image, center = build_frame(bodies, key, tip_rel, angle, trail_pts,
                                    rest[0] if rest else None)
        centers.append(center)
        strip.alpha_composite(image, (i * FRAME_W, 0))
        report.append(f'{round(center[0] - FEET[0])},{round(center[1] - FEET[1])}')
    print(name, len(frames), 'quadros; cabeça (pés):', ' '.join(report))
    return strip


def main() -> None:
    bodies = load_bodies()
    strips = {}
    for name in ATTACKS:
        strips[name] = build_attack(bodies, name)
        strips[name].save(SPRITES / f'hero_giraffe_{name}.png')
    if '--preview' in sys.argv:
        out = Path(sys.argv[sys.argv.index('--preview') + 1])
        rows = list(strips.values())
        cols = max(s.width for s in rows)
        sheet = Image.new('RGBA', (cols, FRAME_H * len(rows)), (40, 46, 70, 255))
        for r, strip in enumerate(rows):
            for x in range(0, strip.width, FRAME_W):
                # marca os pés e a borda de cada quadro
                for yy in range(r * FRAME_H, (r + 1) * FRAME_H):
                    sheet.putpixel((x, yy), (70, 80, 110, 255))
                sheet.putpixel((x + FEET[0], r * FRAME_H + FEET[1]), (255, 0, 0, 255))
            sheet.alpha_composite(strip, (0, r * FRAME_H))
        sheet = sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST)
        sheet.save(out)
        print('prévia:', out)


if __name__ == '__main__':
    main()
