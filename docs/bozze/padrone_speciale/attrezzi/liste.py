import sys
V=lambda x,y,z:f"Vector3({x},{y},{z})"
def shot(n,clip,far,at,d,**k):
    e={"n":f'"{n}"',"clip":f'"{clip}"',"far":far,"at":V(*at),"d":d}
    for q,v in k.items():
        e[q]=f'"{v}"' if isinstance(v,str) else ("true" if v is True else "false" if v is False else V(*v) if isinstance(v,tuple) else "["+", ".join(V(*x) if isinstance(x,tuple) else ('"%s"'%x if isinstance(x,str) else str(x)) for x in v)+"]" if isinstance(v,list) else v)
    return "{"+", ".join(f'"{a}": {b}' for a,b in e.items())+"}"
exec(open(sys.argv[1]).read())
for k,l in SETS.items(): open(f"{sys.argv[2]}/l{k}.txt","w").write("["+",\n".join(l)+"]")
