"""Monta as salas da Mina da cidade (área do Rinoceronte).

Uso: python tools/build_mine_rooms.py [--ascii]

Mesma ideia do tools/build_area_rooms.py (de onde vêm RoomDef, foot e as
funções de célula): cada sala é descrita em células de 16x16 e o script
escreve a cena .tscn inteira, com o TileMapLayer `Ground`
(mine_tileset.tres) já com as bordas certas, a parede do fundo (`BackWall`,
sem colisão) e os enfeites (trilhos, escoras, lampiões, vagonetes,
caixotes de explosivos, cristais).

Atenção: rodar de novo **substitui** as cenas room_mine_*.tscn. Para mudar
a geometria, mude aqui e rode de novo.
Com --ascii, só imprime o desenho (# rocha, = tábua de mão única, ~ fundo,
X bloco rachado).

História: o Rinoceronte tomou a mina de onde saem os minérios raros que a
cidade usa e agora tira dela a pedra violeta com que o exército do inimigo
faz armas e bombas. Por isso o violeta aparece em destaque: veios nas
paredes, vagonetes saindo cheios e caixotes de explosivos.

Sequência (descendo): passagem subterrânea (room_city_05, poço no chão) ->
01 boca da mina -> 02 galeria dos trilhos -> 03 poço do elevador de carga
(farol `lift`) -> 04 salão de extração (escavadeiras) -> 05 depósito do
minério (farol `depot`) -> arena do Rinoceronte (room_boss_rhino).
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

ROCK = 'C'
PLANK = 'M'

## Atlas do mine_tileset (ver gen_mine_sprites.py).
FILL_VARIANTS = {'violet': (0, 2), 'cyan': (1, 2), 'pebbles': (2, 2), 'crack': (3, 2)}
TOP_VARIANTS = [(0, 3), (1, 3), (2, 3), (3, 3)]
PLANK_ALONE, PLANK_LEFT, PLANK_MID, PLANK_RIGHT, PLANK_LAMP = (0, 4), (1, 4), (2, 4), (3, 4), (4, 4)
BACK_ROW = 5
BACK_KINDS = ['rock', 'rock2', 'timber', 'ore']

## Cores: fundo = cor do alto do mine_far.png.
CAVE = 'Color(0.078, 0.063, 0.075, 1)'
BACKWALL_TINT = 'Color(0.9, 0.86, 0.86, 1)'
## Altura (px) da camada do meio (mine_mid.png).
MID_HEIGHT = 190
SCREEN_H = 360
BLOCK_COLOR = 'Color(0.36, 0.3, 0.27, 1)'
BLOCK_CRACK = 'Color(0.1, 0.07, 0.07, 1)'

## Enfeites: nome -> arquivo em assets/sprites/props.
SPRITES = {
    'rail': 'mine_rail', 'post': 'mine_post', 'beam': 'mine_beam', 'lantern': 'mine_lantern',
    'lantern_glow': 'mine_lantern_glow', 'cart': 'mine_cart', 'cart_empty': 'mine_cart_empty',
    'crates': 'mine_crates', 'crystal_violet': 'mine_crystal_violet', 'crystal_cyan': 'mine_crystal_cyan',
    'headframe': 'mine_headframe', 'sign': 'mine_sign', 'cable': 'mine_cable',
    'sign_danger': 'sign_danger', 'rubble': 'rubble',
}
## Enfeites com luz somada (CanvasItemMaterial add).
GLOWS = {'lantern_glow'}


def tex_size(name: str) -> tuple:
    w, h = Image.open(os.path.join(ROOT, PROPS_DIR, SPRITES[name] + '.png')).size
    return (w, h)


class MineRoom(RoomDef):
    def __init__(self, name: str, w: int, h: int, title: str) -> None:
        super().__init__(name, w, h, title)
        self.outdoor = False
        self.back = {}
        self.decor_sprites = []
        self.blocks = set()

    def plank(self, x0: int, x1: int, y: int) -> None:
        """Tábua de andaime de mão única (sobe-se por baixo)."""
        for x in range(x0, x1 + 1):
            self.cells[(x, y)] = PLANK

    def backwall(self, x0: int, y0: int, x1: int, y1: int, kind: str = 'rock') -> None:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.back[(x, y)] = kind

    def carve(self, x0: int, y0: int, x1: int, y1: int, kind: str = 'rock') -> None:
        """Abre um espaço na rocha e põe a parede do fundo nele (`kind`
        vazio = sem parede: aparece a caverna ao longe)."""
        self.clear(x0, y0, x1, y1)
        if kind:
            self.backwall(x0, y0, x1, y1, kind)

    def deco(self, kind: str, x: float, y: float, flip: bool = False, z: int = -2,
             width: int = 0, height: int = 0, anchor: str = 'feet') -> None:
        """Enfeite. `anchor`: 'feet' (meio da borda de baixo), 'top' (meio da
        borda de cima), 'center', 'left_feet'/'left_top' (canto esquerdo:
        para faixas que repetem, como o trilho e a viga)."""
        self.decor_sprites.append((kind, x, y, flip, z, width, height, anchor))

    def rail(self, x0: int, x1: int, row: int) -> None:
        self.deco('rail', x0 * TS, row * TS, width=(x1 - x0 + 1) * TS, height=6, anchor='left_feet', z=-1)

    def lantern(self, x: float, y_top: float) -> None:
        """Lampião pendurado (preso em `y_top`) com o brilho âmbar."""
        self.deco('lantern', x, y_top, anchor='top', z=-2)
        self.deco('lantern_glow', x, y_top + 12, anchor='center', z=-1)

    def support(self, cx0: int, cx1: int, ceil_row: int, floor_row: int) -> None:
        """Escora de madeira: dois postes e a viga no teto (enfeite atrás)."""
        h = (floor_row - ceil_row) * TS
        for cx in (cx0, cx1):
            self.deco('post', cx * TS + 8, ceil_row * TS, anchor='top', z=-3, width=8, height=h)
        self.deco('beam', cx0 * TS, ceil_row * TS, anchor='left_top', z=-3,
                  width=(cx1 - cx0 + 1) * TS, height=8)

    def breakable_rock(self, name: str, cx: int, cy: int, w: int, h: int, persist: str) -> None:
        """Parede de rocha rachada (BreakableBlock, tag `break_blocks`): só
        em caminhos opcionais (segredos da Forma Rinoceronte)."""
        self.clear(cx, cy, cx + w - 1, cy + h - 1)
        for y in range(cy, cy + h):
            for x in range(cx, cx + w):
                self.blocks.add((x, y))
        self.backwall(cx, cy, cx + w - 1, cy + h - 1, 'rock')
        self.add(f'[node name="{name}" parent="." instance=ExtResource("block")]\n'
                 f'position = Vector2({cx * TS}, {cy * TS})\n'
                 f'block_size = Vector2({w * TS}, {h * TS})\n'
                 f'block_color = {BLOCK_COLOR}\n'
                 f'crack_color = {BLOCK_CRACK}\n'
                 f'persist_id = &"{persist}"')

    def miner(self, name: str, pos: tuple, direction: int = -1) -> None:
        self.add(f'[node name="{name}" parent="." instance=ExtResource("miner")]\n'
                 f'position = Vector2({pos[0]}, {pos[1]})\nstart_direction = {direction}')

    def digger(self, name: str, pos: tuple, direction: int = -1) -> None:
        self.add(f'[node name="{name}" parent="." instance=ExtResource("digger")]\n'
                 f'position = Vector2({pos[0]}, {pos[1]})\nstart_direction = {direction}')

    def elevator(self, name: str, pos: tuple, travel: int) -> None:
        self.add(f'[node name="{name}" parent="." instance=ExtResource("elevator")]\n'
                 f'position = Vector2({pos[0]}, {pos[1]})\ntravel = {travel}.0')


# ---------------------------------------------------------------------------
# Tiles
# ---------------------------------------------------------------------------
def mask_of(room: MineRoom, x: int, y: int, kind: str) -> int:
    m = 0
    for bit, (dx, dy) in ((UP, (0, -1)), (RIGHT, (1, 0)), (DOWN, (0, 1)), (LEFT, (-1, 0))):
        if room.cells.get((x + dx, y + dy)) == kind:
            m |= bit
    return m


def rock_atlas(room: MineRoom, x: int, y: int) -> tuple:
    m = mask_of(room, x, y, ROCK)
    if m == 15:
        r = cell_hash(x, y)
        if r < 0.025:
            return FILL_VARIANTS['violet']
        if r < 0.04:
            return FILL_VARIANTS['cyan']
        if r < 0.09:
            return FILL_VARIANTS['pebbles']
        if r < 0.12:
            return FILL_VARIANTS['crack']
    if m == 14:
        r = cell_hash(x, y, 1)
        if r < 0.28:
            return TOP_VARIANTS[int(r / 0.07)]
    return (m % 8, m // 8)


def plank_atlas(room: MineRoom, x: int, y: int) -> tuple:
    left = room.cells.get((x - 1, y)) == PLANK
    right = room.cells.get((x + 1, y)) == PLANK
    if left and right:
        return PLANK_LAMP if cell_hash(x, y, 2) < 0.15 else PLANK_MID
    if right:
        return PLANK_LEFT
    if left:
        return PLANK_RIGHT
    return PLANK_ALONE


# ---------------------------------------------------------------------------
# Cena
# ---------------------------------------------------------------------------
EXT = [
    ('Script', 'res://levels/room.gd', 'room'),
    ('PackedScene', 'res://entities/player/player.tscn', 'player'),
    ('PackedScene', 'res://ui/hud/hud.tscn', 'hud'),
    ('TileSet', 'res://assets/tilesets/mine_tileset.tres', 'tileset'),
    ('Script', 'res://levels/room_entry.gd', 'entry'),
    ('PackedScene', 'res://levels/props/scene_door.tscn', 'door'),
    ('PackedScene', 'res://levels/props/checkpoint.tscn', 'checkpoint'),
    ('PackedScene', 'res://levels/props/breakable_block.tscn', 'block'),
    ('PackedScene', 'res://levels/props/health_capsule.tscn', 'capsule'),
    ('PackedScene', 'res://levels/props/mine_elevator.tscn', 'elevator'),
    ('PackedScene', 'res://entities/enemies/mine_miner/mine_miner.tscn', 'miner'),
    ('PackedScene', 'res://entities/enemies/mine_digger/mine_digger.tscn', 'digger'),
    ('Texture2D', 'res://assets/backgrounds/mine_far.png', 'bg_far'),
    ('Texture2D', 'res://assets/backgrounds/mine_mid.png', 'bg_mid'),
] + [('Texture2D', f'res://{PROPS_DIR}/{tex}.png', tex) for tex in sorted(set(SPRITES.values()))]


def write_room(room: MineRoom) -> None:
    room.border()
    ground = {}
    for (x, y), kind in room.cells.items():
        ground[(x, y)] = rock_atlas(room, x, y) if kind == ROCK else plank_atlas(room, x, y)
    back = {}
    for (x, y), kind in room.back.items():
        if room.cells.get((x, y)) == ROCK:
            continue
        if kind == 'rock' and cell_hash(x, y, 5) < 0.06:
            kind = 'ore'
        elif kind == 'rock' and cell_hash(x, y, 6) < 0.25:
            kind = 'rock2'
        back[(x, y)] = (BACK_KINDS.index(kind), BACK_ROW)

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
            'mouse_filter = 2', f'color = {CAVE}', '']
    # Caverna ao longe e pilares com vagonetes: presos na tela na vertical
    # (as salas da mina têm alturas diferentes), rolam devagar na horizontal.
    out += ['[node name="FarCave" type="Parallax2D" parent="."]', 'z_index = -9',
            'scroll_scale = Vector2(0.15, 0)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
            '[node name="Sprite2D" type="Sprite2D" parent="FarCave"]',
            'texture = ExtResource("bg_far")', 'centered = false', '',
            '[node name="MidPillars" type="Parallax2D" parent="."]', 'z_index = -8',
            'scroll_scale = Vector2(0.4, 0)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
            '[node name="Sprite2D" type="Sprite2D" parent="MidPillars"]',
            f'position = Vector2(0, {SCREEN_H - MID_HEIGHT})', 'texture = ExtResource("bg_mid")',
            'centered = false', '']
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


def ascii_map(room: MineRoom) -> str:
    rows = []
    sym = {ROCK: '#', PLANK: '='}
    for y in range(room.h):
        line = ''
        for x in range(room.w):
            kind = room.cells.get((x, y))
            if (x, y) in room.blocks:
                line += 'X'
            else:
                line += sym.get(kind, '~' if (x, y) in room.back else '.')
        rows.append(f'{y:3d} {line}')
    return f'{room.name} ({room.w}x{room.h}) - {room.title}\n' + '\n'.join(rows)


def gallery_decor(r: MineRoom, x0: int, x1: int, ceil_row: int, floor_row: int, step: int, seed: int) -> None:
    """Trilho no chão e escoras com lampião a cada `step` colunas."""
    r.rail(x0, x1, floor_row)
    for i, x in enumerate(range(x0 + 2, x1 - 2, step)):
        r.support(x, x + 4, ceil_row, floor_row)
        if cell_hash(x, floor_row, seed) < 0.7:
            r.lantern((x + 2) * TS + 8, ceil_row * TS + 8)


# ---------------------------------------------------------------------------
# Salas
# ---------------------------------------------------------------------------
def mine_01() -> MineRoom:
    """Boca da mina: cai-se pelo poço do chão da passagem subterrânea (à
    esquerda, cabo e torre do poço); a galeria de entrada vai para a direita
    com trilhos, um monte de minério para pular, um buraco e andaimes com
    um mineiro. A porta ao pé do poço volta para a cidade."""
    r = MineRoom('room_mine_01', 72, 26, 'Boca da mina')
    r.fill(0, 0, 71, 25)
    r.carve(2, 0, 7, 13)                  # poço vindo da cidade
    r.carve(2, 14, 71, 21)                # galeria
    r.fill(26, 20, 29, 21)                # monte de minério (32 px)
    r.clear(40, 22, 43, 24)               # buraco (sai pulando: 48 px)
    r.backwall(40, 22, 43, 24)
    r.plank(48, 54, 18)                   # andaime (64 px acima do chão)
    r.start = foot(5, 22)
    r.entry('EntryFromCity05', 'from_city_05', (5 * TS + 8, 2 * TS), air=True)
    r.entry('EntryFromMine02', 'from_mine_02', foot(68, 22), facing=-1, air=True)
    r.door('DoorToCity05', foot(2, 22), 'room_city_05', 'from_mine_01')
    r.edge_door('ExitRight', 'right', 14, 21, 'room_mine_02', 'from_mine_01')
    r.miner('MineMiner1', foot(20, 22))
    r.miner('MineMiner2', foot(51, 18), 1)
    r.miner('MineMiner3', foot(62, 22))
    r.deco('cable', 5 * TS, 0, anchor='left_top', z=-4, width=4, height=20 * TS)
    r.deco('sign', 9 * TS, 22 * TS)
    r.deco('sign_danger', 38 * TS, 22 * TS)
    gallery_decor(r, 8, 70, 14, 22, 11, 1)
    r.deco('cart', 33 * TS, 22 * TS)
    r.deco('cart_empty', 46 * TS, 22 * TS, z=-3)
    r.deco('crystal_violet', 24 * TS, 22 * TS)
    r.deco('crystal_cyan', 57 * TS, 22 * TS)
    r.deco('rubble', 14 * TS, 22 * TS)
    return r


def mine_02() -> MineRoom:
    """Galeria dos trilhos: túnel longo com teto baixo no meio, minério
    empilhado, um buraco e vagonetes. Opcional: um buraco no teto, com
    andaimes, leva a uma câmara de cima fechada por rocha rachada (segredo
    da Forma Rinoceronte, com uma cápsula de energia)."""
    r = MineRoom('room_mine_02', 92, 24, 'Galeria dos trilhos')
    r.fill(0, 0, 91, 23)
    r.carve(0, 12, 91, 20)                # túnel
    r.fill(30, 12, 41, 15)                # teto baixo (80 px de vão)
    r.fill(52, 19, 55, 20)                # minério empilhado (32 px)
    r.clear(62, 21, 65, 23)               # buraco
    r.backwall(62, 21, 65, 23)
    # Opcional: câmara de cima pelo buraco no teto.
    r.carve(74, 5, 88, 11, 'timber')
    r.fill(81, 12, 88, 12)                # piso da câmara (é o teto do túnel)
    r.plank(72, 76, 17)                   # andaime 1 (64 px acima do chão)
    r.plank(77, 80, 13)                   # andaime 2 (64 px acima do 1)
    r.breakable_rock('CrackedRock', 83, 5, 1, 7, 'mine_02_vault')
    r.add(f'[node name="HealthCapsule" parent="." instance=ExtResource("capsule")]\n'
          f'position = Vector2({86 * TS + 8}, {12 * TS - 20})\ncapsule_id = &"capsule_mine_vault"')
    r.start = foot(3, 21)
    r.entry('EntryFromMine01', 'from_mine_01', foot(3, 21), air=True)
    r.entry('EntryFromMine03', 'from_mine_03', foot(88, 21), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 12, 20, 'room_mine_01', 'from_mine_02')
    r.edge_door('ExitRight', 'right', 13, 20, 'room_mine_03', 'from_mine_02')
    r.miner('MineMiner1', foot(22, 21))
    r.miner('MineMiner2', foot(47, 21), 1)
    r.miner('MineMiner3', foot(70, 21))
    gallery_decor(r, 2, 29, 12, 21, 10, 2)
    r.rail(30, 41, 21)
    gallery_decor(r, 42, 90, 12, 21, 10, 3)
    r.deco('cart', 36 * TS, 21 * TS)
    r.deco('cart', 38 * TS + 4, 21 * TS)
    r.deco('cart_empty', 58 * TS, 21 * TS, z=-3)
    r.deco('crystal_violet', 54 * TS, 19 * TS)
    r.deco('crystal_cyan', 12 * TS, 21 * TS)
    r.deco('sign_danger', 60 * TS, 21 * TS)
    r.deco('crates', 79 * TS, 21 * TS, z=-3)
    r.lantern(86 * TS, 5 * TS)
    r.deco('crystal_violet', 79 * TS, 12 * TS)
    return r


ELEVATOR_X = 16 * TS + 8


def mine_03() -> MineRoom:
    """Poço do elevador de carga: chega-se no alto, num patamar à esquerda
    do poço. Dá para descer caindo ou de elevador; no fundo, o farol `lift`
    e o corredor para o salão de extração. Para voltar, só de elevador (ele
    sobe e desce sozinho). No meio do poço, um patamar com um mineiro que
    arremessa pedras em quem está no elevador."""
    r = MineRoom('room_mine_03', 40, 48, 'Poço do elevador de carga')
    r.fill(0, 0, 39, 47)
    r.carve(0, 4, 14, 11)                 # patamar de cima (piso na linha 12)
    r.carve(15, 1, 24, 43, 'timber')      # poço
    r.carve(25, 36, 39, 43)               # corredor de baixo
    r.fill(22, 26, 24, 27)                # patamar do meio (mineiro)
    r.start = foot(4, 12)
    r.entry('EntryFromMine02', 'from_mine_02', foot(2, 12), air=True)
    r.entry('EntryFromMine04', 'from_mine_04', foot(36, 44), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 4, 11, 'room_mine_02', 'from_mine_03')
    r.edge_door('ExitRight', 'right', 36, 43, 'room_mine_04', 'from_mine_03')
    r.elevator('Elevator', (ELEVATOR_X, 44 * TS), (44 - 12) * TS)
    r.checkpoint('Checkpoint', foot(30, 44), 'lift', facing=-1)
    r.miner('MineMiner1', foot(23, 26))
    r.miner('MineMiner2', foot(8, 12), 1)
    r.deco('sign', 12 * TS, 12 * TS)
    r.rail(0, 14, 12)
    r.rail(25, 39, 44)
    r.support(3, 7, 4, 12)
    r.lantern(5 * TS + 8, 4 * TS + 8)
    r.lantern(20 * TS, 1 * TS)
    r.lantern(28 * TS, 36 * TS)
    r.deco('cart', 11 * TS, 12 * TS)
    r.deco('crates', 34 * TS, 44 * TS, z=-3)
    r.deco('crystal_violet', 23 * TS + 8, 36 * TS, anchor='feet')
    r.deco('crystal_cyan', 17 * TS, 20 * TS, anchor='feet')
    return r


def mine_04() -> MineRoom:
    """Salão de extração: salão largo e alto com duas escavadeiras no chão
    e andaimes para pular por cima ou atirar de cima. Opcional: uma rocha
    pendurada do teto guarda uma câmara fechada por rocha rachada."""
    r = MineRoom('room_mine_04', 104, 26, 'Salão de extração')
    r.fill(0, 0, 103, 25)
    r.carve(0, 4, 103, 21, '')            # salão (chão na linha 22), aberto para a caverna
    r.plank(16, 22, 18)
    r.plank(36, 42, 18)
    r.plank(56, 62, 18)
    r.plank(64, 69, 14)
    r.plank(80, 86, 18)
    # Opcional: rocha pendurada com uma câmara (entrada pela direita).
    r.fill(30, 4, 45, 10)
    r.fill(46, 10, 47, 10)                # beirada da entrada
    r.carve(32, 6, 44, 9)
    r.breakable_rock('CrackedRock', 45, 6, 1, 4, 'mine_04_vault')
    r.plank(48, 53, 14)                   # do andaime alto se pula na beirada
    r.start = foot(3, 22)
    r.entry('EntryFromMine03', 'from_mine_03', foot(3, 22), air=True)
    r.entry('EntryFromMine05', 'from_mine_05', foot(100, 22), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 14, 21, 'room_mine_03', 'from_mine_04')
    r.edge_door('ExitRight', 'right', 14, 21, 'room_mine_05', 'from_mine_04')
    r.digger('MineDigger1', foot(30, 22))
    r.digger('MineDigger2', foot(72, 22), 1)
    r.miner('MineMiner1', foot(19, 18))
    r.miner('MineMiner2', foot(83, 18), 1)
    r.add(f'[node name="HealthCapsule" parent="." instance=ExtResource("capsule")]\n'
          f'position = Vector2({36 * TS}, {10 * TS - 20})\ncapsule_id = &"capsule_mine_hall"')
    r.rail(0, 103, 22)
    for x in (8, 48, 92):
        r.support(x, x + 4, 4, 22)
    for x in (10, 26, 50, 76, 94):
        r.lantern(x * TS + 8, 4 * TS)
    r.deco('cart', 12 * TS, 22 * TS, z=-3)
    r.deco('cart', 14 * TS + 4, 22 * TS, z=-3)
    r.deco('crates', 46 * TS, 22 * TS, z=-3)
    r.deco('crates', 96 * TS, 22 * TS, z=-3, flip=True)
    r.deco('crystal_violet', 24 * TS, 22 * TS)
    r.deco('crystal_violet', 64 * TS, 22 * TS)
    r.deco('crystal_cyan', 88 * TS, 22 * TS)
    r.deco('sign_danger', 6 * TS, 22 * TS)
    return r


def mine_05() -> MineRoom:
    """Depósito do minério: onde os vagonetes cheios de pedra violeta saem
    da mina e os caixotes de explosivos esperam; um mineiro de guarda, o
    farol `depot` e a porta da arena do Rinoceronte."""
    r = MineRoom('room_mine_05', 52, 24, 'Depósito do minério')
    r.fill(0, 0, 51, 23)
    r.carve(0, 8, 51, 19, 'timber')
    r.backwall(0, 8, 51, 9, 'rock')
    r.fill(24, 18, 27, 19)                # degrau da plataforma de carga
    r.fill(28, 17, 36, 19)                # plataforma de carga (48 px)
    r.start = foot(3, 20)
    r.entry('EntryFromMine04', 'from_mine_04', foot(2, 20), air=True)
    r.entry('EntryFromRhino', 'from_rhino', foot(45, 20), facing=-1)
    r.edge_door('ExitLeft', 'left', 12, 19, 'room_mine_04', 'from_mine_05')
    r.door('DoorToRhino', foot(49, 20), 'room_boss_rhino', 'start')
    r.checkpoint('Checkpoint', foot(41, 20), 'depot', facing=1)
    r.miner('MineMiner1', foot(14, 20))
    r.miner('MineMiner2', foot(32, 17), 1)
    r.rail(0, 51, 20)
    r.rail(28, 36, 17)
    for i, x in enumerate((4, 9, 14, 19)):
        r.deco('cart', x * TS, 20 * TS, z=-3, flip=i % 2 == 1)
    r.deco('crates', 30 * TS + 8, 17 * TS, z=-3)
    r.deco('crates', 35 * TS, 17 * TS, z=-3, flip=True)
    r.deco('crates', 46 * TS + 8, 20 * TS, z=-3)
    r.deco('sign_danger', 38 * TS, 20 * TS)
    r.support(1, 5, 8, 20)
    r.support(38, 42, 8, 20)
    for x in (8, 22, 34, 44):
        r.lantern(x * TS + 8, 10 * TS)
    return r


ROOMS = [mine_01, mine_02, mine_03, mine_04, mine_05]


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
