"""Compara arquivos de identidade da campanha com o catálogo registrado. Somente leitura."""
import argparse
import hashlib
import json
from pathlib import Path

SKILL = Path(__file__).resolve().parent.parent
CATALOG = SKILL / "references" / "acervo.json"
GAME = SKILL.parents[2] / "my-hero-son"


def inspect(game, catalog):
    errors = []
    for group in catalog["groups"]:
        for path, signature in group["files"].items():
            source = game / path
            if not source.is_file():
                errors.append(f"{path} ausente")
            elif hashlib.sha256(source.read_bytes()).hexdigest() != signature:
                errors.append(f"{path} difere da referência de {group['name']}")
        usage = group.get("usage")
        if not usage:
            continue
        expected = next(iter(group["files"]))
        script = game / usage["script"]
        if not script.is_file() or "res://" + expected not in script.read_text(encoding="utf-8"):
            errors.append(f"{script.name} perdeu a referência a {expected}")
        for folder in usage["exclusive_against"]:
            for file in (game / folder).rglob("*"):
                if file.suffix in (".gd", ".tscn", ".tres") and file.is_file():
                    if "res://" + expected in file.read_text(encoding="utf-8"):
                        errors.append(f"{file.relative_to(game)} reutiliza {expected}")
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, default=GAME, help="cópia da campanha a conferir")
    args = parser.parse_args()
    catalog = json.loads(CATALOG.read_text(encoding="utf-8"))
    errors = inspect(args.project, catalog)
    count = sum(len(group["files"]) for group in catalog["groups"])
    print(f"{count} arquivos de referência, {len(errors)} divergências")
    for error in errors:
        print(error)
    return 1 if errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
