# Central da Polícia e a dupla Porco + Macaco — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** área nova (Central da Polícia, 5 salas + arena) com a luta em dupla Porco samurai + Macaco ninja, 5 reféns que ajudam na luta e dois capangas novos.

**Architecture:** a `BossArena` passa a aceitar vários chefes (lista) e só abre/grava quando todos caem; a HUD mostra uma barra por chefe (sinais do `EventBus` ganham `boss_id`). Cada chefe herda de `Boss` com estados próprios; um `DuoDirector` na arena reveza os ataques e dispara o ataque combinado. Reféns são cenas `Hostage` com tranca que grava uma marca `hostage_*` no `GameState`; a arena lê a contagem e cria o apoio. Placeholder primeiro (Sprite2D parado com `base.png` / retângulos), arte depois.

**Tech Stack:** Godot 4.6.1, GDScript tipado; Python 3 + Pillow para gerar arte e salas (`tools/`).

**Spec:** `docs/superpowers/specs/2026-12-16-central-policia-design.md` (ler antes; o `CLAUDE.md` vale inteiro).

## Global Constraints
- Comentários e textos em PT-BR; identificadores em inglês; tipagem estática estrita; números em `@export`/`Resource`.
- Encostar não machuca: `contact_damage` 0 em chefes e capangas; corpo só machuca em ataque de corpo (`set_body_attack`).
- Rotas obrigatórias e a luta **não exigem Forma** (área aberta desde o começo); 2 reféns escondidos exigem `wall_climb` e `break_blocks`.
- Vencível com **0 reféns salvos**.
- Arena com pelo menos 640×360 de luta; teto em y = -90; degraus finos na camada 9 `hero_platform`.
- Nunca inventar `uid://`; não editar `.godot/`.
- Testes: `cd my-hero-son && godot --headless res://tests/<x>.tscn`; tudo: `bash tools/run_tests.sh` (deve imprimir "TODOS OS TESTES PASSARAM").
- Arte da PixelLab só depois da luta jogável, com o dono aprovando o número de gerações.

## Review Focus
1. Morrer depois de derrubar só um dos dois: a luta recomeça com **os dois** vivos (nada gravado antes da vitória completa). → teste na Task 1 e Task 5.
2. Matar os dois quase juntos (no mesmo quadro ou durante a derrota do outro): a arena abre uma vez, sem erro e sem "fúria" no morto. → Task 4.
3. Voltar à arena já vencida: os dois somem, portas abertas, policiais salvos comemorando, nenhuma barra na HUD. → Task 5.
4. Tranca do refém atingida por tiro de inimigo/chefe ou pela onda do porco: não abre (só ataques do herói). → Task 5.
5. As arenas antigas (Tigre, Girafa, Morcego, Rinoceronte, Águia) e a Planta-mãe continuam iguais com a mudança dos sinais da HUD. → Task 1 (suíte completa).

---

### Task 1: Arena e HUD com vários chefes

**Files:**
- Modify: `my-hero-son/autoload/event_bus.gd`, `my-hero-son/entities/bosses/boss.gd`, `my-hero-son/levels/boss_arena.gd`, `my-hero-son/ui/hud/hud.gd`, `my-hero-son/ui/hud/hud.tscn`
- Test: `my-hero-son/tests/test_rooms.gd` (itens novos) — ou `tests/test_boss_duo.gd` criado na Task 2; aqui basta um teste com dois chefes falsos em `tests/test_multi_boss.gd/.tscn`.

