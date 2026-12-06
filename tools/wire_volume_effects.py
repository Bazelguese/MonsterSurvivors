"""Collega il sistema degli effetti a volume (VolumeEffects) alle scene.

Ogni scena che ha AttackEffects deve avere anche VolumeEffects, altrimenti
gli effetti rifatti a volume (scoppio, fiamme, spuntoni, ...) li' non si
vedono. Questo script aggiunge il nodo e i collegamenti che mancano a
scenes/main.tscn e a tutte le scene di scenes/tests/. Si puo' rilanciare
quante volte si vuole: non aggiunge due volte la stessa riga.

    python3 tools/wire_volume_effects.py
"""

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RESOURCE = '[ext_resource type="PackedScene" path="res://scenes/volume_effects.tscn" id="vol_fx"]\n'
NODE = '\n[node name="VolumeEffects" parent="." instance=ExtResource("vol_fx")]\n'
# (segnale, da chi, a chi, metodo): si aggiunge solo se nella scena ci sono tutti e due i nodi.
LINKS = [
    ("volume_requested", "AttackEffects", "VolumeEffects", "play"),
    ("volume_strength_changed", "AttackEffects", "VolumeEffects", "on_strength_changed"),
    ("sim_speed_changed", "TimeSystem", "VolumeEffects", "on_sim_speed_changed"),
    ("tilt_changed", "CameraRig", "VolumeEffects", "on_camera_tilt_changed"),
    ("position_changed", "Tamer", "VolumeEffects", "on_tamer_position_changed"),
    ("lights_changed", "VolumeEffects", "Horde", "on_effect_lights_changed"),
    ("lights_changed", "VolumeEffects", "Squad", "on_effect_lights_changed"),
]
# L'anteprima della mira (nodo AimGhost) ha un suo sistema a volume, GhostVolumes:
# mostra gli stessi disegni della partita, a mezza forza e col tempo vero (non
# rallenta col Focus), e non fa luce sulle figure.
GHOST_NODE = '\n[node name="GhostVolumes" parent="." instance=ExtResource("vol_fx")]\n'
GHOST_LINKS = [
    ("volume_requested", "AimGhost", "GhostVolumes", "play"),
    ("volume_strength_changed", "AimGhost", "GhostVolumes", "on_strength_changed"),
    ("volumes_cleared", "AimGhost", "GhostVolumes", "clear"),
    ("volumes_advanced", "AimGhost", "GhostVolumes", "advance"),
    ("finished", "GhostVolumes", "AimGhost", "on_volumes_finished"),
    ("tilt_changed", "CameraRig", "GhostVolumes", "on_camera_tilt_changed"),
    ("turn_changed", "CameraRig", "GhostVolumes", "on_camera_turn_changed"),
    ("position_changed", "Tamer", "GhostVolumes", "on_tamer_position_changed"),
]


def wire(path):
    text = path.read_text()
    if '[node name="AttackEffects"' not in text:
        return False
    before = text
    if '[node name="VolumeEffects"' not in text:
        first = text.index("[ext_resource")
        text = text[:first] + RESOURCE + text[first:]
        block = re.search(r'\[node name="AttackEffects"[^\n]*\n(?:[^\[\n][^\n]*\n)*', text)
        text = text[:block.end()] + NODE + text[block.end():]
    if '[node name="AimGhost"' in text and '[node name="GhostVolumes"' not in text:
        block = re.search(r'\[node name="AimGhost"[^\n]*\n(?:[^\[\n][^\n]*\n)*', text)
        text = text[:block.end()] + GHOST_NODE + text[block.end():]
    for signal, source, target, method in LINKS + GHOST_LINKS:
        line = f'[connection signal="{signal}" from="{source}" to="{target}" method="{method}"]\n'
        if f'[node name="{source}"' in text and f'[node name="{target}"' in text and line not in text:
            text = text.rstrip("\n") + "\n" + line
    if text != before:
        path.write_text(text)
    return text != before


def main():
    scenes = [ROOT / "scenes" / "main.tscn"] + sorted((ROOT / "scenes" / "tests").glob("*.tscn"))
    changed = [path.name for path in scenes if wire(path)]
    print("Scene sistemate:", ", ".join(changed) if changed else "nessuna, erano gia' a posto")


if __name__ == "__main__":
    main()
