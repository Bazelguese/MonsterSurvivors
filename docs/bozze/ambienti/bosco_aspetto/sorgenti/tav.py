from PIL import Image, ImageDraw, ImageFont
import sys
F = "/home/user/MonsterSurvivors/assets"
import glob
font = [f for f in glob.glob("/home/user/MonsterSurvivors/**/*.ttf", recursive=True) if "renze" in f]
f1 = ImageFont.truetype(font[0], 62) if font else ImageFont.load_default(62)
def shot(p, w): 
    im = Image.open(p).convert("RGB"); return im.resize((w, w * 9 // 16), Image.LANCZOS)
def tav(k, name, out):
    o = Image.new("RGB", (1920, 1620), "#0b0b10")
    o.paste(shot(f"out/{k}/b_20.png", 1920), (0, 0))
    o.paste(shot(f"out/{k}/a_45.png", 960), (0, 1080)); o.paste(shot(f"out/{k}_h/a_45.png" if k else f"out/{k}/a_20.png", 960), (960, 1080))
    d = ImageDraw.Draw(o); d.text((960, 1010), name, font=f1, fill="white", anchor="mm", stroke_width=5, stroke_fill="#0b0b10")
    o.save(out, quality=88)
D = sys.argv[1]
for k, n in enumerate(["Com'è adesso", "A. Antico", "B. Luci nella notte", "C. Autunno"]): tav(k, n, f"{D}/{k}_{['oggi','antico','luci','autunno'][k]}.jpg")
