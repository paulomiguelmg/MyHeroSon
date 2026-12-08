# Trabalho em andamento (não está no jogo)

- `tiger_area.patch`: área do Tigre (ROADMAP 2.11), versão parcial do agente (commit f7bc984): salas `room_city_02` a `06` e `room_city_secret`, `tools/build_area_rooms.py`, teste `test_tiger_area` (7 falhas do robô de teste), cápsula de vida +4. Falta: corrigir as falhas, atualizar `test_rooms` (porta da fase agora vai para a 02), rodar todos os testes.

Para retomar: `git apply wip/tiger_area.patch` (na `Dev` a partir de e06a0ac), terminar, rodar `bash tools/run_tests.sh` e apagar o patch.
