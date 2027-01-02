#!/usr/bin/env python3
"""I frutti che cambiano l'attacco base (data/fruits/, data/base_shots/, data/config/fruits.tres).

Frasi, numeri e schede dei colpi si cambiano qui, poi:
    python3 tools/fruits.py           riscrive i file e li collega ai mostri
    python3 tools/fruits.py --check   dice solo se qualcosa è da riscrivere
"""
import re
import sys
from pathlib import Path

from vfx_duel_base import BASE_HITS, BaseBeam

ROOT = Path(__file__).resolve().parent.parent
FRUITS_DIR = ROOT / "data/fruits"
SHOTS_DIR = ROOT / "data/base_shots"
CONFIG = ROOT / "data/config/fruits.tres"

# file: (nome, parte, effetto nel duello, frase dell'orda ("i colpi ..."), frase del duello,
#        in più, numeri normali, numeri da maturo). L'ordine è quello del pannello (PAGES).
FRUITS = {
    # --- Quanti sono
    "doppianana": ("Doppianana", "COUNT", "DAMAGE", "sono due, uno accanto all'altro", "+5 danni", {},
        {"copies": 2, "duel_amount": 5}, {"copies": 4, "duel_amount": 7.5}),
    "ventananas": ("Ventananas", "COUNT", "HITS", "sono tre, a ventaglio", "tre colpi invece di uno, al 45% l'uno", {"layout": "FAN"},
        {"copies": 3, "fan": 40, "duel_amount": 0.45, "duel_count": 3}, {"copies": 5, "fan": 70, "duel_amount": 0.6, "duel_count": 3}),
    "kumquattro": ("Kumquattro", "COUNT", "NTH_ROUND", "sono quattro, uno per lato", "nei giri 4, 8 e 12 fa quattro volte il danno", {"layout": "AROUND"},
        {"copies": 4, "duel_amount": 4, "duel_turns": 4}, {"copies": 8, "duel_amount": 6, "duel_turns": 4}),
    "ciliegemelle": ("Ciliegemelle", "COUNT", "MATE_ADDS", "sono due, legati da un picciolo che taglia", "un compagno aggiunge metà del suo attacco", {"layout": "TIED"},
        {"copies": 2, "tie_share": 0.5, "duel_amount": 0.5}, {"copies": 2, "tie_share": 1, "duel_amount": 0.75}),
    "fantasmango": ("Fantasmango", "COUNT", "GHOST", "sono ripetuti da un fantasma", "ogni due attacchi un fantasma: 8 a fine giro, per 2 giri", {},
        {"ghosts": 1, "duel_amount": 8, "duel_turns": 2, "duel_every": 2}, {"ghosts": 2, "duel_amount": 12, "duel_turns": 2, "duel_every": 2}),
    "concedro": ("Concedro", "COUNT", "MATE_BOOST", "si portano dietro quello di un compagno", "il prossimo compagno che agisce fa +15%", {},
        {"mates": 1, "duel_amount": 0.15}, {"mates": 2, "duel_amount": 0.22}),
    "mirtilotto": ("Mirtilotto", "COUNT", "GAMBLE", "sono da uno a cinque, a caso", "da 0 a 30 danni in più, a caso", {},
        {"copies": 1, "copies_most": 5, "duel_amount": 30}, {"copies": 3, "copies_most": 7, "duel_amount": 45}),
    # --- Come sono fatti
    "cocomerone": ("Cocomerone", "BUILD", "FULL_LIFE", "sono enormi, lenti e pesanti", "+10 danni se è a vita piena", {},
        {"size": 2, "pace": 0.55, "damage": 2, "interval": 1.5, "duel_amount": 10},
        {"size": 3, "pace": 0.45, "damage": 3, "interval": 1.5, "duel_amount": 15}),
    "dattilografo": ("Dattilografo", "BUILD", "HITS", "sono minuscoli e velocissimi", "cinque colpetti: le percentuali si tirano due volte", {},
        {"size": 0.6, "pace": 1.8, "damage": 0.7, "interval": 0.35, "duel_amount": 0.2, "duel_count": 5, "duel_rolls": 2},
        {"size": 0.6, "pace": 1.8, "damage": 0.55, "interval": 0.2, "duel_amount": 0.2, "duel_count": 5, "duel_rolls": 3}),
    "mangostanco": ("Mangostanco", "BUILD", "TIRED", "si caricano: più aspettano, più sono grossi", "+20 danni, ma in quel turno non interviene", {},
        {"interval": 1.5, "wait_growth": 1.5, "duel_amount": 20}, {"interval": 1.5, "wait_growth": 3, "duel_amount": 30}),
    "pompelmotore": ("Pompelmotore", "BUILD", "STREAK", "sono sempre più rapidi, se non si ferma", "+4 per ogni giro di fila che attacca, fino a +20", {},
        {"rush_step": 0.08, "rush_least": 0.45, "duel_amount": 4, "duel_count": 5}, {"rush_step": 0.14, "rush_least": 0.25, "duel_amount": 6, "duel_count": 5}),
    "fragolosa": ("Fragolosa", "BUILD", "CHARGE", "crescono a ogni nemico che toccano", "+10 alla carica dell'All-Out", {},
        {"touch_growth": 0.12, "touch_most": 3, "pierces": 2, "duel_amount": 10}, {"touch_growth": 0.2, "touch_most": 5, "pierces": 2, "duel_amount": 15}),
    # --- Che strada fanno
    "boomerancia": ("Boomerancia", "ROAD", "RETURN", "arrivano in fondo e tornano indietro", "il giro dopo torna, a metà danno", {"road": "BACK"},
        {"rounds": 1, "duel_amount": 0.5}, {"rounds": 2, "duel_amount": 0.75}),
    "orbitangerino": ("Orbitangerino", "ROAD", "THORNS", "girano attorno al mostro", "fino al giro dopo il boss che lo colpisce perde 8", {"road": "ORBIT"},
        {"rounds": 2, "duel_amount": 8}, {"rounds": 4, "duel_amount": 12}),
    "pesca_grossa": ("Pesca grossa", "ROAD", "FOCUS", "inseguono i nemici, tirati da una lenza", "+5 Focus", {"road": "SEEK"},
        {"rounds": 1, "turn_speed": 360, "duel_amount": 5}, {"rounds": 1, "turn_speed": 540, "reach": 2, "duel_amount": 8}),
    "trottoliva": ("Trottoliva", "ROAD", "DISTRACT", "partono a spirale e si allargano", "il boss resta distratto: apre la chiusura di un compagno", {"road": "SPIRAL", "opening": "distratto"},
        {"rounds": 2, "duel_turns": 1}, {"rounds": 4, "duel_turns": 2}),
    "carambolata": ("Carambolata", "ROAD", "STAGGER", "rimbalzano sui nemici e sui bordi", "mezza tacca di Squilibrio", {"road": "BOUNCE"},
        {"rounds": 4, "duel_amount": 0.5}, {"rounds": 8, "duel_amount": 0.75}),
    "ananascosto": ("Ananascosto", "ROAD", "AMBUSH", "spariscono e riappaiono su un nemico", "danno doppio se nel giro prima non ha agito", {"road": "HIDE"},
        {"rounds": 1, "damage": 1.6, "duel_amount": 2}, {"rounds": 2, "damage": 1.4, "duel_amount": 2.5}),
    "avvocado": ("Avvocado", "ROAD", "GUARD_TAMER", "stanno attorno al domatore, poi scattano", "il prossimo colpo sul domatore fa un quarto in meno", {"road": "GUARD"},
        {"rounds": 1, "guards": 8, "duel_amount": 0.25}, {"rounds": 2, "guards": 12, "duel_amount": 0.37}),
    # --- Che succede quando toccano
    "trapera": ("Trapera", "TOUCH", "PIERCE", "trapassano nemici e rocce, e vanno più lontano", "la resistenza del boss non conta", {},
        {"drills": True, "reach": 1.3, "pierces": 4, "duel_amount": 0}, {"drills": True, "reach": 2, "pierces": 8, "duel_amount": 5}),
    "melagranata": ("Melagranata", "TOUCH", "BURST", "esplodono", "ogni due attacchi scoppia: +15 danni", {},
        {"blast_radius": 1.2, "blast_share": 0.5, "duel_amount": 15, "duel_every": 2}, {"blast_radius": 1.8, "blast_share": 1, "duel_amount": 22, "duel_every": 2}),
    "lamponembo": ("Lamponembo", "TOUCH", "BOLT", "fanno saltare un fulmine sui vicini", "ogni due attacchi un fulmine: 12 danni", {"tint": "types/lightning"},
        {"bolts": 2, "bolt_share": 0.4, "duel_amount": 12, "duel_every": 2}, {"bolts": 5, "bolt_share": 0.6, "duel_amount": 18, "duel_every": 2}),
    "coccolpo": ("Coccolpo", "TOUCH", "DOWNED", "fanno volare via chi toccano, addosso agli altri", "+50% di danno se il boss è a terra", {},
        {"shove": 3, "shove_share": 0.5, "duel_amount": 0.5}, {"shove": 5, "shove_share": 1, "duel_amount": 0.75}),
    "uvalanga": ("Uvalanga", "TOUCH", "PIPS", "si dividono in tre acini", "tre acini sul boss: ne scoppia uno a ogni colpo di un compagno", {},
        {"pips": 3, "duel_amount": 4, "duel_count": 3}, {"pips": 6, "duel_amount": 6, "duel_count": 3}),
    "semelone": ("Semelone", "TOUCH", "SEED", "piantano un seme: poi sboccia e spara altri colpi", "pianta un seme: fiorisce il giro dopo, 12 danni", {},
        {"seeds": 4, "duel_amount": 12}, {"seeds": 8, "duel_amount": 18}),
    "succhiamora": ("Succhiamora", "TOUCH", "LEECH", "restano attaccati e succhiano la vita", "recupera il 30% del danno che fa", {},
        {"bite_share": 0.3, "mouths": 3, "leech_share": 0.1, "leech_most": 0.02, "duel_amount": 0.3}, {"bite_share": 0.6, "mouths": 3, "leech_share": 0.15, "leech_most": 0.03, "duel_amount": 0.45}),
    "dominespola": ("Dominespola", "TOUCH", "LENGTHEN", "passano al vicino il danno che avanza", "uno stato del boss dura un giro in più", {},
        {"spills": 5, "spill_share": 1, "duel_count": 1}, {"spills": 10, "spill_share": 2, "duel_count": 2}),
    "tamarapido": ("Tamarapido", "TOUCH", "READY", "accorciano le ricariche a ogni nemico toccato", "dopo l'attacco interviene lo stesso a forza piena", {},
        {"recharge": 0.15, "recharge_most": 1, "duel_amount": 0}, {"recharge": 0.3, "recharge_most": 2, "duel_amount": 0.25}),
    # --- Cosa lasciano addosso
    "pomodorosso": ("Pomodorosso", "STATE", "STATE", "bruciano", "25% di bruciatura", {"state": "fire"},
        {"state_power": 1, "duel_amount": 0.25}, {"state_power": 2, "duel_amount": 0.375}),
    "languria": ("Languria", "STATE", "STATE", "rallentano", "25% di rallentare", {"state": "water"},
        {"state_power": 1, "duel_amount": 0.25}, {"state_power": 2, "duel_amount": 0.375}),
    "scivolanana": ("Scivolanana", "STATE", "STATE", "sbilanciano: chi è toccato scivola via", "20% di sbilanciare", {"state": "earth"},
        {"state_power": 1, "shove": 1.2, "duel_amount": 0.2}, {"state_power": 2, "shove": 2, "duel_amount": 0.3}),
    "fiacco_india": ("Fiacco d'India", "STATE", "STATE", "indeboliscono", "25% di indebolire", {"state": "nature"},
        {"state_power": 1, "duel_amount": 0.25}, {"state_power": 2, "duel_amount": 0.375}),
    "cacaos": ("Cacaos", "STATE", "STATE", "confondono", "20% di confondere", {"state": "air"},
        {"state_power": 1, "duel_amount": 0.2}, {"state_power": 2, "duel_amount": 0.3}),
    "albiscossa": ("Albiscossa", "STATE", "STATE", "lasciano carichi", "25% di lasciare carico", {"state": "lightning"},
        {"state_power": 1, "duel_amount": 0.25}, {"state_power": 2, "duel_amount": 0.375}),
    "limalimone": ("Limalimone", "STATE", "STATE", "rompono l'armatura", "25% di rompere l'armatura", {"state": "metal"},
        {"state_power": 1, "duel_amount": 0.25}, {"state_power": 2, "duel_amount": 0.375}),
    "melamarcia": ("Melamarcia", "STATE", "STATE", "corrompono", "20% di corrompere", {"state": "corruption"},
        {"state_power": 1, "duel_amount": 0.2}, {"state_power": 2, "duel_amount": 0.3}),
    # --- Come fermano chi toccano
    "ribrezzo": ("Ribrezzo", "STATE", "FRIGHTEN", "terrorizzano", "25%: il prossimo attacco del boss fa il 30% in meno", {"hold": "TERROR"},
        {"hold_seconds": 1.2, "duel_amount": 0.25, "duel_depth": 0.3}, {"hold_seconds": 2.4, "duel_amount": 0.375, "duel_depth": 0.3}),
    "nocciolo_duro": ("Nocciolo duro", "STATE", "FEWER", "stordiscono", "ogni due attacchi, il prossimo del boss ha un colpo in meno", {"hold": "STUN"},
        {"hold_seconds": 0.6, "duel_count": 1, "duel_every": 2}, {"hold_seconds": 1.2, "duel_count": 2, "duel_every": 2}),
    "inchiodurian": ("Inchiodurian", "STATE", "LURE", "inchiodano a terra", "in quel turno il boss attacca solo questo mostro", {"hold": "PIN"},
        {"hold_seconds": 0.8, "duel_amount": 0}, {"hold_seconds": 1.6, "duel_amount": 0.25}),
    # --- Cosa resta dopo
    "fichiodi": ("Fichiodi", "AFTER", "TOLL", "lasciano chiodi dove finiscono", "il primo attacco del boss gli costa 10", {},
        {"nail_share": 0.3, "duel_amount": 10}, {"nail_share": 0.6, "duel_amount": 15}),
    "corazzucca": ("Corazzucca", "AFTER", "SHIELD", "si piantano dove finiscono e fanno muro", "scudo di 10 a chi ha meno vita", {},
        {"wall_width": 1.2, "wall_seconds": 2, "duel_amount": 10}, {"wall_width": 1.8, "wall_seconds": 4, "duel_amount": 15}),
    # --- Cosa sono
    "susinferno": ("Susinferno", "BODY", "POOL", "sono un raggio continuo", "una pozza sotto il boss: 5 danni a turno, per 2 turni", {"body": "BEAM"},
        {"beam_share": 1.25, "duel_amount": 5, "duel_turns": 2}, {"beam_share": 2.5, "beam_reach": 1.5, "duel_amount": 7.5, "duel_turns": 2}),
    "melontano": ("Melontano", "BODY", "UNNOTICED", "cadono dal cielo sul gruppo più fitto", "al primo attacco del turno il boss lo nota la metà", {"body": "SKY"},
        {"size": 1.5, "damage": 1.3, "duel_amount": 0.5}, {"size": 2.2, "damage": 2, "duel_amount": 0.25}),
    "camamelonte": ("Camamelonte", "BODY", "MATE_MARK", "hanno la forma di quelli dei compagni, a turno", "lascia il segno del compagno che ha agito prima", {"body": "MATE"},
        {"duel_amount": 0}, {"own_too": True, "duel_amount": 1}),
    "macedonia": ("Macedonia", "BODY", "SURPRISE", "ogni volta hanno l'effetto di un frutto a caso", "ogni giro l'effetto di un frutto a caso", {"body": "SURPRISE"},
        {"draws": 1, "duel_count": 1}, {"draws": 2, "duel_count": 2}),
}
# Le pagine del pannello di prova, al massimo nove frutti l'una (i tasti 1-9).
PAGES = [
    ["doppianana", "ventananas", "kumquattro", "ciliegemelle", "fantasmango", "concedro", "mirtilotto"],
    ["cocomerone", "dattilografo", "mangostanco", "pompelmotore", "fragolosa"],
    ["boomerancia", "orbitangerino", "pesca_grossa", "trottoliva", "carambolata", "ananascosto", "avvocado"],
    ["trapera", "melagranata", "lamponembo", "coccolpo", "uvalanga", "semelone", "succhiamora", "dominespola", "tamarapido"],
    ["pomodorosso", "languria", "scivolanana", "fiacco_india", "cacaos", "albiscossa", "limalimone", "melamarcia"],
    ["ribrezzo", "nocciolo_duro", "inchiodurian", "fichiodi", "corazzucca"],
    ["susinferno", "melontano", "camamelonte", "macedonia"],
]

