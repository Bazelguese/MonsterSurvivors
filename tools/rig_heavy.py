"""I movimenti dei mostri pesanti a quattro zampe (talpa, tartaruga, tasso): quelli del furetto
(rig_moves), piu' lenti e senza schiena che si inarca, e il passo di chi pesa.
Qui stanno anche i pesi del busto, uguali per tutti."""

import numpy as np

import rig_moves
from rig_core import step
from rig_moves import cycle, keys, paw, wave


def trunk(w, hips, chest):
    """Il busto: dietro segue il bacino, davanti il petto, in mezzo il corpo.
    hips e chest = (dove comincia a seguirlo, dove lo segue tutto), in x."""
    back, front = step(*hips, w.x), step(*chest, w.x)
    w.put("hips", back).put("chest", front).put("body", np.maximum(1 - back - front, 0.0))


def heavy_walk(seconds, stride, high=10.0, ground=0.64, sway=1.0):
    """Il passo di chi pesa: a ogni zampa davanti che si posa il busto cade e la testa va giu' con lui."""
    c = lambda f: cycle(seconds, f)
    tracks = {
        "body.y": c(wave(2.4 * sway, 0.02, 2, 1.0)), "body.giro": c(wave(1.6 * sway, 0.10, 2)), "chest.y": c(wave(2.0, 0.08, 2)), "hips.y": c(wave(2.2, 0.32, 2)),
        "chest.giro": c(wave(1.6 * sway, 0.2, 1)), "hips.giro": c(wave(2.0 * sway, 0.45, 1)),
        "head.giro": c(wave(3.5, 0.18, 2, 2.0)), "head.y": c(wave(2.0, 0.12, 2, -1.0)), "head.x": c(wave(1.5, 0.3, 2)),
        "ruff.giro": c(wave(5.0, 0.3, 2)), "crest.giro": c(wave(-4.0, 0.35, 2)), "ear_near.giro": c(wave(4.0, 0.4, 2)), "ear_far.giro": c(wave(3.0, 0.4, 2)),
        "tail1.giro": c(wave(4.0, 0.0, 1, 2.0)), "tail2.giro": c(wave(6.0, 0.15)), "tail3.giro": c(wave(7.0, 0.3)),
    }
    for name, start in (("hn", 0.0), ("fn", 0.25), ("hf", 0.5), ("ff", 0.75)):
        for what, values in paw(seconds, start, ground, stride, high, 20.0).items():
            tracks[f"{name}.{what}"] = values
    return {"seconds": seconds, "loop": True, "stride": stride / ground, "tracks": tracks}


def fold_neck(clips, turn=0.8, out=40.0):
    """Per chi non ha un collo: quello che farebbe il collo lo fa la testa, che si gira e si sporge."""
    for clip in clips.values():
        t = clip["tracks"]
        for name, to, share in (("neck.giro", "head.giro", turn), ("neck.lungo", "head.x", out)):
            if name in t:
                t[to] = np.asarray(t[to], float) + np.asarray(t.pop(name), float) * share if to in t else np.asarray(t.pop(name), float) * share
    return clips


def slower(clips, **times):
    """Allunga nel tempo i movimenti: cosi' uno pesa piu' di un altro."""
    for name, much in times.items():
        clip = clips[name]
        clip["seconds"] = round(clip["seconds"] * much, 4)
        if "beats" in clip:
            clip["beats"] = tuple(b * much for b in clip["beats"])
    return clips


def more(clips, title, **tracks):
    """Aggiunge a un movimento quello che ha solo questo mostro: osso_canale = i suoi momenti
    (sommati a quello che c'e' gia')."""
    clip = clips[title]
    for name, points in tracks.items():
        bone, channel = name.rsplit("_", 1)
        values = keys(clip["seconds"], points)
        old = clip["tracks"].get(f"{bone}.{channel}")
        if old is not None:
            old = np.asarray(old, float)
            values = values + np.interp(np.linspace(0, 1, len(values)), np.linspace(0, 1, len(old)), old)
        clip["tracks"][f"{bone}.{channel}"] = values
    return clips


# Quanto valgono i movimenti del furetto su un corpo rigido e pesante.
STIFF = {"chest.giro": 0.4, "hips.giro": 0.4, "chest.x": 0.5, "hips.x": 0.4, "body.giro": 0.8, "body.x": 0.8,
         "chest.lungo": 0.4, "tail1.giro": 0.6, "tail2.giro": 0.6, "tail3.giro": 0.6,
         # Zampe larghe: se si girano quanto quelle del furetto la punta va sotto terra.
         "corre:fn.giro": 0.5, "corre:ff.giro": 0.5, "corre:hn.giro": 0.5, "corre:hf.giro": 0.5,
         # Chi pesa galoppa basso: il corpo sale meno, la schiena si inarca appena.
         "galoppa:body.y": 0.62, "galoppa:body.giro": 0.7, "galoppa:fn.giro": 0.5, "galoppa:ff.giro": 0.5, "galoppa:hn.giro": 0.5, "galoppa:hf.giro": 0.5}


def clips(down, nod, chin, rump, walk, gains=None, stride=0.75, turn=0.8, out=40.0, gallop=1.15):
    """I movimenti di un mostro pesante. gallop = quanto e' lungo un balzo del galoppo: piu' e' grosso, piu' e' lento."""
    made = rig_moves.clips(down=down, nod=nod, chin=chin, rump=rump)
    made["cammina"] = walk
    made = fold_neck(made, turn, out)
    kept = made["cammina"]["stride"], {n: made["cammina"]["tracks"][n] for n in ("fn.x", "ff.x", "hn.x", "hf.x")}
    made = rig_moves.tuned(made, {**STIFF, **(gains or {})}, {}, stride)
    made["cammina"]["stride"] = kept[0]
    made["cammina"]["tracks"].update(kept[1])
    return slower(made, fermo=1.35, colpito=1.1, si_rialza=1.2, corre=1.25, stanco=1.2, galoppa=gallop)
