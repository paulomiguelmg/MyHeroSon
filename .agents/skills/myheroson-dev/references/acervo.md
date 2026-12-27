# Acervo e inspeção visual

Para Miguel, siga a [fonte da Forma Base](movimento.md#forma-base-de-miguel). Para geração, consulte [Tripo e autorizações](tripo.md) e as regras do projeto antes de enviar qualquer material. As inspeções abaixo são locais.

## Antes de produzir um conjunto

1. Registre a área, a função, a silhueta e os elementos que tornam a peça reconhecível. Diferencie objetos de uso comum de peças exclusivas. Compare cenas vizinhas quanto a escala, valores de luz, brilho e sombra de contato. Reserve a comparação lado a lado também para identificar duplicação indevida.
2. Consulte o [catálogo de referências](acervo.json) e o plano da área. Na [Torre Vértice](../../../../design/TORRE_VERTICE.md), a recepção azul, o V, o terminal e a luminária distinguem o hotel do balcão verde do Jungle Royale. A cor sozinha não diferencia duas silhuetas idênticas.
3. Para uma nova peça, anote junto ao plano da área o arquivo, origem e permissão, custo se aplicável, escala na cena, pivô, recorte, estados, colisão, filtro, referência aprovada e pendências. Para peças móveis, separe partes pelo eixo real e confira os extremos do movimento. Antes de repetir a direção, teste uma peça no jogo na resolução final.
4. Ao investigar perda de polimento, compare arte bruta, importação e quadro do Godot. Verifique escala intermediária, filtro, mipmaps, bordas, mistura de alfa, iluminação e contraste com o cenário. No vídeo, confira o quadro decodificado. Só gere nova arte depois de isolar a causa.

## Verificações a partir da raiz

O catálogo funciona com Python 3.10+ e biblioteca padrão, sem precisar do Godot ou do Pillow.

```sh
python .agents/skills/myheroson-dev/scripts/acervo.py
```

Os dois utilitários de imagem exigem Pillow 10 a 13. Verifique `python -c "import PIL; print(PIL.__version__)"` no interpretador selecionado e prefira um ambiente existente com essa dependência. Se estiver ausente, a verificação do catálogo continua disponível. Evite instalar pacotes no Python interno do Blender.

```sh
python .agents/skills/myheroson-dev/scripts/gamedev/asset_report.py my-hero-son/assets/sprites/vertice/concierge.png --expect-size 640x640 --require-alpha --json
```

O catálogo registra a identidade dos arquivos no Git. Uma divergência é motivo para comparar com a referência. Nunca reverta o trabalho local nem atualize as assinaturas automaticamente. Registre uma substituição intencional após aprovação, com a revisão correspondente. Os hashes comparam os bytes. A verificação dos balcões procura referências literais nas pastas indicadas. Variações redesenhadas, cópias em outro caminho, enquadramento e poses precisam de revisão visual.

Para conferir transparência e silhuetas em lote, substitua `PRANCHA.png` por um caminho novo fora do repositório antes de executar. A prancha usa encaixe por célula e mostra o fundo quadriculado. Ela não representa a escala no jogo.

```sh
python .agents/skills/myheroson-dev/scripts/gamedev/build_preview_sheet.py my-hero-son/assets/sprites/jungle_royale/balcao.png my-hero-son/assets/sprites/vertice/concierge.png --columns 2 --out PRANCHA.png
```

Use `--require-alpha` para recortes. Uma paisagem opaca pode estar correta. Confira em `content_bounds` se uma extremidade toca a borda e compare as margens de todas as poses. Use o [playtest](playtest.md) para verificar o resultado em movimento.
