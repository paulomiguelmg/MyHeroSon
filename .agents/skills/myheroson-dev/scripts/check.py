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
GODOT = os.environ.get("GODOT_BIN") or os.environ.get("GODOT_EXE") or "godot"
NO_WINDOW = getattr(subprocess, "CREATE_NO_WINDOW", 0)
FAIL = re.compile(
    r"^\s*(?:SCRIPT ERROR:|ERROR:|FALHA\b|FALHOU:|RESULTADO: FALH)"
    r"|ObjectDB instances were leaked|resources still in use|RID allocations .*leaked", re.M
)


def run_case(name):
    if name in CASES:
        script = "verificar" if name == "base" else "verificar_" + name
        project, args, marker = LAB, ["--script", f"../sources/{script}.gd"], "OK "
        args = ["--fixed-fps", "60", *args]
    elif name == "aurora":
        project, args, marker = GAME, ["res://tests/aurora/verificar.tscn"], "OK Aurora:"
    elif name == "transicoes":
        project, args, marker = GAME, ["--script", str(Path(__file__).with_name("combo.gd"))], "OK Combo"
    else:
        project, args, marker = GAME, [f"res://tests/{name}.tscn"], "PASSOU:"
    if not (project / "project.godot").is_file():
        raise FileNotFoundError(f"Projeto ausente em {project}. Confira a branch.")
    result = subprocess.run(
        [GODOT, "--headless", "--path", str(project), *args],
        cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, creationflags=NO_WINDOW,
        encoding="utf-8", errors="replace", timeout=90,
    )
    output = result.stdout
    lines = output.splitlines()
    count = sum(line.startswith(marker) for line in lines)
    errors = [line for line in lines if FAIL.search(line)]
    complete = marker != "PASSOU:" or "RESULTADO: TUDO PASSOU" in lines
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
    if name == "transicoes":
        print("\n".join(line for line in lines if line.startswith("slash_")))
    print(f"{name} · OK")
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("case", help="aurora, transicoes, base, movimento, dash, combo, rua, mirante ou test_<nome>")
    name = parser.parse_args().case
    if name not in (*CASES, "mirante", "aurora", "transicoes") and not (
        re.fullmatch(r"test_[a-z0-9_]+", name) and (GAME / "tests" / (name + ".tscn")).is_file()
    ):
        parser.error("Caso inexistente. Use --help para consultar as opções.")
    version = subprocess.check_output(
        [GODOT, "--version"], text=True, timeout=10, creationflags=NO_WINDOW
    ).strip()
    if not re.match(r"^4\.8(?:\.\d+)?\.stable\b", version):
        parser.error(f"Esperado Godot 4.8 estável. Detectado {version}. Confira GODOT_BIN.")
    cases = CASES if name == "mirante" else (name,)
    return 0 if all(run_case(case) for case in cases) else 1


if __name__ == "__main__":
    # Alguns terminais Windows não têm o símbolo de transição do combo.
    sys.stdout.reconfigure(errors="replace")
    sys.stderr.reconfigure(errors="replace")
    try:
        sys.exit(main())
    except (OSError, subprocess.SubprocessError) as exc:
        sys.exit(f"Teste interrompido. Confira o executável, a importação e a cena. {exc}")
