"""Monta as salas do arranha-céu da organização do vilão (área da Girafa).

Uso: python tools/build_tower_rooms.py [--ascii] [--arena]

Mesma ideia do tools/build_area_rooms.py (de onde vêm RoomDef, foot e as
funções de célula): cada sala é descrita em células de 16x16 e o script
escreve a cena .tscn inteira, com o TileMapLayer `Ground`
(tower_tileset.tres), vigas de sentido único, fachada, perigos e portas.

Atenção: rodar de novo **substitui** as cenas room_tower_*.tscn. Para mudar
a geometria, mude aqui e rode de novo.
Com --ascii, só imprime o desenho (# aço, = viga, % vidro, ~ fundo, o janela).

Subida do Vértice: saguão, suítes, poço do elevador, fachada e cúpula.
Só regrava a cobertura (room_boss_giraffe) se pedido com --arena.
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
        self.thin = set()
        self.give_way = 0.0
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
    ('Script', 'res://levels/props/tower/lift.gd', 'lift'),
    ('Script', 'res://levels/props/tower/transfer.gd', 'transfer'),
    ('Script', 'res://levels/props/tower/gallery.gd', 'gallery'),
    ('Script', 'res://levels/props/tower/deck.gd', 'deck'),
    ('Script', 'res://levels/props/tower/arch.gd', 'arch'),
    ('PackedScene', 'res://levels/props/tower/trap.tscn', 'trap'),
    ('PackedScene', 'res://levels/props/health_drop.tscn', 'kit'),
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
            'scroll_scale = Vector2(0.1, 0.08)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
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
    out += ['[node name="Hud" parent="." instance=ExtResource("hud")]', 'clear_walls = true', '']
    path = os.path.join(ROOT, ROOMS_DIR, room.name + '.tscn')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(out))


def ascii_map(room: TowerRoom) -> str:
    rows = []
    sym = {STEEL: '#', METAL: '=', GLASS: '%'}
    for y in range(room.h):
        line = ''
        for x in range(room.w):
            kind = METAL if (x, y) in room.thin else room.cells.get((x, y))
            b = room.back.get((x, y))
            line += sym.get(kind, 'o' if b == 'window' else '~' if b else '.')
        rows.append(f'{y:3d} {line}')
    return f'{room.name} ({room.w}x{room.h}) - {room.title}\n' + '\n'.join(rows)


# A coluna central fica fixa numa largura de câmera. Cada nova ala ganha
# altura e enquadramento próprios sem mudar os IDs das portas nem dos saves.
def suite(name: str, title: str, bottom: int, section: int) -> TowerRoom:
    room = TowerRoom(name, 40, bottom + 4, title)
    room.street_y = 56 + section * 14
    room.give_way = {1: 1.22, 2: 1.0, 3: 0.0, 4: 0.90, 5: 0.78}[section]
    room.fill(0, bottom, 39, bottom + 3)
    room.fill(0, 0, 1, bottom - 1)
    room.fill(38, 0, 39, bottom - 1)
    room.fill(2, 0, 37, 1)
    room.add(f'[node name="Gallery" type="Node2D" parent="."]\n'
             f'z_index = -6\nscript = ExtResource("gallery")\n'
             f'section = {section}\nheight = {bottom * TS}')
    return room


def landing(r: TowerRoom, row: int, x: int, width: int, floor: int = 0,
            thin: bool = False, braced: bool = False) -> None:
    # A soleira desenhada e a colisão usam exatamente a mesma largura.
    if thin:
        r.thin.update((i, row) for i in range(x, x+width))
    elif row < r.h - 4:
        r.fill(x, row, x + width - 1, row + 1)
    r.add(f'[node name="Deck{row}" type="Node2D" parent="."]\n'
          f'position = Vector2({x*TS}, {row*TS})\nscript = ExtResource("deck")\n'
          f'width = {width*TS}\nlevel = {floor}\nthin = {str(thin).lower()}\ngive_way = {r.give_way if thin and not braced else 0}')


def trap(r: TowerRoom, name: str, kind: int, x: int, row: int, direction: int = 1,
         travel: int = 0, offset: int = 0) -> None:
    node = (f'[node name="{name}" parent="." instance=ExtResource("trap")]\n'
            f'position = Vector2({x}, {row*TS+offset})\nkind = {kind}\ndirection = {direction}')
    if travel:
        node += f'\ntravel = {travel}'
    r.add(node)


def kit(r: TowerRoom, x: int, row: int) -> None:
    r.add(f'[node name="Kit{row}" parent="." instance=ExtResource("kit")]\n'
          f'position = Vector2({x}, {row*TS-4})\nheal_amount = 2\nlifetime = 3600.0')


def gate(r: TowerRoom, name: str, row: int, side: int, destination: str, target: str,
         entry: str, label: str, first: bool = False) -> None:
    x = 60 if side < 0 else 580
    spawn = (x - side * 56, row * TS)
    if first:
        r.start = spawn
    r.entry('Entry' + ''.join(p.capitalize() for p in entry.split('_')), entry, spawn, facing=-side)
    r.door(name, (x, row * TS), destination, target, (20, 64))
    if destination == 'room_boss_tiger':
        r.add(f'[node name="{name}Arch" type="Node2D" parent="."]\n'
              f'position = Vector2({x}, {row*TS})\nz_index = -1\n'
              f'script = ExtResource("arch")\ncaption = "{label}"')
    else:
        r.nodes[-1] += (f'\nscript = ExtResource("transfer")\nz_index = 3\n'
                        f'down = {str(first).lower()}')
        r.add(f'[node name="Cabin" type="Node2D" parent="{name}"]\n'
              f'z_as_relative = false\nz_index = -1\n'
              f'script = ExtResource("arch")\ncaption = "{label}"')


def flights(r: TowerRoom, heights: tuple, side: int, first: int, cut: int = 12) -> list:
    """Cada patamar tem uma ponta livre. Os apoios estreitos
    deixam uma faixa aberta junto à parede para descer sem trocar de Forma."""
    row = r.h - 4
    rows = [row]
    landing(r, row, 2, 36, first)
    for i, rise in enumerate(heights):
        # Uma cabine aberta intercala dois lances. A rota de volta fica livre
        # entre o trilho e a parede. A próxima laje termina rente à cabine.
        elevator = i == len(heights)-2
        if elevator:
            x = (40-cut)*TS+50 if side > 0 else cut*TS-50
            r.add(f'[node name="Lift" type="AnimatableBody2D" parent="."]\n'
                  f'position = Vector2({x}, {row*TS})\nz_index = -1\n'
                  f'script = ExtResource("lift")\nrise = {rise*64}')
        for step in range(1, 1 if elevator else rise):
            # Balanços desalinhados, com o de cima perto da borda da laje.
            x = cut - 5 if step == rise - 1 else cut - 7
            landing(r, row - 4*step, x if side < 0 else 40 - x - 5, 5, thin=True,
                    braced=(i == 1 and step == rise-1))
        row -= 4*rise
        rows.append(row)
        landing(r, row, cut if side < 0 else 2, 38-cut, first+i+1)
        side = -side
    assert row == 10
    return rows


def tower_01() -> TowerRoom:
    r = suite('room_tower_01', 'Saguão Vértice', 82, 1)
    a, b, c, d, e, f, g = flights(r, (3, 3, 3, 3, 3, 3), 1, 1)
    gate(r, 'DoorToTiger', a, -1, 'room_boss_tiger', 'from_giraffe', 'from_tiger', 'JARDIM', True)
    gate(r, 'ExitRight', g, 1, 'room_tower_02', 'from_tower_01', 'from_tower_02', 'SUÍTES')
    trap(r, 'PortaLobby', 0, 352, a)
    trap(r, 'BagagemLobby', 1, 75, b, 1, 348)
    trap(r, 'SerraLobby', 2, 32, b-4, 1, 90, -23)
    r.soldier('SoldierWalker1', foot(29, c), -1)
    trap(r, 'PortaMezanino', 0, 344, c)
    trap(r, 'BagagemBar', 1, 75, d, 1, 348)
    r.turret('Turret1', foot(26, e))
    trap(r, 'PortaRestaurante', 0, 308, f)
    trap(r, 'SerraRestaurante', 2, 32, f-4, 1, 118, -22)
    kit(r, 164, b-8)
    r.deco('plant', 185, a*TS)
    r.deco('desk', 228, a*TS)
    r.deco('plant', 225, g*TS)
    return r


def tower_02() -> TowerRoom:
    r = suite('room_tower_02', 'Suítes panorâmicas', 106, 2)
    a, b, c, d, e, f, g = flights(r, (4, 4, 4, 4, 4, 4), -1, 8, 14)
    gate(r, 'ExitBottom', a, 1, 'room_tower_01', 'from_tower_02', 'from_tower_01', 'SAGUÃO', True)
    gate(r, 'DoorToTower03', g, -1, 'room_tower_03', 'from_tower_02', 'from_tower_03', 'POÇO')
    trap(r, 'BagagemSul', 1, 86, a, 1, 438)
    trap(r, 'SerraSul', 2, 32, a-8, 1, 114, -22)
    trap(r, 'PortaSuite', 0, 337, b)
    r.turret('Turret1', foot(33, b))
    trap(r, 'BagagemNorte', 1, 85, c, 1, 280)
    r.soldier('SoldierWalker1', foot(15, c))
    trap(r, 'SerraNorte', 2, 32, c-4, 1, 128, -22)
    trap(r, 'PortaSuiteAlta', 0, 465, d)
    trap(r, 'SerraSacada', 2, 608, d-8, -1, 132, -18)
    r.soldier('SoldierWalker2', foot(15, e))
    trap(r, 'BagagemDuplex', 1, 563, f, -1, 308)
    trap(r, 'SerraDuplex', 2, 608, f-8, -1, 122, -22)
    r.soldier('SoldierWalker3', foot(17, g))
    kit(r, 462, b-12)
    for y in (b, d, e):
        r.deco('plant', 268, y*TS)
    return r


def tower_03() -> TowerRoom:
    r = suite('room_tower_03', 'Poço do elevador', 88, 3)
    landing(r, 88, 2, 36, 15)
    r.fill(7, 14, 9, 81)
    landing(r, 14, 10, 13)
    landing(r, 10, 23, 15, 21)
    gate(r, 'DoorToTower02', 88, 1, 'room_tower_02', 'from_tower_03', 'from_tower_02', 'SUÍTES', True)
    gate(r, 'ExitTop', 10, 1, 'room_tower_04', 'from_tower_03', 'from_tower_04', 'FACHADA')
    r.checkpoint('Checkpoint', (426, 88*TS), 'shaft', facing=-1)
    landing(r, 74, 5, 2, thin=True)
    landing(r, 58, 5, 2, thin=True)
    landing(r, 36, 5, 2, thin=True)
    trap(r, 'SerraFundo', 2, 32, 69, 1, 36)
    trap(r, 'SerraBaixa', 2, 32, 53, 1, 35)
    trap(r, 'SerraAlta', 2, 112, 31, -1, 35)
    trap(r, 'PortaMaquinas', 0, 264, 14)
    r.turret('Turret1', foot(32, 10))
    r.deco('cable', 72, 32, anchor='top', z=-4, height=80*TS, width=4)
    r.deco('elevator_car', 72, 36, anchor='top', z=-3)
    for x in (242, 296, 350):
        r.deco('server', x, 88*TS)
    return r


# Sobe por fora sem exigir garras. A chapa à esquerda continua reservada
# à cápsula do Tigre. Há uma faixa de queda livre à direita das passarelas.
FACADE = (256, 304, 384, 464, 528, 448, 368, 288, 256, 288, 368, 448, 528, 448, 368, 288,
          256, 304, 384, 464, 384, 288)


def tower_04() -> TowerRoom:
    r = suite('room_tower_04', 'Fachada suspensa', 102, 4)
    landing(r, 102, 2, 36, 22)
    for i, x in enumerate(FACADE):
        landing(r, 98 - 4*i, x//TS - 3, 6, thin=True, braced=i in (8, 15))
    landing(r, 10, 22, 16, 29)
    gate(r, 'ExitLeft', 102, -1, 'room_tower_03', 'from_tower_04', 'from_tower_03', 'POÇO', True)
    gate(r, 'DoorToTower05', 10, 1, 'room_tower_05', 'from_tower_04', 'from_tower_05', 'CÚPULA')
    r.glass(2, 75, 9, 75)
    r.smooth_plate('SmoothPlate', 2, 80, 6, 16)
    r.smooth_plate('ServiceFin', 10, 75, 1, 21)
    r.capsule('HealthCapsule', (112, 80*TS-20), 'capsule_tower_ledge')
    r.wind_zone((180, 0, 428, 102*TS), -50.0)
    trap(r, 'SerraVento', 2, 608, 82, -1, 109, -16)
    trap(r, 'SerraVidro', 2, 608, 50, -1, 104, -22)
    kit(r, 232, 66)
    r.deco('hvac', 469, 102*TS)
    r.deco('railing', 160, 102*TS, width=376, height=16, z=-2, anchor='left_feet')
    return r


def tower_05() -> TowerRoom:
    r = suite('room_tower_05', 'Cúpula de segurança', 102, 5)
    a, b, c, d, e, hall, f, roof = flights(r, (3, 4, 2, 4, 3, 3, 4), 1, 30)
    gate(r, 'DoorToTower04', a, -1, 'room_tower_04', 'from_tower_05', 'from_tower_04', 'FACHADA', True)
    gate(r, 'DoorToRoof', roof, -1, 'room_boss_giraffe', 'start', 'from_giraffe', 'TERRAÇO')
    trap(r, 'PortaExecutiva', 0, 258, a)
    trap(r, 'BagagemExecutiva', 1, 566, a, -1, 436)
    trap(r, 'SerraLeste', 2, 608, a-4, -1, 102, -22)
    trap(r, 'PortaOeste', 0, 221, b)
    r.soldier('SoldierWalker1', foot(17, b), 1)
    trap(r, 'SerraOeste', 2, 32, b-8, 1, 104, -22)
    trap(r, 'BagagemPatamar', 1, 566, c, -1, 348)
    trap(r, 'PortaGuarda', 0, 280, d)
    r.turret('Turret1', foot(7, d))
    trap(r, 'SerraGuarda', 2, 32, d-8, 1, 114, -22)
    trap(r, 'BagagemFinal', 1, 566, e, -1, 348)
    r.soldier('SoldierWalker2', foot(23, e), -1)
    trap(r, 'SerraFinal', 2, 608, e-4, -1, 112, -22)
    trap(r, 'PortaBlindada', 0, 260, hall)
    trap(r, 'BagagemTerraco', 1, 562, f, -1, 338)
    trap(r, 'SerraTerraco', 2, 608, f-8, -1, 124, -22)
    r.checkpoint('Checkpoint', (332, 160), 'roof', facing=-1)
    kit(r, 160, b-12)
    r.deco('emblem', 238, 106, z=-3)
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
    if '--arena' in sys.argv and not only_ascii:
        write_arena()
        print('room_boss_giraffe.tscn escrita (só o visual; a geometria da luta é a mesma)')
