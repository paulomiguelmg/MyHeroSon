"""Gera efeitos sonoros pela API da PixelLab (POST /v2/sound-effects).

Os sons feitos por código (tools/gen_sfx.py) não soavam realistas nos
impactos de metal ("bater em panela", segundo o dono). A PixelLab gera áudio
a partir de uma descrição. Custo: 1 geração por clipe de até 1,6 s, 2 até 3,2 s.

Uso:
  python tools/pixellab_sfx.py NOME SEGUNDOS "descrição em inglês"
Salva em reference/sfx/pixellab/NOME.wav (fora do projeto; o que for aprovado
é copiado para my-hero-son/assets/audio/sfx/).
"""
import json
import os
import sys
import time
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pixellab_api import post2, API2, TOKEN  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
OUT_DIR = os.path.join(ROOT, 'reference', 'sfx', 'pixellab')


def get2(path: str) -> dict:
    req = urllib.request.Request(API2 + path, headers={'Authorization': 'Bearer ' + TOKEN})
    return json.load(urllib.request.urlopen(req, timeout=120))


def make(name: str, seconds: float, prompt: str) -> str:
    r = post2('sound-effects', {'prompt': prompt, 'seconds': seconds, 'name': name})
    sid = r.get('id') or r.get('sound_effect_id') or r.get('data', {}).get('id')
    if sid is None:
        raise RuntimeError('resposta sem id: %r' % r)
    for _ in range(60):
        info = get2('sound-effects/' + sid)
        data = info.get('data', info)
        if data.get('audio_url'):
            os.makedirs(OUT_DIR, exist_ok=True)
            path = os.path.join(OUT_DIR, name + '.wav')
            urllib.request.urlretrieve(data['audio_url'], path)
            print(name, data.get('duration_ms'), 'ms ->', path)
            return path
        if data.get('status') in ('failed', 'error'):
            raise RuntimeError('falhou: %r' % data)
        time.sleep(3)
    raise RuntimeError('demorou demais')


if __name__ == '__main__':
    make(sys.argv[1], float(sys.argv[2]), sys.argv[3])
