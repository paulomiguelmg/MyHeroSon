"""Monta os efeitos sonoros feitos com GRAVAÇÕES reais (pacotes Kenney, CC0).

Cada som do jogo que usa gravação é uma receita própria em `RECORDED`: uma
lista de camadas somadas. Cada camada é um arquivo de `reference/sfx/kenney/`
(ou `gen:<id>`, um som sintetizado do `gen_sfx.py`) com:
  gain   volume da camada (1 = original)
  pitch  altura (1 = original; 0,7 = mais grave e mais lento)
  start  pula o começo do arquivo (s)
  length usa só esse trecho (s), com fade no fim
  delay  começa depois (s)

Os sons são SEPARADOS por uso: cada Forma tem o seu golpe, o seu acerto e o
seu tiro. Trocar um som não mexe nos outros. Para mudar um som, edite a
receita dele aqui e rode:

    python tools/build_sfx_recorded.py              # todos
    python tools/build_sfx_recorded.py claw_hit     # só um
    python tools/build_sfx_recorded.py --preview x.wav   # todos em sequência

O volume no jogo e o limite de vozes ficam no 2º item da receita, e a
biblioteca (data/audio/sfx_library.tres) é regravada junto.
Sons que não estão aqui continuam sintetizados pelo gen_sfx.py.
"""

import argparse
import os
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_sfx  # noqa: E402

SR = gen_sfx.SR
SRC_DIR = os.path.join(gen_sfx.ROOT, 'reference', 'sfx', 'kenney')


def L(src, gain=1.0, pitch=1.0, start=0.0, length=None, delay=0.0):
    return dict(src=src, gain=gain, pitch=pitch, start=start, length=length, delay=delay)