**Interfaces:**
- Produces:
  - `EventBus.boss_fight_started(boss_id: StringName, display_name: String, max_health: int)` e `EventBus.boss_health_changed(boss_id: StringName, current: int, maximum: int)` (o `boss_defeated(boss_id)` fica igual). Atualizar todos os emissores/ouvintes (`grep -rn "boss_fight_started\|boss_health_changed"`).
  - `Boss.persist_defeat: bool = true` (`@export`): se falso, `finish_defeat()` não chama `GameState.mark_boss_defeated`/`unlock_form` (a arena grava).
  - `Boss.on_partner_defeated() -> void` (virtual, padrão vazio).
  - `BossArena.extra_bosses: Array[Boss]` (`@export`, padrão vazio) e `BossArena.get_bosses() -> Array[Boss]` (`boss` + extras). A arena: liga `target` em todos; quando um cai, chama `on_partner_defeated()` nos vivos; quando **todos** caem, marca todos no `GameState` (para os de `persist_defeat` falso), salva (`GameState.autosave()`) e abre. Arena já vencida = todos os ids marcados.
  - HUD: uma barra por `boss_id` (até 2; a 2ª abaixo da 1ª, `BossBar2`/`BossName2`); some a barra do id derrotado.

- [ ] **Step 1: teste com dois chefes falsos** (`test_multi_boss`): arena mínima criada no código com dois `Boss` de teste (cena `tests/fixtures/dummy_boss.tscn`: Boss com `HealthComponent` 4 de vida, `persist_defeat = false`, estado único que chama `begin_fight()`). Asserts: duas barras visíveis com os nomes; matar o 1º → barra 1 some, `on_partner_defeated` chamado no 2º (flag no dummy), porta fechada, `GameState.is_boss_defeated` falso para os dois; recriar a arena (simula morte) → os dois vivos; matar os dois → porta aberta, os dois marcados.
- [ ] **Step 2:** rodar e ver falhar.
- [ ] **Step 3:** implementar as interfaces acima.
- [ ] **Step 4:** `test_multi_boss` passa e a suíte inteira passa (Review Focus 5).
- [ ] **Step 5:** commit "Arena e HUD aceitam vários chefes".

### Task 2: Arena da dupla (greybox) e o Porco samurai

**Files:**
- Create: `my-hero-son/levels/rooms/room_boss_police.tscn` (BossArena greybox: `GreyboxLayout`, chão em y = 248, paredes, teto -90; 2 degraus `hero_platform` em (128..224, 172) e (416..512, 172); 3 "vigas" do macaco como `Marker2D` em `Perches` a y = 40: x 96, 320, 544; entradas `start` e `from_police`), `my-hero-son/entities/bosses/police_duo/boss_samurai_pig.gd/.tscn`, `states/pig_*.gd` (`intro`, `idle`, `guard`, `iai`, `overhead`, `dead`)
- Test: `my-hero-son/tests/test_boss_duo.gd/.tscn`

**Interfaces:**
- Consumes: Task 1.
- Produces: `class_name BossSamuraiPig extends Boss`, `boss_id &"samurai_pig"`, `display_name "PORCO SAMURAI"`, vida 32, `persist_defeat = false`.
  - `start_attack(name: StringName) -> void` (`&"iai"`, `&"overhead"`) e `is_attacking() -> bool` (o diretor usa).
  - `guarding: bool`; `break_guard(duration: float) -> void` (apoio dos policiais); hurtbox `shielded` quando `guarding` e o golpe vem da frente (comparar `from_position.x` com `facing`).
  - `@export` com padrões: `iai_warn_time 0.7`, `iai_speed 520`, `iai_damage 3`, `overhead_damage 3`, `wave_scene` (`res://entities/projectiles/rhino_wave.tscn`), `guard_open_time 1.0` (janela depois de cada ataque), `duel_speed_multiplier 1.35`.
  - Duelo: `on_partner_defeated()` → `guarding` nunca liga, velocidade × `duel_speed_multiplier`, o `iai` solta uma onda (`wave_scene`).
  - Visual placeholder: `Sprite2D` com `res://assets/sprites/samurai_pig/samurai_pig_base.png` (copiar `reference/bosses/samurai_pig/gen/base.png`), pés na origem.

