"""Deixa o macaco da opção 1 (monkey_raw_31.png, escolha do dono) mais robótico,
mantendo a pose (edit-image-pixen, 1 geração por semente) -> robot_<semente>.png

Uso (da raiz do repositório): python reference/bosses/monkey/gen/edit_monkey.py SEMENTE
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '..', 'tools'))
from pixellab_api import post2, wait_job, b64, img  # noqa: E402
from PIL import Image  # noqa: E402

DESC = (
    'same pose and ninja outfit, but a cyborg robot monkey: metal faceplate on the face with a robotic jaw, '
    'one glowing red cyber eye lens, steel skull plate with bolts, mechanical joints at elbows and knees, '
    'robotic hands with metal fingers, segmented metal tail, exposed cables, only a little brown fur left, '
    'graphite armor with red cords and red scarf, crisp pixel art, dark outline')


def main(seed: int) -> None:
    src = Image.open(os.path.join(HERE, 'monkey_raw_31.png')).convert('RGBA')
    r = post2('edit-image-pixen', {'image': b64(src), 'description': DESC, 'width': src.width,
                                   'height': src.height, 'seed': seed, 'no_background': True})
    job = wait_job(r['background_job_id'])
    print(seed, job.get('usage'))
    img(job['last_response']['image']).save(os.path.join(HERE, f'robot_{seed}.png'))


if __name__ == '__main__':
    main(int(sys.argv[1]))
