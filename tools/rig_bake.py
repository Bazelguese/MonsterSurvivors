"""Sforna i mostri con lo scheletro.

Uso: python3 tools/rig_bake.py [nome...] [--preview <cartella>]
I nomi sono quelli di RECIPES; senza nomi li sforna tutti (qualche minuto: meglio pochi per volta). --preview salva i pezzi e la figura ricomposta, da guardare.
Per cambiare un taglio, un osso o un movimento si cambia la ricetta (tools/rig_<nome>.py).
"""

import importlib
import sys

import rig_core

RECIPES = ["furetto", "mascardo", "fioretto", "talpa", "medusa", "lumaca", "ciottolo", "drusore", "ferruga", "elmuga", "fortezzuga", "demonasso", "tessonasso", "rampasso",
           "efirella", "gocciolo", "piumetea", "spillino", "tifoclo", "uncinella", "selvalla", "voltino", "ampero", "lampuro",
           "lumarva", "crisalume", "nefalena", "bracolo", "fornacio", "gigliofuso", "bobinotto", "silurago", "rotaiodonte", "sfinge", "nemesia", "sfinge_vento",
           "corteccino", "ghignello", "ghignaspina", "gemmaleo", "soffileo", "tarassaleone", "lombrillo", "vetrolombro", "folgoverme", "martellotto", "turbomaglio", "incudone",
           "batuffoco", "falovello", "pomicorno", "sassorpio", "magnetorpio", "scavatorpio", "pipiferro", "aquilaccio", "facciala", "rosetto", "branchiolo", "eternotl",
           "galoppino", "frondimare", "algiardino", "muschietto", "cervolto", "ramofolgore", "scossetto", "planello", "cumulone", "collarino", "sventolo", "solecorsa",
           "pescepalla_1", "pescepalla_2", "pescepalla_3",
           "upupa_1", "upupa_2", "upupa_3",
           "formica_1", "formica_2", "formica_3",
           "elefante_1", "elefante_2", "elefante_3",
           "martin_1", "martin_2", "martin_3",
           "cuculo_1", "cuculo_2", "cuculo_3",
           "lucciola_1", "lucciola_2", "lucciola_3",
           "istrice_1", "istrice_2", "istrice_3",
           "ghepardo_1", "ghepardo_2", "ghepardo_3",
           "bruco_1", "bruco_2", "bruco_3",
           "rana_1", "rana_2", "rana_3",
           "casuario_1", "casuario_2", "casuario_3",
           "grillo_1", "grillo_2", "grillo_3",
           "gipeto_1", "gipeto_2", "gipeto_3",
           "canocchia_1", "canocchia_2", "canocchia_3",
           "diavolo_1", "diavolo_2", "diavolo_3",
           "calamaro_1", "calamaro_2", "calamaro_3",
           "chitone_1", "chitone_2", "chitone_3",
           "cactus_1", "cactus_2", "cactus_3",
           "rana_pescatrice_1", "rana_pescatrice_2", "rana_pescatrice_3",
           "vespa_1", "vespa_2", "vespa_3",
           "fregata_1", "fregata_2", "fregata_3",
           "planaria_1", "planaria_2", "planaria_3",
           "ragno_1", "ragno_2", "ragno_3",
           "megattera_1", "megattera_2", "megattera_3",
           "ratto_canguro_1", "ratto_canguro_2", "ratto_canguro_3",
           "granchio_1", "granchio_2", "granchio_3",
           "geco_1", "geco_2", "geco_3",
           "serpente_1", "serpente_2", "serpente_3",
           "stella_canestro_1", "stella_canestro_2", "stella_canestro_3"]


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
