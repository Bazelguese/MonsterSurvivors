"""Il forno degli habitat, uno per elemento (chiesti da Davide il 2026-12-28: "deve anche sembrare che ci vivano").
python3 tools/habitat_model.py [--only earth] [--out <cartella>]   poi si importa
Scrive art/habitats/<elemento>.glb e <elemento>.json (la strada di chi ci abita e i posti dove si ferma)."""
import argparse, importlib, json, os, time
import habitat_core as core

ALL = ("fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption")

if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("--only", default=",".join(ALL)); a.add_argument("--out", default=os.path.join(os.path.dirname(__file__), "..", "art", "habitats")); o = a.parse_args(); os.makedirs(o.out, exist_ok=True)
    for name in o.only.split(","):
        t = time.time(); _, parts, spots = importlib.import_module("habitat_" + name).make(); n = core.save(os.path.join(o.out, name + ".glb"), parts)
        with open(os.path.join(o.out, name + ".json"), "w") as f: json.dump(spots, f)
        print(f"{name}: {n} triangoli in {time.time() - t:.0f} s", {k: len(p[0]) for k, p in parts.items()})