# mostro: i numeri del suo colpo quando vola
SHOTS = {
    "furetto_mascherato": {"radius": 0.4, "speed": 11, "reach": 7, "orbit_radius": 1.8, "copy_gap": 0.8,
        "beam_length": 5, "beam_width": 0.6, "beam_spin": 240},
    "medusa_ciclope": {"radius": 0.8, "speed": 5, "reach": 4, "spreads": True, "orbit_radius": 2.4,
        "beam_length": 4.5, "beam_width": 0.7, "beam_spin": 120, "beam_chases": False},
    "colibri_vortice": {"radius": 0.2, "drawn_radius": 0.2, "speed": 14, "reach": 9, "pierces": False, "flies": True, "orbit_radius": 2.0, "copy_gap": 0.35,
        "beam_length": 7, "beam_width": 0.3, "beam_spin": 240},
    "talpa_geode": {"radius": 0.7, "drawn_radius": 0.7, "speed": 8, "reach": 10, "orbit_radius": 2.2, "copy_gap": 1.4, "at_target": True,
        "wake": 4, "beam_length": 5, "beam_width": 1.0, "beam_spin": 120, "beam_stands": True},
    "lumaca_felce": {"radius": 0.5, "drawn_radius": 0.5, "speed": 5, "reach": 6, "orbit_radius": 1.8, "copy_gap": 0.9, "keeps_trail": True,
        "every": 1.0, "power": 2.5, "wake": 3, "beam_length": 4, "beam_width": 0.6, "beam_spin": 300},
    "lemure": {"radius": 0.25, "drawn_radius": 0.2, "speed": 12, "reach": 9, "pierces": False, "flies": True, "orbit_radius": 2.0, "copy_gap": 0.5,
        "beam_length": 5, "beam_width": 0.3, "beam_spin": 240, "beam_chains": True},
    "tartaruga_cyborg": {"radius": 1.1, "drawn_radius": 1.1, "speed": 7, "reach": 6, "orbit_radius": 2.6, "copy_gap": 1.8,
        "beam_length": 3, "beam_width": 1.8, "beam_spin": 150},
    "tasso_occhi": {"radius": 0.55, "drawn_radius": 0.55, "speed": 12, "reach": 6, "orbit_radius": 1.6, "copy_gap": 0.7, "at_target": True,
        "beam_length": 3.5, "beam_width": 0.7, "beam_spin": 360},
    "falena": {"radius": 0.5, "drawn_radius": 0.6, "speed": 9, "reach": 12, "orbit_radius": 2.2, "copy_gap": 1.2, "at_target": True,
        "one_only": True, "beam_length": 7, "beam_width": 0.5, "beam_spin": 150},
    "scarabeo": {"radius": 0.6, "drawn_radius": 0.8, "speed": 6, "reach": 6, "orbit_radius": 2.0, "copy_gap": 1.2,
        "beam_length": 3, "beam_width": 1.3, "beam_spin": 200},
    "barracuda": {"radius": 0.35, "drawn_radius": 0.35, "speed": 16, "reach": 9, "pierces": False, "flies": True, "orbit_radius": 2.2, "copy_gap": 0.6,
        "beam_length": 9, "beam_width": 0.35, "beam_spin": 90},
    "sfinge": {"radius": 0.45, "drawn_radius": 0.6, "speed": 10, "reach": 8, "orbit_radius": 2.4, "copy_gap": 1.1, "at_target": True,
        "one_only": True, "from_tamer": True, "beam_length": 5, "beam_width": 0.8, "beam_spin": 200},
    "squalo": {"radius": 0.65, "drawn_radius": 0.9, "speed": 7, "reach": 7, "orbit_radius": 2.0, "copy_gap": 1.2, "at_target": True,
        "beam_length": 3.5, "beam_width": 1.2, "beam_spin": 120},
    "lombrico": {"radius": 0.5, "drawn_radius": 0.5, "speed": 13, "reach": 7, "orbit_radius": 1.6, "copy_gap": 0.8, "at_target": True,
        "wake": 3, "beam_length": 4.5, "beam_width": 0.6, "beam_spin": 300, "beam_stands": True},
    "coniglio": {"radius": 0.35, "drawn_radius": 0.35, "speed": 12, "reach": 7.5, "orbit_radius": 2.0, "copy_gap": 0.7, "at_target": True,
        "one_only": True, "from_tamer": True, "beam_length": 4.5, "beam_width": 0.4, "beam_spin": 300},
    "leone": {"radius": 0.55, "drawn_radius": 0.7, "speed": 7, "reach": 12, "orbit_radius": 2.4, "copy_gap": 1.3, "at_target": True,
        "one_only": True, "beam_length": 6, "beam_width": 0.9, "beam_spin": 150},
    "agnello": {"radius": 0.6, "drawn_radius": 0.75, "speed": 9, "reach": 7, "orbit_radius": 2.0, "copy_gap": 1.2, "at_target": True,
        "beam_length": 3.5, "beam_width": 1.0, "beam_spin": 180},
    "scorpione": {"radius": 0.75, "drawn_radius": 0.9, "speed": 6, "reach": 6, "orbit_radius": 2.4, "copy_gap": 1.5, "at_target": True,
        "beam_length": 4.5, "beam_width": 0.9, "beam_spin": 140},
    "pipistrello": {"radius": 0.45, "drawn_radius": 0.6, "speed": 14, "reach": 7, "orbit_radius": 1.8, "copy_gap": 0.8, "at_target": True, "least_size": 0.85,
        "beam_length": 4, "beam_width": 0.5, "beam_spin": 360},
    "axolotl": {"radius": 0.55, "drawn_radius": 0.7, "speed": 8, "reach": 6.5, "orbit_radius": 2.0, "copy_gap": 1.1, "at_target": True,
        "one_only": True, "beam_length": 4, "beam_width": 1.1, "beam_spin": 160},
    # --- Gli altri trentaquattro, giro A
    "cavalluccio": {"radius": 0.35, "drawn_radius": 0.5, "speed": 12, "reach": 10, "orbit_radius": 2.0, "copy_gap": 0.9, "at_target": True,
        "one_only": True, "together": 2, "beam_length": 6.5, "beam_width": 0.6, "beam_spin": 180},
    "cervo": {"radius": 0.3, "drawn_radius": 0.45, "speed": 13, "reach": 9, "pierces": False, "flies": True, "orbit_radius": 2.2, "copy_gap": 0.8,
        "beam_length": 6, "beam_width": 0.6, "beam_spin": 120},
    "scoiattolo": {"radius": 0.35, "drawn_radius": 0.5, "speed": 13, "reach": 7, "pierces": False, "orbit_radius": 1.6, "copy_gap": 0.8, "at_target": True,
        "one_only": True, "jumps_full": True, "beam_length": 4.5, "beam_width": 0.5, "beam_spin": 360, "beam_chains": True},
    "clamidosauro": {"radius": 0.7, "drawn_radius": 0.8, "speed": 8, "reach": 7, "orbit_radius": 2.2, "copy_gap": 1.3,
        "beam_length": 4.5, "beam_width": 0.9, "beam_spin": 150},
    "elefante": {"radius": 0.9, "drawn_radius": 0.9, "speed": 7, "reach": 10.5, "orbit_radius": 2.8, "copy_gap": 2.0, "at_target": True,
        "beam_length": 6, "beam_width": 1.1, "beam_spin": 90},
    "pescepalla": {"radius": 0.7, "drawn_radius": 0.8, "speed": 6, "reach": 6, "power": 1.8, "orbit_radius": 2.2, "copy_gap": 1.4,
        "beam_length": 3.5, "beam_width": 0.9, "beam_spin": 180},
    "upupa": {"radius": 0.5, "drawn_radius": 0.6, "speed": 11, "reach": 8, "orbit_radius": 2.0, "copy_gap": 1.1, "at_target": True,
        "beam_length": 5, "beam_width": 0.8, "beam_spin": 240},
    "formica": {"radius": 0.5, "drawn_radius": 0.6, "speed": 9, "reach": 6, "orbit_radius": 1.8, "copy_gap": 1.0, "at_target": True,
        "one_only": True, "beam_length": 3.5, "beam_width": 0.8, "beam_spin": 220},
    # --- Giro B
    "cuculo": {"radius": 0.6, "drawn_radius": 0.7, "speed": 9, "reach": 6, "orbit_radius": 1.8, "copy_gap": 1.1,
        "beam_length": 3.5, "beam_width": 0.9, "beam_spin": 240},
    "martin": {"radius": 0.4, "drawn_radius": 0.5, "speed": 20, "reach": 11, "orbit_radius": 2.6, "copy_gap": 0.8,
        "beam_length": 8, "beam_width": 0.6, "beam_spin": 70},
    "istrice": {"radius": 0.25, "drawn_radius": 0.4, "speed": 15, "reach": 9, "pierces": False, "flies": True, "orbit_radius": 2.0, "copy_gap": 0.6,
        "beam_length": 6, "beam_width": 0.5, "beam_spin": 150},
    "lucciola": {"radius": 0.5, "drawn_radius": 0.7, "speed": 7, "reach": 8, "orbit_radius": 2.2, "copy_gap": 1.3, "at_target": True,
        "one_only": True, "broad_full": True, "beam_length": 5, "beam_width": 0.6, "beam_spin": 160},
    "ghepardo": {"radius": 0.4, "drawn_radius": 0.5, "speed": 16, "reach": 6, "orbit_radius": 1.6, "copy_gap": 0.8, "at_target": True,
        "one_only": True, "beam_length": 3.5, "beam_width": 0.6, "beam_spin": 400},
    "rana": {"radius": 1.0, "drawn_radius": 1.0, "speed": 4.5, "reach": 7, "power": 2.2, "orbit_radius": 2.8, "copy_gap": 2.0,
        "beam_length": 4.5, "beam_width": 1.3, "beam_spin": 90},
    "gipeto": {"radius": 0.7, "drawn_radius": 0.75, "speed": 11, "reach": 12, "orbit_radius": 2.4, "copy_gap": 1.5, "at_target": True,
        "beam_length": 6, "beam_width": 0.9, "beam_spin": 120},
    "bruco": {"radius": 0.35, "drawn_radius": 0.5, "speed": 10, "reach": 8, "orbit_radius": 1.8, "copy_gap": 0.9, "at_target": True,
        "one_only": True, "beam_length": 6.5, "beam_width": 0.4, "beam_spin": 180},
    # --- Giro C
    "grillo": {"radius": 0.6, "drawn_radius": 0.7, "speed": 11, "reach": 6, "orbit_radius": 1.9, "copy_gap": 1.1, "at_target": True,
        "beam_length": 4, "beam_width": 0.8, "beam_spin": 220},
    "canocchia": {"radius": 0.5, "drawn_radius": 0.65, "speed": 14, "reach": 6, "orbit_radius": 1.6, "copy_gap": 0.9, "at_target": True,
        "one_only": True, "beam_length": 3, "beam_width": 0.8, "beam_spin": 400},
    "casuario": {"radius": 0.7, "drawn_radius": 0.75, "speed": 12, "reach": 9, "orbit_radius": 2.4, "copy_gap": 1.4, "at_target": True,
        "beam_length": 5, "beam_width": 0.9, "beam_spin": 110},
    "diavolo": {"radius": 0.35, "drawn_radius": 0.5, "speed": 13, "reach": 8, "pierces": False, "from_tamer": True, "orbit_radius": 2.2, "copy_gap": 0.8,
        "at_target": True, "one_only": True, "together": 3, "beam_length": 5.5, "beam_width": 0.6, "beam_spin": 140},
    "cactus": {"radius": 0.6, "drawn_radius": 0.7, "speed": 9, "reach": 11, "pierces": False, "orbit_radius": 2.2, "copy_gap": 1.2, "at_target": True,
        "beam_length": 6, "beam_width": 0.8, "beam_spin": 140},
    "calamaro": {"radius": 0.8, "drawn_radius": 0.9, "speed": 14, "reach": 8, "power": 1.6, "orbit_radius": 2.6, "copy_gap": 1.5,
        "beam_length": 5, "beam_width": 1.0, "beam_spin": 120},
    "rana_pescatrice": {"radius": 0.6, "drawn_radius": 0.7, "speed": 9, "reach": 8, "orbit_radius": 2.0, "copy_gap": 1.1, "at_target": True,
        "beam_length": 5, "beam_width": 0.7, "beam_spin": 170},
    "chitone": {"radius": 0.6, "drawn_radius": 0.7, "speed": 9, "reach": 6, "orbit_radius": 1.8, "copy_gap": 1.0,
        "beam_length": 4.2, "beam_width": 0.9, "beam_spin": 200},
    "vespa": {"radius": 0.4, "drawn_radius": 0.55, "speed": 16, "reach": 8, "orbit_radius": 1.9, "copy_gap": 0.9, "at_target": True,
        "one_only": True, "beam_length": 5, "beam_width": 0.6, "beam_spin": 220},
    # --- Giro D
    "planaria": {"radius": 0.6, "drawn_radius": 0.7, "speed": 9, "reach": 6, "orbit_radius": 1.7, "copy_gap": 1.1, "at_target": True,
        "beam_length": 3.4, "beam_width": 0.8, "beam_spin": 220},
    "fregata": {"radius": 0.7, "drawn_radius": 1.05, "speed": 13, "reach": 9, "orbit_radius": 2.5, "copy_gap": 1.4, "at_target": True,
        "beam_length": 5.5, "beam_width": 0.9, "beam_spin": 130},
    "ragno": {"radius": 0.6, "drawn_radius": 0.9, "speed": 10, "reach": 13, "orbit_radius": 2.4, "copy_gap": 1.2, "at_target": True,
        "one_only": True, "beam_length": 7, "beam_width": 0.7, "beam_spin": 120},
    "megattera": {"radius": 1.0, "drawn_radius": 1.25, "speed": 7, "reach": 7, "power": 1.6, "orbit_radius": 2.8, "copy_gap": 2.0,
        "beam_length": 4.6, "beam_width": 1.3, "beam_spin": 90},
    "granchio": {"radius": 0.7, "drawn_radius": 0.75, "speed": 9, "reach": 8, "orbit_radius": 2.2, "copy_gap": 1.4, "at_target": True,
        "beam_length": 5, "beam_width": 0.9, "beam_spin": 150},
    "ratto_canguro": {"radius": 0.45, "drawn_radius": 0.7, "speed": 14, "reach": 7, "orbit_radius": 1.7, "copy_gap": 0.8, "at_target": True,
        "one_only": True, "beam_length": 4, "beam_width": 0.7, "beam_spin": 360},
    "serpente": {"from_tamer": True, "radius": 0.7, "drawn_radius": 0.8, "speed": 9, "reach": 6, "power": 3.0, "orbit_radius": 1.9, "copy_gap": 1.3,
        "beam_length": 3.5, "beam_width": 1.0, "beam_spin": 200},
    "geco": {"radius": 0.5, "drawn_radius": 0.75, "speed": 12, "reach": 6, "orbit_radius": 1.6, "copy_gap": 0.9, "at_target": True,
        "one_only": True, "beam_length": 3, "beam_width": 0.7, "beam_spin": 360},
    "stella_canestro": {"radius": 0.45, "drawn_radius": 0.6, "speed": 10, "reach": 8, "orbit_radius": 2.0, "copy_gap": 1.0, "at_target": True,
        "one_only": True, "beam_length": 5.5, "beam_width": 0.7, "beam_spin": 170},
}
# mostro: disegno del colpo in volo, disegno del raggio (data/vfx/, tools/vfx_fruits.py, vfx_fruits_eight.py, vfx_fruits_four.py e vfx_fruits_giro_*.py)
SHEETS = {
    "furetto_mascherato": ("fruit_blade", "fruit_ray"),
    "medusa_ciclope": ("fruit_ring", "fruit_ray"),
    "colibri_vortice": ("bolt", "fruit_ray"),
    "talpa_geode": ("fruit_spike", "fruit_crest"),
    "lumaca_felce": ("fruit_vine", "fruit_ray_vine"),
    "lemure": ("bolt", "fruit_ray_arc"),
    "tartaruga_cyborg": ("fruit_jaw", "fruit_ray_teeth"),
    "tasso_occhi": ("fruit_crescent", "fruit_ray_shadow"),
    "falena": ("fruit_eye", "fruit_ray_gaze"), "scarabeo": ("fruit_ember", "fruit_ray_embers"),
    "barracuda": ("fruit_torpedo", "fruit_ray_jet"), "sfinge": ("fruit_splinter", "fruit_ray_sand"),
    "squalo": ("fruit_hammer", "fruit_ray_hammers"), "lombrico": ("fruit_glass", "fruit_hedge"),
    "coniglio": ("fruit_thorn", "fruit_ray_thorns"), "leone": ("fruit_curl", "fruit_ray_wind"),
    "agnello": ("fruit_brow", "fruit_ray_curls"), "scorpione": ("fruit_stinger", "fruit_ray_tail"),
    "pipistrello": ("fruit_scythes", "fruit_ray_claws"), "axolotl": ("fruit_maw", "fruit_ray_gulp"),
    "cavalluccio": ("fruit_squirt", "fruit_ray_squirts"), "cervo": ("fruit_moss", "fruit_ray_moss"),
    "scoiattolo": ("fruit_fuzz", "fruit_ray_fuzz"), "clamidosauro": ("fruit_frill", "fruit_ray_frills"),
    "elefante": ("fruit_mud", "fruit_ray_mud"), "pescepalla": ("fruit_urchin", "fruit_ray_urchins"),
    "upupa": ("fruit_hoopoe", "fruit_ray_plumes"), "formica": ("fruit_pincers", "fruit_ray_pincers"),
    "cuculo": ("fruit_gape", "fruit_ray_gapes"), "martin": ("fruit_lance", "fruit_ray_lances"),
    "istrice": ("fruit_quills", "fruit_ray_quills"), "lucciola": ("fruit_lamp", "fruit_ray_lamps"),
    "ghepardo": ("fruit_paw", "fruit_ray_paws"), "rana": ("fruit_lily", "fruit_ray_ripples"),
    "gipeto": ("fruit_bone", "fruit_ray_bones"), "bruco": ("fruit_spool", "fruit_ray_silk"),
    "grillo": ("fruit_header", "fruit_ray_headers"), "canocchia": ("fruit_fist", "fruit_ray_fists"),
    "casuario": ("fruit_kicked", "fruit_ray_stones"), "diavolo": ("fruit_devil_spine", "fruit_ray_spines"),
    "cactus": ("fruit_kid", "fruit_ray_kids"), "calamaro": ("fruit_manta", "fruit_ray_wings"),
    "rana_pescatrice": ("fruit_spark", "fruit_ray_sparks"), "chitone": ("fruit_tongue", "fruit_ray_tongue"),
    "vespa": ("fruit_sting", "fruit_ray_stings"),
    "planaria": ("fruit_worm", "fruit_ray_worms"), "fregata": ("fruit_frigate", "fruit_ray_flock"),
    "ragno": ("fruit_net", "fruit_ray_web"), "megattera": ("fruit_wave", "fruit_ray_breakers"),
    "granchio": ("fruit_pellet", "fruit_ray_castles"), "ratto_canguro": ("fruit_sole", "fruit_ray_soles"),
    "serpente": ("fruit_pearl", "fruit_ray_pearls"), "geco": ("fruit_palm", "fruit_ray_palms"),
    "stella_canestro": ("fruit_arm", "fruit_ray_maws"),
}
NAIL_SHEET = "fruit_nail"
# I disegni che non sono di nessun mostro.
COMMON = {"nail_sheet": NAIL_SHEET, "stem_sheet": "fruit_stem", "blast_sheet": "fruit_blast", "seed_sheet": "fruit_seed",
    "mouth_sheet": "fruit_mouth", "spill_sheet": "fruit_spill",
    "drop_sheet": "fruit_drop", "thud_sheet": "fruit_thud", "column_sheet": "fruit_column"}
