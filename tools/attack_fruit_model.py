"""I 45 frutti che cambiano l'attacco base, in 3D e low-poly (passo F4 di
docs/superpowers/specs/2026-12-28-frutti-attacco-base-design.md). Frutta dal colore vero, con un
dettaglio strano che racconta il nome; il contrario dei 24 delle MT (fruit_model.py).

    python3 tools/attack_fruit_model.py                       sforna modello, tessuto e foto in art/attack_fruits/
    python3 tools/attack_fruit_model.py --only trottoliva     uno solo (o --kind touch: quelli di un gruppo)
    python3 tools/attack_fruit_model.py --preview <cartella>  anche un foglio di foto per ognuno
    python3 tools/attack_fruit_model.py --check               solo i controlli

Il nome di un frutto è quello del suo file in data/fruits/. Le ricette stanno in un file per gruppo
(attack_fruit_count.py, _road, _touch, _state, _body); stesso forno dei cimeli (relic_model.py).
Dopo: importare, e python3 tools/fruits.py, che scrive nei dati chi ha il modello."""
import copy
import os
import re

import numpy as np

import attack_fruit_body
import attack_fruit_count
import attack_fruit_road
import attack_fruit_state
import attack_fruit_touch
import relic_model
from model_core import snapshot

# Quanti pixel, su una foto larga 180, si possono vedere attraverso un frutto: gli orli delle foglie sottili.
MAX_HOLE = 40
GROUPS = {"count": attack_fruit_count, "road": attack_fruit_road, "touch": attack_fruit_touch, "state": attack_fruit_state, "body": attack_fruit_body}
# Nome del file di data/fruits/ -> (gruppo, ricetta, giro, inclinazione, colori accesi).
FRUITS = {name: (group,) + recipe for group, family in GROUPS.items() for name, recipe in family.FRUITS.items()}



def no_holes(m):
    """Da nessuna parte ci si vede attraverso: il gioco non disegna il retro delle facce, e un pezzo
    voltato al rovescio lascia un buco. Si confronta la sagoma con quella che avrebbe a due facce."""
    white, worst, side = np.full((8, 8, 4), 255, np.uint8), 0, None
    both = copy.copy(m)
    both.tris = np.concatenate([m.tris, m.tris[:, ::-1]])
    was, m.pos = m.pos, m.pos - m.shift
    both.pos = m.pos
    for turn in range(0, 360, 30):
        for tilt in (-20, 15, 50):
            seen = [np.any(snapshot(one, white, {}, turn, tilt, 180, 180, 1.2, 0, back=(0, 0, 0)) != 0, 2) for one in (m, both)]
            open_ = int((seen[1] & ~seen[0]).sum())
            if open_ > worst:
                worst, side = open_, (turn, tilt)
    m.pos = was
    return worst <= MAX_HOLE, "non ci si vede attraverso (al peggio %d pixel, da %s)" % (worst, side)


def import_like_the_others():
    """I file nuovi si importano come i frutti delle MT (senza compressione)."""
    folder, model = os.path.join(relic_model.ART, "attack_fruits"), os.path.join(relic_model.ART, "fruits", "apple")
    for name in FRUITS:
        for end in (".glb", "_cloth.png", "_photo.png"):
            if os.path.exists(os.path.join(folder, name + end)) and not os.path.exists(os.path.join(folder, name + end + ".import")):
                text = open(model + end + ".import").read()
                text = re.sub(r'^(uid|path)=.*\n', "", text, flags=re.M).replace("fruits/apple", "attack_fruits/" + name)
                text = re.sub(r"\[deps\].*?(?=\[params\])", "", text, flags=re.S)
                if end == "_photo.png":
                    text = text.replace("mipmaps/generate=false", "mipmaps/generate=true")  # nel pannello è piccola
                open(os.path.join(folder, name + end + ".import"), "w").write(text)


if __name__ == "__main__":
    relic_model.MORE_CHECKS.append(no_holes)
    relic_model.main({name: (GROUPS[group].FAMILY,) + tuple(recipe) for name, (group, *recipe) in FRUITS.items()},
                     "attack_fruits", 512, {group: list(family.FRUITS) for group, family in GROUPS.items()})
    import_like_the_others()
