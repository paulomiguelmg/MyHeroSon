#!/usr/bin/env bash
# Roda todos os testes automáticos (cenas em my-hero-son/tests/test_*.tscn).
# Uso: bash tools/run_tests.sh   (precisa do comando "godot" no PATH)
cd "$(dirname "$0")/../my-hero-son" || exit 1
godot --headless --path . --import >/dev/null 2>&1
failed=0
for scene in tests/test_*.tscn; do
  echo "== $scene"
  output=$(godot --headless --path . "res://$scene" 2>&1) || failed=1
  echo "$output" | grep -E "PASSOU|FALHOU|RESULTADO|SCRIPT ERROR"
done
[ $failed -eq 0 ] && echo "TODOS OS TESTES PASSARAM" || echo "ALGUM TESTE FALHOU"
exit $failed
