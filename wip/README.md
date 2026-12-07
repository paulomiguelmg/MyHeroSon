# Trabalho em andamento (não está no jogo)

Rodada "movimento dos chefes" (dez/2026), interrompida no meio a pedido do dono. Os patches guardam o que os agentes já tinham feito, **sem** entrar no jogo (a `Dev` continua jogável).

- `boss_tiger_motion.patch`: o canhão do Tigre sai (estado `cannon`, `tiger_shot`, pose do ombro) e começa o **pisão com onda pelo chão** (`tools/gen_boss_effects.py`), mais quadros novos de garra (`claw_recover`), idle refeito e fontes da PixelLab em `reference/bosses/tiger/`. **Incompleto:** os estados ainda não foram terminados.
- `boss_bat_motion.patch`: Morcego com balanço no pairar, pose inclinada (`bat_hover_lean`), preparação do grito (`bat_scream_windup`) e decolagem (`bat_takeoff`), `tools/build_bat_motion.py`. **Incompleto.**
- Girafa ("patins"): não tinha começado.

Para retomar: `git apply wip/boss_<chefe>_motion.patch` (a partir da raiz, na `Dev` do commit `ecc2838` ou próxima), terminar, rodar `bash tools/run_tests.sh` e apagar o patch.
