import numpy as np, random, sys
from PIL import Image, ImageDraw, ImageFilter
out=sys.argv[1]
def pine(seed,w=96,h=160):
    r=random.Random(seed); im=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(im); cx=w//2
    d.rectangle([cx-3,h-26,cx+3,h],fill=(18,12,30,255))
    y=8; lay=9
    for i in range(lay):
        hw=6+i*(w*0.42/lay)+r.uniform(-2,2); top=8+i*(h-40)/lay; bot=top+(h-40)/lay*1.75
        pts=[(cx,top)]
        n=5
        for k in range(n+1):
            x=cx+hw-2*hw*k/n; pts.append((x,bot+r.uniform(-3,4)));
            if k<n: pts.append((x-hw/n,bot-6+r.uniform(-2,2)))
        d.polygon(pts,fill=(20,16,38,255))
        d.line([(cx+1,top),(cx+hw,bot)],fill=(62,48,104,255),width=1)
        for k in range(4):
            x=cx+r.uniform(0,hw*0.8); d.line([(x,bot-8),(x+3,bot-3)],fill=(44,34,78,255))
    return im
def dead(seed,w=112,h=160):
    r=random.Random(seed); im=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(im)
    def br(x,y,a,l,t):
        if l<5: return
        x2=x+np.cos(a)*l; y2=y-np.sin(a)*l
        d.line([(x,y),(x2,y2)],fill=(17,11,28,255),width=max(1,int(t)))
        if t>2: d.line([(x+t/2,y),(x2+t/2,y2)],fill=(70,48,108,255),width=1)
        for k in (-1,1): br(x2,y2,a+k*r.uniform(.25,.75),l*r.uniform(.6,.8),t*.65)
    br(w/2,h,1.57,38,9); return im
def tuft(seed,w=32,h=24):
    r=random.Random(seed); im=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(im)
    for k in range(13):
        x=w/2+r.uniform(-8,8); l=r.uniform(7,21); b=r.uniform(-7,7); c=r.choice([(38,40,78),(52,54,104),(30,30,60),(74,76,138)])
        d.line([(x,h),(x+b*.4,h-l*.6),(x+b,h-l)],fill=c+(255,),width=r.choice([1,1,2]))
    return im
def stone(seed,w=64,h=112,cap=False):
    r=random.Random(seed); im=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(im)
    pts=[(10,h),(8+r.uniform(-2,3),h*.55),(14+r.uniform(-3,3),h*.2),(26,6+r.uniform(0,8)),(42,10+r.uniform(-4,8)),(52,h*.28),(56,h*.6),(55,h)]
    d.polygon(pts,fill=(46,42,76,255)); d.polygon([pts[0],pts[1],pts[2],pts[3],(26,h*.4),(22,h)],fill=(32,28,56,255))
    d.line(pts[4:],fill=(128,112,184,255),width=2)
    for k in range(40):
        x=r.uniform(14,50);y=r.uniform(16,h); d.line([(x,y),(x+r.uniform(-4,4),y+r.uniform(1,5))],fill=r.choice([(36,32,62,255),(60,54,96,255)]))
    # segno inciso
    for a in range(0,360,45):
        x=36+9*np.cos(np.radians(a));y=h*.42+9*np.sin(np.radians(a)); d.line([(36,h*.42),(x,y)],fill=(196,110,255,255))
    mask=Image.new('L',(w,h)); ImageDraw.Draw(mask).polygon(pts,fill=255); im.putalpha(mask); return im
def bush(seed,w=256,h=128):
    r=random.Random(seed); im=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(im)
    for k in range(80):
        x=w/2+r.uniform(-60,60); l=r.uniform(40,118); b=r.uniform(-60,60)
        for s in range(12):
            u=s/12; px=x+b*u*u; py=h-l*u; ww=5*(1-u)+.6; d.ellipse([px-ww,py-ww,px+ww,py+ww*3],fill=(9,7,18,255))
    return im.filter(ImageFilter.GaussianBlur(3))
for i in range(3): pine(i).save(f'{out}/pine{i}.png'); tuft(i).save(f'{out}/tuft{i}.png'); stone(i+4).save(f'{out}/stone{i}.png')
for i in range(2): dead(i+3).save(f'{out}/dead{i}.png')
bush(1).save(f'{out}/bush.png')
s=Image.new('RGBA',(700,170),(60,60,90,255)); x=4
for n in ['pine0','pine1','dead0','dead1','stone0','stone1','tuft0','tuft1']:
    i=Image.open(f'{out}/{n}.png'); s.paste(i,(x,166-i.height),i); x+=i.width+6
s.save(sys.argv[2])
