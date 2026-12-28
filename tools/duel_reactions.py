#!/usr/bin/env python3
"""Le 28 reazioni nel duello (docs/DESIGN.md, "Le reazioni nel duello"). Frasi, numeri e
disegni si cambiano nella tabella e si rilancia

    python3 tools/duel_reactions.py            scrive data/config/duel_reactions.tres
    python3 tools/duel_reactions.py --check    controlla e basta

I numeri sono segnaposto. Nelle frasi {n} è il numero di adesso, {m} quello del prezzo, {t} i
giri che restano. Per quelle che feriscono "amount" è una parte della vita massima del boss.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data/config/duel_reactions.tres"

# file: (kind, elemento del colore, disegno, disegno di quando colpisce ancora,
#        frase, prezzo, se non serve, appena scattata, finché vale, numeri)
R = {
    "incendio": ("FIRE_UP", "fire", "wildfire_hit", "",
        "Prende fuoco quello che avete in campo: bruciatura ×{n}.", "", "In campo non avete niente che prenda fuoco.",
        "bruciatura ×{n}", "", dict(count=3)),
    "vampata": ("FLARE", "fire", "fan_flames_hit", "",
        "Fino a fine giro ogni mossa che lo colpisce lascia uno strato di bruciatura.", "", "",
        "ogni mossa lo brucia", "vampata: ogni mossa lo brucia", dict(count=1)),
    "vapore": ("HIDE_TAMER", "water", "miasma_hit", "",
        "Non vede più il domatore: il suo prossimo attacco non può prenderlo.", "", "",
        "non vede più il domatore", "vapore: il prossimo attacco non prende il domatore", dict()),
    "fusione": ("MERGE", "fire", "lava_again_hit", "",
        "I suoi attacchi del prossimo turno si fondono in uno solo, più forte del {n}%.", "", "",
        "farà un attacco solo", "fuso: un attacco solo, +{n}%", dict(amount=0.5)),
    "vetrificato": ("GLASS", "earth", "crystal_hit", "",
        "È di vetro per due giri: se intanto cade a terra si crepa e perde {n} vita.", "", "",
        "è di vetro", "di vetro: se cade perde {n} ({t})", dict(amount=0.05, turns=2)),
    "detonazione": ("BLAST", "fire", "keg_hit", "",
        "Il fuoco che gli resta scoppia adesso, {n} danni, e poi si spegne.", "", "Non brucia: niente da far scoppiare.",
        "scoppia il fuoco: {n}", "", dict(amount=1.5)),
    "ruggine": ("RUST", "metal", "can_opener_hit", "",
        "Tutti gli stati che ha durano un giro in più.", "", "Non ha stati da far durare.",
        "gli stati durano di più", "", dict()),
    "corrente": ("POOL", "lightning", "live_wire_hit", "live_wire_hit",
        "Resta una pozza per due giri: ogni volta che attacca prende {n}. È una cosa in campo.", "", "",
        "una pozza elettrica", "pozza elettrica: {n} a ogni attacco ({t})", dict(amount=0.007, turns=2)),
    "sabbie_mobili": ("SINK", "earth", "sinkhole_hit", "",
        "Affonda: nel prossimo turno ogni attacco è più debole di quello prima ({n}% in meno alla volta).", "", "",
        "affonda", "affonda: −{n}% a ogni attacco", dict(amount=0.15)),
    "fioritura": ("FLOWER", "nature", "unfurl_hit", "",
        "Sboccia un fiore: il prossimo mostro che agisce lo raccoglie, +{n} Focus.", "", "",
        "sboccia un fiore", "un fiore: +{n} Focus a chi agisce", dict(amount=15.0)),
    "risacca": ("TIDE", "water", "ripple_hit", "",
        "La mossa torna indietro: colpisce di nuovo, a metà, all'inizio del tuo prossimo turno.", "",
        "È già una mossa che torna.", "la mossa tornerà", "", dict(amount=0.5)),
    "radici": ("ROOT", "nature", "bramble_hit", "",
        "Resta girato verso chi agisce adesso: nel prossimo turno i suoi attacchi vanno tutti su di lui.", "", "",
        "ce l'ha solo con lui", "radicato: attacca solo {who}", dict()),
    "tempesta_di_sabbia": ("SAND", "earth", "dust_devil_hit", "",
        "Ha la sabbia negli occhi: il suo prossimo attacco con più colpi ne sbaglia metà.", "", "",
        "non ci vede bene", "sabbia: metà dei colpi a vuoto", dict()),
    "folgorite": ("PILLAR", "lightning", "stormcatcher_hit", "skybolt_hit",
        "Un pilastro di vetro per tre giri: colpisce da solo a fine turno, {n}. È una cosa in campo.", "", "",
        "un pilastro di vetro", "pilastro: {n} a fine turno ({t})", dict(amount=0.012, turns=3)),
    "filone": ("VEIN", "metal", "upheaval_hit", "",
        "Chi agisce adesso trova il filone: +{n} {line}.", "", "Non ha tacche da riempire.",
        "+{n} {line}", "", dict(count=2)),
    "polline": ("KEEP_MARK", "nature", "spore_hit", "",
        "Il segno di Natura resta: la prossima mossa può fare subito un'altra reazione.", "", "",
        "resta il segno di Natura", "", dict()),
    "rigoglio": ("RENEW", "nature", "taproot_hit", "",
        "Tutto quello che avete in campo ricomincia da capo.", "", "In campo non avete niente.",
        "tutto ricomincia", "", dict()),
    "innesto": ("GRAFT", "nature", "tangle_hit", "whip_hit",
        "Un ramo obbedisce a voi: a fine turno il boss si colpisce da solo, {n}.", "", "",
        "un ramo obbedisce a voi", "innesto: si colpirà da solo, {n}", dict(amount=0.02)),
    "affilatura": ("SHARPEN", "metal", "whetstone_hit", "",
        "Fino a fine giro le mosse della squadra costano {n} Focus in meno.", "", "",
        "mosse a −{n} Focus", "affilatura: mosse a −{n} Focus", dict(amount=8.0)),
    "calamita": ("MAGNET", "lightning", "pulse_hit", "",
        "Ogni mostro che ha già agito gli tira un attacco base, gratis: {n}.", "",
        "Nessun altro ha ancora agito.", "attira tutti", "", dict()),
    "corrente_ascensionale": ("LIFT", "air", "sirocco_hit", "",
        "Vola e ricade: un passo verso la caduta, anche se non è debole.", "", "È già a terra.",
        "vola e ricade", "", dict(count=1)),
    "mutazione": ("MUTATE", "corruption", "contagion_hit", "grave_hit",
        "Si gonfia: dopo il suo prossimo attacco gli scoppia addosso, {n}.", "quell'attacco è più forte del {m}%", "",
        "si gonfia", "gonfio: attacca più forte, poi perde {n}", dict(amount=0.05, price_amount=0.3)),
    "oblio": ("OBLIVION", "corruption", "wither_hit", "",
        "Perde vita per ogni stato che ha: {n}.", "li perde tutti", "Non ha stati da perdere.",
        "dimentica tutto: {n}", "", dict(amount=0.014)),
    "spolpato": ("FLAY", "corruption", "bloodletting_hit", "",
        "Fino alla fine del giro dopo ogni colpo gli toglie {n} in più.",
        "contro il suo primo attacco difende solo chi è rimasto fermo", "",
        "ogni colpo: {n} in più", "spolpato: ogni colpo {n} in più ({t})", dict(amount=0.004, turns=2)),
    "escrescenza": ("GROWTH", "corruption", "brood_hit", "brood_hit",
        "Cresce per tre giri: fa {n} a fine turno, e ogni volta di più. È una cosa in campo.",
        "punge anche il domatore, −{m}", "",
        "qualcosa gli cresce addosso", "escrescenza: {n} a fine turno ({t})", dict(amount=0.01, turns=3, price_amount=0.03)),
    "ritorno": ("REWIND", "corruption", "transfix_hit", "",
        "Riprende gli stati che ha perso in questo giro.", "chi agisce adesso riposa il giro dopo",
        "In questo giro non ha perso stati.", "riprende i suoi stati", "", dict()),
    "fermo_immagine": ("FREEZE", "corruption", "third_eye_hit", "",
        "Perde il prossimo attacco.", "fino a fine giro non lo ferisce più niente",
        "Un attacco l'ha già perso da poco: non ne perde altri.", "fermo del tutto",
        "fermo: non lo ferisce niente, e perde un attacco", dict()),
    "proiettile_vivo": ("FLING", "corruption", "ram_hit", "",
        "Viene scagliato contro quello che avete in campo: {n}.", "qualcosa rimbalza sul domatore, −{m}",
        "In campo non avete niente contro cui scagliarlo.", "scagliato: {n}", "",
        dict(amount=0.014, count=5, price_amount=0.05)),
}

# Come lo dice (frase, prezzo) quando la fa un colpo dato in difesa: "questo giro" sta finendo,
# quindi quelle che durano poco valgono per il turno dopo.
IN_HELP = {
    "vampata": ("Per tutto il tuo prossimo turno ogni mossa che lo colpisce lascia uno strato di bruciatura.", ""),
    "affilatura": ("Per tutto il tuo prossimo turno le mosse della squadra costano {n} Focus in meno.", ""),
    "radici": ("Resta girato verso chi difende adesso: nel suo prossimo turno gli attacchi vanno tutti su di lui.", ""),
    "filone": ("Chi difende adesso trova il filone: +{n} {line}.", ""),
    "risacca": ("La mossa di chi difende torna: lo colpisce, a metà, all'inizio del tuo turno.", ""),
    "innesto": ("Un ramo obbedisce a voi: alla fine del tuo prossimo turno il boss si colpisce da solo, {n}.", ""),
    "spolpato": ("Per i tuoi prossimi due turni ogni colpo gli toglie {n} in più.", ""),
    "ritorno": ("", "chi difende adesso riposa il giro dopo"),
    "fermo_immagine": ("Nel suo prossimo turno perde un attacco.", "il primo colpo del tuo turno non lo ferisce"),
}


def kinds():
    text = (ROOT / "scripts/resources/duel_reaction_data.gd").read_text()
    names = re.search(r"enum Kind \{(.*?)\}", text, re.S).group(1)
    return [name.strip() for name in names.split(",") if name.strip()]


def check():
    wrong = []
    files = {path.stem for path in (ROOT / "data/reactions").glob("*.tres")}
    if files != set(R):
        wrong.append(f"reazioni diverse dai file: {sorted(files ^ set(R))}")
    used = [row[0] for row in R.values()]
    if sorted(used) != sorted(kinds()):
        wrong.append(f"ogni genere una volta sola: {sorted(set(kinds()) ^ set(used))}")
    for name in set(IN_HELP) - set(R):
        wrong.append(f"{name}: non è una reazione")
    for name, row in R.items():
        for sheet in row[2:4]:
            if sheet and not (ROOT / f"data/vfx/{sheet}.tres").exists():
                wrong.append(f"{name}: manca il disegno {sheet}")
        corrupts = "corruption.tres" in (ROOT / f"data/reactions/{name}.tres").read_text()
        if corrupts != bool(row[5]):
            wrong.append(f"{name}: solo le reazioni di Corruzione hanno un prezzo, e sempre")
    return wrong


def text_of():
    order = kinds()
    lines, subs = [], []
    ids = {}

    def ext(kind, path):
        if path not in ids:
            ids[path] = f"e{len(ids)}"
            lines.append(f'[ext_resource type="{kind}" path="res://{path}" id="{ids[path]}"]')
        return f'ExtResource("{ids[path]}")'

    root_script = ext("Script", "scripts/resources/duel_reaction_set.gd")
    script = ext("Script", "scripts/resources/duel_reaction_data.gd")
    for name, (kind, element, sheet, again, text, price, idle, told, chip, numbers) in R.items():
        out = [f'[sub_resource type="Resource" id="{name}"]', f"script = {script}",
               f'reaction = {ext("Resource", f"data/reactions/{name}.tres")}', f"kind = {order.index(kind)}"]
        help_text, help_price = IN_HELP.get(name, ("", ""))
        for key, value in (("text", text), ("price", price), ("idle", idle), ("help_text", help_text), ("help_price", help_price), ("told", told), ("chip", chip)):
            if value:
                out.append(f'{key} = "{value}"')
        for key, value in numbers.items():
            out.append(f"{key} = {value}")
        out.append(f'sheet = {ext("Resource", f"data/vfx/{sheet}.tres")}')
        if again:
            out.append(f'again_sheet = {ext("Resource", f"data/vfx/{again}.tres")}')
        out.append(f'element = {ext("Resource", f"data/types/{element}.tres")}')
        subs.append("\n".join(out))
    listed = ", ".join(f'SubResource("{name}")' for name in R)
    return "\n".join(['[gd_resource type="Resource" script_class="DuelReactionSet" format=3]', ""] + lines + [""]) + "\n" + \
        "\n\n".join(subs) + f'\n\n[resource]\nscript = {root_script}\nlist = Array[{script}]([{listed}])\n'


if __name__ == "__main__":
    problems = check()
    made = text_of()
    if "--check" in sys.argv:
        if not OUT.exists() or OUT.read_text() != made:
            problems.append("data/config/duel_reactions.tres non è quello della tabella")
    elif not problems:
        OUT.write_text(made)
    for problem in problems:
        print("[NO]", problem)
    print(f"{len(R)} reazioni, {len(problems)} problemi")
    sys.exit(1 if problems else 0)
