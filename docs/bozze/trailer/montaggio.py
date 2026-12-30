"""Monta il trailer: elenco dei tagli in battute (140 bpm, o BPM dell'elenco), scritte, bande nere, suoni delle riprese sotto la musica.
Uso: python3 montaggio.py <cartella riprese .avi> <musica.wav> <uscita.mp4> [--foto cartella --ogni N] [--da battuta --a battuta]
Le riprese sono a 60 fotogrammi al secondo, 1920x1080, registrate con trailer.gd e wilds.gd (vedi LEGGIMI.md)."""
import argparse
import importlib
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

FPS = 60
BPM = 140.0
W, H = 1920, 1080
RATE = 48000
HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(os.environ.get("GIOCO", os.path.join(HERE, "../../..")), "art/fonts")
MATTE = 138  # 2,39 : 1

# Quale elenco di tagli: TAGLI=tagli2 per il trailer introduttivo.
_list = importlib.import_module(os.environ.get("TAGLI", "tagli"))
BAR = 60.0 / getattr(_list, "BPM", BPM) * 4
CUTS, TEXTS, MATTES, FLASHES, SFX = _list.CUTS, _list.TEXTS, _list.MATTES, _list.FLASHES, _list.SFX


def fr(bar):
    return int(round(bar * BAR * FPS))


def smooth(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3 - 2 * x)


class Clip:
    """Legge i fotogrammi in avanti; se serve tornare indietro riapre il file."""

    def __init__(self, path):
        self.path, self.p, self.at, self.keep = path, None, -1, {}

    def open(self, n):
        self.close()
        self.p = subprocess.Popen(["ffmpeg", "-v", "error", "-ss", "%.5f" % ((n + 0.25) / FPS), "-i", self.path, "-f", "rawvideo", "-pix_fmt", "rgb24",
                                   "-s", "%dx%d" % (W, H), "-"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=W * H * 3 * 2)
        self.at, self.keep = n - 1, {}

    def get(self, n):
        n = max(int(n), 0)
        if n in self.keep:
            return self.keep[n]
        if self.p is None or n <= self.at or n > self.at + 90:
            self.open(n)
        while self.at < n:
            raw = self.p.stdout.read(W * H * 3)
            if len(raw) < W * H * 3:
                last = self.keep.get(max(self.keep)) if self.keep else np.zeros((H, W, 3), np.uint8)
                self.keep[n] = last
                return last
            self.at += 1
            if self.at >= n - 1:
                self.keep[self.at] = np.frombuffer(raw, np.uint8).reshape(H, W, 3)
        for k in [k for k in self.keep if k < n - 2]:
            del self.keep[k]
        return self.keep[n]

    def close(self):
        if self.p is not None:
            self.p.stdout.close()
            self.p.kill()
            self.p.wait()
            self.p = None


def source_at(cut, k, length):
    """Da che fotogramma della ripresa viene il fotogramma k di un taglio (punti [quota di taglio in battute, fotogramma])."""
    keys = cut["at"]
    b = cut["from"] + k / (BAR * FPS)
    if len(keys) == 1:
        return keys[0][1] + (k - (keys[0][0] - cut["from"]) * BAR * FPS) * cut.get("speed", 1.0)
    return float(np.interp(b, [p[0] for p in keys], [p[1] for p in keys]))


def picture(clips, cut, k):
    length = fr(cut["to"]) - fr(cut["from"])
    if cut["clip"] is None:
        return np.zeros((H, W, 3), np.uint8)
    s = source_at(cut, k, length)
    clip = clips[cut["clip"]]
    lo = int(np.floor(s + 1e-3))
    part = s - lo
    img = clip.get(lo)
    if part > 0.08 and cut.get("blend", True):
        img = (img * (1 - part) + clip.get(lo + 1) * part).astype(np.uint8)
    if cut.get("flip"):
        img = img[:, ::-1]
    t = k / max(length - 1, 1)
    z0, z1 = cut.get("zoom", (1.0, 1.0))
    z = z0 + (z1 - z0) * (smooth(t) if cut.get("soft") else t)
    cx, cy = cut.get("center", (0.5, 0.5))
    kick = cut.get("kick")  # colpo di zoom che si spegne: (battuta, forza)
    dx = dy = 0.0
    for one in (kick or []):
        d = k - (one[0] - cut["from"]) * BAR * FPS
        if d >= -0.5:
            z += one[1] * np.exp(-max(d, 0) / 7.0)
            dx += 26 * one[1] / 0.08 * np.exp(-d / 5.0) * np.sin(d * 2.1)
            dy += 18 * one[1] / 0.08 * np.exp(-d / 5.0) * np.cos(d * 2.7)
    if z > 1.0005:
        w, h = W / z, H / z
        x = np.clip((W - w) * cx + dx, 0, W - w)
        y = np.clip((H - h) * cy + dy, 0, H - h)
        img = np.asarray(Image.fromarray(img).resize((W, H), Image.BILINEAR, (x, y, x + w, y + h)))
    d0, d1 = cut.get("light", (1.0, 1.0))
    light = d0 + (d1 - d0) * t
    fi, fo = cut.get("fade", (0, 0))
    if fi and k < fi:
        light *= smooth(k / fi)
    if fo and k > length - fo:
        light *= smooth((length - k) / fo)
    if abs(light - 1.0) > 0.005:
        img = np.clip(img * light, 0, 255).astype(np.uint8)
    return img


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), size)


