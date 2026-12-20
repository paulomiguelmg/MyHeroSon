# Revisão de movimento

## Antes de produzir quadros

- Extraia da referência ritmo, direção, apoio e trajetória. Preserve a identidade de Miguel. Fixe câmera, escala, entrada, FPS e chão para o antes e depois. Registre alcance, dano e janelas de comando quando pertinentes.
- Veja o movimento inteiro a 1× na câmera do jogo em ambos os sentidos. Localize a quebra a 0,25×. Examine a última pose antes da troca e a primeira depois dela. Compare a silhueta sem efeitos antes de refinar o rastro.
- Confira poses de preparação, contato, extensão e recuperação. Sobreponha as poses espelhadas pelo pé de apoio ou quadril. Preserve assimetrias intencionais, mão dominante, altura anatômica, comprimentos dos membros, rosto, queixo e contato com a gola. Diferencie flexão de mudança de escala.

## Combo Aurora

Execute na raiz após importar a campanha.

```sh
python .agents/skills/myheroson-dev/scripts/check.py transicoes
```

O teste pressiona ataque nos ticks 10, 23 e 34 na primeira rua sem pausa de impacto. Exibe o último índice observado, o último disponível e a próxima pose. Índices começam em zero. A amostragem por física pode pular quadros. O sucesso confirma a sequência dos três golpes e sua saída. Recuperações encurtadas podem ser intencionais.

1. Compare cortes isolados, combo rápido e comandos tardios em execução. Se a quebra só aparece na troca, investigue a ligação das poses e o momento da entrada antes de redesenhar. Preserve resposta ao comando e dano frontal.
2. Siga pés, quadril, tronco, ombro, cotovelo, luva e ponta. Procure inversão do cotovelo, salto de posição ou velocidade e punho quebrado. Verifique saque das costas, cabo proporcional à palma, dedos visíveis, guarda e troca de pega. A lâmina nasce no emissor.
3. No combo terrestre, acompanhe a ponta e o rastro separadamente. O primeiro e o terceiro cortes terminam em diagonal baixa à frente do pé. O segundo prepara a guarda alta. O rastro pode prolongar o arco. Confira se a energia apaga antes de o cabo girar de volta às costas.
4. Compare a direção do antebraço com a do cabo na imagem sem o rastro. A perspectiva pode encurtar a lâmina ou inverter sua direção mesmo com os ossos intactos. Confira especialmente a passagem entre os golpes e repita com os efeitos e o som. Verifique contato com o alvo, pausa de impacto, alcance e ausência de dano atrás.

## Corrida e dash

Na corrida, acompanhe a sola no mundo durante o apoio, a recuperação do pé e o movimento da perna distante. Confira contrarrotação entre tronco e quadril e transições de entrada, virada e parada. No dash, verifique impulso, inclinação, estabilidade da cabeça, jatos nas solas quando presentes e retorno em solo e ar.

Entregue um trecho curto comparável a 1× e os quadros que explicam a mudança. Testes sem imagem não aprovam fluidez.