# Nell'ordine di DuelMoveData.Reaction.
REACTIONS = ["PUSH", "PULL", "SQUEEZE", "TWIST", "PRESS", "TRIP", "SHOCK"]
MOST_TEXT = 70  # lettere: le frasi stanno in una riga del pannello


def enum(name: str) -> dict:
    text = (ROOT / "scripts/resources/fruit_data.gd").read_text()
    names = re.search(rf"enum {name} \{{(.*?)\}}", text, re.S).group(1)
    return {n.strip(): k for k, n in enumerate(names.split(","))}


def value(v) -> str:
    return str(v).lower() if isinstance(v, bool) else str(v)


def rows(numbers: dict) -> str:
    return "".join(f"{k} = {value(v)}\n" for k, v in numbers.items())


def ints_kept(numbers: dict) -> dict:
    whole = {"copies", "copies_most", "ghosts", "mates", "guards", "pierces", "duel_rolls", "duel_every", "rounds", "pips", "duel_turns", "duel_count", "jumps", "wake", "together", "bolts", "seeds", "spills", "mouths", "draws"}
    return {k: v if k in whole or isinstance(v, bool) else float(v) for k, v in numbers.items()}


def fruit_file(name: str) -> str:
    title, part, duel, horde, fight, more, normal, ripe = FRUITS[name]
    parts, duels, roads, layouts, bodies, holds = map(enum, ("Part", "Duel", "Road", "Layout", "Body", "Hold"))
    text = '[gd_resource type="Resource" script_class="FruitData" format=3]\n\n'
    text += '[ext_resource type="Script" path="res://scripts/resources/fruit_data.gd" id="1"]\n'
    text += '[ext_resource type="Script" path="res://scripts/resources/fruit_numbers.gd" id="2"]\n'
    if "state" in more:
        text += f'[ext_resource type="Resource" path="res://data/types/{more["state"]}.tres" id="3"]\n'
    if "opening" in more:
        text += f'[ext_resource type="Resource" path="res://data/duel_openings/{more["opening"]}.tres" id="4"]\n'
    if "hold" in more:
        text += f'[ext_resource type="Resource" path="res://data/config/fruit_{more["hold"].lower()}.tres" id="5"]\n'
    if "tint" in more:
        text += f'[ext_resource type="Resource" path="res://data/{more["tint"]}.tres" id="5"]\n'
    for called, numbers in (("normal", normal), ("ripe", ripe)):
        text += f'\n[sub_resource type="Resource" id="{called}"]\nscript = ExtResource("2")\n{rows(ints_kept(numbers))}'
    text += f'\n[resource]\nscript = ExtResource("1")\ndisplay_name = "{title}"\nhorde_text = "{horde}"\nduel_text = "{fight}"\n'
    page = next(k for k, names in enumerate(PAGES) if name in names)
    text += f'part = {parts[part]}\npage = {page}\nnormal = SubResource("normal")\nripe = SubResource("ripe")\n'
    if "road" in more:
        text += f'road = {roads[more["road"]]}\n'
    if "state" in more:
        text += 'state = ExtResource("3")\n'
    if "hold" in more:
        text += f'hold = {holds[more["hold"]]}\ntint = ExtResource("5")\n'
    if "tint" in more:
        text += 'tint = ExtResource("5")\n'
    if "layout" in more:
        text += f'layout = {layouts[more["layout"]]}\n'
    if "body" in more:
        text += f'body = {bodies[more["body"]]}\n'
    if "opening" in more:
        text += 'duel_opening = ExtResource("4")\n'
    if (ROOT / f"art/attack_fruits/{name}.glb").exists():
        text += f'look = &"{name}"\n'
    return text + f"duel = {duels[duel]}\n"