def text_layer(text):
    """Una scritta: colore osso, ombra larga e scura dietro perche' si legga su tutto."""
    f = font(text.get("font", "grenze_gotisch/" + GOTHIC), text["size"])
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    gap = text.get("gap", 0)
    widths = [f.getlength(c) + gap for c in text["say"]]
    x = text["left"] if "left" in text else (W - sum(widths) + gap) / 2 + text.get("dx", 0)
    y = text["y"]
    shade = Image.new("L", (W, H), 0)
    sd = ImageDraw.Draw(shade)
    for c, w in zip(text["say"], widths):
        sd.text((x, y), c, font=f, fill=255, anchor="ls")
        draw.text((x, y), c, font=f, fill=text.get("color", (240, 230, 210)) + (255,), anchor="ls")
        x += w
    if text.get("line"):  # la striscia di sciarpa sotto al nome, come nel titolo del gioco
        left = x - sum(widths)
        top = [(left + sum(widths) * 0.84 * k / 12, y + 40 + (-4, 2, -1, 3, 0, -3, 1, 2, -2, 1, 0, 2, 7)[k]) for k in range(13)]
        low = [(px, py + (15 if k < 12 else 2)) for k, (px, py) in enumerate(top)]
        draw.polygon(top + low[::-1], fill=(224, 150, 40, 255))
    shade = shade.filter(ImageFilter.GaussianBlur(22))
    a = np.clip(np.asarray(shade).astype(float) * 1.7, 0, 215).astype(np.uint8)
    back = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    back.putalpha(Image.fromarray(a))
    return np.asarray(Image.alpha_composite(back, layer)).astype(np.float32)


GOTHIC = next(n for n in sorted(os.listdir(os.path.join(FONTS, "grenze_gotisch"))) if n.endswith((".ttf", ".woff2")))


def put_text(img, text, layer, bar):
    a = smooth((bar - text["from"]) / text.get("in", 0.35)) * smooth((text["to"] - bar) / text.get("out", 0.3))
    if a <= 0:
        return img
    t = (bar - text["from"]) / (text["to"] - text["from"])
    z = 1.0 + text.get("grow", 0.035) * t
    lay = layer
    if z > 1.0 and text["size"] >= 60:
        w, h = W / z, H / z
        x, y = (W - w) / 2 if "left" not in text else 0, (H - h) * (text["y"] / H)
        lay = np.asarray(Image.fromarray(layer.astype(np.uint8)).resize((W, H), Image.BILINEAR, (x, y, x + w, y + h))).astype(np.float32)
    k = lay[..., 3:4] / 255.0 * a
    return (img * (1 - k) + lay[..., :3] * k).astype(np.uint8)


def matte(bar):
    return int(round(float(np.interp(bar, [m[0] for m in MATTES], [m[1] for m in MATTES])) * MATTE))


def frame(clips, layers, n):
    bar = n / (BAR * FPS)
    img = None
    for cut in CUTS:
        if fr(cut["from"]) <= n < fr(cut["to"]):
            for name, clip in clips.items():  # una ripresa aperta alla volta: tutte insieme non stanno in memoria
                if name != cut["clip"]:
                    clip.close()
            img = picture(clips, cut, n - fr(cut["from"]))
    if img is None:
        img = np.zeros((H, W, 3), np.uint8)
    img = np.array(img)
    for f in FLASHES:  # (battuta, forza, colore)
        d = n - fr(f[0])
        if 0 <= d < 9:
            a = f[1] * (1 - d / 9.0) ** 2
            img = (img * (1 - a) + np.array(f[2]) * a).astype(np.uint8)
    m = matte(bar)
    if m > 0:
        img[:m] = 0
        img[H - m:] = 0
    for i, text in enumerate(TEXTS):
        if text["from"] <= bar <= text["to"]:
            if i not in layers:  # si disegna quando serve e si butta quando e' passata: tutte insieme non stanno in memoria
                layers[i] = text_layer(text)
            img = put_text(img, text, layers[i], bar)
        else:
            layers.pop(i, None)
    return img


def read_audio(path, start=0.0, length=None):
    cmd = ["ffmpeg", "-v", "error", "-ss", "%.4f" % max(start, 0)] + (["-t", "%.4f" % length] if length else []) + \
        ["-i", path, "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"]
    return np.frombuffer(subprocess.run(cmd, stdout=subprocess.PIPE, check=True).stdout, np.float32).reshape(-1, 2).copy()


