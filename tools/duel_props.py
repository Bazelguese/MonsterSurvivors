"""I disegni della radura del duello col boss (docs/PIANO_REGIA_DUELLO.md):
pini, alberi secchi, pietre incise e ciuffi d'erba, in art/duel/.
Si rilancia con: python3 tools/duel_props.py [--preview <file.png>]
Stesso risultato ogni volta (semi fissi). I disegni non si ritoccano a mano.
Le sagome del domatore (tamer_idle, tamer_order) invece non nascono qui."""
import argparse
import os
import random

import numpy as np
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "duel")


def pine(seed,w=96,h=160):
    r=random.Random(seed)
    im=Image.new('RGBA',(w,h))
    d=ImageDraw.Draw(im)
    cx=w//2
    d.rectangle([cx-3,h-26,cx+3,h],fill=(18,12,30,255))
    y=8
    lay=9
    for i in range(lay):
        hw=6+i*(w*0.42/lay)+r.uniform(-2,2)
        top=8+i*(h-40)/lay
        bot=top+(h-40)/lay*1.75
        pts=[(cx,top)]
        n=5
        for k in range(n+1):
            x=cx+hw-2*hw*k/n
            pts.append((x,bot+r.uniform(-3,4)))
            if k<n:
                pts.append((x-hw/n,bot-6+r.uniform(-2,2)))
        d.polygon(pts,fill=(20,16,38,255))
        d.line([(cx+1,top),(cx+hw,bot)],fill=(62,48,104,255),width=1)
        for k in range(4):
            x=cx+r.uniform(0,hw*0.8)
            d.line([(x,bot-8),(x+3,bot-3)],fill=(44,34,78,255))
    return im


def dead(seed,w=112,h=160):
    r=random.Random(seed)
    im=Image.new('RGBA',(w,h))
    d=ImageDraw.Draw(im)
    def br(x,y,a,l,t):
        if l<5:
            return
        x2=x+np.cos(a)*l
        y2=y-np.sin(a)*l
        d.line([(x,y),(x2,y2)],fill=(17,11,28,255),width=max(1,int(t)))
        if t>2:
            d.line([(x+t/2,y),(x2+t/2,y2)],fill=(70,48,108,255),width=1)
        for k in (-1,1):
            br(x2,y2,a+k*r.uniform(.25,.75),l*r.uniform(.6,.8),t*.65)
    br(w/2,h,1.57,38,9)
    return im


def tuft(seed,w=32,h=24):
    r=random.Random(seed)
    im=Image.new('RGBA',(w,h))
    d=ImageDraw.Draw(im)
    for k in range(13):
        x=w/2+r.uniform(-8,8)
        l=r.uniform(7,21)
        b=r.uniform(-7,7)
        c=r.choice([(38,40,78),(52,54,104),(30,30,60),(74,76,138)])
        d.line([(x,h),(x+b*.4,h-l*.6),(x+b,h-l)],fill=c+(255,),width=r.choice([1,1,2]))
    return im


def stone(seed,w=64,h=112,cap=False):
    r=random.Random(seed)
    im=Image.new('RGBA',(w,h))
    d=ImageDraw.Draw(im)
    pts=[(10,h),(8+r.uniform(-2,3),h*.55),(14+r.uniform(-3,3),h*.2),(26,6+r.uniform(0,8)),(42,10+r.uniform(-4,8)),(52,h*.28),(56,h*.6),(55,h)]
    d.polygon(pts,fill=(46,42,76,255))
    d.polygon([pts[0],pts[1],pts[2],pts[3],(26,h*.4),(22,h)],fill=(32,28,56,255))
    d.line(pts[4:],fill=(128,112,184,255),width=2)
    for k in range(40):
        x=r.uniform(14,50)
        y=r.uniform(16,h)
        d.line([(x,y),(x+r.uniform(-4,4),y+r.uniform(1,5))],fill=r.choice([(36,32,62,255),(60,54,96,255)]))
    # segno inciso
    for a in range(0,360,45):
        x=36+9*np.cos(np.radians(a))
        y=h*.42+9*np.sin(np.radians(a))
        d.line([(36,h*.42),(x,y)],fill=(196,110,255,255))
    mask=Image.new('L',(w,h))
    ImageDraw.Draw(mask).polygon(pts,fill=255)
    im.putalpha(mask)
    return im


def mound(seed,w=48,h=48):
    r=random.Random(seed)
    im=Image.new('RGBA',(w,h))
    d=ImageDraw.Draw(im)
    top=[(x,h-2-15*np.sin(np.pi*(x-3)/(w-6))**0.7-r.uniform(0,2.5)) for x in range(4,w-3,3)]
    d.polygon([(2,h)]+top+[(w-2,h)],fill=(96,70,72,255))
    d.polygon([(2,h)]+[(x-1,y+5) for x,y in top[:9]]+[(w*.45,h)],fill=(62,44,58,255))
    d.line(top[len(top)//2:],fill=(168,132,120,255),width=2)
    for k in range(26):
        x=r.uniform(8,w-8)
        y=r.uniform(h-12,h-1)
        s=r.choice([1,2,2,3])
        d.rectangle([x,y,x+s,y+s*.7],fill=r.choice([(48,34,48,255),(130,98,94,255),(150,118,106,255)]))
    for k in range(5):
        x=r.choice([r.uniform(0,7),r.uniform(w-9,w-3)])
        d.rectangle([x,h-3,x+2,h-1],fill=(110,82,82,255))
    return im


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview", default="")
    preview = parser.parse_args().preview
    images = {}
    for i in range(3):
        images[f"pine{i}"] = pine(i)
        images[f"tuft{i}"] = tuft(i)
        images[f"stone{i}"] = stone(i + 4)
    for i in range(2):
        images[f"dead{i}"] = dead(i + 3)
    images["mound"] = mound(3)
    os.makedirs(OUT, exist_ok=True)
    for name, image in images.items():
        image.save(os.path.join(OUT, name + ".png"))
    if preview:
        sheet = Image.new("RGBA", (sum(i.width + 6 for i in images.values()), 170), (60, 60, 90, 255))
        x = 4
        for image in images.values():
            sheet.paste(image, (x, 166 - image.height), image)
            x += image.width + 6
        sheet.save(preview)


if __name__ == "__main__":
    main()
