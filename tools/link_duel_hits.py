"""Collega alle versioni da duello i colpi disegnati per il boss (tools/vfx_duel.py e
vfx_duel_far.py e vfx_duel_areas.py).

Per ogni voce di DUEL_HITS mette il disegno in libreria (come
link_move_effects.py), scrive hit_sheet, reaction e hit_beats nella mossa in
data/duel_moves/ e l'anticipo del colpo in sheet_leads di
data/config/duel_stage.tres. Le voci di AGAIN_HITS vanno invece in again_sheet.
Prima va sfornato tutto. Si puo' rilanciare.

    python3 tools/link_duel_hits.py
"""

import re

from link_move_effects import ROOT, add_resource, register
from vfx_duel import DUEL_HITS
from vfx_duel_far import AGAIN_HITS, FAR_HITS
from vfx_duel_areas import AREA_HITS

HITS = {**DUEL_HITS, **FAR_HITS, **AREA_HITS}
STAGE = ROOT / "data" / "config" / "duel_stage.tres"
# L'ordine di DuelMoveData.Reaction.
REACTIONS = ["PUSH", "PULL", "SQUEEZE", "TWIST", "PRESS", "TRIP", "SHOCK"]
# Il gioco si ferma un attimo sull'impatto: il disegno parte un filo prima,
# cosi' il fermo mostra il colpo gia' arrivato.
SETTLE = 0.03


def link(move, name, sheet, reaction):
    path = ROOT / "data" / "duel_moves" / f"{move}.tres"
    text = add_resource(path.read_text(), f"res://data/vfx/{name}.tres", "hit")
    text = re.sub(r'(path=")[^"]*(" id="hit"\])', rf"\g<1>res://data/vfx/{name}.tres\g<2>", text)
    at = text.rindex("[resource]")
    head, body = text[:at], text[at:]
    body = re.sub(r"^(hit_sheet|reaction|hit_beats) = .*\n", "", body, flags=re.M)
    lines = 'hit_sheet = ExtResource("hit")\n'
    lines += f"reaction = {REACTIONS.index(reaction)}\n"
    if sheet.BEATS:
        lines += f"hit_beats = PackedFloat32Array({', '.join(str(beat) for beat in sheet.BEATS)})\n"
    body = body.rstrip("\n") + "\n" + lines
    path.write_text(head + body)


def link_again(move, name):
    """Il disegno dei turni dopo il lancio (again_sheet)."""
    path = ROOT / "data" / "duel_moves" / f"{move}.tres"
    text = add_resource(path.read_text(), f"res://data/vfx/{name}.tres", "again")
    text = re.sub(r"^again_sheet = .*\n", "", text, flags=re.M)
    path.write_text(text.rstrip("\n") + '\nagain_sheet = ExtResource("again")\n')


def main():
    everything = [*HITS.items(), *AGAIN_HITS.items()]
    register([name for _move, (name, _sheet, _reaction) in everything])
    stage = STAGE.read_text()
    for move, (name, sheet, reaction) in everything:
        if reaction is None:
            link_again(move, name)
        else:
            link(move, name, sheet, reaction)
        stage = add_resource(stage, f"res://data/vfx/{name}.tres", name)
        stage = re.sub(rf'^ExtResource\("{name}"\): .*\n', "", stage, flags=re.M)
        stage = stage.replace('sheet_leads = Dictionary[ExtResource("vfx_sheet"), float]({\n', f'sheet_leads = Dictionary[ExtResource("vfx_sheet"), float]({{\nExtResource("{name}"): {round(sheet.BITE + SETTLE, 3)},\n', 1)
    STAGE.write_text(stage)
    print(f"Colpi del duello collegati: {len(HITS)}")


if __name__ == "__main__":
    main()
