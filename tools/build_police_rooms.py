"""Monta as salas da Central da Polícia (room_police_01 a 05) e o visual
da arena da dupla (room_boss_police).

Uso: python tools/build_police_rooms.py [--ascii]

Usa o RoomDef do tools/build_area_rooms.py (células de 16x16) com o
police_tileset (tools/gen_police_sprites.py), que tem o mesmo atlas e a
mesma colisão do city_tileset: concreto com piso de ladrilho no topo e
vigas de 12 px (trilhos de luminária). A parede do fundo (`BackWall`, sem
colisão) escolhe o tipo pela altura: lambri logo acima do piso, faixa azul
da polícia e azulejo em cima; a fachada é de pedra, as celas são grades e
as janelas gradeadas mostram o fundo da cidade. Os blocos de colisão que
são móveis ou carros ganham um enfeite "de cobrir" do mesmo tamanho
(viatura tombada, barricada, balcão, mesas, estantes, furgão...).

Atenção: rodar de novo **substitui** as cenas room_police_*.tscn e o
visual da arena (os nós de cenário entre `Background` e `Perches` do
room_boss_police.tscn; a luta, as portas e a colisão não mudam). Para
mudar a geometria, mude aqui e rode de novo.
Com --ascii, só imprime o desenho (# concreto, = viga, ~ fundo, | parede
lisa, X bloco rachado).

História: o Porco samurai e o Macaco ninja tomaram a central da polícia e
fizeram os policiais de reféns; porquinhos e macaquinhos robôs guardam o
prédio. Sequência: avenida das torres (room_city_02, porta na sacada) ->
01 fachada -> 02 recepção/escritórios -> 03 carceragem (farol `cells`) ->
04 subsolo/arquivo -> 05 garagem (farol `garage`) -> arena da dupla
(room_boss_police). Nenhuma Forma é exigida no caminho.

Reféns (Hostage, marca `hostage_*` no GameState): 3 no caminho (fachada,
recepção, carceragem) e 2 escondidos: `hostage_records` no arquivo, no alto
de uma chaminé de paredes lisas (só a escalada da Forma Tigre) e
`hostage_vault` no cofre do subsolo, atrás de um bloco rachado (só a Forma
Rinoceronte, `break_blocks`).
"""
import os
import re
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import build_area_rooms as area  # noqa: E402
from build_area_rooms import RoomDef, foot, cell_hash, tile_data, TS, CONCRETE  # noqa: E402

ROOT = area.ROOT
ROOMS_DIR = area.ROOMS_DIR
PROPS_DIR = 'assets/sprites/props'
ARENA = os.path.join(ROOT, ROOMS_DIR, 'room_boss_police.tscn')

## Linha das paredes do fundo no police_tileset (ver gen_police_sprites.py).
BACK_ROW = 5
BACK_KINDS = ['tile', 'tile2', 'stripe', 'wainscot', 'bars', 'window', 'stone', 'stone2']

## Cores: céu = cor do alto do police_far.png (o fundo continua acima dele).
SKY = 'Color(0.055, 0.078, 0.176, 1)'
UNDERGROUND = 'Color(0.05, 0.055, 0.1, 1)'
BACKWALL_TINT = 'Color(0.74, 0.78, 0.92, 1)'
SIGN_COLOR = 'Color(0.09, 0.15, 0.33, 1)'
SIGN_EDGE = 'Color(0.24, 0.38, 0.67, 1)'
SIGN_TEXT = 'Color(0.85, 0.9, 1, 1)'
BLOCK_COLOR = 'Color(0.4, 0.38, 0.46, 1)'
BLOCK_CRACK = 'Color(0.12, 0.1, 0.16, 1)'
## Tamanhos das camadas de fundo (px) depois do ajuste.
FAR_HEIGHT = 308
MID_HEIGHT = 206
## A mão do macaquinho fica esta altura (px) abaixo da borda de baixo da
## célula da luminária (o cabo do desenho sobe 8 px).
MONKEY_HANG_GAP = 6

## Cenas extras da área.
EXT = [
    *[('Script', f'res://levels/props/central/{name}.gd', name)
      for name in ('facade', 'reception', 'custody', 'guard', 'sapper')],
    ('Script', 'res://levels/props/cell_interlock.gd', 'interlock'),
    ('Script', 'res://levels/room.gd', 'room'),
    ('PackedScene', 'res://entities/player/player.tscn', 'player'),
    ('PackedScene', 'res://ui/hud/hud.tscn', 'hud'),
    ('TileSet', 'res://assets/tilesets/police_tileset.tres', 'tileset'),
    ('Script', 'res://levels/room_entry.gd', 'entry'),
    ('PackedScene', 'res://levels/props/scene_door.tscn', 'door'),
    ('PackedScene', 'res://levels/props/checkpoint.tscn', 'checkpoint'),
    ('PackedScene', 'res://levels/props/breakable_block.tscn', 'block'),
    ('PackedScene', 'res://levels/props/smooth_wall.tscn', 'smooth'),
    ('PackedScene', 'res://levels/props/street_lamp.tscn', 'lamp'),
    ('PackedScene', 'res://levels/props/hostage.tscn', 'hostage'),
    ('PackedScene', 'res://entities/enemies/pig_grunt/pig_grunt.tscn', 'pig'),
    ('PackedScene', 'res://entities/enemies/monkey_grunt/monkey_grunt.tscn', 'monkey'),
    ('Texture2D', 'res://assets/backgrounds/police_far.png', 'bg_far'),
    ('Texture2D', 'res://assets/backgrounds/police_mid.png', 'bg_mid'),
]

