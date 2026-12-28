import sys,os,subprocess,glob,re
R="/tmp/claude-0/s/030121839073/scratchpad/"; WT=R+"pad_wt"; sys.path.insert(0,WT+"/tools")
import padrone_scene as P
from padrone_scene import *
def write(path,shots,tail):
    out=P.HEAD+"".join('[ext_resource type="Resource" path="res://data/sounds/%s.tres" id="%s"]\n'%(p,n) for n,p in P.SOUNDS.items())+"\n"
    for i,(n,d) in enumerate(shots,1):
        out+='[sub_resource type="Resource" id="shot%d"]\nresource_name = "%d, %s"\nscript = ExtResource("2")\n'%(i,i,n)
        out+="".join("%s = %s\n"%(k,v if isinstance(v,str) else "%g"%v) for k,v in d.items())+"\n"
    out+='[resource]\nscript = ExtResource("1")\nshots = Array[ExtResource("2")]([%s])\n'%", ".join('SubResource("shot%d")'%i for i in range(1,len(shots)+1))+tail
    open(path,"w").write(out)
# ---- la caduta: lui in (0,-2), il domatore davanti
SQ=spots(-3.4,6.0,3.2,6.6,-5.4,7.6,5.2,8.0)
def fs(n,s,*p,**k): return shot(n,s,*p,**{**dict(monsters=SQ,crowd_gone="true",skip_shown="false"),**k})
OV=lambda d,z=6.0: cam((.8,2.0,z),-3,180,d,38)
FALL=[
 fs("cede",2.3,cam((0,3.6,1),-2,112,18,42,distance_to=16.5),CLEAR,tamer(5.4),boss("fall",0,(0,-2),light=.45,eyes=2),crowd_gone="false",crowd_hole=8,moon_behind=SIDE_MOON,rim=1),
 fs("nell'erba",2.0,cam((0,-.35,0),-2,150,3.4,34,distance_to=3.0),tamer(5.4),boss("downed",0,(0,-2),light=.8),FRONT,on_eyes="true",mist=V(4,.05,.7,.4),key_power=.5,rim=.8,eyes_shut=V(.5,1.1)),
 fs("silenzio",2.6,cam((0,1.6,1.5),14,200,27,40,distance_to=25),CLEAR,tamer(5.4),boss("downed",0,(0,-2),light=.3),eyes_shut=V(-1,.001),rim=1),
 fs("si avvicina",2.0,OV(3.4),CLEAR,tamer(6.6,to=(0,5.6)),boss("downed",0,(0,-2),light=.35),eyes_shut=V(-1,.001),rim=.9),
 fs("buio",.6,OV(3.3,5.6),DARK,tamer(5.6),boss("downed",0,(0,-2),light=.1),eyes_shut=V(-1,.001)),
 fs("ti guarda",1.3,OV(3.2,5.6),CLEAR,tamer(5.6),boss("stir",1.7,(0,-2),light=.55,eyes=3),rim=.9),
 fs("il rosso",1.5,cam((0,1.66,5.6),-2,14,2.1,32,distance_to=1.8),tamer(5.6),FRONT,boss("stir",2.2,(0,-1.0),light=.55,eyes=3),mist=V(5,.06,.6,.25),dark=V(.1,.35),key_power=.8,rim=.6,glow=V(.05,.45),glow_reach=11),
 fs("dentro gli occhi",1.2,cam((0,-.5,0),-2,188,4.6,42,to=(0,0,0),tilt_to=0,heading_to=180,distance_to=1.15),tamer(5.6),boss("stir",1.7,(0,-2),light=.95),on_eyes="true",mist=V(5,.05,.8,.6),haste=2.2,eased=0,moon_behind=V(4,7,-14),moon_size=.17),
]
# ---- le 20:00: la luna sta dall'altra parte, alle spalle del domatore
M2=V(4,24,120); U=dict(moon_behind=M2,moon_size=.24)
Q2=spots(-3.2,-2.6,3.4,-3.0,-5.2,-1.6,5.4,-1.8)
def rs(n,s,*p,**k): return shot(n,s,*p,**{**dict(monsters=Q2,skip_shown="false"),**U,**k})
FR=lambda d,h=5: cam((.0,1.55,-3.5),-7,h,d,40)
OVER=dict(boss_seen="true")
RISE=[
 rs("tutti fermi",2.2,cam((0,2.4,-3.5),3,14,15,44,distance_to=13),CLEAR,tamer(-3.5,facing=180),boss_seen="false",crowd_hole=7,crowd_stares_at=0,rim=1,tamer_look=AHEAD),
 rs("nessuno respira",1.5,FR(5.2),CLEAR,tamer(-3.5,facing=180),FRONT,boss_seen="false",crowd_stares_at=0,rim=1,key_power=.35,tamer_look=AHEAD),
 rs("buio",.6,FR(5.1),DARK,tamer(-3.5,facing=180),boss_seen="false",tamer_look=AHEAD,monster_light=.02),
 rs("non sono alberi",1.8,FR(5.0),CLEAR,tamer(-3.5,facing=180),FRONT,boss("idle",1,(0,-1.5),180,.35),rim=1,key_power=.35,tamer_look=AHEAD),
 rs("su",2.6,cam((0,2.0,-3.2),-12,4,6.2,50,to=(0,5.7,-2.2),tilt_to=-30,distance_to=7.6),CLEAR,tamer(-3.5,facing=180,tamer_look_then=BOSS,tamer_look_then_at=.6),boss("asleep",1,(0,-1.5),180,.75,2),FRONT,rim=1,key_power=.5,tamer_look=AHEAD),
 rs("dall'alto",1.6,cam((0,1.3,-3.3),52,176,4.6,46,distance_to=3.6),tamer(-3.5,facing=60),FRONT,boss("asleep",1,(0,-1.5),180),key_way=V(-.4,.8,.6),boss_seen="false",mist=V(6,.05,.7,.6),glow=V(.6,1.0),glow_reach=8,key_power=1.2,rim=.8,roll=V(-5,4),tamer_look=SPOT,tamer_look_spot=V(0,7,-1.0)),
 rs("buio ancora",.7,cam((.9,2.9,-3.5),-8,0,3.9,52),DARK,tamer(-3.5,facing=0),dict(monster_light=.02),boss_seen="false"),
 rs("il nome",3.2,cam((.9,2.9,-3.5),-8,0,3.9,52,distance_to=4.6),CLEAR,tamer(-3.5,facing=0),boss("idle",1.3,(.2,7),180,.3,4),FRONT,key_power=.3,rim=1,crowd_stares_at=0,name_at=.3,crowd_hole=13,monsters=spots(-3,-2.2,4.4,-2.0,-5.4,-3.2,6.4,-3.4)),
]
SC=dict(fall=(FALL,"boss_ahead = -2.0\nboss_facing = 0.0\nmusic_at_name = true\n"),rise=(RISE,"boss_ahead = 7.0\nboss_facing = 180.0\nmusic_at_name = true\n"))
if __name__=="__main__":
    F={"fall":"zones_fall","rise":"zones_rise"}
    jobs=[]
    for a in sys.argv[1:]:                      # fall:1-4:frames
        w,r,fr=(a.split(":")+["1"])[:3]; lo,hi=(r.split("-")+[r])[:2]; jobs.append((w,lo,hi,fr))
    for w in {j[0] for j in jobs}: write(f"{WT}/data/config/{F[w]}.tres",*SC[w])
    ps=[]
    for j,(w,lo,hi,fr) in enumerate(jobs):
        d=f"{R}fall/b/{w}"; os.makedirs(d,exist_ok=True)
        for i in range(int(lo),int(hi)+1):
            for f in glob.glob(f"{d}/{i:02d}_*"): os.remove(f)
        ps.append(subprocess.Popen(["timeout","106","xvfb-run","-a","-s","-screen 0 1920x1080x24","tools/godot.sh","--path",".","--resolution","1600x900","--fixed-fps","60","res://scenes/tests/test_zones_checks.tscn","--","--only=film","--part=20","--boss=padrone",f"--which={w}",f"--first={lo}",f"--last={hi}",f"--frames={fr}",f"--shots={d}","--quit-at-end"],cwd=WT,env=dict(os.environ,XDG_CACHE_HOME=f"/tmp/xc_b{j}",LIBGL_ALWAYS_SOFTWARE="1"),stdout=open(f"{R}fall/b/l{j}.log","w"),stderr=subprocess.STDOUT))
    print([p.wait() for p in ps]); os.system(f"grep -hE 'SCRIPT ERROR|SHADER ERROR|Parse Error|Animation not' -A2 {R}fall/b/l*.log | sort | uniq -c | sort -rn | head -8")
    from PIL import Image,ImageDraw
    fs=[f for w,lo,hi,_ in jobs for i in range(int(lo),int(hi)+1) for f in sorted(glob.glob(f"{R}fall/b/{w}/{i:02d}_*"))]
    W,H=640,360; im=Image.new("RGB",(W*4,H*(-(-len(fs)//4))))
    for k,f in enumerate(fs):
        a=Image.open(f).resize((W,H)); ImageDraw.Draw(a).text((6,42),f[-13:-4],fill="yellow"); im.paste(a,(k%4*W,k//4*H))
    im.save(R+"fall/sheet.jpg",quality=86); print(im.size,len(fs))