def jumps_of(name: str) -> dict:
    """I salti di chi li ha già nei suoi dati (il lemure): non si riscrivono qui."""
    text = (ROOT / f"data/monsters/{name}.tres").read_text()
    bounces = re.search(r"^base_attack_bounces = (\d+)", text, re.M)
    if not bounces or int(bounces.group(1)) == 0:
        return {}
    return {"jumps": int(bounces.group(1)), "jump_range": float(re.search(r"^base_attack_range = ([\d.]+)", text, re.M).group(1))}


def shot_file(name: str) -> str:
    text = '[gd_resource type="Resource" script_class="BaseShotData" format=3]\n\n'
    text += '[ext_resource type="Script" path="res://scripts/resources/base_shot_data.gd" id="1"]\n'
    for k, sheet in enumerate(SHEETS[name], 2):
        text += f'[ext_resource type="Resource" path="res://data/vfx/{sheet}.tres" id="{k}"]\n'
    # Nel duello: il colpo addosso al boss, il raggio, e come lui li incassa (tools/vfx_duel_base.py).
    (hit, drawn, reaction), (beam, _drawn) = BASE_HITS[name]
    text += f'[ext_resource type="Resource" path="res://data/vfx/{hit}.tres" id="4"]\n'
    text += f'[ext_resource type="Resource" path="res://data/vfx/{beam}.tres" id="5"]\n'
    text += '\n[resource]\nscript = ExtResource("1")\nsheet = ExtResource("2")\nbeam_sheet = ExtResource("3")\n'
    text += rows(ints_kept(SHOTS[name] | jumps_of(name)))
    text += 'duel_sheet = ExtResource("4")\nduel_beam = ExtResource("5")\n'
    text += f"duel_reaction = {REACTIONS.index(reaction)}\n"
    if drawn.ROOTED:
        text += "duel_rooted = true\n"
    if drawn.BEATS:
        text += f"duel_beats = PackedFloat32Array({', '.join(map(str, drawn.BEATS))})\n"
    return text + f"duel_beam_beats = PackedFloat32Array({', '.join(map(str, BaseBeam.BEATS))})\n"


