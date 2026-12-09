"""Monta as salas da base aérea do exército do vilão (área da Águia).

Uso: python tools/build_airbase_rooms.py [--ascii]

Mesma ideia do tools/build_area_rooms.py (de onde vêm RoomDef, foot e as
funções de célula): cada sala é descrita em células de 16x16 e o script
escreve a cena .tscn inteira, com o TileMapLayer `Ground`
(airbase_tileset.tres) já com as bordas certas, a parede do fundo
(`BackWall`, sem colisão, no hangar), o fundo em parallax (base ao longe e
hangares/torre de controle) e os enfeites.

Atenção: rodar de novo **substitui** as cenas room_airbase_*.tscn. Para
mudar a geometria, mude aqui e rode de novo.
Com --ascii, só imprime o desenho (# concreto, = passarela de mão única,
~ fundo, | chapa lisa).

História: é daqui que saem os ataques aéreos do exército do inimigo. O
Miguel entra pelo portão da cerca, atravessa a pista (vento forte), passa
pelo hangar e sobe o mastro de atracação até a doca dos dirigíveis, onde
fica a arena da Águia.

Sequência: telhados (room_city_04, porta no alto do prédio 2) -> 01 portão
da base -> 02 pista -> 03 hangar (farol `hangar`, chapa lisa com cápsula)
-> 04 mastro de atracação (vento) -> 05 doca dos dirigíveis (farol `dock`)
-> arena da Águia (room_boss_eagle).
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

TARMAC = 'C'
WALK = 'M'

## Atlas do airbase_tileset (ver gen_airbase_sprites.py).
FILL_VARIANTS = [(0, 2), (1, 2), (2, 2), (3, 2)]
TOP_DASH, TOP_AMBER, TOP_GREEN, TOP_RING = (0, 3), (1, 3), (2, 3), (3, 3)
WALK_ALONE, WALK_LEFT, WALK_MID, WALK_RIGHT, WALK_LAMP = (0, 4), (1, 4), (2, 4), (3, 4), (4, 4)
BACK_ROW = 5
BACK_KINDS = ['hangar', 'hangar2', 'truss', 'window', 'door']

## Cores: céu = cor do alto do airbase_far.png (o fundo continua acima dele).
SKY = 'Color(0.067, 0.078, 0.169, 1)'
GROUND_DARK = 'Color(0.04, 0.05, 0.09, 1)'
BACKWALL_TINT = 'Color(0.9, 0.92, 1, 1)'
## Altura (px) da camada do meio e onde fica o pé dela na tela.
MID_HEIGHT = 214
MID_FOOT_Y = 272

## Enfeites: nome -> arquivo em assets/sprites/props.
SPRITES = {
    'fence': 'airbase_fence', 'booth': 'airbase_booth', 'barrier': 'airbase_barrier',
    'container': 'airbase_container', 'barrels': 'airbase_barrels', 'flood': 'airbase_floodlight',
    'flood_glow': 'airbase_floodlight_glow', 'lights': 'airbase_edge_lights',
    'lights_glow': 'airbase_edge_lights_glow', 'sign': 'airbase_sign', 'radar': 'airbase_radar',
    'mast': 'airbase_mast', 'lamp': 'airbase_hangar_lamp', 'lamp_glow': 'airbase_hangar_lamp_glow',
    'chain': 'airbase_chain', 'hook': 'airbase_hook', 'hazard': 'airbase_hazard',
    'plane': 'airbase_plane', 'airship': 'airbase_airship', 'windsock': 'tower_windsock',
    'sign_danger': 'sign_danger',
}
## Enfeites com luz somada (CanvasItemMaterial add).
GLOWS = {'flood_glow', 'lights_glow', 'lamp_glow'}
## Quadros (hframes) de enfeites animados por troca de quadro.
FRAMES = {'windsock': 2}


def tex_size(name: str) -> tuple:
    w, h = Image.open(os.path.join(ROOT, PROPS_DIR, SPRITES[name] + '.png')).size
    return (w // FRAMES.get(name, 1), h)


class AirbaseRoom(RoomDef):
    def __init__(self, name: str, w: int, h: int, title: str) -> None:
        super().__init__(name, w, h, title)
        self.back = {}
        self.decor_sprites = []
        self.wind = []
        ## Faixa da pista (tiles do topo com marcas e luzes) entre estas colunas.
        self.runway = None

    def walk(self, x0: int, x1: int, y: int) -> None:
        """Passarela de grade de mão única (sobe-se por baixo)."""
        for x in range(x0, x1 + 1):
            self.cells[(x, y)] = WALK

    def backwall(self, x0: int, y0: int, x1: int, y1: int, kind: str = 'hangar') -> None:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.back[(x, y)] = kind

    def deco(self, kind: str, x: float, y: float, flip: bool = False, z: int = -2,
             width: int = 0, height: int = 0, anchor: str = 'feet') -> None:
        """Enfeite. `anchor`: 'feet' (meio da borda de baixo), 'top' (meio da
        borda de cima), 'center', 'left_feet'/'left_top' (canto esquerdo:
        para faixas que repetem, como a cerca e as luzes)."""
        self.decor_sprites.append((kind, x, y, flip, z, width, height, anchor))

    def flood(self, x: float, floor_y: float) -> None:
        """Holofote com o cone de luz âmbar."""
        self.deco('flood', x, floor_y, z=-4)
        self.deco('flood_glow', x, floor_y - 106, anchor='top', z=-3)

    def lights(self, x0: int, x1: int, row: int) -> None:
        """Luzes da beira da pista (âmbar e verde) com o brilho somado."""
        w = (x1 - x0 + 1) * TS
        self.deco('lights', x0 * TS, row * TS, width=w, height=8, anchor='left_feet', z=-1)
        self.deco('lights_glow', x0 * TS, row * TS + 6, width=w, height=24, anchor='left_feet', z=-1)

    def fence(self, x0: int, x1: int, row: int) -> None:
        self.deco('fence', x0 * TS, row * TS, width=(x1 - x0 + 1) * TS, height=40, anchor='left_feet', z=-4)

    def hangar_lamp(self, x: float, y_top: float) -> None:
        self.deco('lamp', x, y_top, anchor='top', z=-2)
        self.deco('lamp_glow', x, y_top + 10, anchor='top', z=-1)

    def smooth_plate(self, name: str, cx: int, cy: int, w: int, h: int) -> None:
        """Chapa lisa (SmoothWall): ninguém desliza nem dá wall-jump nela, só
        a escalada (tag `wall_climb`, Forma Tigre) sobe. Caminho opcional."""
        self.clear(cx, cy, cx + w - 1, cy + h - 1)
        for y in range(cy, cy + h):
            for x in range(cx, cx + w):
                self.smooth_cells.add((x, y))
        self.add(f'[node name="{name}" parent="." instance=ExtResource("smooth")]\n'
                 f'position = Vector2({cx * TS}, {cy * TS})\n'
                 f'wall_size = Vector2({w * TS}, {h * TS})')

    def wind_zone(self, rect: tuple, force: float, offset: float = 0.0) -> None:
        self.wind.append((rect, force, offset))

    def drone(self, name: str, pos: tuple, distance: float = 96.0, direction: int = 1) -> None:
        self.add(f'[node name="{name}" parent="." instance=ExtResource("drone")]\n'
                 f'position = Vector2({pos[0]}, {pos[1]})\n'
                 f'patrol_distance = {distance}\nstart_direction = {direction}')


# ---------------------------------------------------------------------------
# Tiles
# ---------------------------------------------------------------------------
def mask_of(room: AirbaseRoom, x: int, y: int, kind: str) -> int:
    m = 0
    for bit, (dx, dy) in ((UP, (0, -1)), (RIGHT, (1, 0)), (DOWN, (0, 1)), (LEFT, (-1, 0))):
        if room.cells.get((x + dx, y + dy)) == kind:
            m |= bit
    return m


def tarmac_atlas(room: AirbaseRoom, x: int, y: int) -> tuple:
    m = mask_of(room, x, y, TARMAC)
    if m == 15:
        r = cell_hash(x, y)
        if r < 0.12:
            return FILL_VARIANTS[int(r / 0.03)]
    if m == 14:
        # na pista: faixa branca a cada 4 células e luzes nas pontas das faixas
        if room.runway and room.runway[0] <= x <= room.runway[1]:
            if x % 4 in (0, 1):
                return TOP_DASH
            if x % 8 == 3:
                return TOP_AMBER
            return (m % 8, m // 8)
        r = cell_hash(x, y, 1)
        if r < 0.03:
            return TOP_AMBER
        if r < 0.06:
            return TOP_GREEN
        if r < 0.1:
            return TOP_RING
    return (m % 8, m // 8)


def walk_atlas(room: AirbaseRoom, x: int, y: int) -> tuple:
    left = room.cells.get((x - 1, y)) == WALK
    right = room.cells.get((x + 1, y)) == WALK
    if left and right:
        return WALK_LAMP if cell_hash(x, y, 2) < 0.18 else WALK_MID
    if right:
        return WALK_LEFT
    if left:
        return WALK_RIGHT
    return WALK_ALONE


# ---------------------------------------------------------------------------
# Cena
# ---------------------------------------------------------------------------
EXT = [
    ('Script', 'res://levels/room.gd', 'room'),
    ('PackedScene', 'res://entities/player/player.tscn', 'player'),
    ('PackedScene', 'res://ui/hud/hud.tscn', 'hud'),
    ('TileSet', 'res://assets/tilesets/airbase_tileset.tres', 'tileset'),
    ('Script', 'res://levels/room_entry.gd', 'entry'),
    ('PackedScene', 'res://levels/props/scene_door.tscn', 'door'),
    ('PackedScene', 'res://levels/props/checkpoint.tscn', 'checkpoint'),
    ('PackedScene', 'res://levels/props/health_capsule.tscn', 'capsule'),
    ('PackedScene', 'res://levels/props/smooth_wall.tscn', 'smooth'),
    ('PackedScene', 'res://levels/props/wind_zone.tscn', 'wind'),
    ('PackedScene', 'res://entities/enemies/soldier_walker/soldier_walker.tscn', 'walker'),
    ('PackedScene', 'res://entities/enemies/turret/turret.tscn', 'turret'),
    ('PackedScene', 'res://entities/enemies/patrol_drone/patrol_drone.tscn', 'drone'),
    ('Texture2D', 'res://assets/backgrounds/airbase_far.png', 'bg_far'),
    ('Texture2D', 'res://assets/backgrounds/airbase_mid.png', 'bg_mid'),
] + [('Texture2D', f'res://{PROPS_DIR}/{tex}.png', tex) for tex in sorted(set(SPRITES.values()))]


def write_room(room: AirbaseRoom) -> None:
    room.border()
    ground = {}
    for (x, y), kind in room.cells.items():
        ground[(x, y)] = tarmac_atlas(room, x, y) if kind == TARMAC else walk_atlas(room, x, y)
    back = {}
    for (x, y), kind in room.back.items():
        if room.cells.get((x, y)) == TARMAC:
            continue
        if kind == 'hangar' and cell_hash(x, y, 6) < 0.15:
            kind = 'hangar2'
        back[(x, y)] = (BACK_KINDS.index(kind), BACK_ROW)

    for i, (rect, force, offset) in enumerate(room.wind):
        room.add(f'[node name="Wind{i + 1}" parent="." instance=ExtResource("wind")]\n'
                 f'position = Vector2({rect[0]}, {rect[1]})\n'
                 f'size = Vector2({rect[2]}, {rect[3]})\n'
                 f'force = {force}\nstart_offset = {offset}')

    used = {'room', 'player', 'hud', 'tileset', 'entry', 'door', 'bg_far', 'bg_mid'}
    body = '\n'.join(room.nodes)
    for _t, _p, rid in EXT:
        if f'ExtResource("{rid}")' in body:
            used.add(rid)
    for d in room.decor_sprites:
        used.add(SPRITES[d[0]])

    W = room.w * TS
    H = room.h * TS
    out = ['[gd_scene format=3]', '']
    for t, p, rid in EXT:
        if rid in used:
            out.append(f'[ext_resource type="{t}" path="{p}" id="{rid}"]')
    out += ['', '[sub_resource type="CanvasItemMaterial" id="Material_add"]', 'blend_mode = 1', '']
    root = ''.join(part.capitalize() for part in room.name.split('_'))
    out += [f'[node name="{root}" type="Node2D"]',
            'script = ExtResource("room")',
            f'camera_limits = Rect2i(0, 0, {W}, {H})', '']
    margin = 720
    out += ['[node name="Background" type="ColorRect" parent="."]', 'z_index = -10',
            f'offset_left = {-margin}.0', f'offset_top = {-margin}.0',
            f'offset_right = {W + margin}.0', f'offset_bottom = {H + margin}.0',
            'mouse_filter = 2', f'color = {SKY}', '']
    # Base ao longe e hangares: presos na tela na vertical (as salas têm
    # alturas diferentes), rolam devagar na horizontal.
    out += ['[node name="FarBase" type="Parallax2D" parent="."]', 'z_index = -9',
            'scroll_scale = Vector2(0.1, 0)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
            '[node name="Sprite2D" type="Sprite2D" parent="FarBase"]',
            'texture = ExtResource("bg_far")', 'centered = false', '',
            '[node name="MidHangars" type="Parallax2D" parent="."]', 'z_index = -8',
            'scroll_scale = Vector2(0.3, 0)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
            '[node name="Sprite2D" type="Sprite2D" parent="MidHangars"]',
            f'position = Vector2(0, {MID_FOOT_Y - MID_HEIGHT})', 'texture = ExtResource("bg_mid")',
            'centered = false', '',
            '[node name="Below" type="ColorRect" parent="MidHangars"]',
            f'offset_top = {MID_FOOT_Y}.0', 'offset_right = 1920.0', f'offset_bottom = {MID_FOOT_Y + 1200}.0',
            'mouse_filter = 2', f'color = {GROUND_DARK}', '']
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
        if anchor == 'center':
            off = (ox, -(h // 2))
        elif anchor.endswith('top'):
            off = (ox, 0)
        else:
            off = (ox, -h)
        out += [f'[node name="{name}" type="Sprite2D" parent="Decor"]', f'z_index = {z}']
        if kind in GLOWS:
            out.append('material = SubResource("Material_add")')
        out += [f'position = Vector2({x}, {y})', f'texture = ExtResource("{SPRITES[kind]}")',
                'centered = false', f'offset = Vector2({off[0]}, {off[1]})']
        if kind in FRAMES:
            out.append(f'hframes = {FRAMES[kind]}')
        if flip:
            out.append('flip_h = true')
        if width or height:
            out += ['texture_repeat = 2', 'region_enabled = true',
                    f'region_rect = Rect2(0, 0, {w}, {h})']
        out.append('')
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


def ascii_map(room: AirbaseRoom) -> str:
    rows = []
    sym = {TARMAC: '#', WALK: '='}
    for y in range(room.h):
        line = ''
        for x in range(room.w):
            kind = room.cells.get((x, y))
            if (x, y) in room.smooth_cells:
                line += '|'
            else:
                line += sym.get(kind, '~' if (x, y) in room.back else '.')
        rows.append(f'{y:3d} {line}')
    return f'{room.name} ({room.w}x{room.h}) - {room.title}\n' + '\n'.join(rows)


# ---------------------------------------------------------------------------
# Salas
# ---------------------------------------------------------------------------
def airbase_01() -> AirbaseRoom:
    """Portão da base: chega-se pela porta da escada que desce dos telhados
    da cidade. Cerca, guarita e cancela; uma torre de vigia (pedestal de
    64 px) com uma torre de tiro em cima, contêineres empilhados para pular
    e uma passarela com um soldado. Um drone patrulha o pátio."""
    r = AirbaseRoom('room_airbase_01', 80, 23, 'Portão da base')
    r.fill(0, 20, 79, 22)                 # pátio
    r.fill(16, 18, 18, 19)                # barreira de concreto (32 px)
    r.fill(30, 16, 33, 19)                # pedestal da torre de vigia (64 px)
    r.fill(46, 18, 49, 19)                # contêiner baixo (32 px)
    r.fill(50, 16, 53, 19)                # contêiner alto (64 px)
    r.walk(59, 65, 16)                    # passarela (64 px acima do pátio)
    r.start = foot(5, 20)
    r.entry('EntryFromCity', 'from_city', foot(5, 20))
    r.entry('EntryFromAirbase02', 'from_airbase_02', foot(76, 20), facing=-1, air=True)
    r.door('DoorToCity', foot(2, 20), 'room_city_04', 'from_airbase')
    r.edge_door('ExitRight', 'right', 13, 19, 'room_airbase_02', 'from_airbase_01')
    r.turret('Turret1', (32 * TS, 16 * TS))
    r.soldier('SoldierWalker1', foot(24, 20))
    r.soldier('SoldierWalker2', foot(41, 20), 1)
    r.soldier('SoldierWalker3', foot(62, 16))
    r.soldier('SoldierWalker4', foot(72, 20))
    r.drone('PatrolDrone1', (44 * TS, 11 * TS), 112.0)
    r.fence(0, 79, 20)
    r.deco('booth', 10 * TS, 20 * TS, z=-3)
    r.deco('barrier', 14 * TS + 4, 20 * TS, z=-2)
    r.deco('sign', 7 * TS, 20 * TS)
    r.deco('container', 48 * TS, 20 * TS, z=-5)
    r.deco('container', 56 * TS, 20 * TS, z=-5, flip=True)
    r.deco('barrels', 37 * TS, 20 * TS)
    r.deco('barrels', 68 * TS, 20 * TS)
    r.deco('sign_danger', 28 * TS, 20 * TS)
    r.flood(22 * TS, 20 * TS)
    r.flood(42 * TS, 20 * TS)
    r.flood(70 * TS, 20 * TS)
    r.deco('radar', 76 * TS, 20 * TS, z=-4)
    return r


def airbase_02() -> AirbaseRoom:
    """Pista: o trecho aberto da pista de decolagem, com faixas e luzes. O
    vento das turbinas e do campo aberto vem em rajadas da direita (contra
    quem avança). Um avião de carga estacionado ao fundo, um defletor de
    jato (64 px) e contêineres com uma torre de tiro; drones patrulham alto
    e uma passarela de embarque dá um caminho por cima."""
    r = AirbaseRoom('room_airbase_02', 120, 23, 'Pista')
    r.runway = (8, 111)
    r.fill(0, 20, 119, 22)                # pista
    r.fill(14, 18, 16, 19)                # carrinho de bagagem (32 px)
    r.fill(38, 16, 39, 19)                # defletor de jato (64 px)
    r.fill(60, 18, 63, 19)                # contêiner baixo
    r.fill(64, 16, 67, 19)                # contêiner alto (torre em cima)
    r.walk(80, 86, 16)                    # passarela de embarque
    r.walk(89, 94, 12)
    r.fill(100, 18, 102, 19)              # barreira (32 px)
    r.start = foot(3, 20)
    r.entry('EntryFromAirbase01', 'from_airbase_01', foot(3, 20), air=True)
    r.entry('EntryFromAirbase03', 'from_airbase_03', foot(116, 20), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 13, 19, 'room_airbase_01', 'from_airbase_02')
    r.edge_door('ExitRight', 'right', 13, 19, 'room_airbase_03', 'from_airbase_02')
    r.turret('Turret1', (66 * TS, 16 * TS))
    r.soldier('SoldierWalker1', foot(27, 20))
    r.soldier('SoldierWalker2', foot(52, 20), 1)
    r.soldier('SoldierWalker3', foot(76, 20))
    r.soldier('SoldierWalker4', foot(108, 20))
    r.drone('PatrolDrone1', (46 * TS, 11 * TS), 96.0)
    r.drone('PatrolDrone2', (98 * TS, 8 * TS), 96.0, -1)
    r.wind_zone((20 * TS, 0, 90 * TS, 20 * TS), -55.0)
    r.deco('plane', 28 * TS, 20 * TS, z=-6)
    r.deco('plane', 78 * TS, 20 * TS, z=-6, flip=True)
    r.lights(0, 119, 20)
    r.deco('windsock', 8 * TS, 20 * TS, z=-4)
    r.deco('container', 62 * TS + 8, 20 * TS, z=-7)
    r.deco('barrels', 19 * TS, 20 * TS)
    r.deco('barrels', 104 * TS, 20 * TS, flip=True)
    r.deco('sign_danger', 36 * TS, 20 * TS)
    r.deco('sign', 112 * TS, 20 * TS)
    r.flood(48 * TS, 20 * TS)
    r.flood(92 * TS, 20 * TS)
    return r


## Chapa lisa do hangar (segredo da Forma Tigre).
PLATE_X, PLATE_Y, PLATE_W, PLATE_H = 2, 10, 2, 13


def airbase_03() -> AirbaseRoom:
    """Hangar: entra-se por baixo, pela esquerda (farol `hangar` logo na
    entrada). Um avião de carga em manutenção no meio, guindaste com gancho
    e uma escada de passarelas de mão única que sobe para a direita até a
    galeria do alto, por onde se sai para o mastro de atracação. Opcional:
    uma chapa lisa presa à parede da esquerda (só a escalada da Forma Tigre
    sobe; a ponta de baixo fica fora do alcance do chão) com uma cápsula de
    energia em cima; a sala de controle pendurada do teto impede chegar lá
    da galeria."""
    r = AirbaseRoom('room_airbase_03', 64, 32, 'Hangar')
    r.fill(0, 0, 63, 1)                   # teto
    r.fill(0, 2, 1, 22)                   # parede esquerda (entrada embaixo)
    r.fill(0, 28, 63, 31)                 # chão
    r.fill(62, 8, 63, 27)                 # parede direita (saída no alto)
    r.backwall(2, 2, 61, 27, 'hangar')
    for x0 in (8, 20, 32, 44):
        r.backwall(x0, 3, x0 + 5, 5, 'window')
    r.backwall(26, 6, 61, 7, 'truss')
    r.backwall(2, 20, 7, 27, 'door')
    # sala de controle pendurada do teto: separa a galeria da chapa lisa
    # (ninguém chega ao alto da chapa pulando ou dando dash da galeria)
    r.fill(11, 2, 15, 13)
    # escada de passarelas (cada uma 64 px acima e à esquerda da outra) e
    # a galeria do alto (mão única: dá para subir nela por baixo)
    steps = [(50, 54, 24), (43, 47, 20), (36, 40, 16), (29, 33, 12)]
    for x0, x1, row in steps:
        r.walk(x0, x1, row)
    r.walk(20, 61, 8)
    r.smooth_plate('SmoothPlate', PLATE_X, PLATE_Y, PLATE_W, PLATE_H)
    r.capsule('HealthCapsule', ((PLATE_X + 1) * TS, PLATE_Y * TS - 20), 'capsule_airbase_hangar')
    r.start = foot(4, 28)
    r.entry('EntryFromAirbase02', 'from_airbase_02', foot(4, 28), air=True)
    r.entry('EntryFromAirbase04', 'from_airbase_04', foot(58, 8), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 23, 27, 'room_airbase_02', 'from_airbase_03')
    r.edge_door('ExitTop', 'right', 2, 7, 'room_airbase_04', 'from_airbase_03')
    r.checkpoint('Checkpoint', foot(12, 28), 'hangar')
    r.soldier('SoldierWalker1', foot(24, 28))
    r.soldier('SoldierWalker2', foot(56, 28), 1)
    r.soldier('SoldierWalker3', foot(40, 8))
    r.turret('Turret1', (25 * TS, 8 * TS))
    r.drone('PatrolDrone1', (30 * TS, 20 * TS), 80.0)
    r.deco('plane', 34 * TS, 28 * TS, z=-4)
    for x in (21, 33, 45, 57):
        r.hangar_lamp(x * TS, 2 * TS)
    # luminárias penduradas embaixo da galeria (iluminam o chão)
    for x in (24, 38, 52):
        r.deco('chain', x * TS, 9 * TS, anchor='top', z=-4, width=6, height=4 * TS)
        r.hangar_lamp(x * TS, 13 * TS)
    r.deco('chain', 46 * TS, 2 * TS, anchor='top', z=-4, width=6, height=7 * TS)
    r.deco('hook', 46 * TS, 9 * TS, anchor='top', z=-4)
    r.deco('hazard', 8 * TS, 28 * TS, width=54 * TS, height=4, anchor='left_feet', z=-1)
    r.deco('barrels', 18 * TS, 28 * TS)
    r.deco('container', 46 * TS, 28 * TS, z=-5)
    r.deco('barrels', 28 * TS, 28 * TS, flip=True)
    r.deco('container', 58 * TS, 28 * TS, z=-3)
    r.deco('sign', 59 * TS, 8 * TS)
    r.deco('sign_danger', 8 * TS, 28 * TS)
    return r


def airbase_04() -> AirbaseRoom:
    """Mastro de atracação: o lado de fora, ao pé da torre de controle. Uma
    torre de passarelas de mão única sobe em zigue-zague em volta do mastro
    de treliça (cada uma 64 px acima da outra), com rajadas de vento. No
    alto, a ponte para a doca dos dirigíveis (saída da direita)."""
    r = AirbaseRoom('room_airbase_04', 48, 46, 'Mastro de atracação')
    r.fill(0, 0, 5, 35)                   # torre de controle (entrada embaixo)
    r.fill(0, 42, 47, 45)                 # chão
    r.fill(46, 11, 47, 41)                # parede direita (saída no alto)
    zig = [(8, 14, 38), (17, 23, 34), (26, 32, 30), (17, 23, 26), (8, 14, 22), (17, 23, 18),
           (26, 32, 14)]
    for x0, x1, row in zig:
        r.walk(x0, x1, row)
    r.fill(35, 10, 47, 10)                # ponte para a doca
    r.start = foot(3, 42)
    r.entry('EntryFromAirbase03', 'from_airbase_03', foot(3, 42), air=True)
    r.entry('EntryFromAirbase05', 'from_airbase_05', foot(43, 10), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 36, 41, 'room_airbase_03', 'from_airbase_04')
    r.edge_door('ExitRight', 'right', 4, 9, 'room_airbase_05', 'from_airbase_04')
    r.soldier('SoldierWalker1', foot(34, 42))
    r.soldier('SoldierWalker2', foot(20, 26), 1)
    r.turret('Turret1', (40 * TS, 10 * TS))
    r.drone('PatrolDrone1', (34 * TS, 24 * TS), 64.0)
    r.drone('PatrolDrone2', (12 * TS, 14 * TS), 48.0, -1)
    r.wind_zone((6 * TS, 0, 40 * TS, 42 * TS), -45.0)
    r.deco('mast', 25 * TS, 4 * TS, anchor='top', z=-4, width=24, height=38 * TS)
    r.deco('airship', 30 * TS, 6 * TS, anchor='center', z=-6)
    r.deco('windsock', 44 * TS, 10 * TS, z=-4)
    r.deco('barrels', 40 * TS, 42 * TS)
    r.deco('sign_danger', 9 * TS, 42 * TS)
    r.flood(28 * TS, 42 * TS)
    r.lights(35, 47, 10)
    return r


def airbase_05() -> AirbaseRoom:
    """Doca dos dirigíveis: a plataforma no alto onde os dirigíveis atracam
    e são carregados para os ataques. Vento forte, caixotes e um posto de
    carga com uma torre de tiro; o farol `dock` e a porta da arena da Águia
    no fim."""
    r = AirbaseRoom('room_airbase_05', 60, 23, 'Doca dos dirigíveis')
    r.fill(0, 20, 59, 22)                 # plataforma
    r.fill(14, 18, 17, 19)                # caixotes (32 px)
    r.fill(25, 16, 28, 19)                # posto de carga (64 px)
    r.walk(32, 37, 15)                    # passarela de carga
    r.start = foot(3, 20)
    r.entry('EntryFromAirbase04', 'from_airbase_04', foot(3, 20), air=True)
    r.entry('EntryFromEagle', 'from_eagle', foot(52, 20), facing=-1)
    r.edge_door('ExitLeft', 'left', 13, 19, 'room_airbase_04', 'from_airbase_05')
    r.door('DoorToEagle', foot(57, 20), 'room_boss_eagle', 'start')
    r.checkpoint('Checkpoint', foot(46, 20), 'dock')
    r.soldier('SoldierWalker1', foot(10, 20))
    r.soldier('SoldierWalker2', foot(21, 20), 1)
    r.soldier('SoldierWalker3', foot(38, 20))
    r.turret('Turret1', (27 * TS, 16 * TS))
    r.drone('PatrolDrone1', (34 * TS, 10 * TS), 96.0)
    r.wind_zone((6 * TS, 0, 34 * TS, 20 * TS), -50.0, 1.0)
    r.deco('airship', 22 * TS, 7 * TS, anchor='center', z=-6)
    r.deco('airship', 50 * TS, 4 * TS, anchor='center', z=-7, flip=True)
    r.deco('mast', 9 * TS, 6 * TS, anchor='top', z=-5, width=24, height=14 * TS)
    r.deco('container', 16 * TS, 20 * TS, z=-4)
    r.deco('barrels', 31 * TS, 20 * TS)
    r.deco('sign', 54 * TS, 20 * TS)
    r.lights(0, 59, 20)
    r.flood(42 * TS, 20 * TS)
    return r


ROOMS = [airbase_01, airbase_02, airbase_03, airbase_04, airbase_05]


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
