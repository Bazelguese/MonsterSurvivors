"""Il forno degli habitat, uno per elemento (chiesti da Davide il 2026-12-28: "deve anche sembrare che ci vivano").
python3 -B tools/habitat_model.py [--only earth] [--out <cartella>]   poi si importa
Scrive art/habitats/<elemento>.glb (le forme, una ricetta per elemento: habitat_<elemento>.py) e
data/habitats/<elemento>.tres (terreno, luci e giornata: habitat_days.py). Con --out solo i modelli, altrove.
Vuole: pip install numba scikit-image fast-simplification scipy numpy"""
import argparse, importlib, os, time
import habitat_core as core, habitat_days as days

ALL = ("fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption")
HOME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "habitats")

if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("--only", default=",".join(ALL)); a.add_argument("--out", default=HOME); o = a.parse_args(); os.makedirs(o.out, exist_ok=True)
    for name in o.only.split(","):
        t = time.time(); _, parts, spots = importlib.import_module("habitat_" + name).make(); n = core.save(os.path.join(o.out, name + ".glb"), parts)
        if o.out == HOME: days.write(name, spots)
        print(f"{name}: {n} triangoli in {time.time() - t:.0f} s", {k: len(p[0]) for k, p in parts.items()})