def config_file() -> str:
    text = '[gd_resource type="Resource" script_class="FruitConfig" format=3]\n\n'
    text += '[ext_resource type="Script" path="res://scripts/resources/fruit_config.gd" id="1"]\n'
    text += '[ext_resource type="Script" path="res://scripts/resources/fruit_data.gd" id="2"]\n'
    text += '[ext_resource type="Resource" path="res://data/config/vfx_ramps.tres" id="3"]\n'
    text += '[ext_resource type="Script" path="res://scripts/resources/vfx_sheet.gd" id="4"]\n'
    sheets = sorted({sheet for pair in SHEETS.values() for sheet in pair} | set(COMMON.values()))
    for sheet in sheets:
        text += f'[ext_resource type="Resource" path="res://data/vfx/{sheet}.tres" id="{sheet}"]\n'
    for name in FRUITS:
        text += f'[ext_resource type="Resource" path="res://data/fruits/{name}.tres" id="{name}"]\n'
    listed = ", ".join(f'ExtResource("{name}")' for name in FRUITS)
    text += f'\n[resource]\nscript = ExtResource("1")\nfruits = Array[ExtResource("2")]([{listed}])\nramps = ExtResource("3")\n'
    for field, sheet in COMMON.items():
        text += f'{field} = ExtResource("{sheet}")\n'
    return text + 'sheets = Array[ExtResource("4")]([' + ", ".join(f'ExtResource("{sheet}")' for sheet in sheets) + "])\n"


