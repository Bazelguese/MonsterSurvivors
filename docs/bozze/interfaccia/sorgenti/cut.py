# Ritagli per i bozzetti: miniature dei luoghi, ramo, cielo dei cimeli e della prima schermata.
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, glob, math, random
D='/tmp/claude-0/s/199750628405/scratchpad/menu/'
SIN=math.sin(math.radians(36)); PX=1080/52
R={'cerchio_di_pietre':17,'cresta_di_ferro':24,'fonte_calda':13,'grande_nido':14,'mulino_spezzato':16.5,'quercia_folgorata':11,'tana':24,'torbiera':23,'torre_caduta':18.5}
yy,xx=np.mgrid[0:1080,0:1920]
for n,r in R.items():
    t=np.array(Image.open(D+f'p_{n}_terra.png').convert('RGBA')).astype(float); c=np.array(Image.open(D+f'p_{n}_cose.png').convert('RGBA')).astype(float)
    a=np.arctan2((yy-540)/SIN,xx-960); wob=1+0.03*np.sin(a*5+len(n))+0.02*np.sin(a*11+2)+0.012*np.sin(a*23)
    d=np.hypot(xx-960,(yy-540)/SIN)/(r*PX)/wob
    disc=d<1
    # cose: solo quelle coi piedi nel disco (circa: colonna sopra il disco)
    H=11*PX
    up=np.zeros_like(disc)
    for k in range(0,int(H),6): up|=np.roll(disc,-k,0)
    obj=(c[...,3]>127)&up
    out=np.zeros_like(t)
    dep=int(2.6*PX); side=np.zeros_like(disc); lay=np.zeros(disc.shape)
    for k in range(dep,0,-1):
        s=np.roll(disc,k,0); side|=s; lay[s]=k
    rng=np.random.RandomState(3); g=rng.rand(1080//4+1,1920//4+1).repeat(4,0).repeat(4,1)[:1080,:1920]
    lx=np.clip((xx-960)/(r*PX),-1,1)
    sh=0.55-0.35*lx-0.3*(lay/dep)+0.25*(g-0.5)
    cols=np.array([[14,12,14],[30,25,25],[52,42,36],[82,66,50]],float)
    out[side]=np.concatenate([cols[np.clip((sh*4).astype(int),0,3)],np.full((*sh.shape,1),255)],-1)[side]
    top=t.copy(); top[...,:3]=np.clip(top[...,:3]*1.35+6,0,255); top[...,3]=255
    out[disc]=top[disc]
    rim=disc&(d>0.975); out[rim,:3]=np.clip(out[rim,:3]*1.3+18,0,255)
    cc=c.copy(); cc[...,:3]=np.clip(cc[...,:3]*1.35+6,0,255); cc[...,3]=255
    out[obj]=cc[obj]
    im=Image.fromarray(out.astype('uint8')); im.crop(im.getbbox()).save(D+f'mini_{n}.png')
    b=im.getbbox(); print(n,b,'centro',960-b[0],540-b[1])
t=Image.open(D+'body_specialista.png').convert('RGBA'); t.crop(t.getbbox()).save(D+'dom.png')
# --- cielo a due tinte
def duo(f,o,stops):
    v=np.array(Image.open(D+f).convert('RGB')).astype(float).max(-1)/255
    x=[s[0] for s in stops]; r=np.stack([np.interp(v,x,[s[1][k] for s in stops]) for k in range(3)],-1)
    Image.fromarray(r.astype('uint8')).save(D+o)
duo('moon_c.png','moon_bone.png',[(0,(6,9,14)),(0.35,(16,24,33)),(0.62,(46,62,72)),(0.85,(150,166,164)),(1,(226,228,212))])
rb=np.array(Image.open(D+'roster_bg.png').convert('RGB')).astype(float)
warm=rb[...,0]>rb[...,2]*1.15; v=rb.max(-1)/255; w=np.where(warm,v,v*0.42)
xs=[0,.2,.45,.75,1]; cs=[(16,5,9),(66,10,16),(150,22,20),(226,62,28),(255,150,70)]
Image.fromarray(np.stack([np.interp(w,xs,[c[k] for c in cs]) for k in range(3)],-1).astype('uint8')).save(D+'red.png')
for k in range(8):
    im=Image.open(D+f'one_{k}.png').convert('RGBA'); a=np.array(im).astype(float)
    if k!=3:
        rim=(a[...,0]>1.5*a[...,2]+30)&(a[...,0]>170)
        A=a[...,3].copy(); al=A>127
        sh=al&~np.roll(np.roll(al,7,0),-5,1)
        lum=a[...,:3].max(-1)/255
        base=np.stack([26+lum*46,7+lum*8,12+lum*10],-1)
        base[sh]=(236,84,34); a[...,:3]=base; a[...,3]=np.where(al,255,0)
    im=Image.fromarray(a.astype('uint8')); im.crop(im.getbbox()).save(D+f'cut_{k}.png')
for f in glob.glob(D+'hang_*.png'):
    im=Image.open(f).convert('RGBA'); im.crop(im.getbbox()).save(f.replace('hang_','rel_'))
# --- ramo: pixel grossi, come i disegni del gioco
random.seed(4); W,H=640,360; im=Image.new('RGBA',(W,H)); dr=ImageDraw.Draw(im)
INK=(8,11,15,255)
def limb(x,y,a,w,n,dep,back=.0):
    a0=a
    for k in range(n):
        a+=random.uniform(-.17,.17)+(a0-a)*.12+back; nx=x+math.cos(a)*4; ny=y+math.sin(a)*4
        dr.line([(x,y),(nx,ny)],fill=INK,width=max(1,round(w)))
        if w>2: dr.ellipse([nx-w/2,ny-w/2,nx+w/2,ny+w/2],fill=INK)
        if w>4 and k%3: dr.line([(x,y-w/2+1),(nx,ny-w/2+1)],fill=(52,68,78,255),width=1)
        x,y=nx,ny; w=max(1,w*(.988 if dep==0 else .95))
        if dep<3 and random.random()<(.17 if dep==0 else .16): limb(x,y,a+random.choice([-1,1,1])*random.uniform(.45,1.0),w*.55,int(n*(.16 if dep==0 else .5)),dep+1)
limb(-10,34,.04,19,132,0); limb(-10,90,-.5,13,30,1)
im.resize((1920,1080),0).save(D+'branch.png')
