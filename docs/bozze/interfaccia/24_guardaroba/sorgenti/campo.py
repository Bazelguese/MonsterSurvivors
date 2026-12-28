# Il campo sotto il cielo livido: 640x360, ingrandito a pixel da 3
import numpy as np
from PIL import Image
rng=np.random.default_rng(5); W,H=640,360; HZ=196
def noise(x,y,seed):
    r=np.random.default_rng(seed); g=r.random((64,256)); xi=np.floor(x).astype(int); yi=np.floor(y).astype(int); fx=x-xi; fy=y-yi
    fx=fx*fx*(3-2*fx); fy=fy*fy*(3-2*fy); G=lambda a,b:g[b%64,a%256]
    return (G(xi,yi)*(1-fx)+G(xi+1,yi)*fx)*(1-fy)+(G(xi,yi+1)*(1-fx)+G(xi+1,yi+1)*fx)*fy
def fbm(x,y,s):
    t=0;a=.5
    for k in range(5): t=t+a*noise(x,y,s+k); x=x*2.03+17; y=y*2.03+9; a*=.5
    return t
yy,xx=np.mgrid[0:H,0:W].astype(float)
ramp=np.array([[20,26,30],[38,48,50],[66,76,70],[108,112,88],[158,150,98],[206,184,112],[238,218,150]],float)
def tone(l):
    l=np.clip(l,0,.999)*(len(ramp)-1); i=l.astype(int); f=(l-i)[...,None]; i2=np.minimum(i+1,len(ramp)-1); return ramp[i]*(1-f)+ramp[i2]*f
glow=np.exp(-((HZ-yy)/46.0)**1.0*(yy<HZ))*(0.62+0.38*np.exp(-((xx-400)/190.0)**2))
cl=fbm(xx/95+3,yy/20*(1+ (HZ-yy)/260),11); cl2=fbm(xx/40,yy/11,31)
light=.14+.78*glow
light-= .34*np.clip((cl-.42)*3.2,0,1)*(0.35+0.65*(yy/HZ))
light+= .10*np.clip((cl2-.5)*3,0,1)*glow*2
light=np.floor((light+ ((xx+yy)%2)*.012)*22)/22
img=tone(light)
# colline lontane
hill=HZ-9-16*fbm(xx/85,np.zeros_like(xx)+2.5,51); img[(yy>hill)&(yy<HZ+2)]=[52,58,52]
hill2=HZ-2-9*fbm(xx/40,np.zeros_like(xx)+5.5,61); img[(yy>hill2)&(yy<HZ+3)]=[36,42,38]
img[HZ:]=[60,52,30]
# spighe, da lontano a vicino
gold=np.array([[34,30,20],[58,48,26],[92,74,36],[134,106,50],[178,144,70],[220,186,98]],float)
rows=np.concatenate([np.arange(HZ,HZ+30,1.0),np.arange(HZ+30,H+46,3.0)])
for r in rows:
    d=(r-HZ)/(H-HZ); tall=3+36*d**1.15; n=int(W/(0.9+2.2*d)*1.25)
    for x in rng.random(n)*(W+20)-10:
        wind=noise(np.array([x/60+r/40]),np.array([r/26.]),71)[0]
        lean=(2+7*wind)*(tall/22); h=tall*(.75+.5*rng.random()); base=r
        sh=.30+.42*wind+.18*rng.random()+.12*np.exp(-((x-400)/170)**2)-.22*d
        for t in range(int(h)):
            u=t/max(h,1); px=int(x+lean*u*u); py=int(base-t)
            if 0<=px<W and 0<=py<H:
                ear=u>.66; k=int(np.clip((sh*(.45+.75*u)+(.16 if ear else 0))*6,0,5)); img[py,px]=gold[k]
                if ear and d>.12 and px+1<W and (t%2): img[py,px+1]=gold[max(k-1,0)]
        
    if abs(r-(HZ+24))<.6: Image.fromarray(img.astype('uint8')).resize((1920,1080),0).save('r/campo_1.png')
Image.fromarray(img.astype('uint8')).resize((1920,1080),0).save('r/campo.png')
# le spighe davanti, su trasparente
A=np.zeros((H,W,4),'uint8')
for r in np.arange(H+6,H+44,4.0):
    for x in rng.random(330)*(W+20)-10:
        wind=noise(np.array([x/60+r/40]),np.array([r/26.]),71)[0]; h=46*(.7+.55*rng.random()); lean=(3+9*wind)
        sh=.10+.3*wind+.12*rng.random()
        for t in range(int(h)):
            u=t/h; px=int(x+lean*u*u*1.6); py=int(r-t)
            if 0<=px<W and 0<=py<H:
                k=int(np.clip((sh*(.45+.75*u)+(.14 if u>.66 else 0))*6,0,5)); A[py,px]=[*gold[k],255]
                if u>.66 and px+1<W: A[py,px+1]=[*gold[max(k-1,0)],255]
Image.fromarray(A).resize((1920,1080),0).save('r/spighe.png')
