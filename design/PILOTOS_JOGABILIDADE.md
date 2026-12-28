# Pilotos de jogabilidade · rodada 1

A pergunta desta rodada é se vale a pena observar o inimigo, escolher um caminho e usar a Forma certa. Uma vitória automática revela uma estratégia fácil de repetir. Uma derrota automática, sozinha, não prova que a luta ficou divertida.

## Comparação com a revisão de direção 02

Mesma campanha 2D em Godot 4.8 estável, mesmas sementes e comandos a 60 passos por segundo. Os três programas originais estão em [tools/pilotos](../tools/pilotos). Os números das lutas são vitórias de Miguel sem apertar uma direção.

| Cenário | Antes | Piloto | Interpretação |
| --- | ---: | ---: | --- |
| Tigre, só tiro | 3/3 | 0/3 | A garra protege o avanço de frente. |
| Tigre, só espada | 1/3 | 0/3 | Esperar parado trocando golpes perdeu nas três variações. |
| Tigre, salto e tiro | 0/3 | 2/3 | A nova brecha merece teste humano. As vitórias deixaram 1 e 5 PV. |
| Tigre, total | 4/9 | 2/9 | O padrão vencedor mudou. |
| Outros cinco confrontos | 15/45 | 15/45 | Os 45 resultados individuais se repetiram. O Rinoceronte ainda permitiu 7 vitórias em 9 tentativas. |
| Polícia, corrida contínua até a arena | 3/3 | 0/3 | As três rotinas pararam na Carceragem. |
| Minas e Base Aérea, corrida contínua | 1/6 | 1/6 | Só a cadência de 60 quadros nas Minas chegou ao chefe. |
| Salas isoladas, duas rotinas por sala | 62 tentativas | 62 tentativas | Só mudou a corrida com pulos e tiros na Polícia 03. Antes ia à 04, agora para na primeira grade. |
| Vértice, rota original até a arena | 9.257 passos | 9.257 passos | Rota de manutenção, sem Forma adquirida. Chegada com 7 PV e oito impactos. |
| Vértice, campanha com Tigre | — | 9.421 passos | Mais 164 passos (2,73 s). Mesmos 7 PV e oito impactos em 16∶9 e 4∶3. |

## Teste de direção no PC

Abra cada cena com F6 no projeto `my-hero-son`. Para avaliar a leitura visual, faça uma tentativa antes de explicar as soluções. Anote o que a pessoa percebeu, qual ação tentou e se conseguiu se recuperar do erro.

### 1. [Santuário do Tigre](../my-hero-son/levels/rooms/room_boss_tiger.tscn)

Na primeira cadência, 7 dos 13 pontos de dano da sequência entravam antes do primeiro corte. Defender só a aproximação ainda deixava uma vitória automática. A guarda agora vai até o começo do X, quando as duas garras entram em ação. Na mesma gravação, o total da sequência caiu para 4. A vida de 32 PV e o dano das armas foram preservados.

O alvo do avanço fica definido quando o Tigre prepara as garras. Experimente saltar pelas costas ou recuar antes do corte e responder na recuperação. Duas rotinas que reagem ao ataque venceram com 8 e 9 PV respectivamente. Elas consultam o estado do chefe, por isso não medem a legibilidade da animação. Na entrada pela direita, o Tigre agora cai do lado oposto, com a mesma distância inicial de 577 px. Os três testes de tiro parado deixaram o chefe com 7, 9 e 3 PV de cada lado.

**Decisão pendente.** Ver se pelo menos quatro de cinco pessoas reconhecem a guarda e a abertura. Se pular e atirar sem olhar continuar suficiente, investigar onde os tiros altos acertam antes de ajustar a próxima ação do chefe.

### 2. [Carceragem](../my-hero-son/levels/rooms/room_police_03.tscn)

Na guarita, aperte para baixo. No corredor de baixo, use a segunda alavanca e pule a divisória. Na passarela, atire na tranca e o policial abre as duas grades. A cela fica longe da linha de tiro de quem corre pelo piso. O rifle aciona a alavanca à distância com linha de visão. O mecanismo recua quando o vão está ocupado. Passar pelo bloco B ou libertar o policial garante a volta. O farol fica depois da saída.

**Decisão pendente.** A pessoa consegue explicar por que a segunda grade subiu? A passarela parece uma alternativa que vale o risco? Registrar tentativas de voltar à guarita e acionamentos acidentais.

### 3. [Vértice com o Tigre liberado](../my-hero-son/tests/aurora/piloto_vertice.tscn)

O atalho usa um save de teste. Na Forma Tigre, encoste no vidro e segure Especial e Cima. Solte na metade e tente de novo. O mecanismo exige 96 px de escalada real e libera a cabine permanentemente. Um save sem a Forma tem passagem de manutenção. No [Poço](../my-hero-son/levels/rooms/room_tower_03.tscn), pule sob a chapa à direita da subida principal e crave as garras. A saída baixa tem apoio de 1,05 s próximo à serra. A alta exige mais escalada e oferece descanso. A Base mantém o percurso de saltos alternados.

**Decisão pendente.** A pessoa entende o que movimenta a roda e reconhece o apoio frágil antes de cair? A rota alta compensa o tempo de escalada? A travessia obrigatória pelo lado de fora no andar em chamas continua como [ideia futura](TORRE_VERTICE.md).

## Repetição automatizada

Na raiz do repositório, execute com um perfil de teste. O ensaio de lutas imprime `RES`, o de salas imprime `WALK` e o de travessias imprime `PATH`. Na leitura de `WALK`, confira o destino. Uma saída pode levar de volta à sala anterior. A cena automática da torre registra a entrada na arena antes dos passos finais de conferência do chefe.

```powershell
foreach ($ensaio in 'pressao', 'corrida', 'sequencia') {
    $arquivo = (Resolve-Path "tools/pilotos/$ensaio.gd").Path
    godot --headless --fixed-fps 60 --path my-hero-son --script $arquivo
}
godot --headless --fixed-fps 60 --path my-hero-son res://tests/aurora/percurso_torre.tscn
godot --headless --fixed-fps 60 --path my-hero-son res://tests/aurora/percurso_torre.tscn -- --com-tigre
godot --headless --fixed-fps 60 --path my-hero-son --resolution 1024x768 res://tests/aurora/percurso_torre.tscn -- --ipad --com-tigre
```
