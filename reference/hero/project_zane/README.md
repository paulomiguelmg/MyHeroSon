# Project Zane — primeira versão integrada

A Forma Base usa agora o idle desenhado pixel a pixel (6 quadros a 6 FPS). As demais animações existentes recebem um acabamento metálico grafite/prata por shader, mantendo as poses, o rosto, os rastros e o alinhamento originais. Corrida e corrida atirando foram sincronizadas a 15 FPS. A carga ganhou órbitas de energia em torno do núcleo. Os ataques, dash, física e colisões são os mesmos; as outras Formas não usam o novo material.

Esta é uma versão jogável da direção visual, não um redesenho individual de todas as poses. A nova geometria de ombreiras e manoplas está no idle; a adaptação geométrica das poses de movimento/combate ainda é uma etapa artística futura. O PixelLab não foi utilizado. Importação e teste no Godot pendentes.

Comparação: res://tests/project_zane_preview.tscn. Backup: reference/hero/backups/miguel-original-2026-12-16/ e branch backup/miguel-original. Para voltar à arte anterior, restaurar base_frames.tres e retirar a atribuição do material no player; os sprites antigos continuam nos caminhos originais.
