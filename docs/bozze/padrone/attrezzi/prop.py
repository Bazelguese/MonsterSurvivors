"""Cambia le proporzioni del modello già scolpito: ossa al loro posto nuovo, pelle che le segue."""
import sys,pickle; sys.path[:0]=["/home/user/MonsterSurvivors/tools"]
import numpy as np, copy
import model_core as mc
from padrone_rig import between
from sculpt_core import V
S="/tmp/claude-0/s/012365472080/scratchpad/"
KID=dict(hips="spine",spine="chest",chest="neck1",neck1="neck2",neck2="head",tail1="tail2",tail2="tail3",tail3="tail4",scarf1="scarf2")
for s in "LR": KID.update({a+s:b+s for a,b in (("arm","fore"),("fore","hand"),("thigh","shin"),("shin","hock"),("hock","foot"),("hand","fingers"),("fingers","tips"))})
def warp(m,new,fat,keep=()):
    """new: {osso: posto}; fat: {osso: spessore (x,y,z) o numero}. Chi non è detto segue il padre. keep: ossa che non si girano né allungano."""
    m=copy.copy(m); r=dict(zip(m.names,m.rest)); at={}; M={}
    dad={n:(m.names[p] if p>=0 else None) for n,p in zip(m.names,m.parents)}
    def f(n):
        v=fat.get(n,1.); return np.diag(v) if np.ndim(v) else np.eye(3)*v
    for n in m.names:
        if n in new: at[n]=V(*new[n])
        elif dad[n] is None: at[n]=r[n]
        else: at[n]=None
    for n in m.names:
        d=dad[n]
        if at[n] is None: at[n]=at[d]+f(d)@(r[n]-r[d]) if d!="root" else r[n]
    for n in m.names:
        k=KID.get(n); T=f(n)
        if k and n not in keep:
            a,b=r[k]-r[n],at[k]-at[n]; R=between(a,b); u=a/np.linalg.norm(a)
            t=fat.get(n,1.); t=np.asarray(t if np.ndim(t) else (t,)*3,float)
            along=np.outer(u,u); D=np.diag(t); T=R@(along*(np.linalg.norm(b)/np.linalg.norm(a))+(np.eye(3)-along)@D@(np.eye(3)-along))
        M[n]=T
    P=np.zeros_like(m.pos)
    for c in range(m.joints.shape[1]):
        for i,n in enumerate(m.names):
            w=m.joints[:,c]==i
            if w.any(): P[w]+=m.amounts[w,c][:,None]*(at[n]+(m.pos[w]-r[n])@M[n].T)
    m.pos=P; m.rest=np.array([at[n] for n in m.names])
    a,b,c=(P[m.tris[:,k]] for k in range(3)); fn=np.cross(b-a,c-a); N=np.zeros_like(P)
    # normali: per punto coincidente e normale simile a prima
    for k in range(3): np.add.at(N,m.tris[:,k],fn)
    key=np.unique(np.c_[m.pos.round(4),m.normal.round(2)],axis=0,return_inverse=True)[1].ravel(); G=np.zeros((key.max()+1,3)); np.add.at(G,key,N); N=G[key]
    m.normal=N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
    return m
def sides(d): return {k+s:(v if np.ndim(v)==0 or not isinstance(v,tuple) or len(v)!=3 else (v[0]*(1 if s=="L" else -1),v[1],v[2])) for k,v in d.items() for s in "LR"}
def both(d): return {k+s:v for k,v in d.items() for s in "LR"}
if __name__=="__main__":
    for p in ("up","down"):
        m,sh=pickle.load(open(S+"m_%s.pkl"%p,"rb"))
        for n,x in zip(m.names,m.rest): print(p,n,x.round(2))
