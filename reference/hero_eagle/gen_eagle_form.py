"""Gera na PixelLab as fontes cruas da Forma Águia (nesta pasta). A versão do
jogo é montada por tools/build_eagle_form.py.

Uso (da raiz do repositório):
  python reference/hero_eagle/gen_eagle_form.py prep
      # grátis: base_src.png = pose base do Tigre repintada por código (capacete
      # branco, bico laranja, olho azul, detalhes dourados), guia da PixelLab
  python reference/hero_eagle/gen_eagle_form.py base [semente]
      # 1 geração (edit-image-pixen): base_raw_<semente>.png
  python reference/hero_eagle/gen_eagle_form.py sheet NOME
      # 1 geração (edit-image-pixen) da folha NOME_in.png -> NOME_out.png
      # (truque das folhas: pose base no 1º quadro + quadros do Miguel)
  python reference/hero_eagle/gen_eagle_form.py pose NOME "descrição"
      # 1 geração (edit-image-pixen) de NOME_src.png -> NOME_raw.png
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, '..', '..')
sys.path.insert(0, os.path.join(REPO, 'tools'))
from PIL import Image  # noqa: E402

STYLE = ('pixel art, side view facing right, single color black outline, basic shading, '
         'graphite gray armor not pure black, crisp hard pixels, no background')
BASE_DESC = (
    'small boy hero in a robot armor suit, closed white eagle helmet with a stylized orange beak shape on the visor '
    'and one glowing blue eye, graphite gray armor with small gold trims and gold shoulder plate, '
    'standing calm, same proportions, ' + STYLE + ', no wings, no cat ears, no orange stripes')
SHEET_DESC = (
    'repaint every frame as the same hero of the first frame: closed white eagle helmet with orange beak shape on the visor '
    'and blue eye, graphite gray armor with gold trims, keep each pose exactly, ' + STYLE + ', no hair, no wings, no face skin')

# Cores da Forma Águia (combinam com a chefe Águia).
WHITE = [(252, 250, 244), (240, 234, 218), (216, 204, 180), (176, 164, 140)]
GOLD = [(236, 186, 96), (200, 140, 62), (150, 98, 46)]
BEAK = [(255, 170, 50), (244, 150, 30), (190, 100, 20)]
BLUE = [(150, 220, 255), (60, 150, 230)]
OUTLINE = (12, 12, 18, 255)


def p(name: str) -> str:
    return os.path.join(HERE, name)


def _is_orange(c: tuple) -> bool:
    return c[3] > 0 and c[0] > 80 and c[0] > c[1] * 1.6 and c[0] > c[2] * 3


def _is_silver(c: tuple) -> bool:
    return c[3] > 0 and min(c[:3]) > 130


def prep() -> None:
    """Pose base do Tigre virando Águia (guia para a PixelLab)."""
    src = Image.open(os.path.join(REPO, 'reference', 'hero_tiger', 'hero_tiger_base.png')).convert('RGBA')
    im = src.copy()
    px = im.load()
    for y in range(64):
        for x in range(64):
            c = px[x, y]
            if c[3] == 0:
                continue
            lum = sum(c[:3]) / 3
            if y < 9 and lum > 40:
                # Orelhinhas do Tigre viram penachos brancos (crista).
                px[x, y] = WHITE[1 if lum > 120 else 2] + (255,)
            elif 12 <= y < 21 and 33 <= x < 45 and _is_orange(c):
                # A linha do visor vira o brilho azul do olho.
                px[x, y] = BLUE[0 if lum > 100 else 1] + (255,)
            elif y < 27 and (_is_orange(c) or _is_silver(c)):
                # Capacete: laranja e prata viram branco/creme.
                k = 0 if lum > 200 else 1 if lum > 150 else 2 if lum > 90 else 3
                px[x, y] = WHITE[k] + (255,)
            elif _is_orange(c):
                k = 0 if lum > 110 else 1 if lum > 70 else 2
                px[x, y] = GOLD[k] + (255,)
    # Bico laranja estilizado saindo do visor (pontudo, curvado para baixo).
    beak = [(45, 14, 0), (46, 14, 0), (47, 15, 0), (45, 15, 1), (46, 15, 1), (47, 16, 1),
            (48, 16, 0), (45, 16, 1), (46, 16, 1), (47, 17, 2), (48, 17, 1), (49, 17, 0),
            (45, 17, 2), (46, 17, 2), (48, 18, 2), (49, 18, 1), (47, 18, 2), (49, 19, 2)]
    for x, y, k in beak:
        px[x, y] = BEAK[k] + (255,)
    beak_px = {(x, y) for x, y, _ in beak}
    for x, y in [(44, 13), (45, 13), (46, 13), (47, 14), (48, 15), (49, 16), (50, 17), (50, 18),
                 (50, 19), (49, 20), (48, 19), (47, 19), (46, 18), (45, 18), (44, 17)]:
        if (x, y) not in beak_px:
            px[x, y] = OUTLINE
    # Olho azul brilhando no visor.
    for (x, y), k in [((40, 15), 0), ((41, 15), 1), ((40, 16), 1)]:
        px[x, y] = BLUE[k] + (255,)
    im.save(p('base_src.png'))
    print('base_src.png salvo')


HERO = os.path.join(REPO, 'my-hero-son', 'assets', 'sprites', 'hero')
## Quadril da perna da frente na pose base (pivô das guias dos chutes) e a
## coluna/linha a partir da qual os pixels são da perna da frente.
HIP = (37, 46)
FRONT_LEG_X, FRONT_LEG_Y = 34, 45


def close() -> None:
    """base.png = pose base da PixelLab com o capacete fechado (visor)."""
    import build_eagle_form
    raw = Image.open(p('base_raw_7.png')).convert('RGBA')
    build_eagle_form.close_visor(raw).save(p('base.png'))
    print('base.png salvo')


def _frames(name: str, w: int = 64) -> list:
    strip = Image.open(os.path.join(HERO, f'hero_{name}.png')).convert('RGBA')
    return [strip.crop((i * w, 0, i * w + w, 64)) for i in range(strip.width // w)]


def _kick_guide(base: Image.Image, degrees: float, lean: float = 0.0) -> Image.Image:
    """Guia de chute (96x64): a perna da frente da pose base girada em volta
    do quadril (+ = para a frente e para cima) e o resto do corpo inclinado
    `lean` graus para trás. É só um rascunho: a PixelLab acerta o desenho."""
    cell = Image.new('RGBA', (96, 64))
    body = Image.new('RGBA', (64, 64))
    leg = Image.new('RGBA', (64, 64))
    src = base.load()
    for y in range(64):
        for x in range(64):
            c = src[x, y]
            if c[3] == 0:
                continue
            (leg if x >= FRONT_LEG_X and y >= FRONT_LEG_Y else body).putpixel((x, y), c)
    if lean:
        body = body.rotate(lean, center=HIP, resample=Image.NEAREST)
    leg = leg.rotate(degrees, center=HIP, resample=Image.NEAREST)
    cell.alpha_composite(body, (16, 0))
    cell.alpha_composite(leg, (16, 0))
    return cell


def sheets() -> None:
    """Monta as folhas de entrada (grátis): run_in, moves_in e actions_in."""
    base = Image.open(p('base.png')).convert('RGBA')
    # Corrida: 3x3 (base + 8 quadros).
    run = Image.new('RGBA', (192, 192))
    for i, f in enumerate([base] + _frames('run')):
        run.alpha_composite(f, ((i % 3) * 64, (i // 3) * 64))
    run.save(p('run_in.png'))
    # Movimentos e tiro: 4x4 (base + 10 movimentos + tiro parado e no ar).
    moves = [base] + _frames('jump') + _frames('fall') + _frames('wall_jump') + _frames('hurt') \
        + _frames('dash') + _frames('wall_slide') + _frames('shoot') + _frames('shoot_air')
    sheet = Image.new('RGBA', (256, 256))
    for i, f in enumerate(moves):
        sheet.alpha_composite(f, ((i % 4) * 64, (i // 4) * 64))
    sheet.save(p('moves_in.png'))
    # Golpes, planar e tiro na parede: 2x3 de 96x64 (a PixelLab edita no máximo 256 px por lado).
    centered = Image.new('RGBA', (96, 64))
    centered.alpha_composite(base, (16, 0))
    glide = Image.new('RGBA', (96, 64))
    glide.alpha_composite(base.rotate(-30, center=(32, 40), resample=Image.NEAREST), (16, -4))
    cells = [centered, _kick_guide(base, 55, 4), _kick_guide(base, 95, 10),
             _kick_guide(base, 150, 14), glide, _frames('shoot_wall', 96)[0]]
    actions = Image.new('RGBA', (192, 192))
    for i, f in enumerate(cells):
        actions.alpha_composite(f, ((i % 2) * 96, (i // 2) * 64))
    actions.save(p('actions_in.png'))
    print('run_in, moves_in, actions_in salvos')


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
    elif mode == 'close':
        close()
    elif mode == 'sheets':
        sheets()
    elif mode == 'base':
        seed = int(sys.argv[2]) if len(sys.argv) > 2 else 7
        _pixen(Image.open(p('base_src.png')).convert('RGBA'), BASE_DESC, seed).save(p(f'base_raw_{seed}.png'))
    elif mode == 'sheet':
        name = sys.argv[2]
        _pixen(Image.open(p(name + '_in.png')).convert('RGBA'), SHEET_DESC).save(p(name + '_out.png'))
    elif mode == 'pose':
        name = sys.argv[2]
        _pixen(Image.open(p(name + '_src.png')).convert('RGBA'), sys.argv[3]).save(p(name + '_raw.png'))
    else:
        raise SystemExit('modo desconhecido: ' + mode)