def monster_with(text: str, name: str) -> str:
    """Il file del mostro con la sua scheda del colpo (toglie quella di prima)."""
    text = re.sub(r'\[ext_resource [^\n]*path="res://data/base_shots/[^\n]*\n', "", text)
    text = re.sub(r"\nbase_shot = [^\n]*", "", text)
    last = text.rindex("[ext_resource ")
    end = text.index("\n", last) + 1
    link = f'[ext_resource type="Resource" path="res://data/base_shots/{name}.tres" id="base_shot"]\n'
    return (text[:end] + link + text[end:]).rstrip("\n") + '\nbase_shot = ExtResource("base_shot")\n'


def main() -> None:
    long = [n for n, f in FRUITS.items() if max(len(f[3]), len(f[4])) > MOST_TEXT]
    if long:
        raise SystemExit("frasi troppo lunghe: " + ", ".join(long))
    if sorted(n for page in PAGES for n in page) != sorted(FRUITS) or [n for page in PAGES for n in page] != list(FRUITS) or max(map(len, PAGES)) > 9:
        raise SystemExit("le pagine del pannello non tornano con l'elenco dei frutti")
    files = {FRUITS_DIR / f"{n}.tres": fruit_file(n) for n in FRUITS}
    files |= {SHOTS_DIR / f"{n}.tres": shot_file(n) for n in SHOTS}
    files[CONFIG] = config_file()
    for name in SHOTS:
        path = ROOT / f"data/monsters/{name}.tres"
        files[path] = monster_with(path.read_text(), name)
    late = [p for p, text in files.items() if not p.exists() or p.read_text() != text]
    if "--check" in sys.argv:
        print(f"{len(late)} file da cambiare")
        raise SystemExit("da riscrivere: " + ", ".join(p.name for p in late) if late else 0)
    for path in late:
        path.parent.mkdir(exist_ok=True)
        path.write_text(files[path])
    print(f"{len(FRUITS)} frutti, {len(late)} file scritti")


# line_data.py lo importa per monster_with: importandolo non deve scrivere niente.
if __name__ == "__main__":
    main()
