"""scrivi.py variante cartella: i due modelli coi corpi nuovi, fermi in posa"""
import sys; from varianti import *; import io; from PIL import Image
import padrone_rig as pr, padrone_strikes as pv
k,out=sys.argv[1:3]
for p in ("up","down"):
    m,sh=get(p,k); clips={n:([{} for _ in range(max(2,int(round(c[1]*30))+1))],c[2]) for n,c in pv.CLIPS[p].items()}
    b=io.BytesIO(); Image.fromarray(sh).save(b,"PNG"); mc.write_glb("%s/art/padrone/padrone_%s.glb"%(out,p),m,b.getvalue(),clips,30,name="Padrone",every=True); print(p,k)
