from lib import *
MOON=W(-7,20,-120)
KEY=dict(key_way=W(-.3,.45,-1),key_color=C(.72,.76,.74))
FRONT=dict(key_way=W(-.5,.6,1),key_color=C(.7,.8,.9))
A=Q(-5.5,7.5,5.5,7.5,-7.5,9,7.5,9)
def shot(n,**k):
    d=dict(moon_behind=MOON,moon_size=.2,crowd_stares_at=-1.0,monsters=A,eased=1.0,seconds=1.0,skip_shown="false",monsters_look=BOSS,bz_on="true",tamer_look=BOSS); d.update(k); return n,d
def T(z,x=0,f=180,m="guard"): return dict(tamer_from=W(x,z),tamer_to=W(x,z),tamer_facing=W(f,f),tamer_move=M(m))
def cam(at,tilt,head,dist,lens): return dict(look_from=W(*at),look_to=W(*at),tilt=W(tilt,tilt),heading=W(head,head),distance=W(dist,dist),lens=lens)
MAN=dict(spine=(-30,0,0),chest=(-34,0,0),neck1=(-6,0,0),neck2=(20,0,0),head=(14,0,0))
A=Q(-3.6,6.6,3.4,7.4,-5.6,8.6,5.4,9.0)
ST=B(spine=(-26,0,0),chest=(-28,0,0),neck1=(-4,0,0),neck2=(16,0,0),head=(12,0,0))
def shot(n,**k):
    d=dict(moon_behind=MOON,moon_size=.2,crowd_stares_at=-1.0,monsters=A,eased=1.0,seconds=1.0,skip_shown="false",monsters_look=BOSS,bz_on="true",tamer_look=BOSS); d.update(k); return n,d
FAR=Q(-3.6,18.6,3.4,19.4,-5.6,20.6,5.4,21.0)
shots=[
shot("1 qualcuno",**cam((.75,1.85,14),1,180,2.9,36),mist=W(12,.045,.8,.45),rim=.9,**T(14),crowd_hole=13.0,crowd_lane=3.0,monsters=FAR,
  boss_move=M("idle"),boss_from=1.0,boss_light=.1,bz_at=W(2.6,-21),bz_bend=ST,bz_watch="false"),
shot("2 ti imita",seconds=1.2,moon_behind=W(62,20,-115),**cam((.85,1.75,10.0),-1,150,3.5,42),mist=W(12,.045,.8,.45),rim=.9,**T(10.5,m="order"),monsters=FAR,
  boss_move=M("order"),boss_from=1.6,boss_light=.12,bz_at=W(14.0,-12.5),bz_face=-28.0,bz_bend=ST[:-2]+', "armR": Vector3(28,-50,0)})',bz_watch="false"),
shot("3 buio",moon_size=0.0,**cam((0,4.2,2),-6,180,13,44),mist=W(12,.03,.4,.2),dark=W(.88,.88),**KEY,key_power=.9,**T(6),boss_move=M("idle"),boss_from=1.0,boss_light=1.6,bz_at=W(1.2,-3),bz_bend=ST,glow=W(1.6,1.6),glow_reach=6.0),
shot("4 non sono piedi",**cam((.9,.62,3.2),0,192,4.6,34),mist=W(7,.06,.8,.4),rim=1.0,**T(4.6),boss_move=M("idle"),boss_from=1.0,boss_light=1.0,bz_at=W(1.0,1.6),bz_bend=ST,**FRONT,key_power=.5),
shot("5 non finisce",**cam((.2,5.0,2.0),-34,176,8.5,50),mist=W(12,.03,.4,.3),rim=1.0,**T(4.4),boss_move=M("idle"),boss_from=1.0,boss_light=.45,bz_at=W(.2,0.0),bz_bend=B(spine=(-14,0,0),chest=(-10,0,0),neck2=(10,0,0))),
shot("6 si piega",**cam((0,3.9,2.2),-4,112,15,40),mist=W(12,.045,.8,.4),rim=1.0,moon_behind=W(110,22,-44),**T(4.4),boss_move=M("idle"),boss_from=1.0,boss_light=.45,bz_at=W(0,-.4)),
shot("7 il muso",**cam((0,2.75,3.0),-5,118,7.6,40),mist=W(6,.055,.8,.4),rim=.7,moon_behind=W(100,18,-60),**T(4.8),boss_move=M("loom"),boss_from=1.5,boss_light=.95,bz_at=W(0,-1.1),bz_bend=B(spine=(16,0,0),chest=(10,0,0),neck1=(-14,0,0),neck2=(-6,0,0)),glow=W(.6,.6),glow_reach=4.0),
shot("8 la faccia",on_eyes="true",**cam((0,-.5,0),-4,166,3.6,34),mist=W(4,.05,.6,.3),dark=W(.2,.2),rim=.6,**FRONT,key_power=.9,**T(4.4),boss_move=M("smooth"),boss_from=2.4,boss_light=1.0,bz_at=W(0,-1.5)),
shot("9 lordine",**cam((0,4.4,1.6),-8,158,17,44),mist=W(12,.045,.8,.35),rim=1.0,**T(4.4),boss_move=M("ready_slamL"),boss_from=1.5,boss_light=.4,bz_at=W(0,-2.0),bz_bend=B(spine=(-16,0,0),chest=(-12,0,0)),crowd_stares_at=0.0),
shot("10 il tuo ordine",seconds=1.2,**cam((.35,1.4,3.6),3,8,3.3,42),mist=W(7,.06,.8,.45),**KEY,key_power=1.3,**T(4.4,m="order"),boss_move=M("ready_slamL"),boss_from=1.5,boss_light=.4,bz_at=W(0,-3.0),bz_hero_lift=.9,monsters=Q(1.35,2.6,3.4,7.4,-3.6,8.6,5.4,9.0)),
shot("11 devia",**cam((0,4.6,1.8),-7,128,15,46),mist=W(10,.045,.8,.4),rim=1.0,moon_behind=W(100,18,-80),**T(5.6),boss_move=M("hit"),boss_from=.12,boss_light=.6,bz_at=W(0,-1.6),bz_bend=B(spine=(-20,0,0),chest=(-16,0,0),neck1=(-12,0,0)),bz_hero_lift=2.3,monsters=Q(0,2.6,2.6,7.4,-3.6,8.0,5.4,9.0),bz_watch="false"),
shot("12 il nome",**cam((.4,4.3,0),-10,170,14.5,52),mist=W(12,.045,.8,.35),rim=1.0,**FRONT,key_power=.3,**T(5.4),boss_move=M("idle"),boss_from=1.5,boss_light=.35,bz_at=W(0.2,-5.0),bz_bend=ST,name_at=.1,monsters=Q(-1.9,4.4,2.2,5.0,-4.0,6.0,4.2,6.4)),
]
if __name__=="__main__":
    write(shots); p=[int(x) for x in sys.argv[1].split(",")] if len(sys.argv)>1 else None
    shoot(len(shots),p,cols=3 if not p or len(p)>4 else 2,w=640 if not p or len(p)>4 else 900)
