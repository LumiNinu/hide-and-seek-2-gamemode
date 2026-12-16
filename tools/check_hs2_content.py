"""Проверка ссылок в HS2 и сравнение двух локальных отчётов. Нужен только Python 3."""
import argparse
from collections import defaultdict
from pathlib import Path
import re
import sys

GM = Path(__file__).resolve().parents[1] / "gamemodes" / "hideandseek2" / "gamemode"
MANIFEST = GM / "addons" / "manifest.lua"
LITERAL = re.compile(r"""(["'])([^"'\r\n]+?\.[a-zA-Z0-9]+)\1""")
CALL = re.compile(r'^\s*(include|AddCSLuaFile)\(\s*"([^"]+\.lua)"\s*\)', re.M)


def check_source():
    errors = []
    paths = defaultdict(set)
    for name in re.findall(r'"([^"]+\.[a-zA-Z0-9]+)"', MANIFEST.read_text(encoding="utf-8")):
        for folder in ("", "materials/", "sound/"):
            if name.startswith(folder):
                ref = name[len(folder):]
                paths[ref.lower()].add(ref)
    count = 0
    for lua in sorted(GM.parent.rglob("*.lua")):
        if lua == MANIFEST:
            continue
        data = lua.read_text(encoding="utf-8-sig")
        for match in LITERAL.finditer(data):
            ref = match.group(2)
            matches = paths.get(ref.lower(), ())
            if len(matches) == 1:
                count += 1
                if ref not in matches:
                    errors.append(f"{lua.relative_to(GM.parent)} — {ref} → {next(iter(matches))}")
        if lua.parent == GM:
            for _, name in CALL.findall(data):
                # fronts.lua — старый запасной вариант при отсутствии fonts.lua.
                if name in ("fronts.lua", "custom_text.lua", "fonts.lua"):
                    continue
                if not (GM / name).is_file():
                    errors.append(f"{lua.name} — отсутствует {name}")
    print(f"Однозначных ссылок на ресурсы манифеста — {count}. Расхождений — {len(errors)}.")
    for error in errors:
        print(error)
    return bool(errors)


def read_report(path, realm):
    lines = path.read_text(encoding="utf-8-sig").splitlines()
    if not lines or not lines[0].startswith(f"[HS2 CONTENT] {realm} "):
        raise ValueError(f"{path} — нужен полный отчёт {realm}")
    result = {}
    for line in lines:
        fields = line.split("\t")
        if len(fields) == 4 and fields[0] in ("present", "missing", "empty"):
            status, queue, name, _ = fields
            result[name] = (status, queue == "queued")
    if not result:
        raise ValueError(f"{path} — в отчёте нет списка файлов")
    return result


def compare(server_path, client_path):
    server = read_report(server_path, "server")
    client = read_report(client_path, "client")
    lost, unknown = [], []
    for path, (status, queued) in sorted(server.items()):
        if status != "present":
            continue
        if path not in client:
            unknown.append(path)
        elif client[path][0] != "present":
            lost.append((path, client[path][0], queued))
    print(f"На сервере есть, у клиента отсутствуют или пусты — {len(lost)}.")
    for path, status, queued in lost:
        print(f"{status}\t{'queued' if queued else '-'}\t{path}")
    print(f"Клиент не проверял этот путь — {len(unknown)}. Нужна отдельная проверка.")
    for path in unknown:
        print(f"?\t{path}")
    return bool(lost)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--reports", nargs=2, metavar=("SERVER", "CLIENT"), type=Path)
    args = parser.parse_args()
    try:
        if args.reports:
            return compare(*args.reports)
        return check_source()
    except (OSError, ValueError) as error:
        print(error, file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
