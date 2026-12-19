"""Executa um recorte dos testes existentes e resume os resultados no terminal."""
import argparse
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[4]
LAB = ROOT / "labs/mirante/ZaneLab"
GAME = ROOT / "my-hero-son"
CASES = ("base", "movimento", "dash", "combo", "rua")
GODOT = os.environ.get("GODOT_BIN", "godot")
FAIL = re.compile(r"^\s*(?:SCRIPT ERROR:|ERROR:|FALHA\b|FALHOU:|RESULTADO: FALH)", re.M)


def run_case(name):
    if name in CASES:
        script = "verificar" if name == "base" else "verificar_" + name
        project, args, marker = LAB, ["--script", f"../sources/{script}.gd"], "OK "
    else:
        project, args, marker = GAME, [f"res://tests/{name}.tscn"], "PASSOU:"
    if not (project / "project.godot").is_file():
        raise FileNotFoundError(f"Projeto ausente em {project}. Confira a branch.")
    result = subprocess.run(
        [GODOT, "--headless", "--fixed-fps", "60", "--path", str(project), *args],
        cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        encoding="utf-8", errors="replace", timeout=90,
    )
    output = result.stdout
    lines = output.splitlines()
    count = sum(line.startswith(marker) for line in lines)
    errors = [line for line in lines if FAIL.search(line)]
    complete = project == LAB or "RESULTADO: TUDO PASSOU" in lines
    if result.returncode or errors or not count or not complete:
        with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", delete=False,
                                         prefix="myheroson-", suffix=".log") as log:
            log.write(output)
        if complete and count and errors and not result.returncode:
            print(f"{name} · {count} verificações passaram, mas o Godot reportou erro.", file=sys.stderr)
        else:
            print(f"{name} · falha ou execução incompleta (saída {result.returncode}).", file=sys.stderr)
        print(f"Log local em {log.name}", file=sys.stderr)
        print("\n".join(errors[:4] or lines[-5:]), file=sys.stderr)
        return False
    print(f"{name} · {count} verificações aprovadas")
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("case", help="base, movimento, dash, combo, rua, mirante ou test_<nome>")
    name = parser.parse_args().case
    if name not in (*CASES, "mirante") and not (
        re.fullmatch(r"test_[a-z0-9_]+", name) and (GAME / "tests" / (name + ".tscn")).is_file()
    ):
        parser.error("Caso inexistente. Use --help para consultar as opções.")
    version = subprocess.check_output([GODOT, "--version"], text=True, timeout=10).strip()
    if not re.match(r"^4\.8(?:\.\d+)?\.stable\b", version):
        parser.error(f"Esperado Godot 4.8 estável. Detectado {version}. Confira GODOT_BIN.")
    cases = CASES if name == "mirante" else (name,)
    return 0 if all(run_case(case) for case in cases) else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, subprocess.SubprocessError) as exc:
        sys.exit(f"Teste interrompido. Confira o executável, a importação e a cena. {exc}")
