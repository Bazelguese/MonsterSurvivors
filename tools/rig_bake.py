"""Sforna i mostri con lo scheletro.

Uso: python3 tools/rig_bake.py [furetto mascardo fioretto talpa medusa lumaca] [--preview <cartella>]
Senza nomi li sforna tutti. --preview salva i pezzi e la figura ricomposta, da guardare.
Per cambiare un taglio, un osso o un movimento si cambia la ricetta (tools/rig_<nome>.py).
"""

import importlib
import sys

import rig_core

RECIPES = ["furetto", "mascardo", "fioretto", "talpa", "medusa", "lumaca"]


def main():
    words = sys.argv[1:]
    folder = None
    if "--preview" in words:
        at = words.index("--preview")
        folder = words[at + 1]
        del words[at:at + 2]
    for name in words or RECIPES:
        rig_core.bake(importlib.import_module(f"rig_{name}"), folder)


if __name__ == "__main__":
    main()
