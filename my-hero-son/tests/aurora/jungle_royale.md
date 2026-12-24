# Jungle Royale · Recepção

Abra `res://levels/rooms/room_jungle_01.tscn` com F6 no Godot 4.8 Compatibility. A sala faz parte da campanha entre a saída de `room_city_06` e o Salão de Apostas. As salas 02 a 05 receberam títulos. O cenário e os encontros novos ficam na 01.

## Referência aprovada por Paulo

- Use a fachada e o balcão em `assets/sprites/jungle_royale` como referência para as peças novas. A caixa e os degraus usam os próprios recortes do mármore, do latão e do tampo vinho. A quina clara coincide com o piso de colisão.
- O letreiro ROYALE usa o emblema da fachada. A argola da direita cede, um parafuso cai e um pouco de pó se desprende. O balanço vem da fixação esquerda. Preserve a leitura pelo movimento, sem setas no piso ou brilho de alerta.
- Mantenha a cena padrão do Miguel da campanha. Confira a leitura do herói e dos apoios em 1280×720 e também com `-- --ipad` em 1024×768.
- Edite a 01 à mão. Para conferir a geometria fixa em texto, mantenha `jungle_01()` de `tools/build_jungle_rooms.py` em sincronia e use `--ascii`. O letreiro pousado é um apoio dinâmico.

## Percurso de teste com a Forma base

1. Espere perto da entrada e depois avance até o garçom levantar a bandeja. Pule na ida e novamente na volta. Faça outra tentativa pulando só na ida para conferir o dano na volta. Derrotar o garçom desarma a bandeja.
2. Pare antes das máquinas. O garçom interrompe a preparação ao perder o alvo nesse trecho. A placa oscila por 0,73 s e cai em 0,32 s. A queda tira 2 de vida. Depois do impacto dá para subir na peça, alcançar o pedestal e saltar para o balcão.
3. Passe por baixo ou ataque de cima. A Flor da Fortuna mira no peito, dispara três fichas a 390 px/s e recalcula a direção a cada 0,24 s. Cada ficha segue reta após a saída. O pedestal corta a visão. As pétalas abertas permitem contra-atacar. A cuspidora da selva conserva o arco original.
4. Para chegar à saída sem dano, carregue o tiro enquanto atravessa por baixo, salte o degrau, solte o disparo contra o segundo garçom e pule a última ficha. Antecipar esse pulo pode custar 2 de vida. Na volta, use dash e salto do degrau para alcançar o apoio estreito da flor.

## Testes na raiz do repositório

```powershell
godot --headless --path my-hero-son --import
godot --headless --path my-hero-son res://tests/test_jungle_royale.tscn
godot --headless --path my-hero-son --fixed-fps 60 res://tests/test_jungle_area.tscn
```

O primeiro teste cobre a bandeja, a queda, a pausa e a torreta. O segundo confere as portas, os checkpoints e as rotas com os inimigos removidos. Confira o ritmo com os inimigos ativos em F6.
