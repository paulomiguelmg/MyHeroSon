"""Monta as salas da área do Tigre (room_city_02 a 06 e a sala secreta).

Uso: python tools/build_area_rooms.py [--ascii]

Cada sala é descrita aqui em células de 16x16 (retângulos de concreto,
vigas de metal, parede do fundo) e objetos (entradas, portas, inimigos,
checkpoint, enfeites). O script escreve a cena .tscn inteira, com o
TileMapLayer `Ground` (city_tileset.tres) já com as bordas certas: cada
célula de concreto escolhe o tile pelos vizinhos (máscara 1 = cima,
2 = direita, 4 = baixo, 8 = esquerda, como no gen_level_sprites.py).

Atenção: rodar de novo **substitui** as cenas. Ajustes feitos no editor
se perdem; para mudar a geometria, mude aqui e rode de novo (ou pare de
usar o script e passe a editar só no editor).
Com --ascii, só imprime o desenho das salas (# concreto, = viga, ~ fundo,
| parede lisa).

Coordenadas: a célula (cx, cy) ocupa x de cx*16 a cx*16+16 e y de cy*16 a
cy*16+16. `foot(cx, row)` é o ponto dos pés em cima da linha `row`.
"""
import base64
import os
import struct
import sys
import zlib

TS = 16
ROOT = os.path.join(os.path.dirname(__file__), '..', 'my-hero-son')
ROOMS_DIR = 'levels/rooms'

## Atlas do city_tileset (ver gen_level_sprites.py).
FILL_VARIANTS = [(0, 2), (1, 2), (2, 2), (3, 2)]
TOP_VARIANTS = [(0, 3), (1, 3), (2, 3), (3, 3)]
GIRDER_ALONE = (0, 4)
GIRDER_LEFT = (1, 4)
GIRDER_MID = (2, 4)
GIRDER_RIGHT = (3, 4)
GIRDER_LAMP = (4, 4)
UP, RIGHT, DOWN, LEFT = 1, 2, 4, 8

CONCRETE = 'C'
METAL = 'M'

## Cores.
SKY = 'Color(0.098, 0.09, 0.27, 1)'
UNDERGROUND = 'Color(0.06, 0.055, 0.13, 1)'
BACKWALL_TINT = 'Color(0.42, 0.41, 0.58, 1)'


