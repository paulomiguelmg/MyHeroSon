# Central da Polícia e a dupla Porco samurai + Macaco ninja — design

Data: 2026-12-16. Aprovado pelo dono na conversa (planejamento com o Claude).

## 1. Intenção e porquê
Os vilões estão **tomando a cidade** e ocupam lugares estratégicos. A dupla **Porco samurai**
e **Macaco ninja** tomou a **central da polícia** e fez os policiais de **reféns**, com
**porcos e macacos robôs menores** como capangas. O dono quer:
- uma **luta de chefe em dupla** (os dois ao mesmo tempo), diferente de tudo que o jogo tem;
- uma **área com identidade própria de inimigos** (como a mina, que ele elogiou);
- um **objetivo extra**: salvar os reféns, que ajudam na luta.

## 2. Objetivos, não-objetivos, anti-objetivos
**Objetivos**
- Área nova: 5 salas + arena, entrada por uma porta na **avenida das torres** (`room_city_02`).
- 5 reféns em celas trancadas; 3 no caminho normal, 2 escondidos que pedem Formas.
- 2 capangas novos: **porquinho robô** e **macaquinho robô**.
- Chefe em dupla com **duas barras de vida**, ataque combinado e mudança quando um cai.
- Reféns salvos **ajudam na luta**; salvar **todos** dá um prêmio extra.

**Não-objetivos (agora)**
- O prêmio da dupla (habilidades, não Forma) e o prêmio dos 5 reféns: **a decidir depois**
  pelo dono. Deixar o gancho no código (marcas no `GameState`), sem efeito ainda.
- Diálogos longos e cenas com os policiais: só uma frase curta ao salvar.
- Mapa/minimapa (tarefa separada no roteiro).

**Anti-objetivos (seria fracasso mesmo funcionando)**
- Uma luta em que os dois atacam juntos o tempo todo e não dá para ler o que vem
  (só o ataque combinado é simultâneo e ele tem aviso claro).
- Obrigar a salvar reféns para vencer (ajudam, não são obrigatórios).
- Reféns que dá para matar ou que morrem por acidente.
- Dano por encostar nos chefes ou capangas (regra do jogo: só ataques machucam).

## 3. Restrições (do projeto)
- Godot 4.6.1, GDScript tipado, regras do `CLAUDE.md` (composição, dados em `Resource`,
  `EventBus` só para eventos entre sistemas, `GameState` para o que persiste).
- Resolução 640×360; arena de chefe com pelo menos 640×360 de luta.
- Camadas de física da seção 2.7 do `CLAUDE.md`; degraus finos do herói na camada 9.
- Hoje o jogo só sabe ter **um chefe por arena**: `BossArena.boss: Boss`, HUD com uma barra
  (`EventBus.boss_fight_started/boss_health_changed/boss_defeated`). Isso precisa crescer
  para dois chefes sem quebrar as arenas existentes.
- Encostar não machuca (`contact_damage` 0); corpo só machuca em ataques de corpo.
- Placeholder primeiro, arte depois; jogo jogável e testes passando a cada commit.
- PixelLab: contar gerações; pedir antes de gastos grandes.

## 4. Abordagens consideradas
- **A) Luta primeiro com placeholder (escolhida pelo Claude; o dono deixou o "como"):**
  arena + dupla com corpos retangulares + reféns ajudando + teste automático; depois capangas,
  salas e arte. Valida cedo a parte mais difícil e arriscada (a luta em dupla).
- B) Área primeiro, luta por último: deixa o mais difícil para o fim, sem teste.
- C) Arte primeiro: gasta gerações em animações antes de saber se os ataques funcionam.

## 5. O que foi decidido (pelo dono)
### 5.1 Lugar e área
Central da polícia tomada, entrada pela avenida das torres (`room_city_02`). Sequência proposta
pelo Claude e aceita: 1) fachada (barricadas, viaturas tombadas) → 2) recepção e escritórios
(luminárias para os macaquinhos) → 3) carceragem (corredores de celas) → 4) subsolo/arquivo
(escuro, refém escondido) → 5) garagem (farol antes da luta, porta da arena) → 6) arena: pátio
interno (chão livre, passarelas e luminárias no alto, celas com reféns ao fundo, só cenário).

