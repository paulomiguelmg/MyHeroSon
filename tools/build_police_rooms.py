"""Monta as salas da Central da Polícia (room_police_01 a 05).

Uso: python tools/build_police_rooms.py [--ascii]

Usa o RoomDef e o write_room do tools/build_area_rooms.py (tiles da cidade
por enquanto; o visual próprio de delegacia vem depois). Cada sala é
descrita em células de 16x16 e o script escreve a cena .tscn inteira.

Atenção: rodar de novo **substitui** as cenas room_police_*.tscn. Para mudar
a geometria, mude aqui e rode de novo.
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
import sys

sys.path.insert(0, os.path.dirname(__file__))
import build_area_rooms as area  # noqa: E402
from build_area_rooms import RoomDef, foot, TS  # noqa: E402

## Cenas extras da área (o write_room só escreve as que a sala usa).
area.EXT += [
    ('PackedScene', 'res://levels/props/hostage.tscn', 'hostage'),
    ('PackedScene', 'res://entities/enemies/pig_grunt/pig_grunt.tscn', 'pig'),
    ('PackedScene', 'res://entities/enemies/monkey_grunt/monkey_grunt.tscn', 'monkey'),
]

## Cores dos enfeites desenhados com retângulos (placeholder da delegacia).
BAR_COLOR = 'Color(0.36, 0.4, 0.48, 1)'
CELL_DARK = 'Color(0.05, 0.06, 0.09, 1)'
SIREN_BLUE = 'Color(0.25, 0.45, 1, 1)'
SIREN_RED = 'Color(0.9, 0.2, 0.2, 1)'
SIGN_COLOR = 'Color(0.12, 0.16, 0.3, 1)'
SIGN_TEXT = 'Color(0.85, 0.88, 1, 1)'
BLOCK_COLOR = 'Color(0.4, 0.38, 0.46, 1)'
BLOCK_CRACK = 'Color(0.12, 0.1, 0.16, 1)'
## A mão do macaquinho fica esta altura (px) abaixo da borda de baixo da
## célula da luminária (o cabo do desenho sobe 8 px).
MONKEY_HANG_GAP = 6


class PoliceRoom(RoomDef):
    def __init__(self, name: str, w: int, h: int, title: str) -> None:
        super().__init__(name, w, h, title)
        self.blocks = set()
        self._rects = 0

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

    def rect(self, x: float, y: float, w: float, h: float, color: str, z: int = -4) -> None:
        """Retângulo de enfeite (grade, sirene, placa)."""
        self._rects += 1
        self.add(f'[node name="Deco{self._rects}" type="ColorRect" parent="."]\n'
                 f'z_index = {z}\n'
                 f'offset_left = {x}.0\noffset_top = {y}.0\n'
                 f'offset_right = {x + w}.0\noffset_bottom = {y + h}.0\n'
                 'mouse_filter = 2\n'
                 f'color = {color}')

    def bars(self, x0: int, x1: int, floor_y: int, height: int = 64) -> None:
        """Celas vazias no fundo: fundo escuro e grades a cada 8 px."""
        self.rect(x0, floor_y - height, x1 - x0, height, CELL_DARK, -5)
        self.rect(x0, floor_y - height, x1 - x0, 4, BAR_COLOR)
        for x in range(x0 + 3, x1, 8):
            self.rect(x, floor_y - height, 3, height, BAR_COLOR)

    def siren(self, x: int, y: int) -> None:
        """Giroflex de viatura (azul e vermelho)."""
        self.rect(x, y, 6, 4, SIREN_BLUE, -1)
        self.rect(x + 6, y, 6, 4, SIREN_RED, -1)

    def sign(self, x: int, y: int, w: int, text: str) -> None:
        """Placa com texto (fonte do tema)."""
        self.rect(x, y, w, 14, SIGN_COLOR, -3)
        self._rects += 1
        self.add(f'[node name="Deco{self._rects}" type="Label" parent="."]\n'
                 'z_index = -2\n'
                 f'offset_left = {x}.0\noffset_top = {y + 1}.0\n'
                 f'offset_right = {x + w}.0\noffset_bottom = {y + 13}.0\n'
                 'theme_override_font_sizes/font_size = 8\n'
                 f'theme_override_colors/font_color = {SIGN_TEXT}\n'
                 f'text = "{text}"\n'
                 'horizontal_alignment = 1')


def ascii_map(room: PoliceRoom) -> str:
    text = area.ascii_map(room)
    lines = text.split('\n')
    for (x, y) in room.blocks:
        row = 1 + y
        if 0 <= y < room.h and 0 <= x < room.w:
            line = lines[row]
            pos = 4 + x
            lines[row] = line[:pos] + 'X' + line[pos + 1:]
    return '\n'.join(lines)


# ---------------------------------------------------------------------------
# Salas
# ---------------------------------------------------------------------------
def police_01() -> PoliceRoom:
    """Fachada: rua em frente à central, com viaturas tombadas e
    barricadas; um refém numa cela improvisada no meio do caminho e a
    escadaria da entrada no fim (saída pela borda direita)."""
    r = PoliceRoom('room_police_01', 72, 23, 'Fachada da central')
    r.street_y = 17 * TS
    r.shade_y = r.street_y + 24
    r.fill(0, 17, 71, 22)             # rua
    r.fill(14, 15, 16, 16)            # barricada de concreto (32 px)
    r.fill(24, 15, 28, 16)            # viatura tombada (32 px)
    r.fill(48, 16, 49, 16)            # cavalete (16 px)
    r.fill(56, 15, 71, 16)            # escadaria da entrada (32 px)
    r.girder(32, 35, 9)               # poste de luz caído (luminária)
    r.backwall(52, 3, 71, 14)         # fachada do prédio
    for x0, y0 in ((55, 5), (61, 5), (67, 5), (55, 10), (61, 10)):
        r.backwall(x0, y0, x0 + 2, y0 + 2, remove=True)
    r.start = foot(4, 17)
    r.entry('EntryFromCity', 'from_city', foot(4, 17))
    r.entry('EntryFromPolice02', 'from_police_02', foot(67, 15), facing=-1, air=True)
    r.door('DoorToCity', foot(1, 17), 'room_city_02', 'from_police')
    r.edge_door('ExitRight', 'right', 9, 14, 'room_police_02', 'from_police_01')
    r.hostage('HostageFacade', foot(42, 17), 'hostage_facade', 'VALEU, MIGUEL!')
    r.pig('PigGrunt1', foot(20, 17))
    r.pig('PigGrunt2', foot(38, 17), 1)
    r.monkey('MonkeyGrunt1', 34, 9)
    r.sign(57 * TS, 2 * TS + 4, 12 * TS, 'CENTRAL DE POLICIA')
    r.siren(25 * TS, 15 * TS - 4)
    r.siren(70 * TS, 15 * TS - 4)
    r.sprite('car', 22 * TS, 17 * TS, True)
    r.sprite('barricade', 11 * TS, 17 * TS)
    r.sprite('sign_danger', 46 * TS, 17 * TS)
    r.sprite('rubble', 31 * TS, 17 * TS)
    r.sprite('puddle_lit', 52 * TS, 17 * TS)
    r.lamp(8 * TS, 17 * TS)
    r.lamp(53 * TS, 17 * TS)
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
    r.backwall(0, 3, 95, 20)
    for x0 in (6, 30, 50, 86):
        r.backwall(x0, 6, x0 + 3, 9, remove=True)     # janelas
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
    r.backwall(62, 3, 78, 7)
    r.backwall(68, 8, 70, 15)
    r.start = foot(3, 21)
    r.entry('EntryFromPolice01', 'from_police_01', foot(3, 21), air=True)
    r.entry('EntryFromPolice03', 'from_police_03', foot(92, 21), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 16, 20, 'room_police_01', 'from_police_02')
    r.edge_door('ExitRight', 'right', 16, 20, 'room_police_03', 'from_police_02')
    r.hostage('HostageLobby', foot(48, 21), 'hostage_lobby', 'OBRIGADO, MIGUEL!')
    r.hostage('HostageRecords', foot(75, 8), 'hostage_records', 'VOCE ME ACHOU!')
    r.monkey('MonkeyGrunt1', 21, 8)
    r.monkey('MonkeyGrunt2', 41, 8)
    r.pig('PigGrunt1', foot(54, 21))
    r.sign(12 * TS, 16 * TS, 6 * TS, 'RECEPCAO')
    r.sign(63 * TS, 17 * TS, 8 * TS, 'ARQUIVO')
    r.sprite('rubble', 30 * TS, 21 * TS)
    r.sprite('sign_arrow', 88 * TS, 21 * TS)
    r.lamp(45 * TS, 21 * TS)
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
    r.girder(26, 34, 13)              # passarela das celas de cima
    r.girder(46, 48, 9)               # luminária
    r.fill(52, 15, 54, 17)            # divisória do bloco B (48 px)
    r.start = foot(3, 18)
    r.entry('EntryFromPolice02', 'from_police_02', foot(3, 18), air=True)
    r.entry('EntryFromPolice04', 'from_police_04', foot(84, 18), facing=-1, air=True)
    r.edge_door('ExitLeft', 'left', 13, 17, 'room_police_02', 'from_police_03')
    r.edge_door('ExitRight', 'right', 13, 17, 'room_police_04', 'from_police_03')
    r.checkpoint('Checkpoint', foot(62, 18), 'cells')
    r.hostage('HostageCells', foot(40, 18), 'hostage_cells', 'FINALMENTE LIVRE!')
    r.pig('PigGrunt1', foot(22, 18))
    r.pig('PigGrunt2', foot(72, 18), 1)
    r.monkey('MonkeyGrunt1', 47, 9)
    for x0, x1 in ((20 * TS, 25 * TS), (27 * TS, 34 * TS), (56 * TS, 60 * TS), (66 * TS, 80 * TS)):
        r.bars(x0, x1, 18 * TS)
    r.bars(27 * TS, 34 * TS, 13 * TS, 48)
    r.sign(40 * TS - 24, 11 * TS, 48, 'BLOCO A')
    r.sign(56 * TS, 11 * TS, 48, 'BLOCO B')
    r.lamp(10 * TS, 18 * TS)
    r.sprite('sign_arrow', 82 * TS, 18 * TS)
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
    r.sign(62 * TS, 11 * TS, 6 * TS, 'GARAGEM')
    r.sprite('rubble', 44 * TS, 18 * TS)
    r.sprite('sign_danger', 55 * TS, 14 * TS)
    r.lamp(8 * TS, 18 * TS)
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
    r.siren(19 * TS, 16 * TS - 4)
    r.siren(35 * TS, 15 * TS - 4)
    r.sign(64 * TS, 12 * TS, 7 * TS, 'PATIO')
    r.sprite('car', 12 * TS, 18 * TS)
    r.sprite('puddle', 26 * TS, 18 * TS)
    r.sprite('sign_arrow', 67 * TS, 18 * TS)
    r.lamp(52 * TS, 18 * TS)
    return r


ROOMS = [police_01, police_02, police_03, police_04, police_05]


if __name__ == '__main__':
    only_ascii = '--ascii' in sys.argv
    for build in ROOMS:
        room = build()
        if only_ascii:
            print(ascii_map(room))
            print()
        else:
            area.write_room(room)
            print(f'{room.name}.tscn escrita')
