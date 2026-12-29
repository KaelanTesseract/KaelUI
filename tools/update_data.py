"""Looks for newer data of the EG Link dataset (CC BY 4.0) and writes the addon's lists made from it anew: the rares, the bosses' looks and the fishing guide.

python -I tools/update_data.py [--write]    (without --write it only tells whether there is something new)

The files are kept in .data/ (not in git); only the changed ones are loaded.
The list of files is asked with the GitHub CLI (gh, logged in): without a login GitHub allows only a few questions an hour.
"""
import concurrent.futures
import hashlib
import json
import pathlib
import re
import subprocess
import sys
import urllib.request

REPO = "JIVESCORP/eg-link-output-wowf"
ROOT = pathlib.Path(__file__).resolve().parents[1]
KEEP = ROOT / ".data"
WANTED = re.compile(r"^data/.*/(creatures|creature_details\.enUS|loot|encounters)\.json$")
LISTS = {"rares": ROOT / "KaelUI_QoL" / "RareList.lua", "waters": ROOT / "KaelUI_Fishing" / "Catches.lua", "bosses": ROOT / "KaelUI_QoL" / "BossLooks.lua"}


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "addon-data-check/1.0"}), timeout=60) as answer:
        return answer.read()


def mark(data):  # (the name git gives a file's content)
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()


def count():
    rares = LISTS["rares"].read_text(encoding="utf8")
    waters = LISTS["waters"].read_text(encoding="utf8")
    bosses = LISTS["bosses"].read_text(encoding="utf8")
    return {"bosses": len(re.findall(r"^\t\[\d+\]", bosses, re.M)), "rares": len(re.findall(r"^\t\[\d+\]", rares, re.M)), "rares with places": len(re.findall(r"^\t\[\d+\].*\{ \{", rares, re.M)),
            "waters": len(re.findall(r"^\t\[\d+\] = \{ seen", waters, re.M)), "fishing spots": sum(len(keys.split(",")) for keys in re.findall(r"^\t\[\d+\] = \{ ([\d, ]+) \}", waters, re.M)), "catches": sum(map(int, re.findall(r"seen = (\d+)", waters)))}


KEEP.mkdir(exist_ok=True)
tree = json.loads(subprocess.run(["gh", "api", f"repos/{REPO}/git/trees/HEAD?recursive=1"], check=True, capture_output=True, stdin=subprocess.DEVNULL).stdout)
if tree.get("truncated"):
    sys.exit("The list of files came cut off: nothing done.")
files = {f["path"]: f["sha"] for f in tree["tree"] if f["type"] == "blob" and WANTED.match(f["path"])}
state = KEEP / "state.json"
had = json.loads(state.read_text()) if state.exists() else {}
new = [p for p in files if had.get(p) != files[p]]
print(len(files), "files,", len(new), "new or changed since the last update")
if not new or "--write" not in sys.argv:
    sys.exit()


def load(path):
    data = get(f"https://raw.githubusercontent.com/{REPO}/HEAD/{path}")
    if mark(data) != files[path]:
        raise SystemExit(f"{path} came damaged: nothing written.")
    (KEEP / path[5:].replace("/", "_")).write_bytes(data)


with concurrent.futures.ThreadPoolExecutor(8) as pool:
    list(pool.map(load, new))
build = max(re.findall(r"/(1\.60\.\d+\.\d+)/", " ".join(files)), key=lambda b: [int(n) for n in b.split(".")])
areas, fights = KEEP / "areas.csv", KEEP / "fights.csv"
for path, table, column in ((areas, "UiMapAssignment", b"UiMapID"), (fights, "DungeonEncounter", b"Name_lang")):
    path.write_bytes(get(f"https://wago.tools/db2/{table}/csv?build={build}"))
    if column not in path.read_bytes()[:400]:
        sys.exit(f"The game's table {table} came without its columns: nothing written.")
before = count()
for script in (["tools/rares/make_rares.py", KEEP, areas], ["tools/fish/make_catches.py", KEEP], ["tools/bosses/make_looks.py", KEEP, fights]):
    subprocess.run([sys.executable, "-I", ROOT / script[0], *script[1:]], check=True)
state.write_text(json.dumps(files))
after = count()
for key in after:
    print(f"{key}: {before[key]} -> {after[key]}")
