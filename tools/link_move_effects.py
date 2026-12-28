"""Collega alle mosse i disegni fatti apposta per loro (tools/vfx_moves.py).

Per ogni voce di MOVE_LINKS:
- mette il foglio nella "libreria" di data/config/attack_effects.tres e il suo
  effetto a volume in library_volumes, nello stesso posto;
- mette l'effetto a volume nell'elenco volumes di data/config/volume_effects.tres;
- scrive il campo vfx_sheet della mossa in data/moves/.

Prima va sfornato tutto (python3 tools/vfx_bake.py). Si puo' rilanciare quante
volte si vuole: non aggiunge due volte la stessa cosa.

    python3 tools/link_move_effects.py
"""

import re
from pathlib import Path

from vfx_common import COMMON_LINKS
from vfx_mixed import MIXED_EXTRA_LIBRARY, MIXED_LINKS
from vfx_mixed_two import TWO_SHED
from vfx_moves import MOVE_EXTRA_LIBRARY
from vfx_moves import MOVE_LINKS as CATALOG_LINKS

MOVE_LINKS = {**CATALOG_LINKS, **COMMON_LINKS, **MIXED_LINKS}

ROOT = Path(__file__).resolve().parent.parent
ATTACK = ROOT / "data" / "config" / "attack_effects.tres"
VOLUME = ROOT / "data" / "config" / "volume_effects.tres"


def add_resource(text, path, ident):
    """Aggiunge la riga di una risorsa esterna dopo l'ultima che c'e', se manca."""
    if f'id="{ident}"' in text:
        return text
    lines = text.split("\n")
    last = max(k for k, line in enumerate(lines) if line.startswith("[ext_resource"))
    lines.insert(last + 1, f'[ext_resource type="Resource" path="{path}" id="{ident}"]')
    return "\n".join(lines)


def append_to(text, field, ident):
    """Aggiunge una voce in fondo a un elenco di risorse (field = Array[...]([...]))."""
    match = re.search(rf"^{field} = Array\[[^\]]*\]\(\[(.*)\]\)$", text, re.M)
    if match is None:
        raise SystemExit(f"Non trovo l'elenco {field}")
    entry = f'ExtResource("{ident}")'
    if entry in match.group(1):
        return text
    return text[:match.end(1)] + ", " + entry + text[match.end(1):]


def count_of(text, field):
    match = re.search(rf"^{field} = Array\[[^\]]*\]\(\[(.*)\]\)$", text, re.M)
    return match.group(1).count("ExtResource(")


def register(names):
    attack = ATTACK.read_text()
    volume = VOLUME.read_text()
    if count_of(attack, "library") != count_of(attack, "library_volumes"):
        raise SystemExit("library e library_volumes non sono lunghe uguali: sistemale prima a mano.")
    for name in names:
        for needed in (ROOT / "data" / "vfx" / f"{name}.tres", ROOT / "data" / "vfx" / "volumes" / f"{name}3d.tres"):
            if not needed.exists():
                raise SystemExit(f"Manca {needed.relative_to(ROOT)}: va sfornato prima (tools/vfx_bake.py).")
        attack = add_resource(attack, f"res://data/vfx/{name}.tres", f"lib_{name}")
        attack = add_resource(attack, f"res://data/vfx/volumes/{name}3d.tres", f"lv_{name}3d")
        if f'ExtResource("lib_{name}")' not in attack.split("\n[resource]")[1]:
            attack = append_to(attack, "library", f"lib_{name}")
            attack = append_to(attack, "library_volumes", f"lv_{name}3d")
        volume = add_resource(volume, f"res://data/vfx/volumes/{name}3d.tres", f"v_{name}3d")
        volume = append_to(volume, "volumes", f"v_{name}3d")
    ATTACK.write_text(attack)
    VOLUME.write_text(volume)


def link(move, name, field="vfx_sheet", own="vfx_own"):
    """Scrive il campo vfx_sheet (o field) di una mossa. Risponde True se ha cambiato il file."""
    path = ROOT / "data" / "moves" / f"{move}.tres"
    text = path.read_text()
    head, body = text[:text.rindex("[resource]")], text[text.rindex("[resource]"):]
    wanted = f"res://data/vfx/{name}.tres"
    old = re.search(rf'^{field} = ExtResource\("([^"]+)"\)\n', body, re.M)
    if old is not None:
        ident = old.group(1)
        if re.search(rf'path="{re.escape(wanted)}"[^\n]*id="{re.escape(ident)}"', head):
            return False
        body = body[:old.start()] + body[old.end():]
        # La risorsa di prima, se non serve ad altro, si toglie.
        if f'ExtResource("{ident}")' not in body and f'ExtResource("{ident}")' not in head:
            head = re.sub(rf'^\[ext_resource [^\n]*id="{re.escape(ident)}"\]\n', "", head, flags=re.M)
    head = add_resource(head, wanted, own)
    after = re.search(r"^vfx = .*\n", body, re.M) or re.search(r"^shape = .*\n", body, re.M) or re.search(r"^type = .*\n", body, re.M)
    body = body[:after.end()] + f'{field} = ExtResource("{own}")\n' + body[after.end():]
    path.write_text(head + body)
    return True


def main():
    names = list(dict.fromkeys(list(MOVE_LINKS.values()) + list(MOVE_EXTRA_LIBRARY) + MIXED_EXTRA_LIBRARY))
    register(names)
    changed = [move for move, name in MOVE_LINKS.items() if link(move, name)]
    # Quello che una mossa lascia o toglie ai nemici (schegge, cariche).
    changed += [move for move, name in TWO_SHED.items() if link(move, name, "shed_sheet", "shed_own")]
    print(f"In libreria: {len(names)} disegni. Mosse collegate ora: {', '.join(changed) if changed else 'nessuna, erano gia a posto'}")


if __name__ == "__main__":
    main()
