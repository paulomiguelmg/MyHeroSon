"""Monta as salas da selva (cidade tomada pela selva), entre o prédio da
arena (room_city_06) e a arena do Tigre: room_jungle_01 a 05. Também
escreve os enfeites de selva da arena do Tigre (levels/props/jungle_arena_decor.tscn).

Uso: python tools/build_jungle_rooms.py [--ascii]

Igual ao tools/build_area_rooms.py (de onde vêm RoomDef, foot e as regras
de geometria), mas com o TileSet da selva (jungle_tileset.tres) e quatro
materiais: concreto com musgo (#), terra com raízes (%), casca de árvore
(|) e galho (=, plataforma fina de mão única: dá para subir por baixo).
As bordas são escolhidas pelos vizinhos sólidos de qualquer material,
então concreto e terra emendam sem contorno no meio.

Atenção: rodar de novo **substitui** as cenas (ajustes feitos no editor se
perdem). Com --ascii, só imprime o desenho das salas.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from build_area_rooms import ROOMS_DIR, ROOT, TS, RoomDef, cell_hash, foot, tile_data  # noqa: E402

CONCRETE = 'C'
EARTH = 'E'
BARK = 'B'
BRANCH = 'W'
SOLID = (CONCRETE, EARTH, BARK)
UP, RIGHT, DOWN, LEFT = 1, 2, 4, 8

## Atlas do jungle_tileset (ver gen_jungle_sprites.py): linha das 16
## máscaras e linha das variações de cada material.
MASK_ROW = {CONCRETE: 0, EARTH: 3, BARK: 6}
VARIANT_ROW = {CONCRETE: 2, EARTH: 5, BARK: 8}
BRANCH_ROW = 9
BRANCH_ALONE, BRANCH_LEFT, BRANCH_MID, BRANCH_RIGHT, BRANCH_LEAVES = range(5)
VARIANT_CHANCE = 0.18
LEAVES_CHANCE = 0.25

## Cores (céu = topo da camada de longe; chão = azul-petróleo bem escuro).
SKY = 'Color(0.184, 0.294, 0.259, 1)'
UNDERGROUND = 'Color(0.04, 0.075, 0.075, 1)'
BACKWALL_TINT = 'Color(0.62, 0.72, 0.68, 1)'
FIREFLY_AMOUNT_PER_SCREEN = 10
SCREEN_W = 640
SCREEN_H = 360


class JungleRoom(RoomDef):
    def __init__(self, name: str, w: int, h: int, title: str) -> None:
        super().__init__(name, w, h, title)
        self.vines = []
        self.front = []
        self.trees = []
        self.canopies = []

    # -- geometria ---------------------------------------------------------
    def fill(self, x0: int, y0: int, x1: int, y1: int, kind: str = CONCRETE) -> None:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.cells[(x, y)] = kind

    def earth(self, x0: int, y0: int, x1: int, y1: int) -> None:
        self.fill(x0, y0, x1, y1, EARTH)

    def bark(self, x0: int, y0: int, x1: int, y1: int) -> None:
        self.fill(x0, y0, x1, y1, BARK)

    def branch(self, x0: int, x1: int, y: int) -> None:
        for x in range(x0, x1 + 1):
            self.cells[(x, y)] = BRANCH

    def border(self) -> None:
        for x in range(-1, self.w + 1):
            self.cells.setdefault((x, -1), EARTH)
            self.cells.setdefault((x, self.h), EARTH)
        for y in range(-1, self.h + 1):
            self.cells.setdefault((-1, y), EARTH)
            self.cells.setdefault((self.w, y), EARTH)

    # -- enfeites ------------------------------------------------------------
    def spitter(self, name: str, pos: tuple) -> None:
        """Planta cuspidora (JungleSpitter), pés em `pos` (chão ou galho)."""
        self.add(f'[node name="{name}" parent="." instance=ExtResource("spitter")]\n'
                 f'position = Vector2({pos[0]}, {pos[1]})')

    def vine(self, x: int, y_top: int, length: int, variant: int = 0) -> None:
        """Cipó pendurado a partir de y_top (px), com `length` px e a ponta."""
        self.vines.append((x, y_top, length, variant % 3))

    def foliage(self, x: int, y: int, flip: bool = False) -> None:
        """Folhagem da frente (passa na frente do herói): pés no chão em y."""
        self.front.append((x, y, flip))

    def canopy(self, x: int, y: int, flip: bool = False) -> None:
        """Copa de folhas centrada em x, com o meio da base em y."""
        self.canopies.append((x, y, flip))

    def tree(self, x: int, y: int, flip: bool = False) -> None:
        """Árvore gigante atrás da ação (pés no chão em y)."""
        self.trees.append((x, y, flip))


## Enfeites: textura, deslocamento (pés no chão), ajuste de y, z.
SPRITES = {
    'car': ('jungle_car', (-60, -39), 1, -1),
    'fern': ('jungle_fern', (-16, -24), 1, -1),
    'roots': ('jungle_roots', (-24, -14), 1, -1),
    'sign': ('jungle_sign', (-14, -44), 0, -1),
    'mushrooms': ('jungle_mushrooms', (-10, -12), 0, -1),
    'rubble': ('rubble', (-16, -14), 1, -1),
}
TREE_SIZE = (128, 192)
CANOPY_SIZE = (112, 56)


# ---------------------------------------------------------------------------
# Tiles
# ---------------------------------------------------------------------------
def solid_atlas(room: JungleRoom, x: int, y: int, kind: str) -> tuple:
    def solid(dx: int, dy: int) -> bool:
        return room.cells.get((x + dx, y + dy)) in SOLID
    m = 0
    if solid(0, -1):
        m |= UP
    if solid(1, 0):
        m |= RIGHT
    if solid(0, 1):
        m |= DOWN
    if solid(-1, 0):
        m |= LEFT
    r = cell_hash(x, y, 7)
    if m == 15 and r < VARIANT_CHANCE:
        return (int(r / VARIANT_CHANCE * 4), VARIANT_ROW[kind])
    if m == 14 and r < VARIANT_CHANCE:
        return (4 + int(r / VARIANT_CHANCE * 4), VARIANT_ROW[kind])
    return (m % 8, MASK_ROW[kind] + m // 8)


def branch_atlas(room: JungleRoom, x: int, y: int) -> tuple:
    left = room.cells.get((x - 1, y)) in (BRANCH, BARK)
    right = room.cells.get((x + 1, y)) in (BRANCH, BARK)
    if left and right:
        return (BRANCH_LEAVES if cell_hash(x, y, 2) < LEAVES_CHANCE else BRANCH_MID, BRANCH_ROW)
    if right:
        return (BRANCH_LEFT, BRANCH_ROW)
    if left:
        return (BRANCH_RIGHT, BRANCH_ROW)
    return (BRANCH_ALONE, BRANCH_ROW)


# ---------------------------------------------------------------------------
# Cena
# ---------------------------------------------------------------------------
EXT = [
    ('Script', 'res://levels/room.gd', 'room'),
    ('PackedScene', 'res://entities/player/player.tscn', 'player'),
    ('PackedScene', 'res://ui/hud/hud.tscn', 'hud'),
    ('TileSet', 'res://assets/tilesets/jungle_tileset.tres', 'tileset'),
    ('Script', 'res://levels/room_entry.gd', 'entry'),
    ('PackedScene', 'res://levels/props/scene_door.tscn', 'door'),
    ('PackedScene', 'res://levels/props/checkpoint.tscn', 'checkpoint'),
    ('PackedScene', 'res://entities/enemies/soldier_walker/soldier_walker.tscn', 'walker'),
    ('PackedScene', 'res://entities/enemies/turret/turret.tscn', 'turret'),
    ('PackedScene', 'res://entities/enemies/jungle_spitter/jungle_spitter.tscn', 'spitter'),
    ('PackedScene', 'res://levels/props/jungle_fireflies.tscn', 'fireflies'),
    ('PackedScene', 'res://levels/props/smooth_wall.tscn', 'smooth'),
    ('PackedScene', 'res://entities/bosses/jungle_mother/boss_jungle_mother.tscn', 'mother'),
    ('PackedScene', 'res://levels/props/vine_gate.tscn', 'vine_gate'),
    ('Script', 'res://levels/subboss_encounter.gd', 'encounter'),
    ('Texture2D', 'res://assets/backgrounds/jungle_ruins_far.png', 'bg_far'),
    ('Texture2D', 'res://assets/backgrounds/jungle_ruins_mid.png', 'bg_mid'),
    ('Texture2D', 'res://assets/sprites/props/jungle_vine.png', 'vine'),
    ('Texture2D', 'res://assets/sprites/props/jungle_vine_tip.png', 'vine_tip'),
    ('Texture2D', 'res://assets/sprites/props/jungle_foliage_front.png', 'foliage'),
    ('Texture2D', 'res://assets/sprites/props/jungle_tree.png', 'tree'),
    ('Texture2D', 'res://assets/sprites/props/jungle_canopy.png', 'canopy'),
] + [('Texture2D', f'res://assets/sprites/props/{tex}.png', tex)
     for tex in sorted({v[0] for v in SPRITES.values()})]

VINE_WIDTH = 12
VINE_TIP_HEIGHT = 16


def parallax_nodes(street_y: int) -> list:
    """Céu e cidade engolida ao longe (0,15) e ruínas com copas (0,4)."""
    return ['[node name="FarJungle" type="Parallax2D" parent="."]', 'z_index = -9',
            'scroll_scale = Vector2(0.15, 1)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
            '[node name="Sprite2D" type="Sprite2D" parent="FarJungle"]',
            f'position = Vector2(0, {street_y - 300})', 'texture = ExtResource("bg_far")', 'centered = false', '',
            '[node name="MidJungle" type="Parallax2D" parent="."]', 'z_index = -8',
            'scroll_scale = Vector2(0.4, 1)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
            '[node name="Sprite2D" type="Sprite2D" parent="MidJungle"]',
            f'position = Vector2(0, {street_y - 200})', 'texture = ExtResource("bg_mid")', 'centered = false', '']


def decor_nodes(room: JungleRoom, parent: str) -> list:
    """Árvores do fundo, enfeites de chão e cipós (filhos de `parent`)."""
    out = []
    for i, (x, y, flip) in enumerate(room.trees):
        out += [f'[node name="Tree{i + 1}" type="Sprite2D" parent="{parent}"]', 'z_index = -4',
                f'position = Vector2({x}, {y})', 'texture = ExtResource("tree")', 'centered = false',
                f'offset = Vector2({-TREE_SIZE[0] // 2}, {-TREE_SIZE[1]})']
        if flip:
            out.append('flip_h = true')
        out.append('')
    for i, (x, y, flip) in enumerate(room.canopies):
        out += [f'[node name="Canopy{i + 1}" type="Sprite2D" parent="{parent}"]', 'z_index = -2',
                f'position = Vector2({x}, {y})', 'texture = ExtResource("canopy")', 'centered = false',
                f'offset = Vector2({-CANOPY_SIZE[0] // 2}, {-CANOPY_SIZE[1] + 8})']
        if flip:
            out.append('flip_h = true')
        out.append('')
    counts = {}
    for kind, x, y, opts in room.decor:
        counts[kind] = counts.get(kind, 0) + 1
        name = kind.capitalize() + str(counts[kind])
        tex, off, dy, z = SPRITES[kind]
        out += [f'[node name="{name}" type="Sprite2D" parent="{parent}"]', f'z_index = {z}',
                f'position = Vector2({x}, {y + dy})', f'texture = ExtResource("{tex}")',
                'centered = false', f'offset = Vector2({off[0]}, {off[1]})']
        if opts.get('flip'):
            out.append('flip_h = true')
        out.append('')
    for i, (x, y_top, length, variant) in enumerate(room.vines):
        body = max(0, length - VINE_TIP_HEIGHT)
        out += [f'[node name="Vine{i + 1}" type="Sprite2D" parent="{parent}"]', 'z_index = -3',
                f'position = Vector2({x - VINE_WIDTH // 2}, {y_top})', 'texture = ExtResource("vine")',
                'centered = false', 'texture_repeat = 2', 'region_enabled = true',
                f'region_rect = Rect2({variant * VINE_WIDTH}, {int(cell_hash(x, y_top) * 64)}, {VINE_WIDTH}, {body})', '',
                f'[node name="Tip" type="Sprite2D" parent="{parent}/Vine{i + 1}"]',
                f'position = Vector2(0, {body})', 'texture = ExtResource("vine_tip")', 'centered = false',
                'region_enabled = true', f'region_rect = Rect2({variant * VINE_WIDTH}, 0, {VINE_WIDTH}, {VINE_TIP_HEIGHT})', '']
    return out


def front_nodes(room: JungleRoom) -> list:
    """Folhagem na frente do herói: baixinha (só cobre os pés) e um pouco
    transparente, para nunca esconder um inimigo ou um tiro."""
    if not room.front:
        return []
    out = ['[node name="FrontLeaves" type="Node2D" parent="."]', 'z_index = 6',
           'modulate = Color(1, 1, 1, 0.9)', '']
    for i, (x, y, flip) in enumerate(room.front):
        out += [f'[node name="Leaves{i + 1}" type="Sprite2D" parent="FrontLeaves"]',
                f'position = Vector2({x}, {y + 8})', 'texture = ExtResource("foliage")',
                'centered = false', 'offset = Vector2(-32, -40)']
        if flip:
            out.append('flip_h = true')
        out.append('')
    return out


def fireflies_node(room: JungleRoom) -> list:
    W, H = room.w * TS, room.h * TS
    amount = max(8, int(FIREFLY_AMOUNT_PER_SCREEN * (W * H) / (SCREEN_W * SCREEN_H)))
    return ['[node name="Fireflies" parent="." instance=ExtResource("fireflies")]',
            f'position = Vector2({W // 2}, {H // 2})', f'amount = {amount}',
            f'emission_rect_extents = Vector2({W // 2}, {H // 2})', '']


def write_room(room: JungleRoom) -> None:
    room.border()
    ground = {}
    for (x, y), kind in room.cells.items():
        ground[(x, y)] = branch_atlas(room, x, y) if kind == BRANCH else solid_atlas(room, x, y, kind)
    back = {}
    for (x, y) in room.back:
        if room.cells.get((x, y)) not in SOLID:
            back[(x, y)] = (int(cell_hash(x, y, 3) * 4), VARIANT_ROW[CONCRETE]) \
                if cell_hash(x, y, 4) < 0.25 else (7, MASK_ROW[CONCRETE] + 1)

    used = {'room', 'player', 'hud', 'tileset', 'entry', 'door', 'fireflies', 'bg_far', 'bg_mid'}
    body = '\n'.join(room.nodes)
    for _t, _p, rid in EXT:
        if f'ExtResource("{rid}")' in body:
            used.add(rid)
    for kind, _x, _y, _o in room.decor:
        used.add(SPRITES[kind][0])
    if room.vines:
        used |= {'vine', 'vine_tip'}
    if room.front:
        used.add('foliage')
    if room.trees:
        used.add('tree')
    if room.canopies:
        used.add('canopy')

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
                'colors = PackedColorArray(0.03, 0.07, 0.07, 0, 0.03, 0.07, 0.07, 0.8)', '',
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
    out += parallax_nodes(room.street_y)
    out += ['[node name="Underground" type="ColorRect" parent="."]', 'z_index = -6',
            f'offset_left = {-margin}.0', f'offset_top = {room.street_y}.0',
            f'offset_right = {W + margin}.0', f'offset_bottom = {H + margin}.0',
            'mouse_filter = 2', f'color = {UNDERGROUND}', '']
    if back:
        out += ['[node name="BackWall" type="TileMapLayer" parent="."]', 'z_index = -5',
                f'modulate = {BACKWALL_TINT}', f'tile_map_data = PackedByteArray("{tile_data(back)}")',
                'tile_set = ExtResource("tileset")', 'collision_enabled = false', '']
    out += ['[node name="Decor" type="Node2D" parent="."]', '']
    out += decor_nodes(room, 'Decor')
    out += ['[node name="Ground" type="TileMapLayer" parent="."]',
            f'tile_map_data = PackedByteArray("{tile_data(ground)}")',
            'tile_set = ExtResource("tileset")', '']
    if room.shade_y is not None:
        out += ['[node name="GroundShade" type="Sprite2D" parent="."]',
                f'position = Vector2(-32, {room.shade_y})',
                f'scale = Vector2({(W + 64) // 8 + 1}, 1.25)',
                'texture = SubResource("GradientTexture2D_shade")', 'centered = false', '']
    out += fireflies_node(room)
    out += ['[node name="Player" parent="." instance=ExtResource("player")]',
            f'position = Vector2({room.start[0]}, {room.start[1]})', '']
    for node in room.nodes:
        out += [node, '']
    out += front_nodes(room)
    out += ['[node name="Hud" parent="." instance=ExtResource("hud")]', '']
    path = os.path.join(ROOT, ROOMS_DIR, room.name + '.tscn')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(out))


def ascii_map(room: JungleRoom) -> str:
    chars = {CONCRETE: '#', EARTH: '%', BARK: '|', BRANCH: '='}
    rows = []
    for y in range(room.h):
        line = ''
        for x in range(room.w):
            kind = room.cells.get((x, y))
            line += chars.get(kind, '~' if (x, y) in room.back else '.')
        rows.append(f'{y:3d} {line}')
    return f'{room.name} ({room.w}x{room.h}) - {room.title}\n' + '\n'.join(rows)


# ---------------------------------------------------------------------------
# Salas
# ---------------------------------------------------------------------------
def jungle_01() -> JungleRoom:
    """Avenida engolida: a rua da cidade vai sumindo sob a terra e as raízes.
    Uma árvore gigante cresceu no meio da avenida (passa-se por baixo, entre
    as raízes, ou por cima, pelos galhos). Sai correndo pela direita."""
    r = JungleRoom('room_jungle_01', 90, 23, 'Avenida engolida')
    r.street_y = 17 * TS
    r.shade_y = r.street_y + 24
    r.fill(0, 17, 34, 22)                 # asfalto/concreto velho
    r.earth(35, 17, 89, 22)               # a selva tomou o resto
    r.fill(12, 15, 15, 16)                # mureta rachada
    r.earth(24, 16, 30, 16)               # monte de terra e raízes
    r.fill(38, 13, 41, 16)                # prédio baixo (torre em cima)
    # árvore gigante: tronco com um arco entre as raízes (passagem por baixo)
    r.bark(50, 3, 54, 12)
    r.bark(49, 12, 49, 12)                # raízes do arco
    r.bark(55, 12, 55, 12)
    r.branch(43, 49, 10)                  # galho da esquerda (sobe-se pelo prédio)
    r.branch(55, 62, 11)                  # galho da direita (sobe-se pelas raízes)
    r.canopy(52 * TS + 8, 3 * TS)          # copa por cima do tronco
    r.earth(66, 15, 69, 16)               # raízes altas
    r.earth(76, 14, 79, 16)               # pedestal de terra (torre)
    r.start = foot(4, 17)
    r.entry('EntryFromCity06', 'from_city_06', foot(4, 17))
    r.entry('EntryFromJungle02', 'from_jungle_02', foot(86, 17), facing=-1, air=True)
    r.door('DoorToCity06', foot(1, 17), 'room_city_06', 'from_jungle_01')
    r.edge_door('ExitRight', 'right', 6, 16, 'room_jungle_02', 'from_jungle_01')
    r.turret('Turret1', foot(40, 13))
    r.turret('Turret2', foot(78, 14))
    r.soldier('SoldierWalker1', foot(20, 17))
    r.soldier('SoldierWalker2', foot(46, 17))
    r.soldier('SoldierWalker3', foot(72, 17))
    r.soldier('SoldierWalker4', foot(59, 11), 1)
    r.spitter('JungleSpitter1', foot(47, 10))   # no galho da esquerda
    r.tree(9 * TS, 17 * TS)
    r.tree(33 * TS, 17 * TS, True)
    r.tree(70 * TS, 17 * TS)
    r.sprite('sign', 7 * TS, 17 * TS)
    r.sprite('car', 30 * TS, 17 * TS)
    r.sprite('rubble', 17 * TS, 17 * TS)
    r.sprite('fern', 23 * TS, 16 * TS)
    r.sprite('roots', 36 * TS, 17 * TS)
    r.sprite('mushrooms', 52 * TS, 17 * TS)
    r.sprite('fern', 57 * TS, 17 * TS, True)
    r.sprite('roots', 64 * TS, 17 * TS, True)
    r.sprite('fern', 82 * TS, 17 * TS)
    r.sprite('mushrooms', 85 * TS, 17 * TS)
    for x, top, length, v in ((44 * TS, 10 * TS + 8, 72, 0), (47 * TS, 10 * TS + 8, 40, 1),
                              (58 * TS, 11 * TS + 8, 56, 2), (61 * TS, 11 * TS + 8, 40, 0),
                              (52 * TS, 3 * TS, 64, 1), (26 * TS, -8, 120, 2), (68 * TS, -8, 96, 1)):
        r.vine(x, top, length, v)
    r.foliage(3 * TS, 17 * TS)
    r.foliage(33 * TS, 17 * TS, True)
    r.foliage(64 * TS, 17 * TS)
    r.foliage(88 * TS, 17 * TS, True)
    return r


def jungle_02() -> JungleRoom:
    """Prédio tomado: por dentro de um prédio em que uma árvore cresceu.
    Galhos em zigue-zague, um poço entre o tronco e a parede (escalada de
    parede obrigatória) e o farol `hollow` no meio. Sai no alto, à direita."""
    r = JungleRoom('room_jungle_02', 40, 48, 'Prédio tomado')
    r.street_y = 43 * TS
    r.backwall(0, 2, 39, 42)
    for x0, y0 in ((5, 4), (14, 26), (24, 12), (6, 30), (20, 36)):
        r.backwall(x0, y0, x0 + 3, y0 + 2, remove=True)   # janelas quebradas
    r.fill(0, 0, 39, 1)                   # teto
    r.fill(0, 2, 1, 36)                   # parede esquerda (abre embaixo: saída)
    r.fill(38, 2, 39, 3)                  # parede direita acima da saída
    r.fill(38, 10, 39, 42)                # parede direita
    r.earth(0, 43, 39, 47)                # chão (terra invadiu o térreo)
    # subida de baixo: galhos de 64 em 64 px até a laje sob o tronco
    r.branch(7, 12, 39)
    r.branch(15, 20, 35)
    r.fill(23, 31, 37, 32)                # laje rachada
    # tronco da árvore (dentro do prédio); entre ele e a parede, o poço
    r.bark(30, 20, 32, 26)
    r.earth(18, 20, 29, 21)               # laje do farol, coberta de terra
    # parte de cima: galhos para a esquerda e de volta à direita
    r.branch(12, 16, 16)
    r.branch(6, 10, 12)
    r.branch(12, 24, 8)
    r.fill(27, 10, 37, 11)                # chão da saída
    r.start = foot(4, 43)
    r.entry('EntryFromJungle01', 'from_jungle_01', foot(4, 43), air=True)
    r.entry('EntryFromJungle03', 'from_jungle_03', foot(35, 10), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 37, 42, 'room_jungle_01', 'from_jungle_02')
    r.edge_door('ExitTop', 'right', 4, 9, 'room_jungle_03', 'from_jungle_02')
    r.checkpoint('Checkpoint', foot(22, 20), 'hollow')
    r.soldier('SoldierWalker1', foot(24, 43))
    r.soldier('SoldierWalker2', foot(26, 31), 1)
    r.turret('Turret1', foot(34, 10))
    r.spitter('JungleSpitter1', foot(7, 12))    # galho da esquerda, no alto
    r.sprite('roots', 12 * TS, 43 * TS)
    r.sprite('fern', 33 * TS, 43 * TS)
    r.sprite('mushrooms', 29 * TS, 43 * TS)
    r.sprite('rubble', 35 * TS, 31 * TS, True)
    r.sprite('fern', 19 * TS, 20 * TS)
    r.sprite('mushrooms', 27 * TS, 20 * TS)
    r.sprite('rubble', 31 * TS, 10 * TS)
    r.sprite('sign', 29 * TS, 10 * TS)
    for x, top, length, v in ((8 * TS, 32, 96, 0), (19 * TS, 32, 64, 1), (33 * TS, 64, 120, 2),
                              (36 * TS, 64, 72, 0), (9 * TS, 39 * TS + 8, 48, 1),
                              (18 * TS, 35 * TS + 8, 56, 2), (14 * TS, 16 * TS + 8, 40, 0),
                              (31 * TS, 28 * TS, 40, 1)):
        r.vine(x, top, length, v)
    r.foliage(30 * TS, 43 * TS)
    return r


def jungle_03() -> JungleRoom:
    """Copas: caminho pelos galhos no alto, de tronco em tronco. Quem cai vai
    para o chão da floresta e sobe de volta por galhos pendurados nos
    troncos. No fim, desce para a direita."""
    r = JungleRoom('room_jungle_03', 100, 30, 'Copas')
    r.street_y = 26 * TS
    r.shade_y = r.street_y + 24
    r.fill(0, 10, 12, 29)                 # ruína onde se chega (alto)
    r.earth(13, 26, 84, 29)               # chão da floresta
    r.fill(81, 23, 84, 25)                # entulho (degrau para a direita)
    r.earth(85, 20, 99, 29)               # chão da saída
    # troncos, com o caminho de galhos por cima
    for x0, top, walk in ((18, 11, (13, 26)), (35, 11, (31, 42)), (51, 13, (47, 58)), (67, 11, (63, 74))):
        r.bark(x0, top, x0 + 2, 25)
        r.branch(walk[0], walk[1], top - 1)
    r.branch(78, 84, 14)                  # descida
    r.branch(86, 89, 17)                  # degrau de volta
    # galhos pendurados nos troncos: quem cai sobe por eles
    # (mão única: pula-se reto através deles, de 48 a 64 px por vez)
    for rungs in (((14, 16, 22), (13, 15, 18), (14, 16, 14)),
                  ((31, 33, 22), (32, 34, 18), (31, 33, 14)),
                  ((47, 49, 23), (48, 50, 19), (47, 49, 16)),
                  ((63, 65, 22), (64, 66, 18), (63, 65, 14))):
        for a, b, y in rungs:
            r.branch(a, b, y)
    r.start = foot(4, 10)
    r.entry('EntryFromJungle02', 'from_jungle_02', foot(4, 10), air=True)
    r.entry('EntryFromJungle04', 'from_jungle_04', foot(95, 20), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 4, 9, 'room_jungle_02', 'from_jungle_03')
    r.edge_door('ExitRight', 'right', 14, 19, 'room_jungle_04', 'from_jungle_03')
    r.soldier('SoldierWalker1', foot(38, 10))
    r.turret('Turret1', foot(56, 12))
    r.soldier('SoldierWalker2', foot(70, 10), 1)
    r.soldier('SoldierWalker3', foot(44, 26))
    r.soldier('SoldierWalker4', foot(93, 20))
    r.spitter('JungleSpitter1', foot(56, 26))   # chão da floresta, cospe nos galhos
    r.tree(27 * TS, 26 * TS, True)
    r.tree(60 * TS, 26 * TS)
    for x0 in (19, 36, 52, 68):           # copas no alto, acima dos troncos
        r.canopy(x0 * TS + 8, 7 * TS, x0 % 2 == 0)
    r.sprite('sign', 9 * TS, 10 * TS)
    r.sprite('rubble', 6 * TS, 10 * TS, True)
    r.sprite('fern', 25 * TS, 26 * TS)
    r.sprite('roots', 42 * TS, 26 * TS)
    r.sprite('mushrooms', 46 * TS, 26 * TS)
    r.sprite('fern', 60 * TS, 26 * TS, True)
    r.sprite('roots', 76 * TS, 26 * TS, True)
    r.sprite('mushrooms', 83 * TS, 23 * TS)
    r.sprite('fern', 91 * TS, 20 * TS)
    for x, top, length, v in ((15 * TS, 10 * TS + 8, 56, 0), (24 * TS, 10 * TS + 8, 88, 1),
                              (33 * TS, 10 * TS + 8, 72, 2), (41 * TS, 10 * TS + 8, 104, 0),
                              (49 * TS, 12 * TS + 8, 64, 1), (57 * TS, 12 * TS + 8, 96, 2),
                              (65 * TS, 10 * TS + 8, 56, 0), (73 * TS, 10 * TS + 8, 112, 1),
                              (80 * TS, 14 * TS + 8, 48, 2), (29 * TS, -8, 104, 2),
                              (45 * TS, -8, 120, 1), (61 * TS, -8, 96, 0), (77 * TS, -8, 120, 2)):
        r.vine(x, top, length, v)
    r.foliage(22 * TS, 26 * TS)
    r.foliage(48 * TS, 26 * TS, True)
    r.foliage(78 * TS, 26 * TS)
    return r


def jungle_04() -> JungleRoom:
    """Clareira: um espaço largo e plano no meio das árvores, onde mora o
    subchefe da Selva, a Planta-mãe (enraizada no lado direito). Ao entrar
    no meio da clareira, paredes de cipós fecham as saídas e a luta começa;
    na vitória elas abrem e fica a marca `subboss_jungle_mother`. O farol
    `clearing` fica na entrada, fora da luta. No alto, à esquerda, uma
    saliência que só se alcança escalando a parede lisa pendurada embaixo
    dela (Forma Tigre); hoje só tem cogumelos, um lugar pronto para um
    prêmio futuro."""
    r = JungleRoom('room_jungle_04', 72, 23, 'Clareira')
    r.street_y = 17 * TS
    r.shade_y = r.street_y + 24
    r.earth(0, 17, 71, 22)                # chão da clareira
    r.bark(0, 0, 2, 10)                   # árvore da esquerda (acima da saída)
    r.bark(69, 0, 71, 10)                 # árvore da direita
    r.earth(3, 0, 68, 1)                  # copa por cima
    r.earth(3, 7, 7, 7)                   # saliência alta (só escalando)
    # parede lisa pendurada na saliência (96 px; por baixo passa o herói):
    # do galho ao lado, só a escalada sobe
    r.smooth('SmoothWall', 8, 7, 1, 6)
    r.branch(9, 13, 13)                   # galho baixo da esquerda
    # galho no meio da luta: dele o tiro reto acerta o núcleo da Planta-mãe
    r.branch(MOTHER_BRANCH[0], MOTHER_BRANCH[1], 13)
    r.start = foot(4, 17)
    r.entry('EntryFromJungle03', 'from_jungle_03', foot(4, 17), air=True)
    r.entry('EntryFromJungle05', 'from_jungle_05', foot(67, 17), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 11, 16, 'room_jungle_03', 'from_jungle_04')
    r.edge_door('ExitRight', 'right', 11, 16, 'room_jungle_05', 'from_jungle_04')
    r.checkpoint('Checkpoint', foot(12, 17), 'clearing')
    mother_subboss(r)
    r.tree(18 * TS, 17 * TS)
    r.sprite('mushrooms', 4 * TS, 7 * TS)
    r.sprite('mushrooms', 6 * TS, 7 * TS)
    r.sprite('fern', 9 * TS, 17 * TS)
    r.sprite('roots', 20 * TS, 17 * TS)
    r.sprite('car', 36 * TS, 17 * TS)
    r.sprite('roots', 49 * TS, 17 * TS, True)
    r.sprite('fern', 66 * TS, 17 * TS, True)
    for x, top, length, v in ((5 * TS, 24, 64, 0), (11 * TS, 24, 136, 1), (20 * TS, 24, 88, 2),
                              (29 * TS, 24, 56, 0), (38 * TS, 24, 104, 1), (47 * TS, 24, 72, 2),
                              (56 * TS, 24, 128, 0), (62 * TS, 24, 64, 1), (66 * TS, 24, 96, 2)):
        r.vine(x, top, length, v)
    r.foliage(6 * TS, 17 * TS)
    r.foliage(67 * TS, 17 * TS, True)
    return r


## Luta da Planta-mãe na clareira (colunas e linhas em células de 16 px).
MOTHER_COL = 59              # pés da Planta-mãe (enraizada, olhando para a esquerda)
MOTHER_GATES = (26, 63)      # colunas das paredes de cipós (esquerda e direita)
MOTHER_BRANCH = (34, 38)     # galho no meio da luta
MOTHER_TRIGGER = (29, 51)    # colunas onde a luta começa
MOTHER_FLOOR_ROW = 17
MOTHER_CEILING_ROW = 2       # primeira linha livre abaixo da copa


def mother_subboss(r: JungleRoom) -> None:
    """Planta-mãe, paredes de cipós (fecham as saídas na luta) e o
    SubbossEncounter que liga tudo (marca `subboss_jungle_mother`)."""
    floor_y = MOTHER_FLOOR_ROW * TS
    gate_h = (MOTHER_FLOOR_ROW - MOTHER_CEILING_ROW) * TS
    r.add(f'[node name="JungleMother" parent="." instance=ExtResource("mother")]\n'
          f'z_index = -1\nposition = Vector2({MOTHER_COL * TS}, {floor_y})')
    for name, col in (('VineGateLeft', MOTHER_GATES[0]), ('VineGateRight', MOTHER_GATES[1])):
        r.add(f'[node name="{name}" parent="." instance=ExtResource("vine_gate")]\n'
              f'position = Vector2({col * TS + TS // 2}, {floor_y})\nheight = {gate_h}.0')
    left = MOTHER_GATES[0] * TS - TS
    r.add('[node name="MotherEncounter" type="Node" parent="." '
          'node_paths=PackedStringArray("boss", "gates")]\n'
          'script = ExtResource("encounter")\n'
          'boss = NodePath("../JungleMother")\n'
          'gates = [NodePath("../VineGateLeft"), NodePath("../VineGateRight")]\n'
          'defeated_flag = &"subboss_jungle_mother"\n'
          f'trigger_area = Rect2({MOTHER_TRIGGER[0] * TS}, 0, {(MOTHER_TRIGGER[1] - MOTHER_TRIGGER[0]) * TS}, {r.h * TS})\n'
          f'fight_camera_limits = Rect2i({left}, 0, 640, {r.h * TS})')


def jungle_05() -> JungleRoom:
    """Portão da selva: o último trecho antes da arena. Um prédio baixo
    tomado pelas raízes (torre em cima), depois um trecho seguro com o
    farol `gate` e a porta do Tigre."""
    r = JungleRoom('room_jungle_05', 56, 23, 'Portão da selva')
    r.street_y = 17 * TS
    r.shade_y = r.street_y + 24
    r.earth(0, 17, 27, 22)
    r.fill(28, 17, 55, 22)                # calçada velha perto do portão
    r.fill(14, 13, 19, 16)                # prédio baixo
    r.earth(12, 15, 13, 16)               # rampa de terra
    r.branch(21, 25, 12)                  # galho por cima
    r.bark(54, 0, 55, 13)                 # muro/árvore do portão
    r.earth(0, 0, 53, 1)                  # copa
    r.start = foot(4, 17)
    r.entry('EntryFromJungle04', 'from_jungle_04', foot(4, 17), air=True)
    r.entry('EntryFromTiger', 'from_tiger', foot(48, 17), facing=-1)
    r.edge_door('ExitLeft', 'left', 11, 16, 'room_jungle_04', 'from_jungle_05')
    r.door('DoorToTiger', foot(53, 17), 'room_boss_tiger', 'start')
    r.checkpoint('Checkpoint', foot(42, 17), 'gate', facing=-1)
    r.turret('Turret1', foot(17, 13))
    r.soldier('SoldierWalker1', foot(9, 17))
    r.soldier('SoldierWalker2', foot(28, 17))
    r.spitter('JungleSpitter1', foot(24, 12))   # no galho por cima
    r.tree(36 * TS, 17 * TS)
    r.sprite('roots', 11 * TS, 17 * TS)
    r.sprite('fern', 22 * TS, 17 * TS)
    r.sprite('car', 32 * TS, 17 * TS, True)
    r.sprite('sign', 46 * TS, 17 * TS)
    r.sprite('mushrooms', 39 * TS, 17 * TS)
    r.sprite('mushrooms', 51 * TS, 17 * TS)
    for x, top, length, v in ((6 * TS, 24, 96, 0), (16 * TS, 24, 48, 1), (23 * TS, 12 * TS + 8, 56, 2),
                              (30 * TS, 24, 120, 0), (40 * TS, 24, 80, 1), (50 * TS, 24, 112, 2)):
        r.vine(x, top, length, v)
    r.foliage(3 * TS, 17 * TS)
    r.foliage(26 * TS, 17 * TS, True)
    return r


ROOMS = [jungle_01, jungle_02, jungle_03, jungle_04, jungle_05]


# ---------------------------------------------------------------------------
# Enfeites da arena do Tigre (a geometria da luta fica na própria arena)
# ---------------------------------------------------------------------------
## Arena: chão em y = 240, teto em y = -74, paredes em x = 16 e x = 624
## (ver room_boss_tiger.tscn). Os enfeites não têm colisão.
ARENA_FLOOR_Y = 240
ARENA_CEILING_Y = -74


def arena_decor() -> None:
    r = JungleRoom('jungle_arena_decor', 0, 0, '')
    r.tree(120, ARENA_FLOOR_Y)
    r.tree(500, ARENA_FLOOR_Y, True)
    r.tree(800, ARENA_FLOOR_Y)
    r.sprite('roots', 60, ARENA_FLOOR_Y)
    r.sprite('fern', 210, ARENA_FLOOR_Y)
    r.sprite('mushrooms', 330, ARENA_FLOOR_Y)
    r.sprite('fern', 430, ARENA_FLOOR_Y, True)
    r.sprite('roots', 580, ARENA_FLOOR_Y, True)
    r.sprite('mushrooms', 700, ARENA_FLOOR_Y)
    r.sprite('sign', 760, ARENA_FLOOR_Y)
    for x, length, v in ((40, 96, 0), (96, 56, 1), (176, 120, 2), (264, 72, 0), (344, 48, 1),
                         (408, 104, 2), (488, 64, 0), (560, 128, 1), (600, 56, 2)):
        r.vine(x, ARENA_CEILING_Y, length, v)
    used = {SPRITES[k][0] for k, _x, _y, _o in r.decor} | {'vine', 'vine_tip', 'tree', 'fireflies'}
    out = ['[gd_scene format=3]', '']
    for t, p, rid in EXT:
        if rid in used:
            out.append(f'[ext_resource type="{t}" path="{p}" id="{rid}"]')
    out += ['', '[node name="JungleArenaDecor" type="Node2D"]', '']
    out += decor_nodes(r, '.')
    out += ['[node name="Fireflies" parent="." instance=ExtResource("fireflies")]',
            'position = Vector2(468, 80)', 'amount = 16', 'emission_rect_extents = Vector2(468, 150)', '']
    path = os.path.join(ROOT, 'levels', 'props', 'jungle_arena_decor.tscn')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(out))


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
        arena_decor()
        print('jungle_arena_decor.tscn escrita')