def foot(cx: int, row: int) -> tuple:
    """Pés em cima da linha `row`, no meio da célula `cx`."""
    return (cx * TS + TS // 2, row * TS)


def cell_hash(x: int, y: int, salt: int = 0) -> float:
    """Número fixo entre 0 e 1 por célula (variações sem sorteio)."""
    return (zlib.crc32(f'{x},{y},{salt}'.encode()) % 10000) / 10000.0


class RoomDef:
    def __init__(self, name: str, w: int, h: int, title: str) -> None:
        self.name = name
        self.w = w
        self.h = h
        self.title = title
        self.cells = {}
        self.back = set()
        ## Células cobertas por paredes lisas (SmoothWall, fora do TileMap).
        self.smooth_cells = set()
        self.nodes = []
        self.decor = []
        self.near = []
        ## Fundo de cidade (céu + parallax) alinhado com a rua em `street_y`.
        self.outdoor = True
        self.street_y = 0
        ## Sombra (degradê) por baixo do chão da rua.
        self.shade_y = None
        self.start = None

    # -- geometria ---------------------------------------------------------
    def fill(self, x0: int, y0: int, x1: int, y1: int) -> None:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.cells[(x, y)] = CONCRETE

    def girder(self, x0: int, x1: int, y: int) -> None:
        for x in range(x0, x1 + 1):
            self.cells[(x, y)] = METAL

    def clear(self, x0: int, y0: int, x1: int, y1: int) -> None:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.cells.pop((x, y), None)

    def backwall(self, x0: int, y0: int, x1: int, y1: int, remove: bool = False) -> None:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if remove:
                    self.back.discard((x, y))
                else:
                    self.back.add((x, y))

    def border(self) -> None:
        """Anel de concreto fora da câmera: ninguém sai da sala por fora."""
        for x in range(-1, self.w + 1):
            self.cells[(x, -1)] = CONCRETE
            self.cells[(x, self.h)] = CONCRETE
        for y in range(-1, self.h + 1):
            self.cells[(-1, y)] = CONCRETE
            self.cells[(self.w, y)] = CONCRETE

    # -- objetos -----------------------------------------------------------
    def add(self, text: str) -> None:
        self.nodes.append(text)

    def entry(self, name: str, entry_id: str, pos: tuple, facing: int = 1,
              air: bool = False, checkpoint: bool = False) -> None:
        lines = [f'[node name="{name}" type="Marker2D" parent="."]',
                 f'position = Vector2({pos[0]}, {pos[1]})',
                 'script = ExtResource("entry")',
                 f'entry_id = &"{entry_id}"']
        if facing != 1:
            lines.append(f'facing = {facing}')
        if air:
            lines.append('keep_air_motion = true')
        if checkpoint:
            lines.append('is_checkpoint = true')
        self.add('\n'.join(lines))

    def door(self, name: str, pos: tuple, scene: str, entry_id: str,
             size: tuple = None) -> None:
        """Porta (sem `size`) ou saída de borda (com `size`, sem desenho)."""
        lines = [f'[node name="{name}" parent="." instance=ExtResource("door")]',
                 f'position = Vector2({pos[0]}, {pos[1]})',
                 f'target_scene = "res://{ROOMS_DIR}/{scene}.tscn"',
                 f'target_entry = &"{entry_id}"']
        if size:
            lines.append(f'size = Vector2({size[0]}, {size[1]})')
            lines.append('show_frame = false')
        self.add('\n'.join(lines))

    def edge_door(self, name: str, side: str, row0: int, row1: int, scene: str,
                  entry_id: str) -> None:
        """Saída pela borda esquerda/direita entre as linhas row0 e row1."""
        x = TS // 2 if side == 'left' else self.w * TS - TS // 2
        self.door(name, (x, (row1 + 1) * TS), scene, entry_id, (TS, (row1 - row0 + 1) * TS))

    def soldier(self, name: str, pos: tuple, direction: int = -1) -> None:
        self.add(f'[node name="{name}" parent="." instance=ExtResource("walker")]\n'
                 f'position = Vector2({pos[0]}, {pos[1]})\nstart_direction = {direction}')

    def turret(self, name: str, pos: tuple) -> None:
        self.add(f'[node name="{name}" parent="." instance=ExtResource("turret")]\n'
                 f'position = Vector2({pos[0]}, {pos[1]})')

    def checkpoint(self, name: str, pos: tuple, entry_id: str, facing: int = 1) -> None:
        lines = [f'[node name="{name}" parent="." instance=ExtResource("checkpoint")]',
                 f'position = Vector2({pos[0]}, {pos[1]})',
                 f'entry_id = &"{entry_id}"']
        if facing != 1:
            lines.append(f'facing = {facing}')
        self.add('\n'.join(lines))

    def breakable(self, name: str, cx: int, cy: int, w: int, h: int, persist: str) -> None:
        self.add(f'[node name="{name}" parent="." instance=ExtResource("block")]\n'
                 f'position = Vector2({cx * TS}, {cy * TS})\n'
                 f'block_size = Vector2({w * TS}, {h * TS})\n'
                 f'block_color = Color(0.4, 0.33, 0.36, 1)\n'
                 f'crack_color = Color(0.12, 0.1, 0.16, 1)\n'
                 f'persist_id = &"{persist}"')

    def smooth(self, name: str, cx: int, cy: int, w: int, h: int) -> None:
        """Parede lisa (SmoothWall): só a escalada (garras) sobe nela. Ocupa
        as células sem tiles (a colisão é da própria parede)."""
        self.clear(cx, cy, cx + w - 1, cy + h - 1)
        for y in range(cy, cy + h):
            for x in range(cx, cx + w):
                self.smooth_cells.add((x, y))
        self.add(f'[node name="{name}" parent="." instance=ExtResource("smooth")]\n'
                 f'position = Vector2({cx * TS}, {cy * TS})\n'
                 f'wall_size = Vector2({w * TS}, {h * TS})')

    def capsule(self, name: str, pos: tuple, capsule_id: str) -> None:
        self.add(f'[node name="{name}" parent="." instance=ExtResource("capsule")]\n'
                 f'position = Vector2({pos[0]}, {pos[1]})\n'
                 f'capsule_id = &"{capsule_id}"')

    # -- enfeites (posição = pés no chão) -----------------------------------
    def lamp(self, x: int, y: int) -> None:
        self.decor.append(('lamp', x, y, {}))

    def sprite(self, kind: str, x: int, y: int, flip: bool = False, width: int = 0) -> None:
        self.decor.append((kind, x, y, {'flip': flip, 'width': width}))

    def shop(self, x: int, y: int, dark: bool = False, flip: bool = False) -> None:
        self.near.append((x, y, dark, flip))


## Enfeites: textura, deslocamento (pés no chão), ajuste de y, z.
SPRITES = {
    'car': ('car_wreck', (-60, -33), 1, -1),
    'rubble': ('rubble', (-16, -14), 1, -1),
    'sign_arrow': ('sign_arrow', (-14, -48), 0, -1),
    'sign_danger': ('sign_danger', (-10, -44), 0, -1),
    'barricade': ('barricade', (-16, -20), 0, -1),
    'fence': ('fence', (0, -32), 0, -4),
    'puddle': ('puddle', (-20, -5), 5, 0),
    'puddle_lit': ('puddle_lit', (-20, -5), 5, 0),
    'mine_sign': ('mine_sign', (-12, -32), 0, -1),
}


# ---------------------------------------------------------------------------
# Tiles
# ---------------------------------------------------------------------------
def concrete_atlas(room: RoomDef, x: int, y: int) -> tuple:
    def solid(dx: int, dy: int) -> bool:
        return room.cells.get((x + dx, y + dy)) == CONCRETE
    m = 0
    if solid(0, -1):
        m |= UP
    if solid(1, 0):
        m |= RIGHT
    if solid(0, 1):
        m |= DOWN
    if solid(-1, 0):
        m |= LEFT
    if m == 15:
        r = cell_hash(x, y)
        if r < 0.2:
            return FILL_VARIANTS[int(r / 0.05)]
    if m == 14:
        r = cell_hash(x, y, 1)
        if r < 0.32:
            return TOP_VARIANTS[int(r / 0.08)]
    return (m % 8, m // 8)


def girder_atlas(room: RoomDef, x: int, y: int) -> tuple:
    left = room.cells.get((x - 1, y)) == METAL
    right = room.cells.get((x + 1, y)) == METAL
    if left and right:
        return GIRDER_LAMP if cell_hash(x, y, 2) < 0.17 else GIRDER_MID
    if right:
        return GIRDER_LEFT
    if left:
        return GIRDER_RIGHT
    return GIRDER_ALONE


def tile_data(cells: dict) -> str:
    """PackedByteArray do TileMapLayer: versão (u16) + 12 bytes por célula."""
    raw = bytearray(struct.pack('<H', 0))
    for (x, y) in sorted(cells, key=lambda c: (c[1], c[0])):
        ax, ay = cells[(x, y)]
        raw += struct.pack('<hhHHHH', x, y, 0, ax, ay, 0)
    return base64.b64encode(bytes(raw)).decode()


# ---------------------------------------------------------------------------
# Cena
# ---------------------------------------------------------------------------
EXT = [
    ('Script', 'res://levels/room.gd', 'room'),
    ('Script', 'res://levels/aurora/chegada.gd', 'landing'),
    ('PackedScene', 'res://levels/aurora/relogio/relogio.tscn', 'clock'),
    ('PackedScene', 'res://levels/aurora/avenida/avenida.tscn', 'avenue'),
    ('PackedScene', 'res://entities/enemies/via_norte/falcao.tscn', 'falcon'),
    ('PackedScene', 'res://entities/enemies/via_norte/bateria.tscn', 'battery'),
    ('PackedScene', 'res://entities/enemies/via_norte/vigia.tscn', 'guard'),
    ('PackedScene', 'res://entities/player/player.tscn', 'player'),
    ('PackedScene', 'res://ui/hud/hud.tscn', 'hud'),
    ('TileSet', 'res://assets/tilesets/city_tileset.tres', 'tileset'),
    ('Script', 'res://levels/room_entry.gd', 'entry'),
    ('PackedScene', 'res://levels/props/scene_door.tscn', 'door'),
    ('PackedScene', 'res://levels/props/checkpoint.tscn', 'checkpoint'),
    ('PackedScene', 'res://levels/props/breakable_block.tscn', 'block'),
    ('PackedScene', 'res://levels/props/health_capsule.tscn', 'capsule'),
    ('PackedScene', 'res://levels/props/smooth_wall.tscn', 'smooth'),
    ('PackedScene', 'res://entities/enemies/soldier_walker/soldier_walker.tscn', 'walker'),
    ('PackedScene', 'res://entities/enemies/turret/turret.tscn', 'turret'),
    ('PackedScene', 'res://levels/props/street_lamp.tscn', 'lamp'),
    ('Texture2D', 'res://assets/backgrounds/city_ruins_far.png', 'bg_far'),
    ('Texture2D', 'res://assets/backgrounds/city_ruins_mid.png', 'bg_mid'),
    ('Texture2D', 'res://assets/sprites/props/shop_facade.png', 'shop'),
    ('Texture2D', 'res://assets/sprites/props/shop_facade_dark.png', 'shop_dark'),
] + [('Texture2D', f'res://assets/sprites/props/{tex}.png', tex)
     for tex in sorted({v[0] for v in SPRITES.values()})]


def write_room(room: RoomDef) -> None:
    room.border()
    ground = {}
    for (x, y), kind in room.cells.items():
        ground[(x, y)] = concrete_atlas(room, x, y) if kind == CONCRETE else girder_atlas(room, x, y)
    back = {}
    for (x, y) in room.back:
        if room.cells.get((x, y)) != CONCRETE:
            back[(x, y)] = FILL_VARIANTS[int(cell_hash(x, y, 3) * 4)] if cell_hash(x, y, 4) < 0.25 else (7, 1)

    used = set(['room', 'player', 'hud', 'tileset', 'entry', 'door'])
    body = '\n'.join(room.nodes)
    for _t, _p, rid in EXT:
        if f'ExtResource("{rid}")' in body:
            used.add(rid)
    if room.outdoor:
        used |= {'bg_far', 'bg_mid'}
    for (_x, _y, dark, _f) in room.near:
        used.add('shop_dark' if dark else 'shop')
    for kind, _x, _y, _o in room.decor:
        used.add('lamp' if kind == 'lamp' else SPRITES[kind][0])

    W = room.w * TS
    H = room.h * TS
    out = ['[gd_scene format=3]', '']
    for t, p, rid in EXT:
        if rid in used:
            out.append(f'[ext_resource type="{t}" path="{p}" id="{rid}"]')
    out.append('')
    if room.shade_y is not None:
        out += ['[sub_resource type="Gradient" id="Gradient_shade"]',
                'offsets = PackedFloat32Array(0, 1)',
                'colors = PackedColorArray(0.05, 0.04, 0.12, 0, 0.05, 0.04, 0.12, 0.8)', '',
                '[sub_resource type="GradientTexture2D" id="GradientTexture2D_shade"]',
                'gradient = SubResource("Gradient_shade")', 'width = 8', 'height = 64',
                'fill_to = Vector2(0, 1)', '']
    root = ''.join(part.capitalize() for part in room.name.split('_'))
    out += [f'[node name="{root}" type="Node2D"]',
            'script = ExtResource("room")',
            f'camera_limits = Rect2i(0, 0, {W}, {H})', '']
    margin = 720
    out += ['[node name="Background" type="ColorRect" parent="."]', 'z_index = -10',
            f'offset_left = {-margin}.0', f'offset_top = {-margin}.0',
            f'offset_right = {W + margin}.0', f'offset_bottom = {H + margin}.0',
            'mouse_filter = 2', f'color = {SKY}', '']
    if room.outdoor:
        sy = room.street_y
        out += ['[node name="FarCity" type="Parallax2D" parent="."]', 'z_index = -9',
                'scroll_scale = Vector2(0.15, 1)', 'repeat_size = Vector2(544, 0)', 'repeat_times = 3', '',
                '[node name="Sprite2D" type="Sprite2D" parent="FarCity"]',
                f'position = Vector2(0, {sy - 210})', 'texture = ExtResource("bg_far")', 'centered = false', '',
                '[node name="MidRuins" type="Parallax2D" parent="."]', 'z_index = -8',
                'scroll_scale = Vector2(0.4, 1)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
                '[node name="Sprite2D" type="Sprite2D" parent="MidRuins"]',
                f'position = Vector2(0, {sy - 216})', 'texture = ExtResource("bg_mid")', 'centered = false', '']
        out += ['[node name="Underground" type="ColorRect" parent="."]', 'z_index = -6',
                f'offset_left = {-margin}.0', f'offset_top = {sy}.0',
                f'offset_right = {W + margin}.0', f'offset_bottom = {H + margin}.0',
                'mouse_filter = 2', f'color = {UNDERGROUND}', '']
    if room.near:
        out += ['[node name="NearBuildings" type="Parallax2D" parent="."]', 'z_index = -7',
                'scroll_scale = Vector2(0.9, 1)', '']
        for i, (x, y, dark, flip) in enumerate(room.near):
            out += [f'[node name="Shop{i + 1}" type="Sprite2D" parent="NearBuildings"]',
                    f'position = Vector2({x}, {y})',
                    f'texture = ExtResource("{"shop_dark" if dark else "shop"}")',
                    'centered = false', 'offset = Vector2(-76, -129)']
            if flip:
                out.append('flip_h = true')
            out.append('')
    if back:
        out += ['[node name="BackWall" type="TileMapLayer" parent="."]', 'z_index = -5',
                f'modulate = {BACKWALL_TINT}', f'tile_map_data = PackedByteArray("{tile_data(back)}")',
                'tile_set = ExtResource("tileset")', 'collision_enabled = false', '']
    out += ['[node name="Decor" type="Node2D" parent="."]', '']
    counts = {}
    for kind, x, y, opts in room.decor:
        counts[kind] = counts.get(kind, 0) + 1
        name = ''.join(p.capitalize() for p in kind.split('_')) + str(counts[kind])
        if kind == 'lamp':
            out += [f'[node name="{name}" parent="Decor" instance=ExtResource("lamp")]',
                    f'position = Vector2({x}, {y})', '']
            continue
        tex, off, dy, z = SPRITES[kind]
        out += [f'[node name="{name}" type="Sprite2D" parent="Decor"]', f'z_index = {z}',
                f'position = Vector2({x}, {y + dy})', f'texture = ExtResource("{tex}")',
                'centered = false', f'offset = Vector2({off[0]}, {off[1]})']
        if opts.get('flip'):
            out.append('flip_h = true')
        if opts.get('width'):
            out += ['texture_repeat = 2', 'region_enabled = true',
                    f'region_rect = Rect2(0, 0, {opts["width"]}, 32)']
        out.append('')
    out += ['[node name="Ground" type="TileMapLayer" parent="."]']
    if 'avenue' in used or 'clock' in used:
        out.append('z_index = -2')
    out += [f'tile_map_data = PackedByteArray("{tile_data(ground)}")',
            'tile_set = ExtResource("tileset")', '']
    if room.shade_y is not None:
        out += ['[node name="GroundShade" type="Sprite2D" parent="."]',
                f'position = Vector2(-32, {room.shade_y})',
                f'scale = Vector2({(W + 64) // 8 + 1}, 1.25)',
                'texture = SubResource("GradientTexture2D_shade")', 'centered = false', '']
    out += ['[node name="Player" parent="." instance=ExtResource("player")]',
            f'position = Vector2({room.start[0]}, {room.start[1]})', '']
    for node in room.nodes:
        out += [node, '']
    out += ['[node name="Hud" parent="." instance=ExtResource("hud")]', '']
    path = os.path.join(ROOT, ROOMS_DIR, room.name + '.tscn')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(out))


def ascii_map(room: RoomDef) -> str:
    rows = []
    for y in range(room.h):
        line = ''
        for x in range(room.w):
            kind = room.cells.get((x, y))
            line += '#' if kind == CONCRETE else '=' if kind == METAL else '|' if (x, y) in room.smooth_cells \
                else '~' if (x, y) in room.back else '.'
        rows.append(f'{y:3d} {line}')
    return f'{room.name} ({room.w}x{room.h}) - {room.title}\n' + '\n'.join(rows)


# ---------------------------------------------------------------------------
# Salas
# ---------------------------------------------------------------------------
def room_02() -> RoomDef:
    """Avenida das torres: rua longa com três torres e lugares para se
    proteger; uma passarela de vigas por cima. Sai correndo pela direita."""
    r = RoomDef('room_city_02', 96, 23, 'Avenida das torres')
    r.outdoor = False  # Avenida contém o céu, a rua molhada e as fachadas.
    r.fill(0, 17, 95, 22)
    r.fill(10, 15, 12, 16)            # mureta 1
    r.fill(18, 14, 20, 16)            # pedestal da torre 1
    r.girder(25, 36, 11)              # passarela
    r.fill(37, 15, 38, 16)            # mureta 2
    r.fill(41, 13, 43, 16)            # degrau
    r.fill(44, 9, 48, 16)             # prédio baixo (torre 2 em cima)
    r.fill(49, 13, 51, 16)            # degrau do outro lado (para voltar)
    r.girder(55, 59, 13)
    r.girder(62, 66, 10)
    r.fill(69, 15, 71, 16)            # pedestal da torre 3
    r.fill(76, 15, 77, 16)            # mureta 3
    # Sacada da Central da Polícia por cima da passarela (fora do caminho
    # da rua): sobe-se da passarela ao lado dela; a porta fica no fim.
    r.girder(28, 32, 7)
    r.add('[node name="Avenida" parent="." instance=ExtResource("avenue")]')
    r.start = (56, 272)
    r.add('[node name="ViaductLanding" type="Node2D" parent="."]\n'
          'z_index = -1\nposition = Vector2(0, 272)\nscript = ExtResource("landing")')
    r.entry('EntryFromCity01', 'from_city_01', (56, 272), air=True)
    r.entry('EntryFromCity03', 'from_city_03', foot(91, 17), facing=-1, air=True)
    r.entry('EntryFromPolice', 'from_police', foot(29, 7), facing=-1)
    r.edge_door('DoorToCity01', 'left', 0, 16, 'room_city_01', 'from_city_02')
    r.door('DoorToPolice', foot(32, 7), 'room_police_01', 'from_city')
    r.edge_door('ExitRight', 'right', 6, 16, 'room_city_03', 'from_city_02')
    # Setores separados. A sacada e as três entradas ficam fora do fogo.
    for i, (x, y, left, right, shots, tilt) in enumerate([
            (19, 14, 108, 388, 1, 42), (47, 9, 552, 906, 2, 57), (70, 15, 1000, 1238, 2, 42)], 1):
        r.add(f'[node name="Turret{i}" parent="." instance=ExtResource("battery")]\n'
              f'position = Vector2({foot(x, y)[0]}, {y * TS})\n'
              f'sector = Vector2({left}, {right})\nrounds = {shots}\nmax_below_horizon = {tilt}.0')
    for i, x in enumerate([28, 58, 82], 1):
        cx, cy = foot(x, 17)
        r.add(f'[node name="SoldierWalker{i}" parent="." instance=ExtResource("guard")]\n'
              f'position = Vector2({cx}, {cy})\nsector = Vector2({cx-86}, {cx+86})')
    return r


def room_03() -> RoomDef:
    """Poço do prédio rachado. Galeria, relógio, casa das máquinas e cobertura."""
    r = RoomDef('room_city_03', 40, 140, 'Poço do prédio rachado')
    r.outdoor = False
    r.add('[node name="Relogio" parent="." instance=ExtResource("clock")]')
    r.fill(0, 0, 39, 1)
    r.fill(0, 2, 1, 123)
    r.fill(0, 135, 39, 139)
    r.fill(38, 2, 39, 3)
    r.fill(38, 10, 39, 121)
    # Interrompem a escalada infinita nas fachadas. Os poços têm pega.
    r.smooth('VidroOeste', 1, 2, 1, 45)
    r.smooth('VidroGaleria', 1, 67, 1, 57)
    r.smooth('VidroLeste', 38, 10, 1, 89)

    # Acesso original da Forma Tigre: chaminé de 48 x 144 px.
    r.fill(30, 121, 39, 134)
    r.clear(30, 131, 35, 134)
    r.clear(33, 122, 35, 130)
    r.clear(36, 122, 39, 125)
    r.smooth('SmoothWallLeft', 32, 122, 1, 9)
    r.smooth('SmoothWallRight', 36, 126, 1, 9)
    r.girder(7, 13, 131)
    r.fill(15, 127, 23, 128)
    r.girder(25, 28, 123)
    r.fill(30, 100, 32, 114)
    r.fill(28, 100, 29, 101)

    # Plataformas quebradiças nas filas 92, 73, 29 e 17 vêm da cena Relogio.
    # Cada travessia longa começa num apoio firme, com pista para dash-jump.
    for left, right, row in [(20, 25, 96), (4, 9, 88), (12, 15, 84),
                             (18, 22, 80), (31, 37, 77), (16, 21, 69)]:
        r.girder(left, right, row)
    r.fill(2, 65, 13, 66)
    r.fill(7, 52, 9, 58)
    r.fill(10, 52, 19, 53)
    for left, right, row in [(22, 25, 48), (28, 34, 44), (21, 25, 40),
                             (8, 12, 37), (3, 6, 33), (18, 22, 25),
                             (28, 33, 21), (12, 16, 13)]:
        r.girder(left, right, row)
    r.fill(25, 10, 37, 11)
    r.start = foot(4, 135)
    r.entry('EntryFromCity02', 'from_city_02', r.start, air=True)
    r.entry('EntryFromCity04', 'from_city_04', foot(35, 10), facing=-1, air=True)
    r.entry('EntryFromSecret', 'from_secret', foot(37, 126), facing=-1)
    r.edge_door('ExitLeft', 'left', 124, 134, 'room_city_02', 'from_city_03')
    r.edge_door('ExitTop', 'right', 4, 9, 'room_city_04', 'from_city_03')
    r.edge_door('ExitSecret', 'right', 122, 125, 'room_city_secret', 'from_city_03')
    r.checkpoint('Checkpoint', foot(9, 65), 'climb', facing=-1)
    r.add('[node name="SoldierWalker1" parent="." instance=ExtResource("guard")]\n'
          'position = Vector2(360, 2160)\nsector = Vector2(235, 454)')
    r.add('[node name="Turret1" parent="." instance=ExtResource("battery")]\n'
          'position = Vector2(464, 160)\nsector = Vector2(174, 506)\nrounds = 1')
    # Cada Falcão vigia um apoio firme. A faixa limita também a previsão
    # horizontal do mergulho, mantendo livres o farol e os dois poços.
    # Centro, altura, raio da patrulha, limites da mira, aviso (s).
    patrols = [
        (172, 1998, 35, 116, 219, 0.60),  # primeiro salto, sobre a rua
        (369, 1441, 34, 314, 421, 0.51),  # saída do primeiro poço
        (116, 1311, 30,  68, 165, 0.48),  # inversão diante do relógio
        (302, 1012, 36, 250, 365, 0.48),  # antes do farol
        (248,  737, 51, 169, 318, 0.44),  # casa das máquinas
        (379,  552, 29, 330, 425, 0.43),  # dash para a esquerda
        (322,  319, 32, 276, 377, 0.42),  # última arrancada para a direita
    ]
    for i, (x, y, radius, left, right, warning) in enumerate(patrols, 1):
        r.add(f'[node name="Falcao{i}" parent="." instance=ExtResource("falcon")]\n'
              f'position = Vector2({x}, {y})\nsector = Vector2({left}, {right})\n'
              f'patrol_distance = {radius}.0\nmax_dive_depth = 110.0\n'
              f'warn_time = {warning}\nstart_direction = {1 if i % 2 else -1}')
    return r


def room_04() -> RoomDef:
    """Telhados: prédios com vãos entre eles (cair leva à rua, de onde se
    sobe pelas vigas ou escalando), um prédio com buracos no telhado e, no
    fim, a cratera na rua que leva ao subterrâneo (saída por baixo). No
    alto do prédio 2, a porta da escada para a base aérea (room_airbase_01)."""
    r = RoomDef('room_city_04', 110, 34, 'Telhados')
    r.street_y = 30 * TS
    r.fill(0, 30, 99, 33)             # rua (cratera nas colunas 100-107)
    r.fill(108, 0, 109, 33)           # parede do fim
    r.fill(0, 16, 20, 29)             # prédio 1
    # vão 1 (64 px): quem cai sobe escalando as paredes
    r.fill(25, 14, 40, 29)            # prédio 2
    # vão 2 (96 px): pedra de apoio no meio; quem cai sobe escalando
    r.girder(43, 44, 18)
    r.fill(47, 18, 62, 29)            # prédio 3
    # prédio 4: oco, telhado com dois buracos
    r.fill(63, 16, 84, 17)
    r.clear(68, 16, 70, 17)
    r.clear(76, 16, 78, 17)
    r.fill(63, 18, 64, 29)
    r.fill(83, 18, 84, 25)
    r.backwall(65, 18, 82, 29)
    # escada de incêndio do lado de fora (sobe da rua ao telhado)
    r.girder(92, 94, 26)
    r.girder(88, 90, 22)
    r.girder(85, 87, 19)
    r.start = foot(4, 16)
    r.entry('EntryFromCity03', 'from_city_03', foot(4, 16), air=True)
    r.entry('EntryFromCity05', 'from_city_05', foot(95, 30), facing=-1)
    r.edge_door('ExitLeft', 'left', 10, 15, 'room_city_03', 'from_city_04')
    r.door('ExitCrater', (104 * TS, 34 * TS), 'room_city_05', 'from_city_04', (8 * TS, 3 * TS))
    # No alto do prédio 2: a escada que leva à base aérea (área da Águia).
    r.entry('EntryFromAirbase', 'from_airbase', foot(30, 14))
    r.door('DoorToAirbase', foot(27, 14), 'room_airbase_01', 'from_city')
    r.sprite('sign_arrow', 29 * TS, 14 * TS, True)
    r.turret('Turret1', foot(38, 14))
    r.turret('Turret2', foot(81, 30))
    r.soldier('SoldierWalker1', foot(17, 16))
    r.soldier('SoldierWalker2', foot(56, 18))
    r.soldier('SoldierWalker3', foot(72, 30))
    r.soldier('SoldierWalker4', foot(93, 30))
    r.lamp(30 * TS, 14 * TS)
    r.lamp(58 * TS, 18 * TS)
    r.lamp(92 * TS, 30 * TS)
    r.sprite('rubble', 8 * TS, 16 * TS)
    r.sprite('barricade', 33 * TS, 14 * TS)
    r.sprite('fence', 49 * TS, 18 * TS, width=96)
    r.sprite('rubble', 73 * TS, 16 * TS, True)
    r.sprite('rubble', 79 * TS, 30 * TS)
    r.sprite('car', 22 * TS + 8, 30 * TS)
    r.sprite('sign_danger', 98 * TS, 30 * TS)
    r.sprite('barricade', 99 * TS, 30 * TS, True)
    r.sprite('puddle_lit', 92 * TS, 30 * TS)
    return r


def room_05() -> RoomDef:
    """Passagem subterrânea: túnel de serviço sob a rua. Chega-se caindo da
    cratera; um trecho de teto baixo, uma torre num pedestal e soldados.
    No fim, a escada (porta) sobe para o prédio da arena. No começo, um poço
    no chão (3 células, pula-se por cima) desce para a mina (room_mine_01);
    volta-se pela porta ao pé do poço de lá, que chega ao lado deste."""
    r = RoomDef('room_city_05', 80, 23, 'Passagem subterrânea')
    r.outdoor = False
    r.backwall(0, 0, 79, 16)
    r.fill(0, 0, 79, 5)               # teto
    r.clear(4, 0, 9, 5)               # poço da cratera
    r.fill(0, 17, 79, 22)             # chão
    r.fill(30, 6, 41, 12)             # teto baixo
    r.fill(50, 14, 52, 16)            # pedestal da torre
    r.girder(57, 63, 11)              # cano grosso (plataforma)
    r.fill(70, 6, 79, 8)              # viga do teto perto da saída
    r.clear(22, 17, 24, 22)           # poço da mina
    r.start = foot(10, 17)
    r.entry('EntryFromCity04', 'from_city_04', (7 * TS, 2 * TS), air=True)
    r.entry('EntryFromCity06', 'from_city_06', foot(74, 17), facing=-1)
    r.entry('EntryFromMine01', 'from_mine_01', foot(19, 17), facing=-1)
    r.door('DoorToCity04', foot(1, 17), 'room_city_04', 'from_city_05')
    r.door('DoorToCity06', foot(77, 17), 'room_city_06', 'from_city_05')
    r.door('ExitMine', (23 * TS + TS // 2, 23 * TS), 'room_mine_01', 'from_city_05', (3 * TS, 4 * TS))
    r.turret('Turret1', foot(51, 14))
    r.soldier('SoldierWalker1', foot(14, 17))
    r.soldier('SoldierWalker2', foot(45, 17))
    r.soldier('SoldierWalker3', foot(68, 17))
    r.sprite('sign_arrow', 3 * TS, 17 * TS)
    r.sprite('rubble', 7 * TS, 17 * TS)
    r.sprite('puddle', 15 * TS, 17 * TS)
    r.sprite('barricade', 27 * TS, 17 * TS)
    r.sprite('sign_danger', 29 * TS, 17 * TS)
    r.sprite('puddle', 36 * TS, 17 * TS)
    r.sprite('rubble', 44 * TS, 17 * TS, True)
    r.sprite('puddle_lit', 60 * TS, 17 * TS)
    r.sprite('rubble', 66 * TS, 17 * TS)
    r.sprite('sign_arrow', 75 * TS, 17 * TS)
    r.sprite('mine_sign', 21 * TS, 17 * TS)
    r.lamp(18 * TS, 17 * TS)
    r.lamp(60 * TS, 17 * TS)
    return r


def room_06() -> RoomDef:
    """Prédio da arena: quatro andares ligados por vigas, alternando os
    lados (como uma escada). Torres e soldados nos andares de baixo; o
    último andar é seguro, com o farol e a porta para a selva (que leva
    ao Tigre)."""
    r = RoomDef('room_city_06', 48, 40, 'Prédio da arena')
    r.outdoor = False
    r.backwall(2, 2, 45, 34)
    for x0, y0 in ((10, 4), (24, 4), (16, 13), (30, 13), (12, 21), (26, 21), (18, 29), (32, 29)):
        r.backwall(x0, y0, x0 + 3, y0 + 2, remove=True)
    r.fill(0, 0, 47, 1)               # teto
    r.fill(0, 2, 1, 34)               # paredes
    r.fill(46, 2, 47, 34)
    r.fill(0, 35, 47, 39)             # térreo
    # Cada andar deixa 2 colunas livres ao lado da viga do vão (dá para
    # pular reto ao lado dela sem bater a cabeça no andar de cima).
    r.fill(2, 27, 38, 28)             # 2º andar
    # vigas estreitas nos vãos: dá para pular ao lado delas e subir
    r.girder(41, 42, 31)
    r.fill(9, 19, 45, 20)             # 3º andar
    r.girder(5, 6, 23)
    r.fill(2, 11, 38, 12)             # 4º andar (topo)
    r.girder(41, 42, 15)
    r.start = foot(5, 35)
    r.entry('EntryFromCity05', 'from_city_05', foot(5, 35))
    r.entry('EntryFromJungle01', 'from_jungle_01', foot(8, 11))
    r.door('DoorToCity05', foot(2, 35), 'room_city_05', 'from_city_06')
    # a porta de cima leva à selva (room_jungle_01), que leva ao Tigre
    r.door('DoorToJungle', foot(3, 11), 'room_jungle_01', 'from_city_06')
    r.checkpoint('Checkpoint', foot(22, 11), 'top', facing=-1)
    r.soldier('SoldierWalker1', foot(24, 35))
    r.turret('Turret1', foot(10, 27))
    r.soldier('SoldierWalker2', foot(26, 27), 1)
    r.turret('Turret2', foot(38, 19))
    r.soldier('SoldierWalker3', foot(18, 19))
    r.sprite('rubble', 12 * TS, 35 * TS)
    r.sprite('barricade', 36 * TS, 35 * TS)
    r.sprite('rubble', 20 * TS, 27 * TS, True)
    r.sprite('sign_danger', 37 * TS, 27 * TS)
    r.sprite('rubble', 30 * TS, 19 * TS)
    r.sprite('sign_arrow', 6 * TS, 11 * TS)
    r.sprite('rubble', 34 * TS, 11 * TS)
    r.lamp(14 * TS, 11 * TS)
    r.lamp(30 * TS, 11 * TS)
    return r


def room_secret() -> RoomDef:
    """Sala secreta no alto da chaminé lisa da 03 (só a escalada chega):
    um depósito escondido com a cápsula de energia (vida máxima +4)."""
    r = RoomDef('room_city_secret', 40, 23, 'Depósito escondido')
    r.outdoor = False
    r.backwall(0, 4, 37, 16)
    r.fill(0, 0, 39, 3)               # teto
    r.fill(0, 4, 9, 12)               # teto do corredor de entrada
    r.fill(0, 17, 39, 22)             # chão
    r.fill(38, 4, 39, 16)             # parede do fundo
    r.fill(23, 15, 28, 16)            # pedestal da cápsula
    r.start = foot(4, 17)
    r.entry('EntryFromCity03', 'from_city_03', foot(4, 17))
    r.edge_door('ExitLeft', 'left', 13, 16, 'room_city_03', 'from_secret')
    r.capsule('HealthCapsule', (26 * TS, 15 * TS - 20), 'capsule_city_secret')
    r.sprite('rubble', 14 * TS, 17 * TS)
    r.sprite('rubble', 34 * TS, 17 * TS, True)
    r.lamp(18 * TS, 17 * TS)
    r.lamp(33 * TS, 17 * TS)
    return r


ROOMS = [room_02, room_03, room_04, room_05, room_06, room_secret]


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
