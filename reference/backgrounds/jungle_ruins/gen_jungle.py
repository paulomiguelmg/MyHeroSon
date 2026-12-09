"""Gera na PixelLab as fontes cruas da área "cidade tomada pela selva"
(fundo em parallax e enfeites grandes). A versão usada no jogo é ajustada
por tools/process_background.py (fundos) e tools/gen_jungle_sprites.py
(enfeites). Uso: python reference/backgrounds/jungle_ruins/gen_jungle.py <nome> [sufixo]
Cada chamada gasta 1 geração."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', '..', 'tools'))
from pixellab_api import img, post  # noqa: E402

OUT = os.path.dirname(__file__)
STYLE = ('pixel art, side view, humid dusk, desaturated teal and dark green palette, '
         'green mist, no red, no orange, single color dark outline, medium shading, no anti-aliasing')
## nome: (largura, altura, fundo transparente, descrição)
JOBS = {
    'far': (320, 176, False,
            'distant skyline of tall ruined skyscrapers completely overgrown by a jungle, trees growing '
            'on the rooftops, long hanging vines, pale green moon in a dark teal sky, thick green fog '
            'at the bottom, background layer, ' + STYLE + ', no people'),
    'mid': (320, 112, True,
            'row of crumbling overgrown city buildings with broken windows swallowed by giant jungle '
            'trees, dense dark leafy canopy, hanging vines and moss, silhouette background layer, '
            + STYLE + ', no sky, no people'),
    'tree': (128, 192, True,
             'one giant jungle tree trunk with thick twisting roots at the base, moss, hanging vines '
             'and a few branches, dark teal-green bark, ' + STYLE + ', no leaves canopy on top, no ground'),
}

if __name__ == '__main__':
    name = sys.argv[1]
    suffix = sys.argv[2] if len(sys.argv) > 2 else ''
    w, h, transparent, desc = JOBS[name]
    r = post('generate-image-pixflux', {
        'description': desc,
        'image_size': {'width': w, 'height': h},
        'no_background': transparent,
        'text_guidance_scale': 8,
    })
    img(r['image']).save(os.path.join(OUT, f'{name}_raw{suffix}.png'))
    print('salvo', name, suffix)