### 5.2 Reféns
- 5 policiais em celas trancadas. O Miguel **destrói a tranca** (tiro ou golpe); o policial
  diz uma frase curta e sai correndo. Cada salvamento é gravado no save.
- 3 no caminho normal, 2 escondidos atrás de habilidades de Forma (ex.: escalada do Tigre
  `wall_climb`, quebrar bloco do Rinoceronte `break_blocks`). Nenhuma rota obrigatória exige Forma.
- **Ajudam na luta (B):** cada policial salvo aparece na arena e dá apoio (jogar cápsula de
  vida, tiro que quebra a guarda do porco). Mais salvos = mais apoio.
- **Salvar todos (C):** prêmio extra (a decidir).

### 5.3 Capangas
- **Porquinho robô:** escudo e cassetete, avança devagar, bloqueia de frente
  (`HurtboxComponent.shielded` pelo lado), golpe com aviso.
- **Macaquinho robô:** pendurado em luminárias/grades, joga coisas do alto com aviso (olho
  acende), em arco. (O plano antigo do macaco de cipó da Selva vem para cá.)

### 5.4 Luta da dupla (os dois ao mesmo tempo)
- **Duas barras de vida** (porco mais resistente). O jogador escolhe quem derrubar primeiro.
- **Porco samurai (chão, lento e forte):** corte relâmpago (guarda + brilho na lâmina, atravessa
  a arena rente ao chão: pule ou suba no degrau); golpe de cima (salta e crava a espada, ondas
  para os dois lados); **guarda** (parado de frente, bloqueia tiros; acertar pelas costas, de
  cima ou logo depois de um ataque).
- **Macaco ninja (alto, rápido e frágil):** leque de kunais mirado (olho acende antes);
  voadora (despenca da viga em cima do herói e fica uns instantes no chão = janela);
  balanço entre luminárias/vigas.
- **Ataque em dupla** (a cada poucos ataques): chuva de kunais nos degraus força o Miguel a
  descer, logo depois o corte relâmpago do porco no chão.
- **Quando um cai:** macaco primeiro → porco larga a guarda e entra em **duelo** (mais rápido,
  o corte solta onda); porco primeiro → **macaco pega a katana** e ataca de espada.
- Visual: `reference/bosses/samurai_pig/gen/base.png` e `reference/bosses/monkey/gen/base.png`
  (128×128, olhando à direita).

### 5.5 Progressão e visual (dono)
- **Aberta desde o começo:** a porta na avenida das torres funciona já na 1ª visita; a dupla
  pode ser o primeiro chefe (o Miguel sem Formas). A luta e as rotas obrigatórias não podem
  exigir Forma; os 2 reféns escondidos ficam para quando o jogador voltar com Tigre/Rinoceronte.
- **Visual próprio de delegacia:** tileset, fundo e enfeites próprios (piso e paredes de
  delegacia, celas, viaturas, luminárias, grades), como a mina e a base aérea. Vem depois da
  luta jogável com placeholder.

## 5.6 Decisões do Claude depois da revisão (o dono pode mudar)
- **Vencível sem reféns:** a guarda do porco abre sozinha pelas janelas (costas, de cima, logo
  depois de cada ataque); o tiro dos policiais é só um atalho. Um teste confere a vitória com 0 reféns.
- **Apoio lê o save:** entram na arena todos os policiais com a marca de salvo no `GameState`
  (inclusive de visitas anteriores), a cada tentativa da luta. Depois da vitória ficam na
  arena como cenário, comemorando.
- **Arte fora desta etapa:** o plano vai até a luta e a área jogáveis com placeholder
  (retângulos e os `base.png` parados). As animações e o orçamento de gerações são pedidos ao
  dono depois, com a luta já testada.

## 6. Deixado para o construtor
- Números (vida, dano, tempos, velocidades), sempre em `@export`/`Resource` (ajuste fino é 🎮 do dono).
- Como estender `BossArena`/HUD/`EventBus` para dois chefes mantendo as arenas atuais iguais.
- Como representar refém (cena `Hostage` com tranca, marca no `GameState`) e o apoio na arena.
- Geometria das salas (seguir as regras de geometria da área do Tigre no `CLAUDE.md` e o
  gerador `build_area_rooms.py`), nomes de arquivos (`room_police_01..05`, `room_boss_police`).
- Ordem fina das entregas dentro da abordagem A e os testes automáticos de cada parte.
