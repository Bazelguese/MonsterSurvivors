#!/usr/bin/env python3
"""Le domande all'apertura: a pari punti, chi dei mostri viene proposto.

Ogni linea sta in una risposta per domanda, e con tante linee i pareggi sono la norma. Li rompe un numero solo, `tie_mix`
di data/config/questions.tres, che questo script cerca perché nelle 64 combinazioni ogni linea esca più o meno quanto le
altre. Va rilanciato ogni volta che entra una linea nuova. `--check` controlla soltanto.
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


def counts(roster: list[str], asked: list[list[list[str]]], mix: int) -> list[int]:
    place = {name: k for k, name in enumerate(roster)}
    seen = [0] * len(roster)
    for given in itertools.product(*asked):
        points: dict[int, int] = {}
        turn = 0
        for k, lines in enumerate(given):
            for name in lines:
                one = place[name]
                points[one] = points.get(one, 0) - points.get(one, 0) % 100 + 100 + k + 1
                turn += one
        for one in sorted(points, key=lambda i: (-points[i], (i + 1) * (turn * 7 + mix) % PRIME, i))[:SUGGESTED]:
            seen[one] += 1
    return seen


def main() -> None:
    text = FILE.read_text(encoding="utf-8")
    roster, asked = lines_of(text)
    now = re.search(r"^tie_mix = (\d+)", text, re.M)
    if "--check" in sys.argv:
        seen = counts(roster, asked, int(now[1]) if now else 0)
    else:
        def spread(mix: int) -> tuple[int, int]:
            seen = counts(roster, asked, mix)
            return max(seen) - min(seen), sum(one * one for one in seen)
        best = min(range(1, PRIME), key=spread)
        seen = counts(roster, asked, best)
        text = re.sub(r"^tie_mix = \d+", f"tie_mix = {best}", text, flags=re.M) if now else text.rstrip("\n") + f"\ntie_mix = {best}\n"
        FILE.write_text(text, encoding="utf-8")
        print("tie_mix =", best)
    mean = 64 * SUGGESTED / len(roster)
    good = min(seen) >= mean / 2 and max(seen) <= mean * 1.5
    print(f"{len(roster)} linee, {len(asked)} domande: ognuna esce da {min(seen)} a {max(seen)} volte (in media {mean:.1f})", "a posto" if good else "SBILANCIATE")


main()
