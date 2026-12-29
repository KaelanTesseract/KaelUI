"""The words of all languages (Locales/*.lua).

python -B tools/texts.py missing            which texts of the source lack a translation, per language
python -B tools/texts.py add <locale> <file>   adds lines "English<TAB>translation" (\\n and \\" as in Lua)
"""
import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEXT = r'"((?:[^"\\]|\\.)*)"'


def read(path):
    with open(path, encoding="utf-8", newline="") as f:
        return f.read()


def words(locale):
    path = os.path.join(ROOT, "Locales", locale + ".lua")
    if not os.path.exists(path):
        return {}
    return dict(re.findall(r"\[" + TEXT + r"\]\s*=\s*" + TEXT, read(path)))


def used():
    found = {}
    for path in glob.glob(os.path.join(ROOT, "**", "*.lua"), recursive=True):
        first = os.path.relpath(path, ROOT).replace("\\", "/").split("/")[0]
        if first in ("tests", "tools", "Locales", ".data", ".release"):
            continue
        for text in re.findall(r"\bL\[" + TEXT + r"\]", re.sub(r"--[^\n]*", "", read(path))):
            found[text] = True
    return list(found)


def missing():
    every = list(dict.fromkeys(used() + list(words("deDE"))))
    for path in sorted(glob.glob(os.path.join(ROOT, "Locales", "*.lua"))):
        locale = os.path.basename(path)[:-4]
        own = words(locale)
        lacking = [text for text in every if text not in own]
        print(f"{locale}: {len(lacking)} missing")
        for text in lacking:
            print("\t" + text)


def add(locale, source):
    path = os.path.join(ROOT, "Locales", locale + ".lua")
    own, lines = words(locale), []
    for line in read(source).lstrip("\ufeff").splitlines():
        if not line.strip():
            continue
        text, ours = line.split("\t")
        for piece in (text, ours):
            if not re.fullmatch(TEXT, f'"{piece}"'):
                sys.exit("not a Lua text: " + piece)
        if text in own:
            if own[text] != ours:
                print("HAVE", text, "=", own[text])
            continue
        own[text] = ours
        lines.append(f'\t["{text}"] = "{ours}",\n')
    old = read(path) if os.path.exists(path) else f"KaelUI.locales.{locale} = {{\n}}\n"
    end = old.rstrip().rfind("}")
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(old[:end] + "".join(lines) + old[end:])
    print(locale, len(lines), "added")


if __name__ == "__main__":
    if sys.argv[1:] == ["missing"]:
        missing()
    elif len(sys.argv) == 4 and sys.argv[1] == "add":
        add(sys.argv[2], sys.argv[3])
    else:
        sys.exit(__doc__)
