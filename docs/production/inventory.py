"""Inventory working sources and verify an isolated, allowlisted Rojo build."""
from pathlib import Path
import argparse
import csv
import hashlib
import json
import subprocess
import tempfile
import zipfile

root = Path(__file__).resolve().parents[2]
out = Path(__file__).resolve().parent
parser = argparse.ArgumentParser()
parser.add_argument("--zip", type=Path, help="New local archive path outside the repository")
args = parser.parse_args()


def git(*args):
    return set(subprocess.check_output(["git", *args], cwd=root, text=True).splitlines())


def mappings(node):
    if isinstance(node, dict):
        if "$path" in node:
            yield node["$path"]
        for child in node.values():
            yield from mappings(child)


def files(path):
    p = root / path
    if not p.exists():
        raise FileNotFoundError(path)
    for f in ([p] if p.is_file() else p.rglob("*")):
        if f.is_file():
            if not f.resolve().is_relative_to(root):
                raise ValueError(f)
            yield f.relative_to(root).as_posix()


paths = set(files("src"))
for path in mappings(json.loads((root / "default.project.json").read_text("utf-8"))):
    paths.update(files(path))
paths.update(["default.project.json", "rokit.toml", "selene.toml", "stylua.toml", ".gitignore"])
generators = {f for f in files("tools/blender_scripts") if f.endswith(".py")}
generators.update(p.relative_to(root).as_posix() for p in (root / "tools").glob("Pack*.ps1"))
generators.update(p.relative_to(root).as_posix() for p in (root / "tools").glob("*.py"))
generators.add("tools/studio/prepare_weapon_pilot.luau")
tracked = git("ls-files")
dirty = git("diff", "--name-only", "HEAD")
ignored = git("ls-files", "--others", "--ignored", "--exclude-standard", "--", *sorted(paths | generators))
rows = []
with tempfile.TemporaryDirectory() as temp:
    sandbox = Path(temp)
    for name in sorted(paths | generators):
        if name in paths and not ((name.startswith("src/") and name.endswith(".luau")) or
                                  name == "assets/models/weapon_redesign/WeaponPilot.rbxmx" or name in
                                  {"default.project.json", "rokit.toml", "selene.toml", "stylua.toml", ".gitignore"}):
            raise ValueError("Review unexpected build input " + name)
        data = (root / name).read_bytes()
        state = ("modified" if name in dirty else "tracked") if name in tracked else (
            "ignored" if name in ignored else "untracked")
        rows.append(["build" if name in paths else "tool", state, name, len(data), hashlib.sha256(data).hexdigest()])
        if name in paths:
            target = sandbox / name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
    subprocess.run(["rojo", "build", "-o", "Audit.rbxl"], cwd=sandbox, check=True)
    if args.zip:
        if args.zip.resolve().is_relative_to(root):
            raise ValueError("Choose an external destination")
        with zipfile.ZipFile(args.zip, "x", zipfile.ZIP_DEFLATED) as archive:
            for name in sorted(paths):
                archive.write(sandbox / name, name)
with (out / "A01.csv").open("w", newline="", encoding="utf-8") as stream:
    writer = csv.writer(stream)
    writer.writerow(["scope", "git", "path", "bytes", "sha256"])
    writer.writerows(rows)
print(len(paths), "build inputs,", len(generators), "offline tools")
