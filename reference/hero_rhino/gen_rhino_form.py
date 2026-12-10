"""Gera na PixelLab as fontes cruas da Forma Rinoceronte (nesta pasta). A
versão do jogo é montada por tools/build_rhino_form.py.

Uso (da raiz do repositório):
  python reference/hero_rhino/gen_rhino_form.py prep
      # grátis: base_src.png = pose base do Tigre ampliada e "inchada" por
      # código (corpo 1,5x mais largo e 1,25x mais alto), capacete branco com
      # chifre e visor laranja, ombreira e peitoral pintados (guia)
  python reference/hero_rhino/gen_rhino_form.py base [semente]
      # 1 geração (edit-image-pixen): base_raw_<semente>.png
  python reference/hero_rhino/gen_rhino_form.py sheets
      # grátis: folhas de entrada (run_in, moves_in, misc_in, actions_in)
  python reference/hero_rhino/gen_rhino_form.py sheet NOME
      # 1 geração (edit-image-pixen) da folha NOME_in.png -> NOME_out.png
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, '..', '..')
sys.path.insert(0, os.path.join(REPO, 'tools'))
from PIL import Image, ImageDraw  # noqa: E402

STYLE = ('pixel art, side view facing right, single color black outline, basic shading, '
         'graphite gray armor not pure black, crisp hard pixels, no background')
BASE_DESC = (
    'bulky armored boy hero, closed white rhino helmet with one pointed horn up on the front, orange visor '
    'line, big round white shoulder pads, white chest plate, thick graphite arms, big fists, thick legs, '
    'graphite armor with white plates and orange lights, standing calm, ' + STYLE + ', no face, no hair, no ears')
SHEET_DESC = (
    'repaint every frame as the same bulky hero of the first frame: white rhino helmet with horn up, orange '
    'visor, big round white shoulder pads, white chest plate, thick graphite arms, big fists, keep each pose '
    'exactly, ' + STYLE + ', no hair, no face')

CELL = 80
OUTLINE = (14, 14, 20, 255)
WHITE = [(250, 250, 246), (228, 230, 232), (196, 200, 206), (150, 156, 166)]
GRAPHITE = [(96, 100, 112), (70, 74, 86), (50, 53, 64)]
CELL_NOTE = None
ORANGE = [(255, 190, 90), (250, 140, 30), (200, 96, 20)]


def p(name: str) -> str:
    return os.path.join(HERE, name)


def _is_orange(c: tuple) -> bool:
    return c[3] > 0 and c[0] > 80 and c[0] > c[1] * 1.6 and c[0] > c[2] * 3


def _is_silver(c: tuple) -> bool:
    return c[3] > 0 and min(c[:3]) > 130


def smooth_resize(im: Image.Image, w: int, h: int) -> Image.Image:
    """Amplia pixel art sem "degraus" tortos: Scale2x 3 vezes (8x) e depois
    pega o centro de cada pixel novo (como a redução do RotSprite)."""
    import build_wing_attack as wa
    big = wa.scale2x(wa.scale2x(wa.scale2x(im)))
    out = Image.new('RGBA', (w, h))
    bp = big.load()
    op = out.load()
    for y in range(h):
        for x in range(w):
            c = bp[min(int((x + 0.5) * im.width / w * 8), big.width - 1),
                   min(int((y + 0.5) * im.height / h * 8), big.height - 1)]
            op[x, y] = c if c[3] > 127 else (0, 0, 0, 0)
    return out


def _scale(im: Image.Image, sx: float, sy: float) -> Image.Image:
    return smooth_resize(im, max(1, round(im.width * sx)), max(1, round(im.height * sy)))


## Linha de corte entre capacete e corpo na pose base do Tigre.
TIGER_NECK = 27
HEAD_SCALE = 1.15
BODY_SCALE = (1.5, 1.25)


def bulk(src: Image.Image, neck: int, head_x: float) -> tuple:
    """Quadro de 64x64 -> 80x80 "brutamontes": cabeça 1,15x, corpo 1,5x mais
    largo e 1,25x mais alto, pés na última linha, centrado no meio do quadro.
    `head_x` = coluna do pescoço no quadro original. Devolve (imagem,
    transformação do corpo (sx, ox, sy, oy), transformação da cabeça (s, ox, oy)):
    ponto original (x, y) -> (x * s + ox, y * s + oy)."""
    box = src.getbbox()
    head = src.crop((0, 0, 64, neck))
    body = src.crop((0, neck, 64, 64))
    bw, bh = round(64 * BODY_SCALE[0]), round((64 - neck) * BODY_SCALE[1])
    body_s = smooth_resize(body, bw, bh)
    head_s = _scale(head, HEAD_SCALE, HEAD_SCALE)
    out = Image.new('RGBA', (CELL, CELL))
    # Corpo: pés na última linha; o centro do quadro (x = 32) vai para 40.
    body_ox = CELL / 2 - 32 * BODY_SCALE[0]
    body_oy = CELL - (box[3] - neck) * BODY_SCALE[1]
    layer = Image.new('RGBA', (CELL, CELL))
    layer.alpha_composite(body_s, (max(round(body_ox), 0), max(round(body_oy), 0)),
                          (max(-round(body_ox), 0), max(-round(body_oy), 0)))
    out.alpha_composite(layer)
    # Cabeça: centro sobre o mesmo ponto do pescoço, logo acima do corpo.
    neck_x = head_x * BODY_SCALE[0] + body_ox
    head_ox = neck_x - head_x * HEAD_SCALE
    head_oy = body_oy - neck * HEAD_SCALE + 1
    layer = Image.new('RGBA', (CELL, CELL))
    layer.alpha_composite(head_s, (max(round(head_ox), 0), max(round(head_oy), 0)),
                          (max(-round(head_ox), 0), max(-round(head_oy), 0)))
    out.alpha_composite(layer)
    return out, (BODY_SCALE[0], body_ox, BODY_SCALE[1], body_oy - neck * BODY_SCALE[1]), \
        (HEAD_SCALE, head_ox, head_oy)


def prep() -> None:
    """Pose base do Tigre virando Rinoceronte (guia para a PixelLab)."""
    src = Image.open(os.path.join(REPO, 'reference', 'hero_tiger', 'hero_tiger_base.png')).convert('RGBA')
    im = src.copy()
    px = im.load()
    for y in range(64):
        for x in range(64):
            c = px[x, y]
            if c[3] == 0:
                continue
            lum = sum(c[:3]) / 3
            if y < TIGER_NECK:
                if 15 <= y <= 19 and 34 <= x <= 46 and _is_orange(c):
                    px[x, y] = ORANGE[0 if lum > 110 else 1] + (255,)  # visor
                elif _is_orange(c) or _is_silver(c):
                    k = 0 if lum > 200 else 1 if lum > 150 else 2 if lum > 90 else 3
                    px[x, y] = WHITE[k] + (255,)
            elif _is_orange(c):
                px[x, y] = GRAPHITE[0 if lum > 90 else 1] + (255,)
    # Orelhinhas do Tigre saem (linhas 3-6, à direita do topo).
    for y in range(3, 8):
        for x in range(18, 48):
            if (x >= 40 and (y < 6 or x > 43)) or (x <= 27 and y < 8 and px[x, y + 2][3] == 0):
                px[x, y] = (0, 0, 0, 0)
    guide, _b, (hs, hox, hoy) = bulk(im, TIGER_NECK, 34)
    d = ImageDraw.Draw(guide)

    def h(x: float, y: float) -> tuple:
        return round(x * hs + hox), round(y * hs + hoy)

    # Chifre pontudo para cima na frente do capacete (branco, base grafite).
    horn = [h(38, 8), h(46, 11), h(46, 0), h(45, -4)]
    d.polygon(horn, fill=WHITE[1], outline=OUTLINE)
    d.line([h(42, 7), h(45, -1)], fill=WHITE[0])
    d.line([h(39, 9), h(46, 11)], fill=GRAPHITE[1])
    # Ombreira grande e redonda (branca, borda grafite, luz laranja).
    d.ellipse((29, 35, 46, 49), fill=WHITE[1], outline=OUTLINE)
    d.arc((31, 37, 44, 47), 200, 300, fill=WHITE[0])
    d.arc((30, 36, 45, 48), 20, 120, fill=WHITE[3])
    d.rectangle((37, 45, 39, 46), fill=ORANGE[1])
    # Peitoral branco.
    d.polygon([(44, 40), (52, 42), (52, 52), (45, 54)], fill=WHITE[2], outline=OUTLINE)
    guide.save(p('base_src.png'))
    print('base_src.png salvo')


## Guia "bombada" (v2, pedido do dono: um pouco maior e BEM bombada). O
## capacete da 1ª pose (base_raw_11) encolhe para 80% e afunda entre os ombros
## (sem pescoço); o corpo é desenhado por código: peito branco estufado,
## ombreira enorme, braço grosso com manopla e punho grande, braço de trás
## escuro com punho, cintura mais fina e as pernas da 1ª pose alargadas.
HELMET_ROWS = 37
HELMET_SHRINK = 0.72
## Partes do corpo (quadro de 80x80, pés na linha 79, olhando para a direita).
G2 = {
    'back_arm': [(18, 32), (27, 32), (27, 52), (17, 52)],
    'back_fist': (12, 50, 27, 62),
    'torso': [(20, 28), (44, 24), (56, 26), (61, 33), (61, 46), (55, 56), (28, 58), (19, 44)],
    'chest': [(44, 26), (56, 28), (61, 34), (60, 45), (54, 51), (45, 49), (41, 38)],
    'belt': (27, 52, 55, 59),
    'upper_arm': [(25, 36), (40, 36), (41, 50), (26, 50)],
    'gauntlet': [(24, 47), (42, 47), (44, 60), (24, 60)],
    'fist': (24, 59, 44, 70),
    'pad': (18, 22, 44, 41),
}
LEG_TOP = 57
LEG_WIDEN = 1.18


def prep2() -> None:
    raw = Image.open(p('base_raw_11.png')).convert('RGBA')
    helmet = raw.crop((0, 0, CELL, HELMET_ROWS))
    hw, hh = round(CELL * HELMET_SHRINK), round(HELMET_ROWS * HELMET_SHRINK)
    helmet = smooth_resize(helmet, hw, hh)
    legs = raw.crop((0, LEG_TOP, CELL, CELL))
    lw = round(CELL * LEG_WIDEN)
    legs = smooth_resize(legs, lw, CELL - LEG_TOP)
    g = Image.new('RGBA', (CELL, CELL))
    shift = round(38 * LEG_WIDEN) - 40
    g.alpha_composite(legs.crop((shift, 0, shift + CELL, legs.height)), (0, LEG_TOP))
    d = ImageDraw.Draw(g)
    o = OUTLINE
    d.polygon(G2['back_arm'], fill=GRAPHITE[2], outline=o)
    d.rounded_rectangle(G2['back_fist'], 3, fill=GRAPHITE[2], outline=o)
    d.polygon(G2['torso'], fill=GRAPHITE[1], outline=o)
    d.rectangle(G2['belt'], fill=GRAPHITE[2], outline=o)
    d.rectangle((44, 54, 48, 56), fill=ORANGE[1])
    d.polygon(G2['chest'], fill=WHITE[1], outline=o)
    d.line([(46, 29), (56, 31)], fill=WHITE[0])
    d.line([(47, 47), (54, 49)], fill=WHITE[3])
    d.line([(49, 38), (58, 39)], fill=WHITE[3])
    # Capacete afundado entre os ombros (sem pescoço).
    g.alpha_composite(helmet, (64 - round(58 * HELMET_SHRINK), 0))
    d = ImageDraw.Draw(g)
    d.polygon(G2['upper_arm'], fill=GRAPHITE[1], outline=o)
    # Manopla branca grande (como os braços do chefe) e punho grafite.
    d.polygon(G2['gauntlet'], fill=WHITE[1], outline=o)
    d.line([(26, 49), (40, 49)], fill=WHITE[0])
    d.line([(26, 58), (42, 58)], fill=WHITE[3])
    d.rectangle((33, 52, 35, 54), fill=ORANGE[1])
    d.rounded_rectangle(G2['fist'], 5, fill=GRAPHITE[1], outline=o)
    d.line([(27, 62), (41, 62)], fill=GRAPHITE[0])
    for k in range(4):
        d.point((28 + k * 4, 66), fill=ORANGE[1])
    d.ellipse(G2['pad'], fill=WHITE[1], outline=o)
    d.chord((20, 31, 42, 40), 0, 180, fill=WHITE[3], outline=o)
    d.arc((21, 24, 41, 37), 190, 300, fill=WHITE[0], width=2)
    d.rectangle((29, 27, 32, 29), fill=ORANGE[1], outline=o)
    g.save(p('base2_src.png'))
    print('base2_src.png salvo')


FLUX_DESC = (
    'pixel art, small heavy bodybuilder robot hero, side view facing right, standing, closed round white rhino '
    'helmet with one sharp horn pointing up on the front and a glowing orange visor slit, huge round white shoulder '
    'pads, big puffed white chest plate, very thick muscular graphite arms, big armored gauntlets and huge fists, '
    'narrow waist, thick short legs, graphite gray armor with white plates and small orange lights, feet on the '
    'bottom edge, single color black outline, crisp hard pixels, no background, no face, no hair')


INIT_FILE = 'base2_src.png'


def flux(seed: int, strength: int) -> None:
    """1 geração (generate-image-pixflux): reinterpreta a guia bombada
    (base2_raw_7) com a paleta da 1ª pose. Saída: base3_raw_<semente>.png."""
    from pixellab_api import post, b64, img
    init = Image.open(p(INIT_FILE)).convert('RGBA')
    pal = Image.open(p('base_raw_11.png')).convert('RGBA')
    body = {'description': FLUX_DESC, 'image_size': {'width': CELL, 'height': CELL},
            'no_background': True, 'outline': 'single color black outline',
            'shading': 'medium shading', 'detail': 'medium detail',
            'color_image': b64(pal), 'text_guidance_scale': 8,
            'init_image': b64(init), 'init_image_strength': strength, 'seed': seed}
    r = post('generate-image-pixflux', body)
    print(r.get('usage'))
    img(r['image']).save(p(f'base3_raw_{seed}.png'))


def _pixen(src: Image.Image, desc: str, seed: int = 7) -> Image.Image:
    from pixellab_api import post2, wait_job, b64, img
    r = post2('edit-image-pixen', {'image': b64(src), 'description': desc, 'width': src.width,
                                   'height': src.height, 'seed': seed, 'no_background': True})
    job = wait_job(r['background_job_id'])
    print(job.get('usage'))
    return img(job['last_response']['image'])


if __name__ == '__main__':
    mode = sys.argv[1]
    if mode == 'prep':
        prep()
    elif mode == 'flux':
        flux(int(sys.argv[2]), int(sys.argv[3]))
    elif mode == 'prep2':
        prep2()
    elif mode == 'base2':
        seed = int(sys.argv[2]) if len(sys.argv) > 2 else 7
        _pixen(Image.open(p('base2_src.png')).convert('RGBA'), BASE_DESC, seed).save(p(f'base2_raw_{seed}.png'))
    elif mode == 'base':
        seed = int(sys.argv[2]) if len(sys.argv) > 2 else 7
        _pixen(Image.open(p('base_src.png')).convert('RGBA'), BASE_DESC, seed).save(p(f'base_raw_{seed}.png'))
    elif mode == 'sheet':
        name = sys.argv[2]
        _pixen(Image.open(p(name + '_in.png')).convert('RGBA'), SHEET_DESC).save(p(name + '_out.png'))
    else:
        raise SystemExit('modo desconhecido: ' + mode)
