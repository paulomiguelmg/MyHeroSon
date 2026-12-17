# Project Zane — referência artística aprovada

![Recorte do conceito aprovado](approved_concept_poses.png)

Este recorte é derivado diretamente da prancha conceitual aprovada pelo dono, opção A (Project Zane), com as duas poses principais: parado e atirando. Foi reduzido a 192×91 e quantizado para 16 cores somente para transportar o material de referência ao GitHub. Não é sprite final nem uma representação fiel da resolução da prancha completa. As opções B (Cyber Knight) e C (Velocity) não são a direção escolhida.

## Direção visual

- Miguel Zane: cabelo castanho escuro espetado, rosto jovem reconhecível e olhar para a direita, proporções coerentes com o personagem original; sem capacete.
- Armadura experimental futurista: placas metálicas prata e cinza, base grafite, articulações escuras, ombreiras arredondadas/angulares bem definidas, antebraços e botas reforçados. Silhueta leve, heroica e ágil, sem capa, sem aumentar exageradamente a massa.
- Núcleo vermelho brilhante no peito, centro quente amarelo/creme; pequenos acentos vermelhos no cinturão, manoplas e botas.
- Canhão de energia integrado ao antebraço; volume metálico visível, anéis de energia vermelhos e emissão de plasma quente. Espada de energia coerente com o mesmo visual.
- Pixel art lateral/3-4 apropriada à leitura do jogo. Corpo e cabeça sempre orientados para o mesmo lado. Espelhar pelo Godot somente. Não achatar/alongar o rosto, não deslocar a cabeça independentemente do pescoço, não inverter tronco ou membros.

## Histórico e decisão

O usuário aprovou o conceito, não os sprites gerados nas tentativas anteriores. O protótipo de idle e o acabamento por shader do PR #10 foram rejeitados por inconsistência ao mover. O conjunto geométrico procedural do PR #11 foi rejeitado por má qualidade visual e orientação corporal. A Forma Base original foi restaurada no commit 2f39a165469367809d0d4d70285b5d0acff28a3d. Não usar os arquivos project_zane_idle.png, zane_v2_*.png, nem o shader project_zane_armor como referência de qualidade.

Usar a arte aprovada acima, os sprites originais e os guias do projeto como referência. O desenho deve ser produzido com ferramentas de arte adequadas (preferencialmente PixelLab v2 se houver acesso), com revisão visual real em movimento e correção de todos os estados antes de publicar.

Backup original: `reference/hero/backups/miguel-original-2026-12-16/` e branch `backup/miguel-original`. Não alterar main, não reverter mudanças alheias de gameplay. A documentação técnica da tentativa anterior está no histórico Git.