- [ ] **Step 1: testes** em `test_boss_duo`: apresentação sem dano por contato; tiro de frente na guarda não tira vida (`hit_blocked`), tiro pelas costas tira; `iai`: aviso ≥ 0.7 s, herói parado no chão toma dano, herói no degrau (y 172) não; `overhead`: duas ondas, uma para cada lado; janela: tiro de frente acerta até `guard_open_time` depois do ataque.
- [ ] **Step 2:** ver falhar. **Step 3:** implementar. **Step 4:** passar. **Step 5:** commit "Porco samurai (placeholder) e arena da dupla".

### Task 3: Macaco ninja

**Files:**
- Create: `my-hero-son/entities/bosses/police_duo/boss_ninja_monkey.gd/.tscn`, `states/monkey_*.gd` (`intro`, `perch`, `swing`, `kunai`, `dive`, `landed`, `kunai_rain`, `dead`), `kunai.gd/.tscn` (`class_name Kunai`, projétil do grupo `Boss.PROJECTILE_GROUP`, finca no cenário e some em 0.6 s)
- Modify: `room_boss_police.tscn` (instanciar o macaco), `tests/test_boss_duo.gd`

**Interfaces:**
- Produces: `class_name BossNinjaMonkey extends Boss`, `boss_id &"ninja_monkey"`, `display_name "MACACO NINJA"`, vida 20, `persist_defeat = false`, sem gravidade quando empoleirado.
  - `start_attack(name)` com `&"kunai"`, `&"dive"`, `&"kunai_rain"`; `is_attacking() -> bool`; `perches: Array[Vector2]` (lidos dos `Marker2D` da arena).
  - `@export`: `kunai_count 3`, `kunai_spread_deg 14`, `kunai_damage 2`, `kunai_warn_time 0.45`, `dive_damage 3`, `landed_time 1.2`, `swing_time 0.8`, `rain_count 6`, `katana_speed_multiplier 1.3`.
  - `kunai_rain`: kunais caem em cima dos dois degraus (x de cada degrau ± 40), com marca 0.5 s antes.
  - Katana: `on_partner_defeated()` → `has_katana = true`; o `dive` vira corte ao pousar (área 64×32 à frente, dano 3) e ele troca de viga × `katana_speed_multiplier`.
  - Hurtbox só pega de baixo/do degrau quando empoleirado; no `landed` qualquer tiro pega.

- [ ] **Step 1: testes**: leque de 3 kunais mirado (o do meio passa a ≤ 12 px do peito do herói parado); olho acende ≥ 0.45 s antes; `dive` cai perto do herói e fica `landed_time` no chão; `kunai_rain` acerta quem está no degrau e não quem está no chão longe do degrau; kunai some ao bater na parede.
- [ ] **Step 2–4:** falhar, implementar, passar. **Step 5:** commit "Macaco ninja (placeholder)".

### Task 4: Diretor da dupla e quem sobra

**Files:**
- Create: `my-hero-son/entities/bosses/police_duo/duo_director.gd` (`class_name DuoDirector extends Node`, nó filho da arena)
- Modify: as duas cenas/estados (Idle/Perch pedem vez ao diretor), `room_boss_police.tscn`, `tests/test_boss_duo.gd`

**Interfaces:**
- Consumes: `start_attack`, `is_attacking` das Tasks 2–3; `on_partner_defeated` da Task 1.
- Produces: `@export var pig: BossSamuraiPig`, `@export var monkey: BossNinjaMonkey`, `@export var gap_time: float = 0.9` (pausa entre ataques), `@export var combo_every: int = 4`, `@export var combo_delay: float = 0.6` (fim da chuva → início do `iai`).
  - Regra: só um ataca por vez; alterna (porco, macaco...), escolhendo o ataque com `Boss.pick_attack`; a cada `combo_every` ataques: `monkey.start_attack(&"kunai_rain")` e, `combo_delay` depois do fim, `pig.start_attack(&"iai")`. Com um só vivo, ele ataca sozinho com `gap_time × 0.6`.
  - `force_next(attack_owner: Boss, name: StringName)` só para testes.

