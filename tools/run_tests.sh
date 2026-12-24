#!/usr/bin/env bash
# Roda todos os testes automáticos (cenas em my-hero-son/tests/test_*.tscn).
# Uso: bash tools/run_tests.sh   (precisa do comando "godot" no PATH)
cd "$(dirname "$0")/../my-hero-son" || exit 1
# O Godot pode sair com código zero e ainda registrar um erro ao liberar recursos.
has_errors() {
  grep -Eq 'ERROR:|ObjectDB instances were leaked|resources still in use|RID allocations .*leaked|^FALHOU' <<< "$1"
}

if ! output=$(godot --headless --path . --import 2>&1) || has_errors "$output"; then
  printf '%s\n' "$output" >&2
  exit 1
fi
failed=0
for scene in tests/test_*.tscn; do
  echo "== $scene"
  if ! output=$(godot --headless --path . "res://$scene" 2>&1) ||
      has_errors "$output" || ! grep -Eq '^RESULTADO: TUDO PASSOU[[:space:]]*$' <<< "$output"; then
    printf '%s\nFALHOU: %s\n' "$output" "$scene" >&2
    failed=1
  else
    grep -E 'PASSOU|RESULTADO|WARNING:' <<< "$output"
  fi
done
[ $failed -eq 0 ] && echo "TODOS OS TESTES PASSARAM" || echo "ALGUM TESTE FALHOU"
exit $failed
