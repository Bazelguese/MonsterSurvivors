import re,subprocess,sys,glob,os
S="/tmp/claude-0/s/030121839073/scratchpad/padrone"; WT="/tmp/claude-0/s/030121839073/scratchpad/pad_wt"
P=WT+"/data/config/zones_entrance.tres"
W=lambda *a:"Vector%d(%s)"%(len(a),", ".join("%g"%x for x in a))
C=lambda *a:"Color(%s, 1)"%", ".join("%g"%x for x in a)
Q=lambda *a:"PackedVector2Array(%s)"%", ".join("%g"%x for x in a)
def B(**k): return "Dictionary[String, Vector3]({%s})"%", ".join('"%s": %s'%(n,W(*v)) for n,v in k.items())
M=lambda n:'&"%s"'%n
AHEAD,SPOT,BOSS,HAND,TAMER=range(5)
def write(shots):
    s=subprocess.run(["git","-C",WT,"show","HEAD:data/config/zones_entrance.tres"],capture_output=True,text=True).stdout
    out=s[:s.index("[sub_resource")]; tail=s[s.index("[resource]"):]
    for i,(n,d) in enumerate(shots,1):
        out+='[sub_resource type="Resource" id="shot%d"]\nresource_name = "%s"\nscript = ExtResource("2")\n'%(i,n)
        for k,v in d.items(): out+="%s = %s\n"%(k,v if isinstance(v,str) else str(v))
        out+="\n"
    tail=re.sub(r"shots = .*",lambda m:"shots = Array[ExtResource(\"2\")]([%s])"%", ".join('SubResource("shot%d")'%i for i in range(1,len(shots)+1)),tail)
    open(P,"w").write(out+tail)
def shoot(n,pick=None,frames=1,res="1600x900",extra=(),jobs=4,out="tav",cols=3,w=640):
    pick=pick or list(range(1,n+1)); os.makedirs(f"{S}/{out}",exist_ok=True)
    groups=[pick[k::jobs] for k in range(jobs)]; groups=[g for g in groups if g]
    # le foto vogliono un tratto continuo: ogni lancio fa un pezzo di fila
    k=-(-len(pick)//jobs); groups=[pick[i:i+k] for i in range(0,len(pick),k)]
    ps=[]
    for j,g in enumerate(groups):
        env=dict(os.environ,XDG_CACHE_HOME=f"{S}/c{j}",LIBGL_ALWAYS_SOFTWARE="1")
        for i in g:
            for f in glob.glob(f"{S}/{out}/ingresso_{i:02d}_*"): os.remove(f)
        ps.append(subprocess.Popen(["timeout","108","xvfb-run","-a","-s","-screen 0 1920x1080x24","tools/godot.sh","--path",".","--resolution",res,"--fixed-fps","60","res://scenes/tests/test_zones_checks.tscn","--","--only=film","--part=8",f"--first={g[0]}",f"--last={g[-1]}",f"--shots={S}/{out}",f"--frames={frames}","--quit-at-end",*extra],cwd=WT,env=env,stdout=open(f"{S}/{out}/l{j}.log","w"),stderr=subprocess.STDOUT))
    for p in ps: p.wait()
    print([p.returncode for p in ps]); os.system(f"grep -hE 'SCRIPT ERROR|SHADER ERROR|Parse Error|Invalid' -A2 {S}/{out}/l*.log | sort | uniq -c | sort -rn | head -12")
    from PIL import Image,ImageDraw
    fs=[f for i in pick for f in sorted(glob.glob(f"{S}/{out}/ingresso_{i:02d}_*"))]
    h=w*9//16; im=Image.new("RGB",(w*cols,h*(-(-len(fs)//cols))))
    for k,f in enumerate(fs):
        a=Image.open(f).resize((w,h)); ImageDraw.Draw(a).text((6,42),os.path.basename(f)[9:13],fill="yellow"); im.paste(a,(k%cols*w,k//cols*h))
    im.save(f"{S}/{out}.jpg",quality=87); print(im.size)
