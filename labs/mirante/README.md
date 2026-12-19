# Mirante · Miguel V2 em 2,5D

![Miguel e o drone na passarela do Mirante, em uma captura do Godot](mirante.png)

Este laboratório permite avaliar a silhueta do Miguel, as animações e a iluminação em tempo real. Miguel, o drone e a passarela são modelos 3D. A cidade ao fundo é uma pintura criada com geração de imagens. O protótipo é silencioso e independente do jogo principal, com controles e física próprios.

## Como jogar

No Godot 4.8, importe [ZaneLab/project.godot](ZaneLab/project.godot) e pressione **F5**. A cena monta os modelos quando o jogo começa. Acerte o drone com três tiros ou uma estocada. Depois de destruído, ele reaparece.

| Tecla | Ação |
| --- | --- |
| A e D ou setas laterais | Mover |
| Z, espaço ou seta para cima | Pular |
| X ou Shift | Dash no chão ou no ar. A barra azul mostra a recarga. |
| J | Disparar. Segure para repetir. |
| K | Estocar com a espada |
| V | Alternar entre câmera de ação, close e visão ampla |
| H | Mostrar ou esconder a interface |
| R | Reiniciar |
| Esc | Sair |

## Referência e modelo

A [prancha de três poses](sources/Miguel-referencia.png) orienta o novo Miguel. Os [critérios visuais](sources/REFERENCIA.md) descrevem o que preservar. O modelo deste laboratório é experimental.

[Quatro vistas geradas no Higgsfield](sources/Miguel-vistas.png) serviram de base à malha do Tripo H3.1. O projeto já contém o GLB texturizado com 21 ossos e 53.740 triângulos. Basta importar o projeto, sem instalar Blender ou Python.

- `ZaneLab/motion.gd` calcula apoio, flexão dos joelhos, giro dos ombros, direção do olhar, impulso, recuo e recuperação.
- `ZaneLab/gear.gd` acompanha a mão direita com o canhão e a lâmina.
- `ZaneLab/metal.gdshader` aplica iluminação e reflexos sobre os mapas de cor e material.
- `sources/sculpt.py` converte a malha bruta específica do Tripo em GLB articulado. Para reproduzir com o pacote de produção, use Python com NumPy e execute `python sculpt.py tripo.glb candidato.glb` na pasta dos arquivos de produção. O GLB bruto é necessário apenas para reconstruir os pesos. As animações são executadas pelo Godot.

## Verificação

Execute na pasta `labs/mirante` com o Godot 4.8 disponível como `godot`. O primeiro comando importa os recursos. Os dois testes verificam controles, estados, alinhamento do punho e estabilidade do apoio em corrida. O último comando abre uma demonstração com entradas programadas.

```sh
godot --headless --path ZaneLab --import
godot --headless --path ZaneLab --fixed-fps 60 --script ../sources/verificar.gd
godot --headless --path ZaneLab --fixed-fps 60 --script ../sources/verificar_movimento.gd
godot --path ZaneLab --fixed-fps 60 -- demo
```

O ensaio deve registrar uma virada, dois tipos de dash, um salto, quatro disparos, duas estocadas e seis acertos. O passo fixo facilita a comparação de quadros e não mede a velocidade da máquina.
