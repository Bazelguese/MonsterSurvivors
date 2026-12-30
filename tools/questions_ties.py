#!/usr/bin/env python3
"""Le domande all'apertura: a pari punti, chi dei mostri viene proposto.

Ogni linea sta in una risposta per domanda, e con tante linee i pareggi sono la norma. Li rompe un numero per ognuna delle
64 combinazioni di risposte, `ties` di data/config/questions.tres, che questo script sceglie perché ogni linea esca più o
meno quanto le altre. Va rilanciato ogni volta che entra una linea nuova. `--check` controlla soltanto.
I conti sono gli stessi di `suggest` in scripts/ui/questions_config.gd: si cambiano insieme.
"""
import itertools
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FILE = ROOT / "data/config/questions.tres"
ROSTER = ROOT / "data/config/roster.tres"
PRIME = 1009
SUGGESTED = 3


def lines_of(text: str) -> tuple[list[str], list[list[list[str]]]]:
    """Il roster (coi nomi dei file) e, per ogni domanda che dà punti, le linee di ogni risposta."""
    names = {key: path for path, key in re.findall(r'path="res://data/monsters/(\w+)\.tres" id="(\w+)"', text)}
    if not names:
        names = {key: path for path, key in re.findall(r'path="res://data/monsters/(\w+)\.tres"[^\n]*? id="([^"]+)"', text)}
    asked: dict[str, list[list[str]]] = {}
    for block in re.findall(r'\[sub_resource type="Resource" id="(q\d+)_\d+"\]\n(.*?)(?=\n\[)', text, re.S):
        found = re.search(r"^lines = [^\n]*\(\[(.*)\]\)", block[1], re.M)
        if found:
            asked.setdefault(block[0], []).append([names[one] for one in re.findall(r'ExtResource\("([^"]+)"\)', found[1])])
    other = ROSTER.read_text(encoding="utf-8")
    keys = {key: path for path, key in re.findall(r'path="res://data/monsters/(\w+)\.tres"[^\n]*? id="([^"]+)"', other)}
    listed = re.search(r"^monsters = [^\n]*\(\[(.*)\]\)", other, re.M)
    return [keys[one] for one in re.findall(r'ExtResource\("([^"]+)"\)', listed[1])], [asked[key] for key in sorted(asked)]


def rounds(roster: list[str], asked: list[list[list[str]]]) -> list[dict[int, int]]:
    """Per ogni combinazione di risposte, i punti di ogni linea (una riga del roster)."""
    place = {name: k for k, name in enumerate(roster)}
    out = []
    for given in itertools.product(*asked):
        points: dict[int, int] = {}
        for k, lines in enumerate(given):
            for name in lines:
                one = place[name]
                points[one] = points.get(one, 0) - points.get(one, 0) % 100 + 100 + k + 1
        out.append(points)
    return out


def chosen(points: dict[int, int], tie: int) -> list[int]:
    return sorted(points, key=lambda i: (-points[i], (i + 1) * tie % PRIME, i))[:SUGGESTED]


def balanced(all_points: list[dict[int, int]], size: int) -> list[int]:
    """Un giro alla volta sceglie chi è uscito meno; poi ripassa finché non migliora più."""
    seen = [0] * size
    ties = [0] * len(all_points)
    for turn in range(6):
        for k, points in enumerate(all_points):
            if turn > 0:
                for one in chosen(points, ties[k]):
                    seen[one] -= 1
            ties[k] = min(range(1, PRIME), key=lambda tie: (sum(seen[one] * 2 + 1 for one in chosen(points, tie)), tie))
            for one in chosen(points, ties[k]):
                seen[one] += 1
    return ties


def main() -> None:
    text = FILE.read_text(encoding="utf-8")
    roster, asked = lines_of(text)
    all_points = rounds(roster, asked)
    now = re.search(r"^ties = PackedInt32Array\((.*)\)", text, re.M)
    if "--check" in sys.argv:
        ties = [int(one) for one in now[1].split(",")] if now else [0] * len(all_points)
    else:
        ties = balanced(all_points, len(roster))
        line = "ties = PackedInt32Array(%s)" % ", ".join(map(str, ties))
        text = re.sub(r"^ties = [^\n]*", line, text, flags=re.M) if now else text.rstrip("\n") + "\n" + line + "\n"
        FILE.write_text(text, encoding="utf-8")
    seen = [0] * len(roster)
    for points, tie in zip(all_points, ties):
        for one in chosen(points, tie):
            seen[one] += 1
    mean = 64 * SUGGESTED / len(roster)
    good = min(seen) >= mean / 2 and max(seen) <= mean * 1.5
    print(f"{len(roster)} linee, {len(asked)} domande: ognuna esce da {min(seen)} a {max(seen)} volte (in media {mean:.1f})", "a posto" if good else "SBILANCIATE")


main()
