"""Copies KaelUI and its module folders (KaelUI_*) into the game, side by side, as a release would.

python -I tools/install.py [--dry-run] [--target <AddOns folder>]

The target comes from ~/.claude/wow-addon.json (gameDir). Files a folder no longer ships are removed from the
game's copy; a target folder that isn't ours (no matching .toc) is refused.
"""
import argparse, json, os, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NAME = "KaelUI"


def ignores():
    text = (ROOT / ".pkgmeta").read_text(encoding="utf-8")
    block = re.search(r"^ignore:\n((?:  - .+\n?)+)", text, re.M)
    return [line.strip()[2:].strip() for line in block[1].splitlines()] if block else []


def shipped(folder, skip):
    """Relative path -> file, for what a folder ships."""
    out = {}
    for path in sorted(folder.rglob("*")):
        rel = path.relative_to(folder).as_posix()
        parts = rel.split("/")
        if not path.is_file() or any(p.startswith(".") or p == "__pycache__" for p in parts):
            continue
        if any(rel == s or rel.startswith(s + "/") for s in skip):
            continue
        out[rel] = path
    return out


def version():
    found = re.search(r"^## (\d+\.\d+\.\d+)", (ROOT / "CHANGELOG.md").read_text(encoding="utf-8"), re.M)
    return (found[1] if found else "0.0.0") + "-dev"


def content(path):
    data = path.read_bytes()
    return data.replace(b"@project-version@", version().encode()) if path.suffix == ".toc" else data


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--dry-run", action="store_true")
    args.add_argument("--target")
    args = args.parse_args()
    if args.target:
        target = Path(args.target)
    else:
        settings = json.loads((Path.home() / ".claude" / "wow-addon.json").read_text(encoding="utf-8"))
        target = Path(settings["gameDir"]) / "Interface" / "AddOns"
    if not target.is_dir():
        sys.exit(f"No such folder: {target}")

    modules = [p for p in sorted(ROOT.glob(NAME + "_*")) if (p / (p.name + ".toc")).is_file()]
    plan = [(NAME, shipped(ROOT, ignores() + [p.name for p in ROOT.glob(NAME + "_*")]))]
    plan += [(p.name, shipped(p, [])) for p in modules]

    for name, _ in plan:  # check every target before touching any
        dest = target / name
        if dest.is_symlink() or (dest.exists() and any(dest.iterdir()) and not (dest / (name + ".toc")).is_file()):
            sys.exit(f"{dest} isn't a copy of {name}; nothing changed.")

    changed = restart = False
    for name, files in plan:
        dest = target / name
        old = {p.relative_to(dest).as_posix(): p for p in dest.rglob("*") if p.is_file()} if dest.exists() else {}
        for rel, path in files.items():
            data = content(path)
            if rel in old and old[rel].read_bytes() == data:
                continue
            changed = True
            restart = restart or rel not in old or rel.endswith(".toc")
            print(("add    " if rel not in old else "update ") + f"{name}/{rel}")
            if not args.dry_run:
                (dest / rel).parent.mkdir(parents=True, exist_ok=True)
                (dest / rel).write_bytes(data)
        for rel in sorted(set(old) - set(files)):
            changed = restart = True
            print(f"remove {name}/{rel}")
            if not args.dry_run:
                os.remove(old[rel])
    if not changed:
        print("Nothing changed.")
    else:
        print("Dry run: nothing written." if args.dry_run else "Done.",
              "WoW needs a full restart." if restart else "/reload is enough.")


if __name__ == "__main__":
    main()
