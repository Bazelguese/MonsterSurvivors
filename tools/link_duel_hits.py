"""Collega alle versioni da duello i colpi disegnati per il boss (tools/vfx_duel.py e
vfx_duel_far.py, vfx_duel_areas.py e vfx_duel_rest.py).

Per ogni voce di DUEL_HITS mette il disegno in libreria (come
link_move_effects.py), scrive hit_sheet, reaction e hit_beats nella mossa in
data/duel_moves/ e l'anticipo del colpo in sheet_leads di
data/config/duel_stage.tres. I disegni degli altri momenti (MOMENTS) vanno in again_sheet, lay_sheet e answer_sheet.
Prima va sfornato tutto. Si puo' rilanciare.

    python3 tools/link_duel_hits.py
"""

import re

from link_move_effects import ROOT, add_resource, register
from vfx_duel import DUEL_HITS
from vfx_duel_base import base_sheets
from vfx_duel_far import AGAIN_HITS, FAR_HITS
from vfx_duel_areas import AREA_HITS
from vfx_duel_rest import REST_HITS, REST_MOMENTS
from vfx_duel_common import COMMON_HITS, COMMON_MOMENTS
from vfx_mixed import MIXED_HITS, MIXED_MOMENTS

HITS = {**DUEL_HITS, **FAR_HITS, **AREA_HITS, **REST_HITS, **COMMON_HITS, **MIXED_HITS}
# Gli altri momenti di una mossa: campo della versione da duello -> mossa -> disegno.
MOMENTS = {}
for _table in ({"again_sheet": AGAIN_HITS}, REST_MOMENTS, COMMON_MOMENTS, MIXED_MOMENTS):
    for _field, _moves in _table.items():
        MOMENTS.setdefault(_field, {}).update(_moves)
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


def link_moment(move, field, name):
    """Un altro disegno della mossa: again_sheet, lay_sheet o answer_sheet."""
    path = ROOT / "data" / "duel_moves" / f"{move}.tres"
    key = field.removesuffix("_sheet")
    text = path.read_text()
    # Lo stesso foglio puo' servire a due momenti: allora si riusa la sua riga.
    known = re.search(rf'path="res://data/vfx/{name}\.tres" id="([^"]*)"', text)
    if known:
        key = known.group(1)
    else:
        text = add_resource(text, f"res://data/vfx/{name}.tres", key)
    text = re.sub(rf"^{field} = .*\n", "", text, flags=re.M)
    path.write_text(text.rstrip("\n") + f'\n{field} = ExtResource("{key}")\n')


def main():
    sheets = {name: sheet for name, sheet, _reaction in HITS.values()}
    for move, (name, sheet, reaction) in HITS.items():
        link(move, name, sheet, reaction)
    for field, moves in MOMENTS.items():
        for move, (name, sheet, _reaction) in moves.items():
            sheets[name] = sheet
            link_moment(move, field, name)
    # Gli attacchi base: qui solo libreria e anticipi, le schede le scrive tools/fruits.py.
    sheets.update({name: sheet for name, sheet, _reaction in base_sheets().values()})
    register(list(sheets))
    stage = STAGE.read_text()
    for name, sheet in sheets.items():
        stage = add_resource(stage, f"res://data/vfx/{name}.tres", name)
        stage = re.sub(rf'^ExtResource\("{name}"\): .*\n', "", stage, flags=re.M)
        stage = stage.replace('sheet_leads = Dictionary[ExtResource("vfx_sheet"), float]({\n', f'sheet_leads = Dictionary[ExtResource("vfx_sheet"), float]({{\nExtResource("{name}"): {round(sheet.BITE + SETTLE, 3)},\n', 1)
    STAGE.write_text(stage)
    print(f"Colpi del duello collegati: {len(HITS)}")


if __name__ == "__main__":
    main()
