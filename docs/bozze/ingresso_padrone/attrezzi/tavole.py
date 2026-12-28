from lib import *
MOON=W(-7,20,-120)
KEY=dict(key_way=W(-.3,.45,-1),key_color=C(.72,.76,.74))
FRONT=dict(key_way=W(-.5,.6,1),key_color=C(.7,.8,.9))
def T(z,x=0,f=180,m="guard"): return dict(tamer_from=W(x,z),tamer_to=W(x,z),tamer_facing=W(f,f),tamer_move=M(m))
def cam(at,tilt,head,dist,lens): return dict(look_from=W(*at),look_to=W(*at),tilt=W(tilt,tilt),heading=W(head,head),distance=W(dist,dist),lens=lens)
A=Q(-3.6,6.6,3.4,7.4,-5.6,8.6,5.4,9.0)
def shot(n,**k):
    d=dict(moon_behind=MOON,moon_size=.2,crowd_stares_at=-1.0,monsters=A,eased=1.0,seconds=1.0,skip_shown="false",monsters_look=BOSS,bz_on="true",tamer_look=BOSS); d.update(k); return n,d
NEAR=dict(**cam((.75,2.0,4.6),-5,180,2.9,36),mist=W(12,.045,.8,.45),rim=.9,crowd_hole=13.0,crowd_lane=3.0)
STILL=dict(boss_move=M("idle"),bz_watch="false")
shots=[
shot("1 qualcuno",**NEAR,**T(4.6),**STILL,boss_from=.3,boss_light=.1,bz_at=W(2.3,-25)),
shot("2 piu vicino",**NEAR,**T(4.6),**STILL,boss_from=2.2,boss_light=.12,bz_at=W(1.6,-16.5)),
shot("3 buio",moon_size=0.0,**cam((.3,3.3,3.6),-14,180,7.0,46),mist=W(12,.03,.4,.2),dark=W(.86,.86),**KEY,key_power=.9,**T(4.6),boss_move=M("loom"),boss_from=.5,boss_light=1.8,bz_at=W(.2,-1.6),glow=W(1.7,1.7),glow_reach=7.0,crowd_hole=30.0),
shot("4 non sono piedi",**cam((.9,.62,3.2),0,192,4.6,34),mist=W(7,.06,.8,.4),rim=1.0,**T(4.6),boss_move=M("idle"),boss_from=1.0,boss_light=1.0,bz_at=W(1.0,1.6),**FRONT,key_power=.5),
shot("5 non finisce",**cam((.2,5.0,2.0),-34,176,8.5,50),mist=W(12,.03,.4,.3),rim=1.0,**T(4.4),boss_move=M("idle"),boss_from=1.0,boss_light=.7,bz_at=W(.2,0.0)),
shot("6 si china",**cam((0,3.9,2.2),-4,112,15,40),mist=W(12,.045,.8,.4),rim=1.0,moon_behind=W(110,22,-44),**T(4.4),boss_move=M("loom"),boss_from=.5,boss_light=.45,bz_at=W(0,-.4),bz_bend=B(neck2=(-8,0,0),head=(-26,0,0))),
shot("7 il muso",**cam((0,2.6,2.6),-4,138,8.4,40),mist=W(6,.055,.8,.4),rim=.7,moon_behind=W(78,18,-88),**T(4.8),boss_move=M("loom"),boss_from=1.5,boss_light=.95,bz_at=W(0,-.2),bz_bend=B(spine=(38,0,0),chest=(30,0,0),neck1=(-6,0,0),neck2=(-22,0,0),head=(-62,0,0)),glow=W(.6,.6),glow_reach=4.0),
shot("8 la faccia",on_eyes="true",**cam((0,-.5,0),-4,166,3.6,34),mist=W(4,.05,.6,.3),dark=W(.2,.2),rim=.6,**FRONT,key_power=.9,**T(4.4),boss_move=M("smooth"),boss_from=3.05,boss_light=1.0,bz_at=W(0,-1.5)),
shot("9 non ce piu",**cam((.3,2.2,2.0),2,174,8.5,48),mist=W(10,.05,.9,.5),rim=1.0,**T(4.4),boss_seen="false",**STILL,boss_from=1.0,boss_light=.4,bz_at=W(0,-60),crowd_stares_at=5.0),
shot("10 dietro",**cam((.55,2.15,4.6),-3,6,4.4,40),mist=W(6,.06,.8,.45),dark=W(.15,.15),**KEY,key_power=1.0,**T(4.4),boss_move=M("loom"),boss_from=1.5,boss_light=1.0,bz_at=W(.55,9.6),bz_face=180.0,bz_watch="false",bz_bend=B(spine=(38,0,0),chest=(30,0,0),neck1=(-6,0,0),neck2=(-22,0,0),head=(-48,0,-22)),glow=W(.8,.8),glow_reach=5.0,tamer_look=AHEAD),
shot("11 il colpo",**cam((0,4.6,8.2),-7,308,15,46),mist=W(10,.045,.8,.4),rim=1.0,moon_behind=W(-100,18,80),**T(4.4,f=0),boss_move=M("hit"),boss_from=0.0,seconds=.8,boss_light=.6,bz_at=W(0,11.6),bz_face=180.0,bz_hero_lift=2.3,monsters=Q(0,7.4,-2.6,2.6,3.6,2.0,-5.4,1.0),bz_watch="false"),
shot("12 il nome",**cam((.4,4.3,0),-10,170,14.5,52),mist=W(12,.045,.8,.35),rim=1.0,**FRONT,key_power=.3,**T(5.4),boss_move=M("idle"),boss_from=.5,boss_light=.35,bz_at=W(0.2,-5.0),name_at=.1,monsters=Q(-1.9,4.4,2.2,5.0,-4.0,6.0,4.2,6.4)),
]
if __name__=="__main__":
    write(shots); p=[int(x) for x in sys.argv[1].split(",")] if len(sys.argv)>1 else None
    shoot(len(shots),p,cols=3 if not p or len(p)>4 else 2,w=640 if not p or len(p)>4 else 900)
