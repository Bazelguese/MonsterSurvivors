import sys; sys.argv=[sys.argv[0]]+sys.argv[1:]
from prop import *
from multiprocessing import Pool
from PIL import Image
legs=lambda f:both(dict(thigh=f*1.05,shin=f,hock=f,foot=f*1.15))
tail=lambda n,x,y,z:{}
UP={
# il gobbo enorme: spalle sopra la testa, nocche a terra
"A":dict(new={"hips":(0,2.15,-.35),"spine":(0,2.65,-.35),"chest":(0,3.25,-.25),"neck1":(0,3.66,.36),"neck2":(0,3.50,.92),"head":(0,3.36,1.30),
  "tail1":(0,2.05,-.55),"scarf1":(.24,3.02,1.30),"scarf2":(.32,2.52,1.42),"flapB":(0,2.12,-.72),**sides(dict(arm=(1.0,3.55,.0),fore=(1.42,2.15,-.02),hand=(1.30,.80,.62),thigh=(.34,2.15,-.32),shin=(.56,1.25,.22),hock=(.50,.78,-.62),foot=(.52,.075,-.38),flapF=(.58,2.10,.05),flapS=(.72,2.10,-.35)))},
  fat={"hips":(1.75,1,1.6),"spine":(1.9,1,1.75),"chest":(2.1,1.35,1.9),"neck1":(1.5,1.2,1.35),"neck2":1.12,"head":1.,"scarf1":1.2,"scarf2":1.2,"flapB":(1.7,1.15,1.3),**both(dict(arm=1.75,fore=1.7,hand=1.75,fingers=1.75,tips=1.75,thumb=1.75,flapF=(1.6,1.15,1.4),flapS=(1.5,1.15,1.6))),**legs(1.6)}),
# il lunghissimo: testa piccola, braccia fino a terra
"B":dict(new={"hips":(0,3.05,-.45),"spine":(0,3.65,-.42),"chest":(0,4.35,-.22),"neck1":(0,4.92,.34),"neck2":(0,4.80,.95),"head":(0,4.62,1.36),
  "tail1":(0,2.98,-.6),"scarf1":(.2,4.28,1.35),"scarf2":(.28,3.66,1.5),"flapB":(0,3.0,-.72),**sides(dict(arm=(.72,4.72,.0),fore=(1.10,2.95,-.10),hand=(1.02,1.15,.55),thigh=(.24,3.05,-.42),shin=(.42,1.85,.28),hock=(.36,1.12,-.62),foot=(.38,.07,-.38),flapF=(.42,3.0,-.05),flapS=(.52,3.0,-.40)))},
  fat={"hips":(1.25,1.2,1.2),"spine":(1.3,1,1.25),"chest":(1.5,1.2,1.4),"neck1":(1.15,1.2,1.1),"neck2":.95,"head":.88,"flapB":(1.2,1.5,1.1),**both(dict(arm=1.2,fore=1.15,hand=1.6,fingers=1.75,tips=1.75,thumb=1.7,flapF=(1.2,1.5,1.2),flapS=(1.2,1.5,1.2))),**legs(1.2)}),
}
DOWN={
"A":dict(new={"hips":(0,2.05,-1.25),"spine":(0,2.45,-.6),"chest":(0,2.75,.25),"neck1":(0,2.72,1.05),"neck2":(0,2.62,1.60),"head":(0,2.55,2.35),
  "tail1":(0,2.0,-1.45),"flapB":(0,2.0,-1.62),"scarf1":(-.3,2.2,1.75),"scarf2":(-.42,1.75,1.9),"face":(.05,2.15,1.95),**sides(dict(arm=(.78,2.45,.55),fore=(1.20,1.42,.15),hand=(1.05,.33,.75),thigh=(.42,1.95,-1.2),shin=(.72,1.2,-.6),hock=(.62,.85,-1.55),foot=(.65,.08,-1.3),flapF=(.75,1.85,0),flapS=(.75,1.85,-.9)))},
  fat={"hips":(1.7,1.4,1.4),"spine":(1.85,1.6,1.5),"chest":(2.0,1.75,1.6),"neck1":(1.7,1.6,1.4),"neck2":1.35,"head":1.12,"face":1.15,"flapB":(1.6,1.3,1.4),**both(dict(arm=1.75,fore=1.7,hand=1.7,fingers=1.7,tips=1.7,thumb=1.7,flapF=(1.4,1.3,1.6),flapS=(1.4,1.3,1.6))),**legs(1.6)}),
"B":dict(new={"hips":(0,3.05,-1.3),"spine":(0,3.35,-.65),"chest":(0,3.35,.2),"neck1":(0,3.25,.95),"neck2":(0,2.95,1.55),"head":(0,2.55,2.15),
  "tail1":(0,3.0,-1.5),"flapB":(0,2.98,-1.62),"scarf1":(-.26,2.75,1.75),"scarf2":(-.38,2.2,1.85),"face":(.05,2.45,1.75),**sides(dict(arm=(.50,3.05,.55),fore=(.98,1.85,.05),hand=(.86,.33,.85),thigh=(.28,2.95,-1.25),shin=(.60,1.85,-.45),hock=(.48,1.2,-1.6),foot=(.52,.08,-1.3),flapF=(.55,2.8,0),flapS=(.55,2.8,-.9)))},
  fat={"hips":(1.25,1.2,1.35),"spine":(1.3,1.3,1.4),"chest":(1.4,1.4,1.4),"neck1":(1.2,1.3,1.3),"neck2":1.1,"head":1.0,"flapB":(1.2,1.4,1.3),**both(dict(arm=1.2,fore=1.15,hand=1.6,fingers=1.7,tips=1.7,thumb=1.7,flapF=(1.2,1.4,1.4),flapS=(1.2,1.4,1.4))),**legs(1.2)}),
}
def get(p,k):
    m,sh=pickle.load(open(S+"m_%s.pkl"%p,"rb"))
    return (m if k=="0" else warp(m,**(UP if p=="up" else DOWN)[k])),sh
def shot(j):
    p,k,g=j; m,sh=get(p,k); return mc.snapshot(m,sh,{},-g,4,380,420,6.6,2.7)
if __name__=="__main__":
    with Pool(4) as q: t=q.map(shot,[(p,k,g) for p in ("up","down") for k in "0AB" for g in (30,85)])
    Image.fromarray(np.concatenate([np.concatenate(t[:6],1),np.concatenate(t[6:],1)],0)).save(S+"p2/v.jpg",quality=88)