## id: ([camadas], mixagem no jogo, descrição)
RECORDED = {
    # ---------------------------------------------------------- Herói (movimento)
    'footstep_1': ([L('footstep_concrete_001', 1.0, 1.1)],
                   dict(volume_db=-17.0, max_voices=2, pitch_jitter=0.06),
                   'passo leve: bota no chão de pedra (Miguel e Formas leves)'),
    'footstep_2': ([L('footstep_concrete_004', 1.0, 1.1)],
                   dict(volume_db=-17.0, max_voices=2, pitch_jitter=0.06),
                   'passo leve (variação 2)'),
    'footstep_heavy_1': ([L('footstep_concrete_000', 1.0, 0.9), L('impact_punch_medium_000', 0.25, 0.8)],
                         dict(volume_db=-14.0, max_voices=2, pitch_jitter=0.06),
                         'passo pesado (Forma Rinoceronte): bota no chão de pedra + baque'),
    'footstep_heavy_2': ([L('footstep_concrete_002', 1.0, 0.9), L('impact_punch_medium_003', 0.25, 0.8)],
                         dict(volume_db=-14.0, max_voices=2, pitch_jitter=0.06),
                         'passo pesado (variação 2)'),
    'jump': ([L('footstep_concrete_001', 0.7, 0.85), L('thruster_fire_000', 0.55, 1.0, 0.0, 0.2)],
             dict(volume_db=-8.0, max_voices=2),
             'pulo: pé empurrando o chão + jato curto'),
    'land': ([L('footstep_concrete_003', 1.0, 0.8), L('impact_soft_medium_000', 0.5),
              L('impact_metal_light_001', 0.3, 0.6)],
             dict(volume_db=-8.0, max_voices=2),
             'pouso leve: pisada pesada no concreto'),
    'land_heavy': ([L('impact_plate_heavy_000', 0.8, 0.8), L('impact_soft_heavy_000', 0.8),
                    L('impact_mining_000', 0.4, 1.0, 0.0, None, 0.02)],
                   dict(volume_db=-5.0, max_voices=2),
                   'pouso pesado: placa pesada + cascalho'),
    'wall_jump': ([L('impact_metal_medium_000', 0.6, 0.8), L('thruster_fire_001', 0.5, 1.0, 0.0, 0.18)],
                  dict(volume_db=-7.0, max_voices=2),
                  'wall-jump: chute na parede + jato'),

    # ---------------------------------------------------------- Miguel (canhão)
    'shoot_small': ([L('laser_small_001')], dict(volume_db=-9.0, max_voices=3),
                    'tiro pequeno do canhão'),
    'shoot_medium': ([L('laser_large_000', 0.9, 1.2)], dict(volume_db=-6.0, max_voices=2),
                     'tiro médio (carga 1)'),
    'shoot_large': ([L('laser_large_001'), L('low_frequency_explosion_000', 0.5, 1.0, 0.0, 0.6)],
                    dict(volume_db=-3.0, max_voices=2),
                    'tiro carregado: laser grande + estrondo grave'),
    # ---------------------------------------------------------- Miguel (lâmina)
    'slash_hit': ([L('laser_small_002', 0.6), L('impact_metal_002'),
                   L('force_field_001', 0.35, 1.0, 0.0, 0.35)],
                  dict(volume_db=-5.0, max_voices=3),
                  'lâmina laser corta metal'),

    # ---------------------------------------------------------- Forma Tigre
    'claw_swing': ([L('gen:slash', 1.0, 1.15)], dict(volume_db=-6.0, max_voices=2),
                   'garra laser: zumbido mais agudo que a lâmina'),
    'claw_hit': ([L('impact_metal_light_004'), L('laser_small_004', 0.5, 1.3)],
                 dict(volume_db=-5.0, max_voices=3),
                 'garra acerta: arranhão de metal'),
    'claw_shot_small': ([L('laser_retro_001', 1.0, 1.3)], dict(volume_db=-9.0, max_voices=3),
                        'garra arremessada'),
    'claw_shot_medium': ([L('laser_retro_002', 1.0, 1.1)], dict(volume_db=-6.0, max_voices=2),
                         'X de garras (carga 1)'),
    'claw_shot_large': ([L('laser_large_002', 1.0, 1.1), L('laser_retro_002', 0.5, 0.9)],
                        dict(volume_db=-4.0, max_voices=2),
                        'X de garras grande (carga máxima)'),

    # ---------------------------------------------------------- Forma Morcego
    'wing_swing': ([L('gen:dash', 1.0, 0.9)], dict(volume_db=-6.0, max_voices=2),
                   'asa-lâmina: whoosh'),
    'wing_hit': ([L('impact_metal_medium_001'), L('force_field_003', 0.4, 1.0, 0.0, 0.3)],
                 dict(volume_db=-5.0, max_voices=3),
                 'asa-lâmina acerta'),
    'swoop_hit': ([L('impact_metal_medium_002'), L('force_field_002', 0.4, 0.9, 0.0, 0.3)],
                  dict(volume_db=-5.0, max_voices=3),
                  'rasante acerta'),
    'scream_small': ([L('force_field_000', 1.0, 1.5, 0.0, 0.3)], dict(volume_db=-8.0, max_voices=2),
                     'grito sônico'),
    'scream_medium': ([L('force_field_000', 1.0, 1.2, 0.0, 0.45)], dict(volume_db=-6.0, max_voices=2),
                      'grito sônico maior (carga 1)'),
    'scream_large': ([L('force_field_004', 1.0, 1.0, 0.0, 0.6), L('laser_retro_000', 0.4, 0.7)],
                     dict(volume_db=-4.0, max_voices=2),
                     'revoada (carga máxima)'),

    # ---------------------------------------------------------- Forma Girafa
    'neck_swing': ([L('gen:punch', 1.0, 1.2)], dict(volume_db=-6.0, max_voices=2),
                   'pescoço chicote: whoosh'),
    'neck_hit': ([L('impact_punch_medium_001'), L('impact_plate_light_000', 0.5)],
                 dict(volume_db=-5.0, max_voices=3),
                 'cabeçada acerta'),
    'sniper_shot': ([L('laser_large_003'), L('impact_plate_heavy_004', 0.3, 1.3)],
                    dict(volume_db=-4.0, max_voices=2),
                    'rifle de precisão'),

    # ---------------------------------------------------------- Forma Águia
    'talon_swing': ([L('gen:dash', 1.0, 1.1)], dict(volume_db=-6.0, max_voices=2),
                    'chute com garras: whoosh'),
    'talon_hit': ([L('impact_punch_medium_002'), L('impact_metal_light_002', 0.5)],
                  dict(volume_db=-5.0, max_voices=3),
                  'chute acerta'),
    'feather_small': ([L('laser_small_000', 1.0, 1.4)], dict(volume_db=-9.0, max_voices=3),
                      'pena-lâmina'),
    'feather_medium': ([L('laser_small_000', 1.0, 1.2), L('laser_small_003', 0.6, 1.3, 0.0, None, 0.03)],
                       dict(volume_db=-6.0, max_voices=2),
                       'leque de 3 penas (carga 1)'),
    'feather_large': ([L('laser_small_000', 1.0, 1.1), L('laser_small_003', 0.7, 1.2, 0.0, None, 0.03),
                       L('laser_small_001', 0.6, 1.3, 0.0, None, 0.06)],
                      dict(volume_db=-4.0, max_voices=2),
                      'leque de 5 penas (carga máxima)'),

    # ---------------------------------------------------------- Forma Rinoceronte
    'punch_hit': ([L('impact_punch_heavy_001'), L('impact_plate_heavy_002', 0.45)],
                  dict(volume_db=-3.0, max_voices=3),
                  'soco acerta: baque pesado + placa'),
    'slam': ([L('low_frequency_explosion_001', 0.8), L('impact_plate_heavy_003', 0.8),
              L('explosion_crunch_000', 0.5)],
             dict(volume_db=-2.0, max_voices=1),
             'pancada no chão: estrondo + cascalho'),
    'horn_hit': ([L('impact_plate_heavy_001'), L('impact_punch_heavy_002', 0.8)],
                 dict(volume_db=-3.0, max_voices=2),
                 'investida com o chifre bate'),
    'drill_small': ([L('engine_circular_000', 0.6, 1.4, 0.0, 0.25), L('laser_small_001', 0.6, 0.7)],
                    dict(volume_db=-8.0, max_voices=3),
                    'broca'),
    'drill_medium': ([L('engine_circular_000', 0.7, 1.2, 0.0, 0.35), L('laser_small_002', 0.6, 0.6)],
                     dict(volume_db=-6.0, max_voices=2),
                     'broca maior (carga 1)'),
    'drill_large': ([L('engine_circular_001', 0.8, 1.0, 0.0, 0.45), L('laser_large_000', 0.6, 0.7)],
                    dict(volume_db=-4.0, max_voices=2),
                    'broca grande (carga máxima)'),

    # ---------------------------------------------------------- Combate e mundo
    'hit_enemy': ([L('impact_metal_001', 0.8), L('force_field_002', 0.3, 1.2, 0.0, 0.2)],
                  dict(volume_db=-7.0, max_voices=3),
                  'tiro acerta inimigo: metal + chiado de energia'),
    'shield_block': ([L('impact_plate_medium_000'), L('force_field_000', 0.4, 1.0, 0.0, 0.25)],
                     dict(volume_db=-8.0, max_voices=2),
                     'golpe no escudo: placa + campo de força'),
    'enemy_explode': ([L('explosion_crunch_002'), L('low_frequency_explosion_000', 0.4, 1.0, 0.0, 0.5)],
                      dict(volume_db=-4.0, max_voices=3),
                      'explosão de inimigo'),
    'enemy_shoot': ([L('laser_retro_003', 1.0, 0.9)], dict(volume_db=-10.0, max_voices=3),
                    'tiro de inimigo (torre)'),
    'boss_hit': ([L('impact_metal_heavy_001', 1.0, 0.8), L('impact_punch_heavy_000', 0.6)],
                 dict(volume_db=-5.0, max_voices=2),
                 'chefe levou dano'),
    'boss_explode': ([L('low_frequency_explosion_001'), L('explosion_crunch_004', 0.7, 0.8),
                      L('gen:boss_explode', 0.6)],
                     dict(volume_db=0.0, max_voices=1, pitch_jitter=0.0),
                     'explosão final do chefe'),
    'block_break': ([L('explosion_crunch_001'), L('impact_mining_002', 0.6)],
                    dict(volume_db=-4.0, max_voices=2),
                    'bloco rachado quebrando'),
    'door': ([L('door_close_000')], dict(volume_db=-7.0, max_voices=1, ignore_pause=True),
             'porta / troca de sala'),
}


