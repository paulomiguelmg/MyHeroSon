"""Chamadas à API da PixelLab (https://api.pixellab.ai/v1).

Nas sessões na nuvem, a chave fica guardada no ambiente MyHeroSon e o proxy
a coloca sozinho no cabeçalho; por isso o token aqui é só "proxy-injected".
No notebook, defina a variável PIXELLAB_TOKEN com a sua chave.

Uso típico (em outro script):
    from pixellab_api import post, b64, img
    r = post('generate-image-pixflux', {...})
    img(r['image']).save('saida.png')

Limites conhecidos da API (dez/2026):
- generate-image-pixflux: até 400x400 (fundo transparente até ~200x200 de área).
- generate-image-bitforge (estilo por imagem): até 200x200. Ruim para mudar de pose.
- animate-with-text: SÓ 64x64.
- animate-with-skeleton: 16 a 256 px, sempre 3 quadros por chamada. Tende a
  redesenhar o rosto entre quadros; conferir quadro a quadro.
- Custo: 1 geração por imagem/animação; estimate-skeleton custa 0,1.
"""
import base64
import io
import json
import os
import urllib.error
import urllib.request

from PIL import Image

API = 'https://api.pixellab.ai/v1/'
TOKEN = os.environ.get('PIXELLAB_TOKEN', 'proxy-injected')


def b64(image: Image.Image) -> dict:
    buf = io.BytesIO()
    image.save(buf, 'PNG')
    return {'type': 'base64', 'base64': base64.b64encode(buf.getvalue()).decode()}


def img(data: dict) -> Image.Image:
    return Image.open(io.BytesIO(base64.b64decode(data['base64']))).convert('RGBA')


def post(path: str, body: dict) -> dict:
    req = urllib.request.Request(API + path, data=json.dumps(body).encode(),
                                 headers={'Authorization': 'Bearer ' + TOKEN,
                                          'Content-Type': 'application/json'})
    try:
        return json.load(urllib.request.urlopen(req, timeout=300))
    except urllib.error.HTTPError as e:
        raise RuntimeError(f'PixelLab {e.code}: {e.read()[:500]!r}') from e


# ---- API v2 (mais nova; a mesma do site). Muitas rotas são assíncronas:
# devolvem background_job_id e é preciso esperar com wait_job().
API2 = 'https://api.pixellab.ai/v2/'


def post2(path: str, body: dict) -> dict:
    req = urllib.request.Request(API2 + path, data=json.dumps(body).encode(),
                                 headers={'Authorization': 'Bearer ' + TOKEN,
                                          'Content-Type': 'application/json'})
    try:
        return json.load(urllib.request.urlopen(req, timeout=300))
    except urllib.error.HTTPError as e:
        raise RuntimeError(f'PixelLab {e.code}: {e.read()[:800]!r}') from e


def wait_job(job_id: str, timeout_s: float = 400.0) -> dict:
    import time
    start = time.time()
    while time.time() - start < timeout_s:
        req = urllib.request.Request(API2 + 'background-jobs/' + job_id,
                                     headers={'Authorization': 'Bearer ' + TOKEN})
        job = json.load(urllib.request.urlopen(req, timeout=60))
        if job.get('status') == 'completed':
            return job
        if job.get('status') == 'failed':
            raise RuntimeError(f'job falhou: {str(job)[:500]}')
        time.sleep(4)
    raise TimeoutError(job_id)