- [ ] **Step 1: testes**: em 10 s nunca os dois em ataque ao mesmo tempo, exceto a janela do combo; o combo acontece na ordem chuva → corte; matar o macaco → porco em duelo (sem guarda) e ataca sozinho; matar o porco → macaco com katana; matar os dois no mesmo quadro → arena abre uma vez sem erro (Review Focus 2); morrer com o macaco morto → recomeça com os dois (Review Focus 1); vitória com 0 reféns.
- [ ] **Step 2–4.** **Step 5:** commit "Diretor da dupla: revezamento, combo e quem sobra".

### Task 5: Reféns e apoio na arena

**Files:**
- Create: `my-hero-son/levels/props/hostage.gd/.tscn` (`class_name Hostage`), `my-hero-son/levels/props/health_drop.gd/.tscn` (`class_name HealthDrop`: cai, cura 4, some em 8 s), `my-hero-son/levels/props/police_support.gd` (`class_name PoliceSupport`, na arena)
- Modify: `my-hero-son/autoload/game_state.gd`, `room_boss_police.tscn`, `tests/test_boss_duo.gd`; Create `tests/test_hostage.gd/.tscn`

**Interfaces:**
- Produces:
  - `GameState.HOSTAGE_PREFIX: String = "hostage_"`, `GameState.rescue_hostage(id: StringName) -> bool` (marca e `autosave()`), `GameState.rescued_hostage_count() -> int`, `GameState.ALL_HOSTAGES: int = 5`.
  - `Hostage`: `@export var hostage_id: StringName` (ex. `&"hostage_lobby"`), `@export var thanks_text: String`; tranca = `HurtboxComponent` na camada 7 (`enemy_hurtbox`) com `HealthComponent` de 3; ao quebrar: `GameState.rescue_hostage`, `EventBus.hud_message.emit(thanks_text)`, o policial (retângulo azul por enquanto) corre para a direita e some; se a marca já existe, a cela nasce aberta e vazia.
  - `PoliceSupport`: `@export var spots: Array[Marker2D]` (atrás das grades ao fundo), `drop_interval 9.0`, `guard_break_interval 7.0`, `guard_break_time 1.5`. Cria `rescued_hostage_count()` policiais; com ≥1: a cada `drop_interval / count` solta um `HealthDrop` perto do herói; com ≥3: a cada `guard_break_interval` atira no porco (`pig.break_guard(guard_break_time)`). Nunca dá dano no herói; não é alvo dos chefes. Depois da vitória ficam comemorando (pulinho).
  - Salvar todos (5): só marca `&"police_all_rescued"` (o prêmio é decidido depois; deixar comentário).
- [ ] **Step 1: testes** (`test_hostage`): tiro do herói quebra a tranca em 3; tiro do inimigo/chefe e a onda do porco não (Review Focus 4); marca gravada; cela volta aberta ao recriar a sala. Em `test_boss_duo`: com 0 salvos não há policiais; com 3, cai cura e a guarda quebra; arena vencida → sem barras, policiais comemorando (Review Focus 3).
- [ ] **Step 2–4.** **Step 5:** commit "Reféns e apoio da polícia na luta".

### Task 6: Capangas: porquinho e macaquinho robôs

**Files:**
- Create: `my-hero-son/entities/enemies/pig_grunt/pig_grunt.gd/.tscn` (`class_name PigGrunt`), `my-hero-son/entities/enemies/monkey_grunt/monkey_grunt.gd/.tscn` (`class_name MonkeyGrunt`), `monkey_bolt.tscn` (porca de sucata; reaproveitar o arco do `MineMiner.solve_launch`)
- Test: `my-hero-son/tests/test_police_enemies.gd/.tscn`

