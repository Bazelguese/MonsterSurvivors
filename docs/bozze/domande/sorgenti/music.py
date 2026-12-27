# La traccia della bozza: python3 music.py <si|no> <uscita.wav> [inizio] [fine]
import sys, wave, numpy as np
sys.path.insert(0,'/home/user/MonsterSurvivors/tools')
from music_bake import *
from music_bake import RATE
from sfx_bake import *
mode,out=sys.argv[1],sys.argv[2]
L=72.0 if mode=='si' else 36.0
T={n:Track(L+4,p) for n,p in dict(wind=-.25,wind2=.35,harp=.3,vio=-.2,low=0,str1=-.5,str2=.5,hit=0,flu=.15).items()}
rng=np.random.default_rng(3)
def wind(seed,cut,curve):
    n=int(L*RATE); t=np.arange(n)/RATE; x=noise(n,seed)
    x=lowpass(lowpass(x,cut),cut); x/=np.abs(x).max()
    slow=0.6+0.25*np.sin(2*np.pi*t/7.3+seed)+0.15*np.sin(2*np.pi*t/3.1+seed*2)
    return x*slow*np.interp(t,*zip(*curve))
if mode=='si': c=[(0,0),(2.5,.5),(13,.5),(15.5,1.),(25,.9),(27,.35),(37,.4),(44.8,.9),(45.1,.12),(57,.15),(60,.4),(69,.4),(71,0)]
else: c=[(0,.5),(1.6,.5),(3.2,.02),(26,.02),(33,.12),(36,0)]
T['wind'].add(wind(1,420,c),0,.9); T['wind2'].add(wind(2,900,c),0,.45)
def drop(at,m=84,g=.25):
    t=note_time(.5); T['harp'].add(np.sin(2*np.pi*hz(m)*(1+.35*np.exp(-t*60))*t)*np.exp(-t/.09),at,g)
def h(at,*ms,g=.55,sp=.0):
    for k,m in enumerate(ms): T['harp'].add(harp(m,int(at*100)+k),at+k*sp,g)
def v(at,m,l,g=.5): T['vio'].add(violin(m,l,int(at*10)),at,g)
def pad(at,l,*ms,g=.2):
    for k,m in enumerate(ms): T['str1' if k%2 else 'str2'].add(strings(m,l,int(at*10)+k),at,g)
def heart(at,g):
    for d,s in ((0,1),(.26,.7)): T['hit'].add(frame_drum(s,int(at*10)),at+d,g)
if mode=='si':
    # il motivo: Re La | Fa Mi Do Re
    T['low'].add(bass(38,5),1.2,.35)
    for d in (3.2,5.1): drop(d)
    h(5.9,62,69,sp=.55); h(8.2,65,64,sp=.55,g=.45); T['low'].add(bass(38,4),8.2,.3)
    h(11.2,62,74,g=.6)
    pad(13.4,5.6,50,57,62,65); pad(18.8,4.4,46,53,62,65); pad(23,3.4,48,55,64,67,g=.27)
    for k,m in enumerate((62,65,69,70,74,77,81,86)): h(14.6+k*.22,m,g=.5)
    for a,m,l in ((16.2,69,1.6),(17.9,77,1.2),(19.1,76,.9),(20.0,72,1.0),(21.0,74,2.0),(23.1,79,.9),(24.0,81,1.5)): v(a,m,l)
    pad(26.2,6.2,38,45,53,57,g=.22)
    for a,m,l in ((26.6,74,1.6),(28.3,72,.8),(29.1,69,1.0),(30.2,65,2.4)): v(a,m,l,.4)
    h(30.2,50,57,62,sp=.2,g=.45)
    # la paura: cuore e archi che si stringono
    pad(34,10.6,38,39,g=.24); pad(37,7.8,50,51,g=.2); pad(40,4.8,62,63,68,g=.2); pad(42.2,2.6,74,75,80,g=.16)
    a=34.2
    while a<44.6: heart(a,.5+.5*(a-34)/10); a+=max(.62,1.25-(a-34)*.065)
    # sott'acqua: quasi niente
    T['low'].add(bass(33,6),45.2,.4)
    for d in (45.6,48.3): drop(d,79,.2)
    h(49.6,62,69,sp=.7,g=.5); h(51.8,65,64,sp=.7,g=.45)
    pad(51.6,6,45,52,60,g=.13)
    for a,m,l in ((52.4,69,1.7),(54.2,77,1.4),(55.7,76,2.0)): v(a,m,l,.34)
    pad(58.4,4.2,43,50,58,62,g=.2); pad(62.4,4,48,55,60,64,g=.22); pad(66.2,4.2,50,57,62,66,g=.28)
    for k,m in enumerate((55,62,67,70,74,70,67,62, 60,64,67,72,76,72,67,64, 62,66,69,74,78,81,86)): h(59.0+k*.45,m,g=.38)
    for a,m,l in ((61,70,1.6),(62.7,72,1.5),(64.3,76,1.7),(66.2,78,3.2)): v(a,m,l,.42)
else:
    h(.2,65,64,sp=.55,g=.4)          # l'eco della domanda, poi niente
    t=note_time(1.2); T['hit'].add(sine(48+20*np.exp(-t*5))*np.exp(-t/.5),2.6,.7)
    drop(8.7,74,.18); h(9.4,62,g=.4); h(12.0,57,g=.35)
    for a,m,l in ((17.4,69,2.2),(19.8,65,1.2),(21.1,64,1.2),(22.4,62,3.0)): v(a,m,l,.26)
    T['low'].add(bass(38,5),21,.3)
x=loop_mix(list(T.values()),L,.38)*1.15
x=np.clip(x,-1,1)
if len(sys.argv)>4: x=x[int(float(sys.argv[3])*RATE):int(float(sys.argv[4])*RATE)]
w=wave.open(out,'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
r=[float(np.sqrt((x[i*RATE:(i+3)*RATE]**2).mean())) for i in range(0,int(len(x)/RATE)-3,3)]
print(mode,' '.join('%.2f'%q for q in r))