## Enfeites: nome -> arquivo em assets/sprites/props.
SPRITES = {
    'car_flipped': 'police_car_flipped', 'car': 'police_car', 'van': 'police_van',
    'barricade': 'police_barricade', 'sawhorse': 'police_sawhorse', 'counter': 'police_counter',
    'partition': 'police_partition', 'desk': 'police_desk', 'guard_post': 'police_guard_post',
    'shelf': 'police_shelf', 'shelf_tall': 'police_shelf_tall', 'cabinet': 'police_cabinet',
    'locker': 'police_locker', 'board': 'police_board', 'bench': 'police_bench',
    'cooler': 'police_cooler', 'cone': 'police_cone', 'camera': 'police_camera',
    'siren': 'police_siren', 'siren_glow': 'police_siren_glow', 'lamp_glow': 'police_lamp_glow',
    'hang_lamp': 'police_hang_lamp', 'catwalk': 'police_catwalk', 'tape': 'police_tape',
    'rubble': 'rubble', 'puddle': 'puddle', 'puddle_lit': 'puddle_lit', 'sign_arrow': 'sign_arrow',
    'sign_danger': 'sign_danger', 'fence': 'fence',
}
## Enfeites com luz somada (CanvasItemMaterial add).
GLOWS = {'siren_glow', 'lamp_glow'}
EXT += [('Texture2D', f'res://{PROPS_DIR}/{tex}.png', tex) for tex in sorted(set(SPRITES.values()))]


def tex_size(kind: str) -> tuple:
    return Image.open(os.path.join(ROOT, PROPS_DIR, SPRITES[kind] + '.png')).size


