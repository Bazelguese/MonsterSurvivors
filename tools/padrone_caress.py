"""L'attacco speciale del Padrone, "A cuccia" (docs/superpowers/specs/2026-12-29-padrone-a-cuccia-design.md): a quattro zampe posa la zampa
sulla testa del domatore, ce la tiene per un giro intero, poi stringe, lo piega e gli apre la bocca davanti.
Finché lo tiene, il domatore sta sempre nello stesso punto rispetto a lui (UNDER_PAW, a grandezza 1): ce lo mette il gioco, e la zampa
qui è scritta per quel punto. Lento e pesante, mai un gesto buffo: è una bestia che ripete la carezza che riceveva."""
import numpy as np

from padrone_lair import CLIPS
from padrone_moves import BOTH, REST_HANDS, all_fours, key, more, paw, rest_down, ring, shiver
from padrone_rig import Act
from padrone_strikes import LOADED, LURK, bound, howl_down
from sculpt_core import V

# Dove sta chi ha sotto la zampa. Anche in data/config/padrone_fighter_own.tres (captive_places).
UNDER_PAW = V(-.10, 0, 3.60)
CARESS, SQUEEZE, MAW = 3.0, 1.4, 1.9
CARESS_AT, MAW_AT = .95, .80       # la zampa tocca la testa; i denti si chiudono: anche in padrone_fighter.tres
LOADED["maw"] = .30
CROWN = 1.80       # quanto è alto il palmo sulla testa di chi sta dritto


def over(t, drop=-.18, ahead=.55, neck=(-16, -8), head=(24, 0, -14), jaw=4., share=.3):
    """Sopra di lui: una zampa a terra più avanti, il collo che lo scavalca, la faccia del padrone che gli pende accanto."""
    a = rest_down(Act(), t, share)
    a.move = a.move + V(0, drop, ahead)
    a.spine, a.chest = more(a.spine, (-2, 0, 0)), more(a.chest, (2, -6, 5))
    a.neck1, a.neck2, a.head = more(a.neck1, (neck[0], 8, 0)), more(a.neck2, (neck[1], 8, 0)), more(a.head, head)
    a.jaw = max(a.jaw + jaw - 1, 0)
    paw(a, "L", REST_HANDS["L"] + V(0, 0, .75))
    return a


def on_head(a, k, at, curl):
    """La zampa destra col palmo sulla testa, le dita che scendono dietro la nuca. k: quanto ci è già, da terra."""
    low, up = REST_HANDS["R"], np.sin(np.pi * np.clip(k, 0, 1))
    way = V(-.55, .10, -1) * (1 - k) + V(-.9, .75, -.5) * k
    a.hands["R"].reach(1., low * (1 - k) + V(*at) * k + V(-.75, .62, .25) * up, way, V(-.10, -.10, 1) * (1 - k) + V(.12, -.34, 1) * k + V(0, -.5, 0) * up, V(0, 1, .05) * (1 - k) + V(0, 1, .35) * k)
    a.hands["R"].curl = a.hands["R"].tips = curl * k + 14 * up


def caressing(t):
    """La zampa si alza piano, gli si posa sulla testa e scivola giù sulla nuca, due volte. La testa intanto si inclina. 3 secondi."""
    lift = key(t, .10, 0, CARESS_AT, 1)
    low = key(t, 0, 0, 1.1, 1)
    a = over(t, -.18, .20 + .35 * low, (-16 * low, -8 * low), (24 * low, 0, -14 * key(t, .9, 0, 1.8, 1)), 1 + 3 * low, .3)
    down = key(t, CARESS_AT + .05, 0, 1.65, 1, 1.95, 0, 2.05, 0, 2.70, 1, 2.98, 0)
    away = np.sin(np.pi * key(t, 1.65, 0, 1.98, 1)) + np.sin(np.pi * key(t, 2.70, 0, 2.98, 1))
    on_head(a, lift, (-.10, CROWN - .10 * down + .10 * away, 3.42 + .20 * down), 12 + 9 * down)
    a.chatter = .8 * shiver(t) * low
    return a


def holding(t):
    """Tutto il giro così: la zampa ferma sulla testa, il fiato, la faccia che dondola, e ogni tanto le dita che si aprono e si richiudono. 6 secondi."""
    w = 2 * np.pi / 6
    b = np.sin(w * 2 * t)
    a = over(0, -.18 + .02 * b, .55, share=0)
    a.move = a.move + V(.02 * np.sin(w * t), 0, 0)
    a.spine, a.chest = more(a.spine, (.8 * b, 0, 0)), more(a.chest, (-.8 * b, 0, .6 * np.sin(w * t)))
    a.neck2, a.head = more(a.neck2, (1.4 * np.sin(w * 2 * t - .5), 0, 1.5 * np.sin(w * t))), more(a.head, (-1.6 * np.sin(w * 2 * t - .9), 0, 4 * np.sin(w * t - .6)))
    a.jaw, a.chatter = a.jaw + 1.5 + 1.5 * b, .7 * np.sin(w * 34 * t)
    knead = key(t, 3.4, 0, 3.9, 1, 4.5, 0)
    on_head(a, 1., (-.10, CROWN, 3.42), 12 - 9 * knead)
    return a