def load_source(name):
    """Camada crua: arquivo da Kenney (mono 44,1 kHz) ou som sintetizado."""
    if name.startswith('gen:'):
        return gen_sfx.render(name[4:])
    path = os.path.join(SRC_DIR, name + '.wav')
    with wave.open(path, 'rb') as w:
        if w.getnchannels() != 1 or w.getframerate() != SR or w.getsampwidth() != 2:
            sys.exit('%s precisa ser WAV mono 16-bit 44,1 kHz' % path)
        data = np.frombuffer(w.readframes(w.getnframes()), dtype='<i2')
    return data.astype(float) / 32768.0


def render_layer(layer):
    x = load_source(layer['src'])
    x = x[int(layer['start'] * SR):]
    if layer['pitch'] != 1.0:
        # reamostra: mais agudo = mais curto (como acelerar uma fita)
        n = int(len(x) / layer['pitch'])
        x = np.interp(np.arange(n) * layer['pitch'], np.arange(len(x)), x)
    if layer['length']:
        x = x[:int(layer['length'] * SR)].copy()
        fade = min(int(0.03 * SR), len(x) // 3)
        x[-fade:] *= np.linspace(1.0, 0.0, fade)
    return np.concatenate([np.zeros(int(layer['delay'] * SR)), x * layer['gain']])


def render(sound_id):
    layers = [render_layer(l) for l in RECORDED[sound_id][0]]
    out = np.zeros(max(len(l) for l in layers))
    for l in layers:
        out[:len(l)] += l
    return gen_sfx.finish(out)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('ids', nargs='*', help='sons a montar (vazio = todos)')
    parser.add_argument('--preview', help='WAV com os sons em sequência')
    args = parser.parse_args()
    ids = args.ids or list(RECORDED)
    unknown = [i for i in ids if i not in RECORDED]
    if unknown:
        sys.exit('sons desconhecidos: %s' % ', '.join(unknown))
    rendered = []
    for sound_id in ids:
        samples = render(sound_id)
        gen_sfx.write_wav(os.path.join(gen_sfx.OUT_DIR, sound_id + '.wav'), samples)
        rendered.append((sound_id, samples))
        print('%-17s %5.2f s  %s' % (sound_id, len(samples) / SR, RECORDED[sound_id][2]))
    gen_sfx.write_library()
    if args.preview:
        gen_sfx.write_preview(rendered, args.preview)


if __name__ == '__main__':
    main()
