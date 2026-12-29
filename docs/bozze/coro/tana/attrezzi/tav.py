import sys,os,subprocess,glob,json
R="/tmp/claude-0/s/012365472080/scratchpad/b/"; W="/home/user/MonsterSurvivors"; sys.path.insert(0,W+"/tools"); sys.path.insert(0,R)
import padrone_scene as P, scene
from PIL import Image,ImageDraw
def write(name,shots,tail):
    out=P.HEAD+"\n"; coro=[]
    for i,(n,d) in enumerate(shots,1):
        d=dict(d); coro.append(d.pop("coro",{}))
        out+='[sub_resource type="Resource" id="shot%d"]\nscript = ExtResource("2")\n'%i+"".join("%s = %s\n"%(k,v if isinstance(v,str) else "%g"%v) for k,v in d.items())+"\n"
    out+='[resource]\nscript = ExtResource("1")\nshots = Array[ExtResource("2")]([%s])\n'%", ".join('SubResource("shot%d")'%i for i in range(1,len(shots)+1))+tail
    open(f"{W}/tmp_c5/s_{name}.tres","w").write(out)
    json.dump(dict(scene=f"res://tmp_c5/s_{name}.tres",falls=name=="fall",coro=coro),open(f"{R}{name}.json","w"))
jobs=[]
for a in sys.argv[1:]:
    w,r=a.split(":"); lo,hi=(r.split("-")+[r])[:2]; jobs.append((w,int(lo),int(hi)))
for w in {j[0] for j in jobs}: write(w,*scene.SC[w])
ps=[]
for j,(w,lo,hi) in enumerate(jobs):
    d=R+w; os.makedirs(d,exist_ok=True)
    for i in range(lo,hi+1):
        for f in glob.glob(f"{d}/{i:02d}.*"): os.remove(f)
    ps.append(subprocess.Popen(["timeout","110","xvfb-run","-a","-s","-screen 0 1920x1080x24","tools/godot.sh","--path",".","--resolution","1600x900","--fixed-fps","60","res://tmp_c5/tana.tscn","--","--only=film","--boss=coro","--what=board",f"--plan={R}{w}.json",f"--first={lo}",f"--last={hi}",f"--shots={d}","--quit-at-end"],cwd=W,stdout=open(f"{R}l{j}.log","w"),stderr=subprocess.STDOUT))
print([p.wait() for p in ps]); os.system(f"grep -hE 'SCRIPT ERROR|SHADER ERROR|Parse Error' -A2 {R}l*.log | sort | uniq -c | sort -rn | head -8")
fs=[f for w,lo,hi in jobs for i in range(lo,hi+1) for f in sorted(glob.glob(f"{R}{w}/{i:02d}.*"))]
A,H=800,450; im=Image.new("RGB",(A*2,H*(-(-len(fs)//2))))
for k,f in enumerate(fs):
    a=Image.open(f).convert("RGB").resize((A,H)); ImageDraw.Draw(a).text((8,42),f[-12:-4],fill="yellow"); im.paste(a,(k%2*A,k//2*H))
im.save(R+"sheet.jpg",quality=86); print(im.size,len(fs))