class PoliceRoom(RoomDef):
    def __init__(self, name: str, w: int, h: int, title: str) -> None:
        super().__init__(name, w, h, title)
        self.blocks = set()
        ## Parede do fundo: célula -> tipo ('auto' escolhe pela altura).
        self.back = {}
        self.decor_sprites = []
        ## Células de colisão escondidas por um enfeite "de cobrir" (móveis
        ## e carros): a parede do fundo não conta elas como piso.
        self.cover_cells = set()
        self._labels = 0

    # -- geometria ---------------------------------------------------------
    def backwall(self, x0: int, y0: int, x1: int, y1: int, remove: bool = False,
                 kind: str = 'auto') -> None:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if remove:
                    self.back.pop((x, y), None)
                else:
                    self.back[(x, y)] = kind

    # -- objetos -----------------------------------------------------------
    def patrol(self, number: int, tile_x: int, tile_y: int, left: int, right: int,
               facing: int = -1) -> None:
        """Limites em pixels para não bloquear uma chegada ou esconder o refém."""
        self.pig(f'PigGrunt{number}', foot(tile_x, tile_y), facing)
        self.nodes[-1] += ('\nscript = ExtResource("guard")'
                           f'\npatrol = Vector2({left}, {right})')

    def hostage(self, name: str, pos: tuple, hostage_id: str, thanks: str) -> None:
        self.add(f'[node name="{name}" parent="." instance=ExtResource("hostage")]\n'
                 f'position = Vector2({pos[0]}, {pos[1]})\n'
                 f'hostage_id = &"{hostage_id}"\n'
                 f'thanks_text = "{thanks}"')

    def pig(self, name: str, pos: tuple, direction: int = -1) -> None:
        self.add(f'[node name="{name}" parent="." instance=ExtResource("pig")]\n'
                 f'position = Vector2({pos[0]}, {pos[1]})\nstart_direction = {direction}')

    def monkey(self, name: str, cx: int, cell_row: int) -> None:
        """Macaquinho pendurado embaixo da célula (cx, cell_row) (luminária
        ou viga): a mão fica logo abaixo dela."""
        x = cx * TS + TS // 2
        y = (cell_row + 1) * TS + MONKEY_HANG_GAP
        self.add(f'[node name="{name}" parent="." instance=ExtResource("monkey")]\n'
                 f'position = Vector2({x}, {y})')

    def cracked(self, name: str, cx: int, cy: int, w: int, h: int, persist: str) -> None:
        """Parede rachada (BreakableBlock, tag `break_blocks`): só em caminho
        opcional (o cofre do subsolo)."""
        self.clear(cx, cy, cx + w - 1, cy + h - 1)
        for y in range(cy, cy + h):
            for x in range(cx, cx + w):
                self.blocks.add((x, y))
        self.add(f'[node name="{name}" parent="." instance=ExtResource("block")]\n'
                 f'position = Vector2({cx * TS}, {cy * TS})\n'
                 f'block_size = Vector2({w * TS}, {h * TS})\n'
                 f'block_color = {BLOCK_COLOR}\n'
                 f'crack_color = {BLOCK_CRACK}\n'
                 f'persist_id = &"{persist}"')

    # -- enfeites ----------------------------------------------------------
    def deco(self, kind: str, x: float, y: float, flip: bool = False, z: int = -2,
             width: int = 0, anchor: str = 'feet') -> None:
        """Enfeite. `anchor`: 'feet' (meio da borda de baixo), 'top' (meio da
        borda de cima), 'left_top' (canto de cima à esquerda) ou
        'left_feet' (faixa que repete a partir da esquerda, com `width`)."""
        self.decor_sprites.append((kind, x, y, flip, z, width, anchor))

    def sprite(self, kind: str, x: int, y: int, flip: bool = False, width: int = 0) -> None:
        """Enfeite com os pés em (x, y), atrás do herói."""
        self.deco(kind, x, y, flip, -1 if kind not in ('puddle', 'puddle_lit') else 0, width,
                  'left_feet' if width else 'feet')

    def cover(self, kind: str, cx: int, cy: int, flip: bool = False) -> None:
        """Enfeite do tamanho exato de um bloco de colisão (canto de cima à
        esquerda na célula (cx, cy)), por cima dos tiles."""
        self.deco(kind, cx * TS, cy * TS, flip, 1, anchor='left_top')
        w, h = tex_size(kind)
        for y in range(cy, cy + h // TS):
            for x in range(cx, cx + w // TS):
                self.cover_cells.add((x, y))

    def bars(self, x0: int, x1: int, floor_y: int, height: int = 64) -> None:
        """Celas vazias no fundo: grade de cela na parede do fundo."""
        self.backwall(x0 // TS, (floor_y - height) // TS, (x1 - 1) // TS, floor_y // TS - 1, kind='bars')

    def siren(self, x: int, y: int) -> None:
        """Giroflex (azul e vermelho) com um brilho fraco somado."""
        self.deco('siren', x + 6, y + 6, z=-1)
        self.deco('siren_glow', x + 6, y - 14, z=-1, anchor='top')

    def ceiling_lamp(self, x: int, y_top: int) -> None:
        """Cone de luz embaixo de uma luminária (somado)."""
        self.deco('lamp_glow', x, y_top, z=-1, anchor='top')

    def sign(self, x: int, y: int, w: int, text: str) -> None:
        """Placa azul com borda clara e texto (fonte do tema)."""
        self._labels += 1
        n = self._labels
        self.add(f'[node name="SignEdge{n}" type="ColorRect" parent="."]\n'
                 'z_index = -3\n'
                 f'offset_left = {x - 1}.0\noffset_top = {y - 1}.0\n'
                 f'offset_right = {x + w + 1}.0\noffset_bottom = {y + 15}.0\n'
                 'mouse_filter = 2\n'
                 f'color = {SIGN_EDGE}')
        self.add(f'[node name="SignPlate{n}" type="ColorRect" parent="."]\n'
                 'z_index = -3\n'
                 f'offset_left = {x}.0\noffset_top = {y}.0\n'
                 f'offset_right = {x + w}.0\noffset_bottom = {y + 14}.0\n'
                 'mouse_filter = 2\n'
                 f'color = {SIGN_COLOR}')
        self.add(f'[node name="SignText{n}" type="Label" parent="."]\n'
                 'z_index = -2\n'
                 f'offset_left = {x}.0\noffset_top = {y + 1}.0\n'
                 f'offset_right = {x + w}.0\noffset_bottom = {y + 13}.0\n'
                 'theme_override_font_sizes/font_size = 8\n'
                 f'theme_override_colors/font_color = {SIGN_TEXT}\n'
                 f'text = "{text}"\n'
                 'horizontal_alignment = 1')


def ascii_map(room: PoliceRoom) -> str:
    rows = []
    for y in range(room.h):
        line = ''
        for x in range(room.w):
            kind = room.cells.get((x, y))
            if (x, y) in room.blocks:
                line += 'X'
            elif kind == CONCRETE:
                line += '#'
            elif kind is not None:
                line += '='
            elif (x, y) in room.smooth_cells:
                line += '|'
            else:
                line += '~' if (x, y) in room.back else '.'
        rows.append(f'{y:3d} {line}')
    return f'{room.name} ({room.w}x{room.h}) - {room.title}\n' + '\n'.join(rows)


# ---------------------------------------------------------------------------
# Cena
# ---------------------------------------------------------------------------
def back_kind(room: PoliceRoom, x: int, y: int, kind: str) -> str:
    """'auto': lambri nas 2 células acima do piso, faixa azul na 3ª e
    azulejo (às vezes rachado) em cima."""
    if kind != 'auto':
        return kind
    d = 1
    while d <= 3 and (room.cells.get((x, y + d)) != CONCRETE or (x, y + d) in room.cover_cells):
        d += 1
    if d <= 2:
        return 'wainscot'
    if d == 3:
        return 'stripe'
    return 'tile2' if cell_hash(x, y, 7) < 0.08 else 'tile'


def girder_runs(room: PoliceRoom) -> list:
    """Trechos contínuos de viga: (x0, x1, linha)."""
    runs = []
    for (x, y), kind in sorted(room.cells.items(), key=lambda c: (c[0][1], c[0][0])):
        if kind == CONCRETE or room.cells.get((x - 1, y)) == kind:
            continue
        x1 = x
        while room.cells.get((x1 + 1, y)) == kind:
            x1 += 1
        runs.append((x, x1, y))
    return runs


def decor_nodes(decor: list, parent: str = 'Decor') -> list:
    out = []
    counts = {}
    for kind, x, y, flip, z, width, anchor in decor:
        counts[kind] = counts.get(kind, 0) + 1
        name = ''.join(p.capitalize() for p in kind.split('_')) + str(counts[kind])
        tw, th = tex_size(kind)
        w = width or tw
        ox = 0 if anchor.startswith('left') else -(w // 2)
        oy = 0 if anchor.endswith('top') else -th
        out += [f'[node name="{name}" type="Sprite2D" parent="{parent}"]', f'z_index = {z}']
        if kind in GLOWS:
            out.append('material = SubResource("Material_add")')
        out += [f'position = Vector2({x}, {y})', f'texture = ExtResource("{SPRITES[kind]}")',
                'centered = false', f'offset = Vector2({ox}, {oy})']
        if flip:
            out.append('flip_h = true')
        if width:
            out += ['texture_repeat = 2', 'region_enabled = true', f'region_rect = Rect2(0, 0, {w}, {th})']
        out.append('')
    return out


def write_room(room: PoliceRoom) -> None:
    room.border()
    ground = {}
    for (x, y), kind in room.cells.items():
        ground[(x, y)] = area.concrete_atlas(room, x, y) if kind == CONCRETE else area.girder_atlas(room, x, y)
    back = {}
    for (x, y), kind in room.back.items():
        if room.cells.get((x, y)) == CONCRETE:
            continue
        back[(x, y)] = (BACK_KINDS.index(back_kind(room, x, y, kind)), BACK_ROW)
    central_art = {'room_police_01': 'facade', 'room_police_02': 'reception'}.get(room.name)
    if not central_art and not room.outdoor:  # luz embaixo de cada luminária
        for x0, x1, y in girder_runs(room):
            room.ceiling_lamp((x0 + x1 + 1) * TS // 2, (y + 1) * TS)

    used = {'room', 'player', 'hud', 'tileset', 'entry', 'door'}
    used.add(central_art or 'bg_far')
    body = '\n'.join(room.nodes)
    for _t, _p, rid in EXT:
        if f'ExtResource("{rid}")' in body:
            used.add(rid)
    if room.outdoor and not central_art:
        used.add('bg_mid')
    for d in room.decor_sprites:
        used.add(SPRITES[d[0]])
    for kind, _x, _y, _o in room.decor:
        used.add('lamp')

    W = room.w * TS
    H = room.h * TS
    out = ['[gd_scene format=3]', '']
    for t, p, rid in EXT:
        if rid in used:
            out.append(f'[ext_resource type="{t}" path="{p}" id="{rid}"]')
    if not central_art:
        out += ['', '[sub_resource type="CanvasItemMaterial" id="Material_add"]', 'blend_mode = 1', '']
    else:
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
    if central_art:
        out += ['[node name="Precinct" type="Node2D" parent="."]',
                'z_index = -5', f'script = ExtResource("{central_art}")', '']
    elif room.outdoor:
        # Cidade ao longe e a sede da polícia, alinhadas com a rua.
        sy = room.street_y
        out += ['[node name="FarCity" type="Parallax2D" parent="."]', 'z_index = -9',
                'scroll_scale = Vector2(0.15, 1)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
                '[node name="Sprite2D" type="Sprite2D" parent="FarCity"]',
                f'position = Vector2(0, {sy - 40 - FAR_HEIGHT})', 'texture = ExtResource("bg_far")',
                'centered = false', '',
                '[node name="MidStation" type="Parallax2D" parent="."]', 'z_index = -8',
                'scroll_scale = Vector2(0.4, 1)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
                '[node name="Sprite2D" type="Sprite2D" parent="MidStation"]',
                f'position = Vector2(0, {sy - MID_HEIGHT})', 'texture = ExtResource("bg_mid")',
                'centered = false', '',
                '[node name="Underground" type="ColorRect" parent="."]', 'z_index = -6',
                f'offset_left = {-margin}.0', f'offset_top = {sy}.0',
                f'offset_right = {W + margin}.0', f'offset_bottom = {H + margin}.0',
                'mouse_filter = 2', f'color = {UNDERGROUND}', '']
    else:
        # Dentro do prédio: a cidade só aparece nas janelas (presa na tela).
        out += ['[node name="FarCity" type="Parallax2D" parent="."]', 'z_index = -9',
                'scroll_scale = Vector2(0.1, 0)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
                '[node name="Sprite2D" type="Sprite2D" parent="FarCity"]',
                f'position = Vector2(0, {360 - FAR_HEIGHT})', 'texture = ExtResource("bg_far")',
                'centered = false', '']
    if back:
        out += ['[node name="BackWall" type="TileMapLayer" parent="."]', 'z_index = -5',
                f'modulate = {BACKWALL_TINT}', f'tile_map_data = PackedByteArray("{tile_data(back)}")',
                'tile_set = ExtResource("tileset")', 'collision_enabled = false', '']
    out += ['[node name="Decor" type="Node2D" parent="."]', '']
    counts = {}
    for kind, x, y, _opts in room.decor:  # postes de luz (cena da cidade)
        counts[kind] = counts.get(kind, 0) + 1
        out += [f'[node name="StreetLamp{counts[kind]}" parent="Decor" instance=ExtResource("lamp")]',
                f'position = Vector2({x}, {y})', '']
    out += decor_nodes(room.decor_sprites)
    out += ['[node name="Ground" type="TileMapLayer" parent="."]',
            *(['self_modulate = Color(1, 1, 1, 0)'] if central_art else []),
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


# ---------------------------------------------------------------------------
# Salas
# ---------------------------------------------------------------------------
def police_01() -> PoliceRoom:
    """Fachada: rua em frente à central, com uma viatura avariada e
    barricadas; um refém numa cela improvisada no meio do caminho e a
    escadaria da entrada no fim (saída pela borda direita)."""
    r = PoliceRoom('room_police_01', 72, 23, 'Fachada da central')
    r.fill(0, 17, 71, 22)             # rua
    r.fill(13, 15, 16, 16)            # barricada de concreto (32 px)
    r.fill(21, 14, 32, 16)            # viatura: traseira e capô
    r.fill(24, 13, 27, 13)            # teto e giroflex
    r.fill(48, 16, 49, 16)            # cavalete (16 px)
    r.fill(56, 15, 71, 16)            # escadaria da entrada (32 px)
    r.girder(32, 35, 9)               # poste de luz caído (luminária)
    r.start = foot(4, 17)
    r.entry('EntryFromCity', 'from_city', foot(4, 17))
    r.entry('EntryFromPolice02', 'from_police_02', foot(67, 15), facing=-1, air=True)
    r.door('DoorToCity', foot(1, 17), 'room_city_02', 'from_police')
    # A arte cobre a moldura antiga. Preserva o som da porta para a cidade.
    r.nodes[-1] += '\nmodulate = Color(1, 1, 1, 0)'
    r.edge_door('ExitRight', 'right', 9, 14, 'room_police_02', 'from_police_01')
    r.hostage('HostageFacade', foot(42, 17), 'hostage_facade', 'VALEU, MIGUEL!')
    r.nodes[-1] += '\nscript = ExtResource("custody")'
    r.patrol(1, 19, 17, 288, 320)
    r.patrol(2, 38, 17, 546, 627, 1)
    r.patrol(3, 61, 15, 918, 1000)
    r.monkey('MonkeyGrunt1', 34, 9)
    r.nodes[-1] += '\nscript = ExtResource("sapper")'
    return r


def police_02() -> PoliceRoom:
    """Recepção e escritórios: balcão, divisórias e mesas para pular,
    luminárias no alto com macaquinhos pendurados e um refém no meio. À
    direita, um corredor de teto baixo; no teto dele, uma chaminé de
    paredes lisas (SmoothWall, 128 px) sobe ao arquivo, onde está o refém
    escondido (só a escalada da Forma Tigre chega: o chão do arquivo fica
    208 px acima do chão da sala)."""
    r = PoliceRoom('room_police_02', 96, 26, 'Recepção e escritórios')
    r.outdoor = False
    r.fill(0, 0, 95, 2)               # teto
    r.fill(0, 21, 95, 25)             # chão
    r.fill(12, 19, 17, 20)            # balcão da recepção (32 px)
    r.fill(26, 18, 27, 20)            # divisória (48 px)
    r.fill(33, 19, 36, 20)            # mesas (32 px)
    r.girder(20, 22, 8)               # luminárias
    r.girder(40, 42, 8)
    # bloco do arquivo: corredor de teto baixo (80 px) embaixo, arquivo em
    # cima e a chaminé lisa no meio
    r.fill(58, 3, 81, 15)
    r.clear(62, 3, 78, 7)             # arquivo (chão em y = 128)
    r.clear(68, 8, 70, 15)            # chaminé (48 px de largura)
    r.smooth('SmoothWallLeft', 67, 8, 1, 8)
    r.smooth('SmoothWallRight', 71, 8, 1, 8)
    r.start = foot(3, 21)
    r.entry('EntryFromPolice01', 'from_police_01', foot(3, 21), air=True)
    r.entry('EntryFromPolice03', 'from_police_03', foot(92, 21), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 16, 20, 'room_police_01', 'from_police_02')
    r.edge_door('ExitRight', 'right', 16, 20, 'room_police_03', 'from_police_02')
    r.hostage('HostageLobby', foot(48, 21), 'hostage_lobby', 'OBRIGADO, MIGUEL!')
    r.nodes[-1] += '\nscript = ExtResource("custody")\nhop_barrier = false'
    r.hostage('HostageRecords', foot(75, 8), 'hostage_records', 'VOCE ME ACHOU!')
    # O arquivo termina 56 px depois da cela.
    r.nodes[-1] += ('\nscript = ExtResource("custody")\nhop_barrier = false'
                    '\nrun_speed = 70.0\nrun_time = 0.65')
    for number, x in enumerate((21, 41), 1):
        r.monkey(f'MonkeyGrunt{number}', x, 8)
        r.nodes[-1] += '\nscript = ExtResource("sapper")'
    r.patrol(1, 54, 21, 822, 910)
    r.patrol(2, 22, 21, 305, 398, 1)
    r.patrol(3, 86, 21, 1320, 1408)
    return r


def police_03() -> PoliceRoom:
    """Carceragem: corredor comprido entre celas (grades no fundo), posto
    do guarda, passarela de vigas e uma divisória; um refém numa cela do
    caminho e o farol `cells` antes da descida ao subsolo."""
    r = PoliceRoom('room_police_03', 88, 23, 'Carceragem')
    r.outdoor = False
    r.backwall(0, 4, 87, 17)
    r.fill(0, 0, 87, 3)               # teto
    r.fill(0, 18, 87, 22)             # chão
    r.fill(14, 16, 17, 17)            # posto do guarda (32 px)
    r.girder(24, 42, 13)              # tiro da passarela alcança a cela superior
    r.girder(46, 48, 9)               # luminária
    r.fill(52, 15, 54, 17)            # divisória do bloco B (48 px)
    r.start = foot(3, 18)
    r.entry('EntryFromPolice02', 'from_police_02', foot(3, 18), air=True)
    r.entry('EntryFromPolice04', 'from_police_04', foot(84, 18), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 13, 17, 'room_police_02', 'from_police_03')
    r.edge_door('ExitRight', 'right', 13, 17, 'room_police_04', 'from_police_03')
    r.checkpoint('Checkpoint', foot(62, 18), 'cells')
    r.hostage('HostageCells', foot(40, 13), 'hostage_cells', 'FINALMENTE LIVRE!')
    r.pig('PigGrunt1', foot(22, 18))
    r.pig('PigGrunt2', foot(72, 18), 1)
    r.monkey('MonkeyGrunt1', 47, 9)
    for x0, x1 in ((20 * TS, 25 * TS), (27 * TS, 34 * TS), (56 * TS, 60 * TS), (66 * TS, 80 * TS)):
        r.bars(x0, x1, 18 * TS)
    r.bars(27 * TS, 34 * TS, 13 * TS, 48)
    r.cover('guard_post', 14, 16)
    r.sign(40 * TS - 24, 7 * TS, 48, 'BLOCO A')
    r.sign(56 * TS, 11 * TS, 48, 'BLOCO B')
    r.siren(22 * TS + 2, 14 * TS - 8)
    r.siren(73 * TS - 6, 14 * TS - 8)
    r.deco('camera', 12 * TS, 5 * TS, anchor='left_top', z=-4)
    r.sprite('bench', 6 * TS, 18 * TS)
    r.sprite('locker', 10 * TS, 18 * TS)
    r.sprite('cabinet', 63 * TS, 18 * TS)
    r.sprite('sign_arrow', 82 * TS, 18 * TS)
    r.add('[node name="Interlock" type="Node2D" parent="."]\nscript = ExtResource("interlock")')
    return r


def police_04() -> PoliceRoom:
    """Subsolo e arquivo morto: estantes para pular e, no fim, dois degraus
    (32 px cada) até a laje da escada da garagem, na mesma altura do último
    degrau (porta no fim da laje). Entre o degrau e a laje, um poço de 3
    células (pula-se reto, sem subir) desce para o porão embaixo da laje
    (32 px abaixo do chão da sala; um bloco de 1 célula no poço é o degrau
    de volta: 48 + 48 px, que até o Rinoceronte sobe). No fim do porão, a
    parede rachada (3 colunas) e, atrás dela, o cofre com o refém
    escondido, longe da parede para nenhum golpe atravessar (só a Forma
    Rinoceronte quebra)."""
    r = PoliceRoom('room_police_04', 82, 23, 'Subsolo e arquivo morto')
    r.outdoor = False
    r.backwall(0, 4, 81, 19)
    r.fill(0, 0, 81, 3)               # teto
    r.fill(0, 18, 81, 22)             # chão
    r.fill(14, 16, 16, 17)            # estantes (32, 48, 32 px)
    r.fill(26, 15, 28, 17)
    r.fill(38, 16, 40, 17)
    r.girder(20, 22, 8)               # luminária
    r.fill(48, 16, 51, 17)            # degraus (32 e 64 px)
    r.fill(52, 14, 55, 17)
    r.clear(57, 18, 81, 19)           # porão embaixo da laje (chão em y = 320)
    r.fill(56, 17, 56, 19)            # degrau de volta no poço (y = 272)
    r.fill(59, 14, 71, 14)            # laje (y = 224, 80 px livres embaixo)
    r.fill(72, 4, 81, 15)             # teto do cofre
    r.cracked('CrackedWall', 72, 16, 3, 4, 'police_vault')
    r.start = foot(3, 18)
    r.entry('EntryFromPolice03', 'from_police_03', foot(3, 18), air=True)
    r.entry('EntryFromPolice05', 'from_police_05', foot(66, 14), facing=-1)
    r.edge_door('ExitLeft', 'left', 13, 17, 'room_police_03', 'from_police_04')
    r.door('DoorToGarage', foot(70, 14), 'room_police_05', 'from_police_04')
    r.hostage('HostageVault', foot(80, 20), 'hostage_vault', 'PENSEI QUE NINGUEM VIRIA!')
    r.pig('PigGrunt1', foot(33, 18))
    r.monkey('MonkeyGrunt1', 21, 8)
    r.cover('shelf', 14, 16)
    r.cover('shelf_tall', 26, 15)
    r.cover('shelf', 38, 16)
    r.sign(62 * TS, 11 * TS, 6 * TS, 'GARAGEM')
    r.sprite('cabinet', 6 * TS, 18 * TS)
    r.sprite('cabinet', 7 * TS + 2, 18 * TS)
    r.sprite('cabinet', 33 * TS, 18 * TS)
    r.sprite('rubble', 44 * TS, 18 * TS)
    r.sprite('sign_danger', 55 * TS, 14 * TS)
    r.sprite('cabinet', 78 * TS, 20 * TS)
    return r


def police_05() -> PoliceRoom:
    """Garagem: viaturas e um furgão estacionados para pular, o farol
    `garage` e a porta do pátio interno (arena da dupla)."""
    r = PoliceRoom('room_police_05', 72, 23, 'Garagem')
    r.outdoor = False
    r.backwall(0, 4, 71, 17)
    r.fill(0, 0, 71, 3)               # teto
    r.fill(0, 18, 71, 22)             # chão
    r.fill(18, 16, 22, 17)            # viatura (32 px)
    r.fill(34, 15, 38, 17)            # furgão (48 px)
    r.girder(28, 30, 9)               # luminária
    r.start = foot(4, 18)
    r.entry('EntryFromPolice04', 'from_police_04', foot(4, 18))
    r.entry('EntryFromBoss', 'from_boss', foot(66, 18), facing=-1)
    r.door('DoorToArchive', foot(1, 18), 'room_police_04', 'from_police_05')
    r.door('DoorToBoss', foot(70, 18), 'room_boss_police', 'start')
    r.checkpoint('Checkpoint', foot(56, 18), 'garage')
    r.pig('PigGrunt1', foot(28, 18))
    r.pig('PigGrunt2', foot(46, 18), 1)
    r.monkey('MonkeyGrunt1', 29, 9)
    r.cover('car', 18, 16)
    r.cover('van', 34, 15, True)
    r.sign(64 * TS, 12 * TS, 7 * TS, 'PATIO')
    r.sprite('car', 8 * TS, 18 * TS, True)
    r.sprite('cone', 25 * TS, 18 * TS)
    r.sprite('cone', 26 * TS, 18 * TS)
    r.sprite('puddle', 30 * TS, 18 * TS)
    r.sprite('locker', 48 * TS, 18 * TS)
    r.deco('camera', 60 * TS, 5 * TS, anchor='left_top', z=-4)
    r.sprite('sign_arrow', 67 * TS, 18 * TS)
    return r


ROOMS = [police_01, police_02, police_03, police_04, police_05]


# ---------------------------------------------------------------------------
# Arena da dupla (pátio interno): só o visual
# ---------------------------------------------------------------------------
## A colisão da arena é do GreyboxLayout (chão em y = 248, paredes de 16 px,
## teto de -90 a -74, degraus finos em y = 172). Os tiles do visual ficam
## numa grade deslocada 8 px para baixo, para o chão cair numa linha dela.
ARENA_GRID_Y = 8
ARENA_FLOOR_ROW = 15      # 8 + 15 * 16 = 248
ARENA_COLS = 40
ARENA_TOP_ROW = -7        # teto: linhas -7 e -6 (até y = -72)
ARENA_WALL_TOP = 6        # parede do fundo a partir de y = 104
## Celas no fundo (colunas, linhas) e as luminárias dos poleiros do Macaco.
ARENA_CELLS = [(3, 12), (27, 36)]
ARENA_CELL_TOP = 9
ARENA_LAMPS = (72, 296, 520)
ARENA_STEPS = (128, 416)


def arena_nodes() -> tuple:
    """Nós do cenário da arena e as texturas que eles usam."""
    room = PoliceRoom('room_boss_police', ARENA_COLS, 24, 'Pátio da central')
    for x in range(ARENA_COLS):
        for y in (ARENA_TOP_ROW, ARENA_TOP_ROW + 1, ARENA_FLOOR_ROW, ARENA_FLOOR_ROW + 1):
            room.cells[(x, y)] = CONCRETE
    for y in range(ARENA_TOP_ROW, ARENA_FLOOR_ROW + 2):
        room.cells[(0, y)] = CONCRETE
        room.cells[(ARENA_COLS - 1, y)] = CONCRETE
    tiles = {c: area.concrete_atlas(room, c[0], c[1]) for c in room.cells}
    back = {}
    for y in range(ARENA_WALL_TOP, ARENA_FLOOR_ROW):
        for x in range(1, ARENA_COLS - 1):
            kind = back_kind(room, x, y, 'auto')
            if y == ARENA_WALL_TOP:
                kind = 'stone2'
            for c0, c1 in ARENA_CELLS:
                if c0 <= x <= c1 and y >= ARENA_CELL_TOP:
                    kind = 'bars'
            back[(x, y)] = (BACK_KINDS.index(kind), BACK_ROW)
    floor_y = ARENA_GRID_Y + ARENA_FLOOR_ROW * TS
    wall_y = ARENA_GRID_Y + ARENA_WALL_TOP * TS
    ceil_y = ARENA_GRID_Y + (ARENA_TOP_ROW + 2) * TS
    decor = []
    for x in ARENA_LAMPS:
        decor.append(('hang_lamp', x, ceil_y, False, -5, 0, 'left_top'))
        decor.append(('lamp_glow', x + 24, 46 + 2, False, -4, 0, 'top'))
    for x in ARENA_STEPS:
        decor.append(('catwalk', x, 172, False, -1, 0, 'left_top'))
    for c0, c1 in ARENA_CELLS:
        mid = (c0 + c1 + 1) * TS // 2
        decor.append(('siren', mid, ARENA_GRID_Y + ARENA_CELL_TOP * TS - 2, False, -4, 0, 'feet'))
        decor.append(('siren_glow', mid, ARENA_GRID_Y + ARENA_CELL_TOP * TS - 28, False, -4, 0, 'top'))
    decor += [
        ('board', 320, wall_y + 34, False, -4, 0, 'top'),
        ('bench', 248, floor_y, False, -4, 0, 'feet'),
        ('cooler', 392, floor_y, False, -4, 0, 'feet'),
        ('camera', 30, wall_y + 4, False, -4, 0, 'left_top'),
        ('camera', 610, wall_y + 4, True, -4, 0, 'left_top'),
        ('cone', 236, floor_y, False, -1, 0, 'feet'),
        ('cone', 560, floor_y, False, -1, 0, 'feet'),
    ]
    out = ['[node name="Background" type="ColorRect" parent="."]', 'z_index = -10',
           'offset_left = -400.0', 'offset_top = -400.0', 'offset_right = 1200.0', 'offset_bottom = 600.0',
           'mouse_filter = 2', f'color = {SKY}', '',
           '[node name="FarCity" type="Parallax2D" parent="."]', 'z_index = -9',
           'scroll_scale = Vector2(0.1, 0)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
           '[node name="Sprite2D" type="Sprite2D" parent="FarCity"]',
           f'position = Vector2(0, {360 - FAR_HEIGHT})', 'texture = ExtResource("p_bg_far")',
           'centered = false', '',
           # a sede da polícia em volta do pátio, com o pé atrás da parede
           '[node name="MidStation" type="Parallax2D" parent="."]', 'z_index = -8',
           'scroll_scale = Vector2(0.3, 0)', 'repeat_size = Vector2(640, 0)', 'repeat_times = 3', '',
           '[node name="Sprite2D" type="Sprite2D" parent="MidStation"]',
           f'position = Vector2(0, {wall_y + 90 + 24 - MID_HEIGHT})', 'texture = ExtResource("p_bg_mid")',
           'centered = false', '',
           '[node name="BackWall" type="TileMapLayer" parent="."]', 'z_index = -7',
           f'position = Vector2(0, {ARENA_GRID_Y})', f'modulate = {BACKWALL_TINT}',
           f'tile_map_data = PackedByteArray("{tile_data(back)}")',
           'tile_set = ExtResource("p_tileset")', 'collision_enabled = false', '',
           '[node name="Decor" type="Node2D" parent="."]', '']
    decor_lines = decor_nodes(decor)
    decor_lines = [re.sub(r'ExtResource\("([a-z_]+)"\)', lambda m: f'ExtResource("p_{m.group(1)}")', ln)
                   for ln in decor_lines]
    out += decor_lines
    out += ['[node name="Sign" type="Label" parent="Decor"]', 'z_index = -3',
            'offset_left = 236.0', f'offset_top = {wall_y + 18}.0', 'offset_right = 404.0',
            f'offset_bottom = {wall_y + 34}.0', f'theme_override_colors/font_color = {SIGN_TEXT}',
            'theme_override_font_sizes/font_size = 8', 'text = "CENTRAL DE POLICIA"',
            'horizontal_alignment = 1', '',
            '[node name="ArenaTiles" type="TileMapLayer" parent="."]',
            f'position = Vector2(0, {ARENA_GRID_Y})',
            f'tile_map_data = PackedByteArray("{tile_data(tiles)}")',
            'tile_set = ExtResource("p_tileset")', 'collision_enabled = false', '']
    textures = {'bg_far', 'bg_mid'} | {SPRITES[d[0]] for d in decor}
    return out, textures


def write_arena() -> None:
    """Troca só os nós de cenário da arena (de `Background` até antes de
    `Perches`); a colisão do GreyboxLayout fica invisível (o visual é dos
    tiles e enfeites)."""
    with open(ARENA, encoding='utf-8') as f:
        text = f.read()
    nodes, textures = arena_nodes()
    # tira o que uma rodada anterior pôs
    text = re.sub(r'\[ext_resource [^\n]*id="p_[a-z_]+"\]\n', '', text)
    text = re.sub(r'\n\[sub_resource type="CanvasItemMaterial" id="Material_add"\]\nblend_mode = 1\n', '\n', text)
    ext = [f'[ext_resource type="TileSet" path="res://assets/tilesets/police_tileset.tres" id="p_tileset"]']
    for tex in sorted(textures):
        if tex.startswith('bg_'):
            ext.append(f'[ext_resource type="Texture2D" path="res://assets/backgrounds/police_{tex[3:]}.png" '
                       f'id="p_{tex}"]')
        else:
            ext.append(f'[ext_resource type="Texture2D" path="res://{PROPS_DIR}/{tex}.png" id="p_{tex}"]')
    last_ext = list(re.finditer(r'\[ext_resource [^\n]*\]\n', text))[-1]
    text = (text[:last_ext.end()] + '\n'.join(ext) + '\n\n'
            '[sub_resource type="CanvasItemMaterial" id="Material_add"]\nblend_mode = 1\n'
            + text[last_ext.end():])
    a = text.index('[node name="Background"')
    b = text.index('[node name="Perches"')
    text = text[:a] + '\n'.join(nodes) + '\n' + text[b:]
    for name in ('Layout', 'Steps'):
        head = f'[node name="{name}" type="StaticBody2D" parent="."]\n'
        i = text.index(head) + len(head)
        if not text[i:].startswith('visible = false'):
            text = text[:i] + 'visible = false\n' + text[i:]
    text = re.sub(r'\n{3,}', '\n\n', text)
    with open(ARENA, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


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
        print('room_boss_police.tscn: visual da arena trocado')
