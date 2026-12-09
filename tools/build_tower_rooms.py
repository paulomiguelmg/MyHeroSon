"""Monta as salas do arranha-céu da organização do vilão (área da Girafa).

Uso: python tools/build_tower_rooms.py [--ascii]

Mesma ideia do tools/build_area_rooms.py (de onde vêm RoomDef, foot e as
funções de célula): cada sala é descrita em células de 16x16 e o script
escreve a cena .tscn inteira, com o TileMapLayer `Ground`
(tower_tileset.tres) já com as bordas certas, a parede do fundo (`BackWall`,
sem colisão, com janelas que mostram a cidade lá embaixo) e os enfeites.

Atenção: rodar de novo **substitui** as cenas room_tower_*.tscn. Para mudar
a geometria, mude aqui e rode de novo.
Com --ascii, só imprime o desenho (# aço, = viga, % vidro, ~ fundo, o janela).

Sequência (subindo): 01 térreo invadido -> 02 escritórios -> 03 poço do
elevador -> 04 andaimes (lado de fora, com vento) -> 05 escada de serviço ->
cobertura (room_boss_giraffe).
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from build_area_rooms import RoomDef, foot, cell_hash, tile_data, TS  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son')
ROOMS_DIR = 'levels/rooms'
PROPS_DIR = 'assets/sprites/props'
UP, RIGHT, DOWN, LEFT = 1, 2, 4, 8

STEEL = 'C'
METAL = 'M'
GLASS = 'G'

## Atlas do tower_tileset (ver gen_tower_sprites.py).
FILL_VARIANTS = [(0, 2), (1, 2), (2, 2), (3, 2)]
TOP_VARIANTS = [(0, 3), (1, 3), (2, 3), (3, 3)]
GIRDER_ALONE, GIRDER_LEFT, GIRDER_MID, GIRDER_RIGHT, GIRDER_LAMP = (0, 4), (1, 4), (2, 4), (3, 4), (4, 4)
GLASS_ROW = 5
BACK_ROW = 7
BACK_KINDS = ['office', 'office2', 'shaft', 'duct', 'baseboard', 'window']

## Cores: céu = cor do alto do tower_far.png (o fundo continua acima dele).
SKY = 'Color(0.07, 0.122, 0.165, 1)'
UNDER = 'Color(0.035, 0.05, 0.09, 1)'
BACKWALL_TINT = 'Color(0.85, 0.88, 1, 1)'

## Enfeites: nome -> (arquivo, âncora). Âncora 'feet' = pés no meio da
## borda de baixo; 'top' = preso pelo meio da borda de cima.
SPRITES = {
    'desk': 'tower_desk', 'plant': 'tower_plant', 'cabinet': 'tower_cabinet',
    'server': 'tower_server', 'duct': 'tower_duct', 'scaffold': 'tower_scaffold',
    'elevator_door': 'tower_elevator_door', 'stair_door': 'tower_stair_door',
    'emblem': 'tower_emblem', 'hvac': 'tower_hvac', 'railing': 'tower_railing',
    'stairs': 'tower_stairs', 'cable': 'tower_cable', 'elevator_car': 'tower_elevator_car',
    'barricade': 'barricade', 'sign_danger': 'sign_danger', 'sign_arrow': 'sign_arrow',
    'rubble': 'rubble', 'car': 'car_wreck', 'lamp_post': 'street_lamp',
}
## Quadros (hframes) de enfeites animados por troca de quadro.
FRAMES = {'server': 2}


def tex_size(name: str) -> tuple:
    path = os.path.join(ROOT, PROPS_DIR, SPRITES[name] + '.png')
    w, h = Image.open(path).size
    return (w // FRAMES.get(name, 1), h)


class TowerRoom(RoomDef):
    def __init__(self, name: str, w: int, h: int, title: str) -> None:
        super().__init__(name, w, h, title)
        self.back = {}
        self.decor_sprites = []
        self.extra = []
        self.mid_towers = False
        self.wind = []

    def glass(self, x0: int, y0: int, x1: int, y1: int) -> None:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.cells[(x, y)] = GLASS

    def backwall(self, x0: int, y0: int, x1: int, y1: int, kind: str = 'office') -> None:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if kind == '':
                    self.back.pop((x, y), None)
                else:
                    self.back[(x, y)] = kind

    def windows(self, x0: int, y0: int, w: int, h: int) -> None:
        """Janela: caixilho com o vidro transparente (vê a cidade lá fora)."""
        self.backwall(x0, y0, x0 + w - 1, y0 + h - 1, 'window')

    def deco(self, kind: str, x: float, y: float, flip: bool = False, z: int = -2,
             width: int = 0, height: int = 0, anchor: str = 'feet') -> None:
        """Enfeite. `anchor`: 'feet' (meio da borda de baixo), 'top' (meio da
        borda de cima), 'left_feet'/'left_top' (canto esquerdo: para faixas
        que repetem, como duto e guarda-corpo)."""
        self.decor_sprites.append((kind, x, y, flip, z, width, height, anchor))

    def smooth_plate(self, name: str, cx: int, cy: int, w: int, h: int) -> None:
        """Chapa lisa (SmoothWall): ninguém desliza nem dá wall-jump nela, só
        a escalada (tag `wall_climb`, Forma Tigre) sobe. Caminho opcional."""
        self.clear(cx, cy, cx + w - 1, cy + h - 1)
        self.add(f'[node name="{name}" parent="." instance=ExtResource("smooth")]\n'
                 f'position = Vector2({cx * TS}, {cy * TS})\n'
                 f'wall_size = Vector2({w * TS}, {h * TS})')

    def wind_zone(self, rect: tuple, force: float) -> None:
        self.wind.append((rect, force))


# ---------------------------------------------------------------------------
# Tiles
# ---------------------------------------------------------------------------
def mask_of(room: TowerRoom, x: int, y: int, kind: str) -> int:
    m = 0
    for bit, (dx, dy) in ((UP, (0, -1)), (RIGHT, (1, 0)), (DOWN, (0, 1)), (LEFT, (-1, 0))):
        if room.cells.get((x + dx, y + dy)) == kind:
            m |= bit
    return m


def steel_atlas(room: TowerRoom, x: int, y: int) -> tuple:
    m = mask_of(room, x, y, STEEL)
    if m == 15:
        # emenda, parafusos e conduíte de vez em quando (a grade de
        # ventilação fica só para pintar no editor: repetida, vira ruído)
        r = cell_hash(x, y)
        if r < 0.09:
            return FILL_VARIANTS[(0, 1, 3)[int(r / 0.03)]]
    if m == 14:
        r = cell_hash(x, y, 1)
        if r < 0.24:
            return TOP_VARIANTS[int(r / 0.06)]
    return (m % 8, m // 8)


def girder_atlas(room: TowerRoom, x: int, y: int) -> tuple:
    left = room.cells.get((x - 1, y)) == METAL
    right = room.cells.get((x + 1, y)) == METAL
    if left and right:
        return GIRDER_LAMP if cell_hash(x, y, 2) < 0.17 else GIRDER_MID
    if right:
        return GIRDER_LEFT
    if left:
        return GIRDER_RIGHT
    return GIRDER_ALONE


def glass_atlas(room: TowerRoom, x: int, y: int) -> tuple:
    m = mask_of(room, x, y, GLASS)
    return (m % 8, GLASS_ROW + m // 8)


# ---------------------------------------------------------------------------
# Cena
# ---------------------------------------------------------------------------
EXT = [
    ('Script', 'res://levels/room.gd', 'room'),
    ('PackedScene', 'res://entities/player/player.tscn', 'player'),
    ('PackedScene', 'res://ui/hud/hud.tscn', 'hud'),
    ('TileSet', 'res://assets/tilesets/tower_tileset.tres', 'tileset'),
    ('Script', 'res://levels/room_entry.gd', 'entry'),
    ('PackedScene', 'res://levels/props/scene_door.tscn', 'door'),
    ('PackedScene', 'res://levels/props/checkpoint.tscn', 'checkpoint'),
    ('PackedScene', 'res://entities/enemies/soldier_walker/soldier_walker.tscn', 'walker'),
    ('PackedScene', 'res://entities/enemies/turret/turret.tscn', 'turret'),
    ('PackedScene', 'res://levels/props/street_lamp.tscn', 'lamp'),
    ('PackedScene', 'res://levels/props/wind_zone.tscn', 'wind'),
    ('PackedScene', 'res://levels/props/smooth_wall.tscn', 'smooth'),
    ('PackedScene', 'res://levels/props/health_capsule.tscn', 'capsule'),
    ('Texture2D', 'res://assets/backgrounds/tower_far.png', 'bg_far'),
    ('Texture2D', 'res://assets/backgrounds/tower_mid.png', 'bg_mid'),
] + [('Texture2D', f'res://{PROPS_DIR}/{tex}.png', tex) for tex in sorted(set(SPRITES.values()))]


def write_room(room: TowerRoom) -> None:
    room.border()
    ground = {}
    for (x, y), kind in room.cells.items():
        if kind == STEEL:
            ground[(x, y)] = steel_atlas(room, x, y)
        elif kind == METAL:
            ground[(x, y)] = girder_atlas(room, x, y)
        else:
            ground[(x, y)] = glass_atlas(room, x, y)
    back = {}
    for (x, y), kind in room.back.items():
        if room.cells.get((x, y)) in (STEEL, GLASS):
            continue
        if kind == 'office' and y % 6 == 5:
            kind = 'baseboard'
        back[(x, y)] = (BACK_KINDS.index(kind), BACK_ROW)

    for (rect, force) in room.wind:
        room.add(f'[node name="Wind{len(room.extra) + 1}" parent="." instance=ExtResource("wind")]\n'
                 f'position = Vector2({rect[0]}, {rect[1]})\n'
                 f'size = Vector2({rect[2]}, {rect[3]})\n'
                 f'force = {force}')
        room.extra.append(rect)

    used = {'room', 'player', 'hud', 'tileset', 'entry', 'door', 'bg_far'}
    body = '\n'.join(room.nodes)
    for _t, _p, rid in EXT:
        if f'ExtResource("{rid}")' in body:
            used.add(rid)
    if room.mid_towers:
        used.add('bg_mid')
    for d in room.decor_sprites:
        used.add(SPRITES[d[0]])
    if any(d[0] == 'lamp' for d in room.decor):
        used.add('lamp')

    W = room.w * TS
    H = room.h * TS
    out = ['[gd_scene format=3]', '']
    for t, p, rid in EXT:
        if rid in used:
            out.append(f'[ext_resource type="{t}" path="{p}" id="{rid}"]')
    out.append('')
    root = ''.join(part.capitalize() for part in room.name.split('_'))
    out += [f'[node name="{root}" type="Node2D"]',
            'script = ExtResource("room")',
            f'camera_limits = Rect2i(0, 0, {W}, {H})', '']
    margin = 720
    out += ['[node name="Background" type="ColorRect" parent="."]', 'z_index = -10',
            f'offset_left = {-margin}.0', f'offset_top = {-margin}.0',
            f'offset_right = {W + margin}.0', f'offset_bottom = {H + margin}.0',
            'mouse_filter = 2', f'color = {SKY}', '']
    # Cidade lá embaixo: quase parada na tela (o prédio é muito alto).
    out += ['[node name="FarCity" type="Parallax2D" parent="."]', 'z_index = -9',
            'scroll_scale = Vector2(0.1, 0)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
            '[node name="Sprite2D" type="Sprite2D" parent="FarCity"]',
            f'position = Vector2(0, {room.street_y})', 'texture = ExtResource("bg_far")', 'centered = false', '',
            '[node name="Below" type="ColorRect" parent="FarCity"]',
            f'offset_top = {room.street_y + 306}.0', 'offset_right = 1920.0',
            f'offset_bottom = {room.street_y + 306 + 1200}.0', 'mouse_filter = 2', f'color = {UNDER}', '']
    if room.mid_towers:
        out += ['[node name="MidTowers" type="Parallax2D" parent="."]', 'z_index = -8',
                'scroll_scale = Vector2(0.3, 0)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
                '[node name="Sprite2D" type="Sprite2D" parent="MidTowers"]',
                f'position = Vector2(0, {room.street_y + 120})', 'texture = ExtResource("bg_mid")',
                'centered = false', '',
                '[node name="Below" type="ColorRect" parent="MidTowers"]',
                f'offset_top = {room.street_y + 120 + 255}.0', 'offset_right = 1920.0',
                f'offset_bottom = {room.street_y + 120 + 255 + 1200}.0', 'mouse_filter = 2',
                'color = Color(0.067, 0.086, 0.137, 1)', '']
    if back:
        out += ['[node name="BackWall" type="TileMapLayer" parent="."]', 'z_index = -5',
                f'modulate = {BACKWALL_TINT}', f'tile_map_data = PackedByteArray("{tile_data(back)}")',
                'tile_set = ExtResource("tileset")', 'collision_enabled = false', '']
    out += ['[node name="Decor" type="Node2D" parent="."]', '']
    counts = {}
    for kind, x, y, flip, z, width, height, anchor in room.decor_sprites:
        counts[kind] = counts.get(kind, 0) + 1
        name = ''.join(p.capitalize() for p in kind.split('_')) + str(counts[kind])
        tw, th = tex_size(kind)
        w = width or tw
        h = height or th
        ox = 0 if anchor.startswith('left') else -(w // 2)
        off = (ox, 0) if anchor.endswith('top') else (ox, -h)
        out += [f'[node name="{name}" type="Sprite2D" parent="Decor"]', f'z_index = {z}',
                f'position = Vector2({x}, {y})', f'texture = ExtResource("{SPRITES[kind]}")',
                'centered = false', f'offset = Vector2({off[0]}, {off[1]})']
        if kind in FRAMES:
            out.append(f'hframes = {FRAMES[kind]}')
            out.append(f'frame = {counts[kind] % FRAMES[kind]}')
        if flip:
            out.append('flip_h = true')
        if width or height:
            out += ['texture_repeat = 2', 'region_enabled = true',
                    f'region_rect = Rect2(0, 0, {w}, {h})']
        out.append('')
    for kind, x, y, _o in room.decor:
        counts[kind] = counts.get(kind, 0) + 1
        out += [f'[node name="Lamp{counts[kind]}" parent="Decor" instance=ExtResource("lamp")]',
                f'position = Vector2({x}, {y})', '']
    out += ['[node name="Ground" type="TileMapLayer" parent="."]',
            f'tile_map_data = PackedByteArray("{tile_data(ground)}")',
            'tile_set = ExtResource("tileset")', '']
    out += ['[node name="Player" parent="." instance=ExtResource("player")]',
            f'position = Vector2({room.start[0]}, {room.start[1]})', '']
    for node in room.nodes:
        out += [node, '']
    out += ['[node name="Hud" parent="." instance=ExtResource("hud")]', '']
    path = os.path.join(ROOT, ROOMS_DIR, room.name + '.tscn')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(out))


def ascii_map(room: TowerRoom) -> str:
    rows = []
    sym = {STEEL: '#', METAL: '=', GLASS: '%'}
    for y in range(room.h):
        line = ''
        for x in range(room.w):
            kind = room.cells.get((x, y))
            b = room.back.get((x, y))
            line += sym.get(kind, 'o' if b == 'window' else '~' if b else '.')
        rows.append(f'{y:3d} {line}')
    return f'{room.name} ({room.w}x{room.h}) - {room.title}\n' + '\n'.join(rows)


def office_floor(r: TowerRoom, x0: int, x1: int, floor_row: int, seed: int) -> None:
    """Enfeites de um andar de escritório: mesas, vasos, arquivos."""
    for i, x in enumerate(range(x0, x1 + 1, 7)):
        h = cell_hash(x, floor_row, seed)
        px, py = x * TS + 8, floor_row * TS
        if h < 0.45:
            r.deco('desk', px, py, flip=(i % 2 == 1))
        elif h < 0.65:
            r.deco('plant', px, py)
        elif h < 0.85:
            r.deco('cabinet', px, py)


def mirror_x(room_w: int, x: float) -> float:
    return room_w * TS - x


# ---------------------------------------------------------------------------
# Salas
# ---------------------------------------------------------------------------
def tower_01() -> TowerRoom:
    """Térreo invadido: praça na frente do prédio (vem da arena do Tigre),
    saguão alto com recepção e uma torre em cima do balcão, garagem de teto
    baixo com soldados e, no fim, a doca de carga (um degrau de 64 px) e a
    saída pela borda direita para os escritórios."""
    r = TowerRoom('room_tower_01', 90, 23, 'Térreo invadido')
    r.street_y = 30
    r.mid_towers = True
    r.fill(0, 20, 89, 22)                 # chão
    r.fill(10, 18, 11, 19)                # canteiro da praça
    r.glass(18, 0, 19, 13)                # fachada de vidro (entrada embaixo)
    r.fill(20, 0, 89, 1)                  # teto
    r.backwall(20, 2, 50, 19, 'office')   # saguão
    for x0 in (23, 31, 39):
        r.windows(x0, 3, 5, 6)
    r.fill(34, 18, 37, 19)                # balcão da recepção
    r.girder(43, 47, 16)                  # mezanino (enfeite e esconderijo)
    r.fill(51, 2, 52, 13)                 # parede entre saguão e garagem
    r.fill(53, 2, 75, 11)                 # teto baixo da garagem
    r.fill(76, 2, 89, 7)                  # teto mais alto sobre a doca
    r.backwall(53, 12, 89, 19, 'shaft')
    r.backwall(76, 8, 89, 11, 'shaft')
    r.fill(78, 16, 89, 19)                # doca de carga
    r.start = foot(4, 20)
    r.entry('EntryFromTiger', 'from_tiger', foot(5, 20))
    r.entry('EntryFromTower02', 'from_tower_02', foot(86, 16), facing=-1, air=True)
    r.door('DoorToTiger', foot(1, 20), 'room_boss_tiger', 'from_giraffe')
    r.edge_door('ExitRight', 'right', 8, 15, 'room_tower_02', 'from_tower_01')
    r.turret('Turret1', foot(36, 18))
    r.soldier('SoldierWalker1', foot(28, 20))
    r.soldier('SoldierWalker2', foot(62, 20))
    r.soldier('SoldierWalker3', foot(72, 20), 1)
    r.soldier('SoldierWalker4', foot(85, 16))
    r.lamp(8 * TS, 20 * TS)
    r.lamp(15 * TS, 20 * TS)
    r.deco('sign_arrow', 3 * TS, 20 * TS)
    r.deco('emblem', 35 * TS + 8, 11 * TS, z=-4)
    r.deco('plant', 22 * TS, 20 * TS)
    r.deco('plant', 49 * TS, 20 * TS)
    r.deco('barricade', 25 * TS, 20 * TS)
    r.deco('rubble', 41 * TS, 20 * TS)
    r.deco('car', 58 * TS, 20 * TS, z=-3)
    r.deco('car', 68 * TS, 20 * TS, flip=True, z=-3)
    r.deco('sign_danger', 55 * TS, 20 * TS)
    r.deco('duct', 53 * TS, 12 * TS, width=23 * TS, height=16, anchor='left_top', z=-4)
    r.deco('server', 80 * TS, 16 * TS)
    r.deco('server', 82 * TS, 16 * TS)
    r.deco('barricade', 77 * TS, 20 * TS, flip=True)
    return r


def office_zigzag(r: TowerRoom, mirror: bool) -> callable:
    """Quatro andares ligados por vigas nos vãos, alternando os lados (mesmo
    desenho da room_city_06, que o robô do teste já sobe). Devolve a função
    que converte a coluna (espelhada ou não)."""
    W = r.w

    def cx(x: int) -> int:
        return W - 1 - x if mirror else x

    def span(x0: int, x1: int) -> tuple:
        a, b = cx(x0), cx(x1)
        return (min(a, b), max(a, b))

    r.fill(0, 0, W - 1, 1)               # teto
    r.fill(0, 35, W - 1, 39)             # térreo
    a, b = span(2, 38)
    r.fill(a, 27, b, 28)                 # 2º andar
    a, b = span(41, 42)
    r.girder(a, b, 31)
    a, b = span(9, 45)
    r.fill(a, 19, b, 20)                 # 3º andar
    a, b = span(5, 6)
    r.girder(a, b, 23)
    a, b = span(2, 38)
    r.fill(a, 11, b, 12)                 # 4º andar (topo)
    a, b = span(41, 42)
    r.girder(a, b, 15)
    return cx


def tower_02() -> TowerRoom:
    """Escritórios: quatro andares de escritório ligados por vigas nos vãos,
    subindo em zigue-zague (espelho da room_city_06). Entra-se embaixo à
    direita (vindo do térreo); no último andar, a porta do elevador de
    serviço leva ao poço."""
    r = TowerRoom('room_tower_02', 48, 40, 'Escritórios')
    r.outdoor = False
    r.street_y = 30
    cx = office_zigzag(r, True)
    r.fill(0, 2, 1, 34)                  # parede esquerda
    r.fill(46, 2, 47, 28)                # parede direita (abre embaixo: saída)
    r.backwall(2, 2, 45, 34, 'office')
    for x0, y0 in ((6, 4), (18, 4), (30, 4), (10, 13), (22, 13), (34, 13), (6, 21), (18, 21),
                   (30, 21), (12, 29), (24, 29), (36, 29)):
        r.windows(x0, y0, 4, 3)
    r.start = foot(cx(5), 35)
    r.entry('EntryFromTower01', 'from_tower_01', foot(cx(5), 35), facing=-1, air=True)
    r.entry('EntryFromTower03', 'from_tower_03', foot(cx(8), 11), facing=-1)
    r.edge_door('ExitBottom', 'right', 29, 34, 'room_tower_01', 'from_tower_02')
    r.door('DoorToTower03', foot(cx(3), 11), 'room_tower_03', 'from_tower_02')
    r.deco('elevator_door', cx(3) * TS + 8, 11 * TS, z=-3)
    r.soldier('SoldierWalker1', foot(cx(24), 35), 1)
    r.turret('Turret1', foot(cx(10), 27))
    r.soldier('SoldierWalker2', foot(cx(26), 27), -1)
    r.turret('Turret2', foot(cx(38), 19))
    r.soldier('SoldierWalker3', foot(cx(18), 19), 1)
    office_floor(r, 6, 34, 35, 1)
    office_floor(r, 14, 40, 27, 2)
    office_floor(r, 4, 34, 19, 3)
    office_floor(r, 18, 40, 11, 4)
    r.deco('emblem', cx(22) * TS, 7 * TS, z=-4)
    r.deco('server', cx(31) * TS, 11 * TS)
    r.deco('server', cx(32) * TS + 8, 11 * TS)
    r.deco('duct', 2 * TS, 2 * TS, width=44 * TS, height=16, anchor='left_top', z=-4)
    return r


def tower_03() -> TowerRoom:
    """Poço do elevador: chega-se embaixo (porta do elevador dos escritórios,
    farol `shaft`); o poço é a fresta entre a parede da esquerda e o pilar do
    elevador, subida só com wall-jump (640 px). No alto, a casa de máquinas e
    uma passarela levam à saída da direita, para o lado de fora (andaimes)."""
    r = TowerRoom('room_tower_03', 40, 64, 'Poço do elevador')
    r.outdoor = False
    r.street_y = 30
    r.fill(0, 0, 39, 1)                  # teto
    r.fill(0, 2, 1, 59)                  # parede esquerda (do poço)
    r.fill(0, 60, 39, 63)                # fundo do poço / casa de máquinas
    r.fill(38, 2, 39, 3)                 # parede direita acima da saída
    r.fill(38, 10, 39, 59)               # parede direita
    r.fill(7, 14, 9, 53)                 # pilar do elevador (o poço é cols 2-6)
    r.fill(10, 14, 20, 15)               # patamar no alto do pilar
    r.girder(23, 26, 10)                 # degrau para a passarela
    r.fill(28, 10, 37, 11)               # passarela da saída
    # do lado direito do pilar: o núcleo do prédio (andares vistos por dentro)
    r.fill(14, 24, 37, 25)
    r.fill(14, 38, 37, 39)
    r.backwall(2, 2, 6, 59, 'shaft')
    r.backwall(10, 2, 37, 59, 'office2')
    for x0, y0 in ((14, 4), (28, 14), (18, 28), (26, 42), (12, 50)):
        r.windows(x0, y0, 5, 4)
    r.backwall(7, 2, 9, 59, 'shaft')
    r.backwall(10, 16, 13, 47, 'duct')
    r.start = foot(34, 60)
    r.entry('EntryFromTower02', 'from_tower_02', foot(34, 60), facing=-1)
    r.entry('EntryFromTower04', 'from_tower_04', foot(35, 10), facing=-1, air=True)
    r.door('DoorToTower02', foot(37, 60), 'room_tower_02', 'from_tower_03')
    r.edge_door('ExitTop', 'right', 4, 9, 'room_tower_04', 'from_tower_03')
    r.checkpoint('Checkpoint', foot(26, 60), 'shaft', facing=-1)
    r.soldier('SoldierWalker1', foot(18, 60))
    r.turret('Turret1', foot(30, 10))
    r.soldier('SoldierWalker2', foot(17, 14), 1)
    r.deco('elevator_door', 37 * TS + 8, 60 * TS, z=-3)
    r.deco('sign_danger', 12 * TS, 60 * TS)
    r.deco('cable', 4 * TS + 8, 2 * TS, anchor='top', z=-4, height=50 * TS, width=4)
    r.deco('elevator_car', 4 * TS + 8, 2 * TS + 8, anchor='top', z=-3)
    r.deco('server', 22 * TS, 60 * TS)
    r.deco('server', 24 * TS, 60 * TS)
    r.deco('cabinet', 32 * TS, 24 * TS)
    r.deco('desk', 24 * TS, 24 * TS)
    r.deco('plant', 30 * TS, 38 * TS)
    r.deco('desk', 20 * TS, 38 * TS, flip=True)
    r.deco('sign_arrow', 33 * TS, 10 * TS)
    return r


def tower_04() -> TowerRoom:
    """Andaimes: lado de fora do prédio, no meio da fachada de vidro. Uma
    escada de andaimes sobe na diagonal para a direita (nada em cima de onde
    se pula); rajadas de vento empurram para a esquerda. No alto, a janela
    de serviço (porta) leva à escada de serviço."""
    r = TowerRoom('room_tower_04', 72, 46, 'Andaimes')
    r.street_y = 30
    r.mid_towers = True
    r.glass(0, 0, 5, 36)                 # fachada (sala do poço atrás)
    r.fill(0, 43, 71, 45)                # laje do recuo do prédio
    r.glass(66, 0, 71, 42)               # fachada do outro bloco do prédio
    # escada de andaimes: cada plataforma 64 px acima e à direita da outra
    steps = [(10, 14, 39), (17, 21, 35), (24, 28, 31), (31, 35, 27), (38, 42, 23),
             (45, 49, 19), (52, 56, 15), (59, 65, 11)]
    for x0, x1, row in steps:
        r.girder(x0, x1, row)
        # postes do andaime até a laje (enfeite atrás)
        r.deco('scaffold', (x0 + x1 + 1) * TS // 2, (row + 1) * TS, anchor='top', z=-3,
               width=32, height=(43 - row - 1) * TS)
    r.start = foot(4, 43)
    r.entry('EntryFromTower03', 'from_tower_03', foot(4, 43), air=True)
    r.entry('EntryFromTower05', 'from_tower_05', foot(61, 11), facing=-1)
    r.edge_door('ExitLeft', 'left', 37, 42, 'room_tower_03', 'from_tower_04')
    r.door('DoorToTower05', foot(64, 11), 'room_tower_05', 'from_tower_04')
    r.deco('stair_door', 64 * TS + 8, 11 * TS, z=-3)
    r.soldier('SoldierWalker1', foot(30, 43), 1)
    r.soldier('SoldierWalker2', foot(52, 43))
    r.turret('Turret1', foot(47, 19))
    r.turret('Turret2', foot(62, 43))
    r.deco('railing', 6 * TS, 43 * TS, width=60 * TS, height=16, z=-2, anchor='left_feet')
    r.deco('hvac', 20 * TS, 43 * TS)
    r.deco('hvac', 40 * TS, 43 * TS, flip=True)
    r.deco('sign_danger', 8 * TS, 43 * TS)
    # Opcional: chapa lisa presa à fachada, com a ponta de baixo fora do
    # alcance do chão; só a escalada da Forma Tigre sobe (pulando e cravando
    # as garras). Em cima, uma cápsula de energia.
    r.smooth_plate('SmoothPlate', 6, 21, 2, 16)
    r.capsule('HealthCapsule', (7 * TS, 21 * TS - 20), 'capsule_tower_ledge')
    r.wind_zone((8 * TS, 0, 58 * TS, 43 * TS), -60.0)
    return r


def tower_05() -> TowerRoom:
    """Escada de serviço: a escada de incêndio do prédio, quatro patamares
    ligados por vigas (desenho da room_city_06), com os lances da escada
    desenhados no fundo. No alto, o farol `roof` e a porta da cobertura."""
    r = TowerRoom('room_tower_05', 48, 40, 'Escada de serviço')
    r.outdoor = False
    r.street_y = 30
    cx = office_zigzag(r, False)
    r.fill(0, 2, 1, 34)
    r.fill(46, 2, 47, 34)
    r.backwall(2, 2, 45, 34, 'shaft')
    for x0, y0 in ((12, 4), (28, 13), (14, 21), (30, 29)):
        r.windows(x0, y0, 3, 3)
    r.start = foot(5, 35)
    r.entry('EntryFromTower04', 'from_tower_04', foot(5, 35))
    r.entry('EntryFromGiraffe', 'from_giraffe', foot(8, 11))
    r.door('DoorToTower04', foot(2, 35), 'room_tower_04', 'from_tower_05')
    r.door('DoorToRoof', foot(3, 11), 'room_boss_giraffe', 'start')
    r.deco('stair_door', 2 * TS + 8, 35 * TS, z=-3)
    r.deco('stair_door', 3 * TS + 8, 11 * TS, z=-3)
    r.checkpoint('Checkpoint', foot(22, 11), 'roof', facing=-1)
    r.soldier('SoldierWalker1', foot(24, 35))
    r.turret('Turret1', foot(10, 27))
    r.soldier('SoldierWalker2', foot(26, 27), 1)
    r.turret('Turret2', foot(38, 19))
    r.soldier('SoldierWalker3', foot(18, 19))
    # lances da escada (enfeite no fundo, entre os patamares)
    for x, row, flip in ((30, 35, False), (14, 27, True), (30, 19, False)):
        r.deco('stairs', x * TS, row * TS, flip=flip, z=-4)
    r.deco('sign_arrow', 6 * TS, 11 * TS)
    r.deco('sign_danger', 37 * TS, 27 * TS)
    return r


# ---------------------------------------------------------------------------
# Arena da Girafa: a cobertura do prédio
# ---------------------------------------------------------------------------
## A geometria da luta NÃO muda (o código e os testes da Girafa dependem
## dela): o `Layout` (greybox invisível) e os `Steps` continuam com os mesmos
## blocos; só o visual é novo. Os tiles do visual ficam 8 px abaixo da grade
## (`RoofTiles` em y = 8) para o chão (y = 248) cair numa linha de tiles.
ARENA_PATH = 'levels/rooms/room_boss_giraffe.tscn'
ARENA_STEPS = [(200, 192, 72), (340, 140, 88), (496, 192, 72)]
ARENA_FLOOR_Y = 248
ARENA_PERCH_Y = 120


def arena_tiles() -> tuple:
    """Tiles do visual da cobertura: chão com as faixas do heliponto e as
    duas colunas das bordas; e a parede do fundo das casas de máquinas."""
    r = TowerRoom('arena', 48, 18, 'Cobertura')
    r.fill(-1, 15, 48, 17)
    r.fill(-1, -7, 0, 14)
    r.fill(47, -7, 48, 14)
    cells = {}
    for (x, y), _k in r.cells.items():
        a = steel_atlas(r, x, y)
        if y == 15 and 1 <= x <= 46:
            if x in (16, 31):
                a = TOP_VARIANTS[1]
            elif 17 <= x <= 30:
                a = TOP_VARIANTS[0]
        cells[(x, y)] = a
    back = {}
    for y in range(9, 15):
        for x in list(range(1, 4)) + list(range(44, 47)):
            back[(x, y)] = (BACK_KINDS.index('shaft'), BACK_ROW)
    return tile_data(cells), tile_data(back)


def write_arena() -> None:
    ground, back = arena_tiles()
    sprites = [
        # (nome, textura, x, y dos pés, z, extra)
        ('Helicopter', 'tower_helicopter', 384, ARENA_FLOOR_Y, -4, ''),
        ('WaterTank', 'tower_water_tank', 72, ARENA_FLOOR_Y, -3, ''),
        ('Antenna', 'tower_antenna', 696, ARENA_FLOOR_Y, -3, ''),
        ('Hvac1', 'tower_hvac', 160, ARENA_FLOOR_Y, -4, ''),
        ('Hvac2', 'tower_hvac', 610, ARENA_FLOOR_Y, -4, 'flip_h = true'),
        ('Windsock', 'tower_windsock', 300, ARENA_FLOOR_Y, -4, 'hframes = 2'),
        ('StairDoor', 'tower_stair_door', 32, ARENA_FLOOR_Y, -3, ''),
        ('StairDoorBat', 'tower_stair_door', 736, ARENA_FLOOR_Y, -3, 'flip_h = true'),
    ]
    sizes = {}
    for _n, tex, *_r in sprites:
        sizes[tex] = Image.open(os.path.join(ROOT, PROPS_DIR, tex + '.png')).size
    texs = sorted({s[1] for s in sprites} | {'tower_railing', 'tower_catwalk', 'tower_scaffold',
                                            'tower_helipad_lights'})
    ext = [
        ('Script', 'res://levels/boss_arena.gd', '1_arena'),
        ('Script', 'res://levels/greybox_layout.gd', '2_layout'),
        ('PackedScene', 'res://entities/player/player.tscn', '3_player'),
        ('PackedScene', 'res://entities/bosses/giraffe/boss_giraffe.tscn', '4_boss'),
        ('PackedScene', 'res://ui/hud/hud.tscn', '5_hud'),
        ('Texture2D', 'res://assets/backgrounds/tower_far.png', '6_bg_far'),
        ('Texture2D', 'res://assets/backgrounds/tower_mid.png', '7_bg_mid'),
        ('PackedScene', 'res://levels/props/scene_door.tscn', '8_door'),
        ('TileSet', 'res://assets/tilesets/tower_tileset.tres', '9_tileset'),
        ('Script', 'res://levels/room_entry.gd', '40_entry'),
    ] + [('Texture2D', f'res://{PROPS_DIR}/{t}.png', t) for t in texs]
    out = ['[gd_scene format=3]', '']
    out += [f'[ext_resource type="{t}" path="{p}" id="{i}"]' for t, p, i in ext]
    out += ['', '[sub_resource type="CanvasItemMaterial" id="Add"]', 'blend_mode = 1', '']
    out += [
        '[node name="RoomBossGiraffe" type="Node2D" node_paths=PackedStringArray("player", "boss", '
        '"exit_hint", "exit_door", "doors_after_victory")]',
        'script = ExtResource("1_arena")', 'player = NodePath("Player")', 'boss = NodePath("BossGiraffe")',
        'exit_hint = NodePath("ExitHint")', 'exit_door = NodePath("DoorToBat")',
        'doors_after_victory = [NodePath("DoorToTower")]',
        'fight_camera_limits = Rect2i(0, -90, 768, 360)', 'open_camera_limits = Rect2i(0, -90, 768, 360)', '',
        '[node name="Background" type="ColorRect" parent="."]', 'z_index = -10',
        'offset_left = -400.0', 'offset_top = -400.0', 'offset_right = 1400.0', 'offset_bottom = 600.0',
        'mouse_filter = 2', f'color = {SKY}', '',
        '[node name="FarCity" type="Parallax2D" parent="."]', 'z_index = -9',
        'scroll_scale = Vector2(0.1, 0)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
        '[node name="Sprite2D" type="Sprite2D" parent="FarCity"]', 'position = Vector2(0, 20)',
        'texture = ExtResource("6_bg_far")', 'centered = false', '',
        '[node name="Below" type="ColorRect" parent="FarCity"]', 'offset_top = 326.0',
        'offset_right = 1920.0', 'offset_bottom = 1000.0', 'mouse_filter = 2', f'color = {UNDER}', '',
        '[node name="MidTowers" type="Parallax2D" parent="."]', 'z_index = -8',
        'scroll_scale = Vector2(0.3, 0)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
        '[node name="Sprite2D" type="Sprite2D" parent="MidTowers"]', 'position = Vector2(0, 170)',
        'texture = ExtResource("7_bg_mid")', 'centered = false', '',
        '[node name="BackWall" type="TileMapLayer" parent="."]', 'z_index = -5', 'position = Vector2(0, 8)',
        f'modulate = {BACKWALL_TINT}', f'tile_map_data = PackedByteArray("{back}")',
        'tile_set = ExtResource("9_tileset")', 'collision_enabled = false', '',
        '[node name="Decor" type="Node2D" parent="."]', '',
        '[node name="Railing" type="Sprite2D" parent="Decor"]', 'z_index = -4',
        f'position = Vector2(16, {ARENA_FLOOR_Y - 16})', 'texture = ExtResource("tower_railing")',
        'centered = false', 'texture_repeat = 2', 'region_enabled = true', 'region_rect = Rect2(0, 0, 736, 16)', '',
    ]
    for name, tex, x, y, z, extra in sprites:
        w, h = sizes[tex]
        if 'hframes' in extra:
            w //= 2
        out += [f'[node name="{name}" type="Sprite2D" parent="Decor"]', f'z_index = {z}',
                f'position = Vector2({x}, {y})', f'texture = ExtResource("{tex}")', 'centered = false',
                f'offset = Vector2({-(w // 2)}, {-h})']
        if extra:
            out.append(extra)
        out.append('')
    for i, (x, y, w) in enumerate(ARENA_STEPS):
        out += [f'[node name="Catwalk{i + 1}" type="Sprite2D" parent="Decor"]', 'z_index = -1',
                f'position = Vector2({x}, {y})', 'texture = ExtResource("tower_catwalk")', 'centered = false',
                'texture_repeat = 2', 'region_enabled = true', f'region_rect = Rect2(0, 0, {w}, 8)', '']
        for j, px in enumerate((x + 8, x + w - 8)):
            out += [f'[node name="Strut{i + 1}{j + 1}" type="Sprite2D" parent="Decor"]', 'z_index = -4',
                    f'position = Vector2({px - 2}, {y + 8})', 'texture = ExtResource("tower_scaffold")',
                    'centered = false', 'texture_repeat = 2', 'region_enabled = true',
                    f'region_rect = Rect2(0, 0, 4, {ARENA_FLOOR_Y - y - 8})', '']
    out += ['[node name="HelipadLights" type="Sprite2D" parent="Decor"]', 'z_index = 1',
            'material = SubResource("Add")', f'position = Vector2(256, {ARENA_FLOOR_Y - 2})',
            'texture = ExtResource("tower_helipad_lights")', 'centered = false', 'texture_repeat = 2',
            'region_enabled = true', 'region_rect = Rect2(0, 0, 256, 4)', '']
    out += ['[node name="RoofTiles" type="TileMapLayer" parent="."]', 'z_index = -1', 'position = Vector2(0, 8)',
            f'tile_map_data = PackedByteArray("{ground}")', 'tile_set = ExtResource("9_tileset")',
            'collision_enabled = false', '']
    out += [
        '[node name="Layout" type="StaticBody2D" parent="."]', 'script = ExtResource("2_layout")',
        'block_color = Color(0, 0, 0, 0)', 'outline_color = Color(0, 0, 0, 0)',
        'blocks = Array[Rect2]([Rect2(0, 248, 768, 22), Rect2(0, -90, 16, 338), Rect2(752, -90, 16, 338), '
        'Rect2(16, -90, 736, 16), Rect2(16, 120, 112, 10), Rect2(640, 120, 112, 10)])', '',
        '[node name="Steps" type="StaticBody2D" parent="."]', 'z_index = -1', 'collision_layer = 256',
        'collision_mask = 0', 'script = ExtResource("2_layout")',
        'blocks = Array[Rect2]([' + ', '.join(f'Rect2({x}, {y}, {w}, 6)' for x, y, w in ARENA_STEPS) + '])',
        'one_way = true', 'block_color = Color(0, 0, 0, 0)', 'outline_color = Color(0, 0, 0, 0)', '',
        '[node name="ExitHint" type="Label" parent="."]', 'offset_left = 184.0', 'offset_top = 60.0',
        'offset_right = 584.0', 'offset_bottom = 90.0', 'theme_override_font_sizes/font_size = 8',
        'text = "GIRAFA DERROTADA! Forma Girafa liberada (C/Q)\nsegure tiro: mira (cima/baixo) | '
        'segure L/G: periscópio\npróxima sala: chefe MORCEGO ->"', 'horizontal_alignment = 1', '',
        '[node name="DoorToBat" parent="." instance=ExtResource("8_door")]', 'position = Vector2(736, 248)',
        'target_scene = "res://levels/rooms/room_boss_bat.tscn"', 'target_entry = &"start"', '',
        '[node name="Player" parent="." instance=ExtResource("3_player")]', 'position = Vector2(300, 248)',
        'require_form_unlocks = true', '',
        '[node name="BossGiraffe" parent="." instance=ExtResource("4_boss")]', 'position = Vector2(560, 100)',
        f'perch_points = Array[Vector2]([Vector2(72, {ARENA_PERCH_Y}), Vector2(696, {ARENA_PERCH_Y})])', '',
        '[node name="EntryStart" type="Marker2D" parent="."]', 'position = Vector2(300, 248)',
        'script = ExtResource("40_entry")', 'entry_id = &"start"', 'is_checkpoint = true', '',
        '[node name="EntryFromBat" type="Marker2D" parent="."]', 'position = Vector2(700, 248)',
        'script = ExtResource("40_entry")', 'entry_id = &"from_bat"', 'facing = -1', '',
        '[node name="DoorToTower" parent="." instance=ExtResource("8_door")]', 'position = Vector2(28, 248)',
        'target_scene = "res://levels/rooms/room_tower_05.tscn"', 'target_entry = &"from_giraffe"', '',
        '[node name="Hud" parent="." instance=ExtResource("5_hud")]', '',
    ]
    with open(os.path.join(ROOT, ARENA_PATH), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(out))


ROOMS = [tower_01, tower_02, tower_03, tower_04, tower_05]


if __name__ == '__main__':
    only_ascii = '--ascii' in sys.argv
    for build in ROOMS:
        room = build()
        if only_ascii:
            print(ascii_map(room))
            print()
        else:
            write_room(room)
            print(f'{room.name}.tscn escrita')
    if not only_ascii:
        write_arena()
        print('room_boss_giraffe.tscn escrita (só o visual; a geometria da luta é a mesma)')
