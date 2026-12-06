#!/usr/bin/env python3
# Test della sagoma nera (docs/STUDIO_MONSTER_DESIGN.md): riempie di nero gli sprite delle linee,
# alle proporzioni del gioco (stadio 1, 2, 3 = 1.1 / 1.6 / 2.2), come li vede l orda corrotta.
# Uso: python3 tools/sagome_linee.py [cartella]   (di solito docs/sagome)
import sys
from PIL import Image, ImageDraw
L=["furetto_mascherato","medusa_ciclope","talpa_geode","lumaca_felce","colibri_vortice","lemure","tartaruga_cyborg","tasso_occhi",
"falena","scarabeo","barracuda","sfinge","coniglio","leone","lombrico","squalo",
"agnello","scorpione","pipistrello","axolotl","cavalluccio","cervo","scoiattolo","clamidosauro"]
SZ={1:66,2:96,3:132}  # proporzioni 1.1/1.6/2.2
src="art/sprites/"
def sil(name,st,col=(20,16,24)):
    im=Image.open(f"{src}{name}_{st}.png").convert("RGBA")
    a=im.split()[3].point(lambda v:255 if v>100 else 0)
    s=SZ[st]; a=a.resize((s,s),Image.NEAREST)
    out=Image.new("RGBA",(s,s),(0,0,0,0)); out.paste(Image.new("RGBA",(s,s),col+(255,)),(0,0),a); return out
out=sys.argv[1] if len(sys.argv)>1 else "docs/sagome"
if True:
    W=150*3+150; H=140
    for part in (0,1):
        sheet=Image.new("RGB",(W*2,H*6),(235,235,235)); d=ImageDraw.Draw(sheet)
        for i,n in enumerate(L[part*12:part*12+12]):
            x0=(i%2)*W; y0=(i//2)*H
            d.text((x0+5,y0+5),f"{part*12+i+1}. {n}",fill=(0,0,0))
            for st in (1,2,3):
                im=sil(n,st); sheet.paste(im,(x0+150*st-20,y0+H-im.size[1]-4),im)
        sheet.save(f"{out}/sagome_linee_{part+1}.png")
if True:
    for st in (1,2,3):
        s=SZ[st]; cols=8; cw=s+12
        sheet=Image.new("RGB",(cols*cw,3*(s+26)),(235,235,235)); d=ImageDraw.Draw(sheet)
        for i,n in enumerate(L):
            x0=(i%cols)*cw; y0=(i//cols)*(s+26)
            im=sil(n,st); sheet.paste(im,(x0+6,y0+20),im); d.text((x0+4,y0+4),str(i+1),fill=(0,0,0))
        sheet.save(f"{out}/sagome_stadio_{st}.png")
