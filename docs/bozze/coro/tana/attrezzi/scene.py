from padrone_scene import *
def fs(n,s,*p,**k): return shot(n,s,*p,**{**dict(skip_shown="false",boss_eyes=1),**k})
def coro(move,at=1.0,target=None,**m):
    d=dict(move=move,at=at,**m)
    if target: d["target"]=target
    return dict(coro=d)
def at(p,f=0,light=.6): return dict(boss_move='&"idle"',boss_from=0,boss_placed="true",boss_spot=V(*p),boss_facing=f,boss_light=light)
LOW=dict(mist=V(12,.045,.8,.45)); THICK=dict(mist=V(6,.06,.7,.5))
Z=(0,-9); T=(0,4.4)
RINGED=coro("embrace",1.5,T)
ENT=[
 fs("la conca",4.5,cam((0,2.6,0),9,180,27,44,tilt_to=3,distance_to=22),LOW,tamer(9.6,to=(0,6.6),move="idle"),at(Z,light=.35),coro("asleep"),crowd_hole=15,crowd_lane=3,rim=.6,monsters=spots(-3.6,10.6,3.4,11.4,-5.6,12.6,5.4,13)),
 fs("un mucchio",3,cam((.95,2.4,4.6),-4,180,3.8,44),LOW,FRONT,tamer(4.6),at(Z,light=.75),coro("asleep"),rim=1,key_power=.3),
 fs("una si volta",2.2,cam((.4,-.1,0),2,180,6.0,40),FRONT,LOW,tamer(4.6),at(Z,light=.9),coro("one",face=999),on_eyes="true",key_power=.6,rim=.7),
 fs("tutte",2.2,cam((.4,-.1,0),2,180,12.0,44),FRONT,LOW,tamer(4.6),at(Z,light=.9),coro("waits",face=999),on_eyes="true",key_power=.6,rim=.7),
 fs("si alza",3.4,cam((0,4.8,-3),-4,112,22,42),LOW,tamer(4.4),at(Z,light=.45),coro("chorus",.9),moon_behind=SIDE_MOON,rim=1),
 fs("vedono a",.6,cam((0,1.3,4.4),50,10,6,40),FRONT,tamer(4.4),at(Z),boss_seen="false",mist=V(6,.055,.7,.6),key_power=1.2,rim=.9,roll=V(-9,-9)),
 fs("vedono b",.6,cam((0,1.55,4.4),12,-38,3.0,40),FRONT,tamer(4.4),at(Z),boss_seen="false",mist=V(6,.055,.7,.6),key_power=1.2,rim=.9,roll=V(6,6)),
 fs("vedono c",.6,cam((0,1.7,4.4),24,52,2.0,34),FRONT,tamer(4.4),at(Z),boss_seen="false",mist=V(6,.055,.7,.6),key_power=1.2,rim=.9,roll=V(-4,-4)),
 fs("attorno",3,cam((-.6,1.2,2.4),62,170,19,46),FRONT,LOW,tamer(4.4),at(Z,light=1),RINGED,key_power=.6,rim=1),
 fs("da dentro",2.5,cam((0,2.1,4.4),-14,8,4.6,52),FRONT,THICK,tamer(4.4),at(Z,light=1),RINGED,key_power=.7,rim=.8),
 fs("sopra di lui",1.6,cam((.2,3.6,4.0),-20,172,7.6,54),FRONT,LOW,tamer(4.4),at(Z,light=.9),coro("ready_plunge",1.2,T),key_power=.5,rim=1),
 fs("si butta",1.4,cam((0,3.6,-2),-2,112,19,44),LOW,tamer(4.4,to=(3.6,5.4),facing=120,move="dodge",tamer_darts="true"),at(Z,light=.5),coro("plunge",.95,T,when=.45),moon_behind=SIDE_MOON,rim=1),
 fs("il nome",3.4,cam((.95,3.0,4.6),-10,180,4.2,52),FRONT,LOW,tamer(4.6),at(Z,light=.8),coro("waits"),name_at=.3,key_power=.3,rim=1,crowd_stares_at=0),
]
D=dict(monsters=spots(-3.4,6.0,3.2,6.6,-5.4,7.6,5.2,8.0),crowd_gone="true"); L=(0,-2)
FALL=[
 fs("si staccano",2.4,D,cam((0,3.6,.5),-2,112,18,42),LOW,tamer(5.4),at(L,light=.55),coro("fall",.75),crowd_gone="false",crowd_hole=9,moon_behind=SIDE_MOON,rim=1),
 fs("vuoto",2.0,D,cam((0,.7,0),4,200,7,38),FRONT,THICK,tamer(5.4),at(L,light=.8),coro("down"),key_power=.5,rim=.8),
 fs("silenzio",2.6,D,cam((0,1.0,1.5),20,200,24,40),LOW,tamer(6.4),at(L,light=.5),coro("down"),rim=1),
 fs("ci passa in mezzo",2.4,D,cam((.8,1.7,4.6),10,180,3.8,46),FRONT,LOW,tamer(6.6,to=(0,3.8)),at(L,light=.6),coro("down",when=.8),rim=.9,key_power=.25),
 fs("una",1.6,D,cam((0,.05,0),30,215,2.4,38),FRONT,THICK,tamer(4.6),at(L,light=.8),coro("down",face=999),on_eyes="true",key_power=.6,rim=.8),
 fs("tutte",1.6,D,cam((0,.8,.5),26,180,10,46),FRONT,LOW,tamer(5.6),at(L,light=.8),coro("lies"),key_power=.5,rim=.8),
 fs("il rosso",1.6,D,cam((0,1.62,4.6),-4,10,1.9,34),FRONT,tamer(4.6,tamer_look_spot=V(0,1.6,0)),at(L),coro("lies"),boss_seen="false",mist=V(5,.06,.6,.4),dark=V(.1,.1),key_power=.9,rim=.6,glow=V(.8,.8),glow_reach=11,tamer_look=SPOT),
 fs("dentro",1.0,D,cam((-1.4,.0,0),3,180,2.7,42),FRONT,THICK,tamer(4.6),at(L,light=.95),coro("lies",4.0,face=999),monsters=spots(-9,9,9,9,-11,9,11,9),on_eyes="true",key_power=.6,rim=.8,boss_eyes=1.5),
]
M=dict(moon_behind=V(4,24,120),moon_size=.24,monsters=spots(-3.2,-2.6,3.4,-3.0,-5.2,-1.6,5.4,-1.8),monsters_look=TAMER,tamer_look=AHEAD)
B=(0,9); C=(0,-3.5)
def front(d): return cam((.5,2.0,-3.5),-7,4,d,44)
RISE=[
 fs("tutti",2.2,M,cam((0,2.2,-3.5),6,14,15,44),LOW,tamer(-3.5),dict(boss_seen="false"),crowd_hole=8,crowd_stares_at=0,rim=1),
 fs("nessuno",1.7,M,front(5),LOW,tamer(-3.5),FRONT,dict(boss_seen="false"),rim=1,key_power=.3),
 fs("una faccia",2.0,M,front(5),LOW,tamer(-3.5),at(B,180,.6),coro("one"),FRONT,rim=1,key_power=.3),
 fs("si voltano",2.0,M,front(5),LOW,tamer(-3.5),at(B,180,.75),coro("waits"),FRONT,rim=1,key_power=.35),
 fs("sopra",2.0,M,front(5),LOW,tamer(-3.5),at(B,180,.95),coro("ready_embrace",2.0,C),FRONT,rim=1,key_power=.5),
 fs("vedono",1.4,M,cam((0,1.3,-3.5),46,170,5,42),FRONT,tamer(-3.5,tamer_look_spot=V(0,5,0)),dict(boss_seen="false"),THICK,key_way=V(-.4,.8,.6),key_power=1.2,rim=.9,roll=V(-7,-7),tamer_look=SPOT),
 fs("il nome",3.2,M,cam((.95,3.0,-3.5),-10,0,4.2,52),FRONT,LOW,tamer(-3.5,facing=0),at(B,180,.8),coro("waits"),name_at=.3,key_power=.3,rim=1,monsters_look=BOSS),
]
SC=dict(entrance=(ENT,"boss_ahead = -9.0\nboss_facing = 0.0\n"),fall=(FALL,"boss_ahead = -2.0\nboss_facing = 0.0\n"),rise=(RISE,"boss_ahead = 9.0\nboss_facing = 180.0\n"))