**Interfaces:**
- `PigGrunt`: anda (`walk_speed 30`), escudo de frente (`HurtboxComponent.shielded` pelo lado, como o porco), cassetete com aviso 0.4 s (dano 2, alcance 36), 5 de vida, `apply_knockback`, vira na borda/parede (como o `soldier_walker`).
- `MonkeyGrunt`: preso num ponto alto (`hang_point`), balança de leve, com o herói a ≤ 240 px e à vista acende o olho 0.45 s e joga a porca em arco nos pés dele (dano 2), 3 de vida; ao levar dano solta e cai, e no chão corre fugindo até a parede (não ataca no chão).
- Placeholder desenhado por código (`_draw`), cores do conceito.
- [ ] **Step 1: testes**: escudo bloqueia de frente e não de costas; cassetete com aviso; porca cai a ≤ 16 px dos pés do herói parado; sem visão (parede no meio) não joga; macaquinho cai ao levar dano; encostar não machuca.
- [ ] **Step 2–4.** **Step 5:** commit "Capangas da central: porquinho e macaquinho".

### Task 7: Salas da central e a porta na avenida

**Files:**
- Create: `tools/build_police_rooms.py` (usa o `RoomDef` do `build_area_rooms.py`; tiles da cidade por enquanto), gera `room_police_01..05`
- Modify: `room_city_02` via `tools/build_area_rooms.py` (porta `DoorToPolice` → `room_police_01`/`from_city`), `room_boss_police.tscn` (`DoorToGarage` → `room_police_05`/`from_boss`), `tests/test_rooms.gd` (`_test_links`)
- Test: `my-hero-son/tests/test_police_area.gd/.tscn`

**Interfaces/decisões:**
- 01 fachada (2 porquinhos, 1 macaquinho, refém `hostage_facade` no caminho) → 02 recepção/escritórios (macaquinhos nas luminárias, refém `hostage_lobby`, refém escondido `hostage_records` no alto de uma chapa lisa: `wall_climb`) → 03 carceragem (refém `hostage_cells` no caminho, farol `cells`) → 04 subsolo/arquivo (refém `hostage_vault` atrás de bloco rachado `break_blocks`, `persist_id`) → 05 garagem (farol `garage`, porta `DoorToBoss` → `room_boss_police`/`start`). Total 5 reféns: 3 no caminho, 2 escondidos.
- Regras de geometria do `CLAUDE.md` (área do Tigre). Nenhuma rota obrigatória exige Forma.
- [ ] **Step 1: testes** (`test_police_area`): toda porta aponta para entrada existente; 5 `Hostage` com ids únicos na área; os 3 do caminho alcançáveis pelo robô com a Forma base, ida e volta (como `test_tiger_area`); inimigos com os pés no chão/no ponto alto; faróis gravam.
- [ ] **Step 2–4.** **Step 5:** commit "Salas da Central da Polícia e porta na avenida".

### Task 8: Visual de delegacia (código)

**Files:**
- Create: `tools/gen_police_sprites.py` → `assets/tilesets/police_tileset.png/.tres` (piso, parede de azulejo, grade de cela, passarela de mão única), props `police_*` (viatura tombada, mesa, arquivo, luminária, cela, barricada, placa) e o placeholder do policial e dos capangas em sprite
- Modify: `tools/build_police_rooms.py` (usar o tileset novo), `room_boss_police.tscn` (pátio: celas ao fundo, passarelas, luminárias)
- [ ] **Step 1:** gerar; **Step 2:** rodar os testes da área e da dupla; **Step 3:** conferir imagem com `--write-movie` de cada sala e da arena; **Step 4:** commit "Visual de delegacia".
- Fundo em camadas (PixelLab) e as animações da dupla/capangas: **pedir ao dono** o orçamento de gerações antes (fora deste plano).

### Task 9: Documentos

- Modify: `CLAUDE.md` (3.1: pastas/arquivos novos; 5: decisões — vários chefes por arena, `persist_defeat`, reféns), `ROADMAP.md` (tarefas e registro de entregas com o que o dono deve testar), `design/GAME_BRIEF.md` (status).
- [ ] `bash tools/run_tests.sh` → "TODOS OS TESTES PASSARAM"; import e `--quit-after 120` sem erro; commit e push na `Dev`.
