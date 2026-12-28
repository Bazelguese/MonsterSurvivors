# scatti: boss -> nome, posa, giro, punto, distanza, inclinazione camera, giro camera, fov, squadra
import sys
S = dict(telo=.80, tavolata=.88, gregge=.82, ruota=.84, matrioska=.80, voliera=.78)
SP = dict(tavolata=.57, gregge=.68, ruota=.78, voliera=.68, matrioska=.78, telo=.80)
J = dict(
 telo=[("hero","calm",0,"0,4.5,0",18,0,-48,38,0),("back","calm",158,"0,4.0,0",20,3,-54,38,0),("face","split",0,"-1.0,5.4,2.6",9.5,0,-52,38,0),("order","order",0,"0,4.5,0",19,1,-50,38,0),("split","split",0,"-.4,3.9,1",20,1,-52,38,0),("down","down",0,"-.2,2.0,0",18,6,-54,38,0)],
 tavolata=[("hero","calm",22,"0,3.6,0",20,3,-48,38,0),("back","split",150,"0,4.7,0",22,2,-54,38,0),("face","calm",16,"-2.6,4.3,1.6",6.4,3,-52,38,0),("order","order",16,"-1.0,3.2,1.5",21,4,-52,38,0),("split","split",0,"0,4.9,0",23,0,-52,38,0),("down","down",14,"0,2.0,0",20,8,-54,38,0)],
 gregge=[("hero","calm",0,"0,4.0,0",18.5,0,-48,38,0),("back","calm",172,"0,4.0,0",19,3,-54,38,0),("face","calm",-4,"0,5.0,2.8",7.0,0,-52,38,0),("order","order",8,"-2.6,3.6,2",23,2,-52,38,0),("split","split",0,"0,4.4,0",21,0,-52,38,0),("down","down",0,"0,1.9,0",18,6,-54,38,0)],
 ruota=[("hero","calm",4,"0,4.8,0",19,0,-48,38,0),("back","calm",62,"0,4.2,0",19,3,-54,38,0),("face","calm",-4,"0,5.4,1.2",6.6,0,-52,38,0),("order","order",14,"-1.8,4.0,1.5",22,1,-52,38,0),("split","split",0,"0,4.6,0",20,0,-52,38,0),("down","down",0,"1.0,3.2,0",20,6,-54,38,0)],
 matrioska=[("hero","calm",24,"0,4.2,0",18.5,0,-48,38,0),("back","split",6,"-2.6,.9,4.4",5.2,3,-52,38,0),("face","calm",20,"0,4.0,2.0",8.6,0,-52,38,0),("order","order",10,"-1.6,5.6,1",31,0,-52,38,0),("split","split",10,"0,3.9,0",20.5,1,-52,38,0),("down","down",0,"0,2.2,0",19,6,-54,38,0)],
 voliera=[("hero","calm",8,"0,4.2,0",18,0,-48,38,0),("back","calm",150,"0,4.6,0",20,3,-54,38,0),("face","calm",4,"-.3,4.6,1.6",6.4,0,-52,38,0),("order","order",8,"-2.2,4.0,2",22,1,-52,38,0),("split","split",0,"0,4.5,0",22,0,-52,38,0),("down","down",0,".8,2.5,0",20,6,-54,38,0)])
if __name__ == "__main__":
    for a in sys.argv[1:]:
        b, _, only = a.partition(":")
        for n, p, g, at, d, t, r, f, sq in J[b]:
            if only and n not in only.split("+"): continue
            d = round(d * (1.0 if n == "face" else .80), 2); print("%s_%s:%s_%s@%s:%s:%s:%s:%s:%s:%s:%s" % (b, n, b, p, (SP if p == "split" else S)[b], g, ",".join(str(float(q)) for q in at.split(",")), d, t, r, f, sq))
        if not only or "wide" in only: print("%s_wide:%s_calm@%s:-6:wide" % (b, b, S[b])); print("%s_wide2:%s_split@%s:-6:wide" % (b, b, SP[b]))