def sound(folder, music, total):
    """La musica, e sotto i suoni veri del gioco presi dalle riprese (taglio per taglio) o dai suoi file."""
    out = np.zeros((int(total / FPS * RATE) + RATE, 2), np.float32)
    m = read_audio(music)
    n = min(len(m), len(out))
    out[:n] += m[:n]
    under = np.zeros_like(out)
    for cut in CUTS:
        g = cut.get("sound", 0.0)
        if not g or cut["clip"] is None:
            continue
        length = (fr(cut["to"]) - fr(cut["from"])) / FPS
        keys = cut.get("hear") or [[cut["from"], source_at(cut, 0, 1)]]
        for i, (b, s) in enumerate(keys):
            end = keys[i + 1][0] if i + 1 < len(keys) else cut["to"]
            ln = (end - b) * BAR + 0.12
            a = read_audio(os.path.join(folder, cut["clip"] + ".avi"), s / FPS, ln)
            # Le riprese escono pianissimo (il volume generale del gioco e' basso): ognuna si porta allo stesso livello, `sound` lo regola.
            loud = np.sqrt(np.mean(a ** 2)) + 1e-6
            a *= 10 ** (-17 / 20) / max(loud, 10 ** (-50 / 20))
            a = np.tanh(a)
            f = int(0.012 * RATE)
            a[:f] *= np.linspace(0, 1, f)[:, None]
            f = min(int(0.12 * RATE), len(a))
            a[-f:] *= np.linspace(1, 0, f)[:, None]
            at = int(b * BAR * RATE)
            under[at:at + len(a)] += a[:len(under) - at] * g
    for b, name, g in SFX:
        a = read_audio(os.path.join(FONTS, "../../audio/sfx", name))
        at = int(b * BAR * RATE)
        under[at:at + len(a)] += a[:len(under) - at] * g
    print("musica %.3f, suoni %.3f (rms)" % (np.sqrt(np.mean(out ** 2)), np.sqrt(np.mean(under ** 2))))
    out += under
    out = np.tanh(out * 0.95)
    f = int(1.2 * RATE)
    end = int(total / FPS * RATE)
    out = out[:end]
    out[-f:] *= np.linspace(1, 0, f)[:, None]
    return out


LOUD = -15.0  # LUFS di tutto il trailer


def loudness(raw):
    """Quanto e' forte il tutto. Poi si alza o si abbassa in blocco: loudnorm da solo tirerebbe su anche i momenti piano."""
    log = subprocess.run(["ffmpeg", "-hide_banner", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", raw, "-af", "ebur128", "-f", "null", "-"],
                         stderr=subprocess.PIPE, check=True).stderr.decode()
    return float(log.split("Integrated loudness:")[1].split("I:")[1].split("LUFS")[0])


def part(args, lo, hi, path):
    clips = {c["clip"]: Clip(os.path.join(args.riprese, c["clip"] + ".avi")) for c in CUTS if c["clip"]}
    layers = {}
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (W, H), "-r", str(FPS), "-i", "-",
                          "-c:v", "libx264", "-preset", "fast", "-crf", "18", "-pix_fmt", "yuv420p", path], stdin=subprocess.PIPE)
    for n in range(lo, hi):
        p.stdin.write(frame(clips, layers, n).tobytes())
    p.stdin.close()
    p.wait()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("riprese")
    ap.add_argument("musica")
    ap.add_argument("uscita")
    ap.add_argument("--foto")
    ap.add_argument("--ogni", type=int, default=20)
    ap.add_argument("--da", type=float, default=0.0)
    ap.add_argument("--a", type=float, default=max(c["to"] for c in CUTS))
    ap.add_argument("--pezzo", nargs=3)
    ap.add_argument("--solo-audio", action="store_true")
    args = ap.parse_args()
    if args.pezzo:
        part(args, int(args.pezzo[0]), int(args.pezzo[1]), args.pezzo[2])
        return
    if args.foto:
        os.makedirs(args.foto, exist_ok=True)
        clips = {c["clip"]: Clip(os.path.join(args.riprese, c["clip"] + ".avi")) for c in CUTS if c["clip"]}
        layers = {}
        for n in range(fr(args.da), fr(args.a), args.ogni):
            Image.fromarray(frame(clips, layers, n)).resize((640, 360)).save("%s/%05d.jpg" % (args.foto, n), quality=85)
        return
    total = fr(args.a)
    base = args.uscita[:-4]
    if not args.solo_audio:
        cpus = os.cpu_count() or 2
        edges = [round(total * k / cpus) for k in range(cpus + 1)]
        runs = [subprocess.Popen([sys.executable, __file__, args.riprese, args.musica, args.uscita, "--pezzo", str(edges[k]), str(edges[k + 1]),
                                  "%s_%d.mp4" % (base, k)]) for k in range(cpus)]
        assert not any([r.wait() for r in runs])
        with open(base + "_elenco.txt", "w") as f:
            f.writelines("file '%s_%d.mp4'\n" % (os.path.abspath(base), k) for k in range(cpus))
    a = sound(args.riprese, args.musica, total)
    raw = base + "_audio.f32"
    a.astype("<f4").tofile(raw)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", base + "_elenco.txt", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", raw,
                    "-af", "volume=%.2fdB,alimiter=limit=0.84:level=false" % (LOUD - loudness(raw)), "-ar", str(RATE), "-c:v", "copy", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", args.uscita], check=True)


if __name__ == "__main__":
    main()