def squeezing(t):
    """Il suo turno: le dita si chiudono, lo piega in giù con tutto il peso; il collo si alza e la bocca comincia ad aprirsi. 1,4 secondi."""
    grip, push, open_ = key(t, 0, 0, .32, 1), key(t, .28, 0, .80, 1), key(t, .70, 0, 1.35, 1)
    sink = ring(t - .80, 12, 5)
    a = over(t, -.18 - .30 * push - .03 * sink, .55 - .20 * open_, (-16 + 6 * open_, -8), (24 - 14 * open_, 0, -14 + 14 * open_), 4 + 18 * open_)
    a.part, a.chatter = 6 * open_, 1.2 * shiver(t) * push
    a.chest = more(a.chest, (3 * push, 0, 3 * push))
    on_head(a, 1., (-.10, CROWN - .44 * push - .02 * sink, 3.42 - .02 * push), 12 + 24 * grip)
    return a


# Quanto alza il muso perché, da dentro, chi è sotto si veda per intero fra i denti.
MUZZLE_UP = V(-11, 0, 0)


def gaping(t):
    """La bocca aperta davanti a lui, le zampe a terra ai lati: aspetta, senza muovere la testa (lì dentro c'è la camera). Tremano solo le
    mascelle, e respira la schiena. Un giro in 3 secondi."""
    w = 2 * np.pi / LURK
    a = howl_down(all_fours(rest_down(Act(), 0, 0)), 0, 0, 1.)
    a.head = more(a.head, MUZZLE_UP)
    a.spine, a.chest = more(a.spine, (.6 * np.sin(w * 2 * t), 0, 0)), more(a.chest, (-.6 * np.sin(w * 2 * t), 0, 0))
    a.jaw, a.chatter = 28 + .5 * np.sin(w * 2 * t - .8), .35 * np.sin(w * 17 * t)
    return a


def biting(t):
    """Dalla bocca aperta: si tira indietro un niente, si butta, e i denti si chiudono. Stringe e strattona, poi molla. 1,9 secondi."""
    load = key(t, 0, 0, .30, 1, .40, 1.1, MAW_AT - .06, 0)
    out = key(t, .36, 0, MAW_AT, 1) ** 1.3 * (1 - key(t, 1.28, 0, 1.86, 1))
    wide = key(t, 0, 1, .60, 1.05, MAW_AT - .04, 1.0, MAW_AT + .03, 0)
    grip = key(t, MAW_AT + .02, 0, MAW_AT + .10, 1, 1.14, 1, 1.28, 0)
    rip = np.sin((t - MAW_AT) * 19) * grip
    a = howl_down(rest_down(Act(), t, 0), t, 0, key(t, 0, 1, 1.3, 1, 1.85, 0) * (1 - .45 * out))
    a.move = a.move + V(.10 * rip, -.06 * load - .34 * out, -.22 * load + .55 * out - .14 * grip)
    a.spine, a.chest = more(a.spine, (2 * out, 2 * rip, 0)), more(a.chest, (3 * out, 4 * rip, 3 * rip))
    a.neck1, a.neck2 = more(a.neck1, (-8 * load + 4 * out, 6 * rip, 0)), more(a.neck2, (-4 * load + 3 * out, 7 * rip, 4 * rip))
    a.head = more(a.head, MUZZLE_UP * (1 - np.clip(out, 0, 1)), (6 * load + 3 * out, 7 * rip, 13 * rip))
    a.jaw, a.part = 28 * wide + .5, 9 * wide
    a.chatter = 1.4 * shiver(t) * np.clip(load, 0, 1)
    bound(a, t, MAW_AT, out, .55)
    dash = np.sin(np.pi * key(t, MAW_AT - .42, 0, MAW_AT + .04, 1))
    for q, s in BOTH:
        paw(a, q, REST_HANDS[q] + V(s * .16, 0, .75) * out + V(s * .10, .36, .15) * dash, bend=26 * dash)
        a.hands[q].curl = 4 * grip
    return a


# Solo a quattro zampe: in piedi questo attacco non lo fa. La destra è quella con cui lo tiene.
CLIPS["down"].update(caress=(caressing, CARESS, False), hold=(holding, 6., True), squeeze=(squeezing, SQUEEZE, False), mawR=(biting, MAW, False), ready_mawR=(gaping, LURK, True))
