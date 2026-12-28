# scatti: boss -> nome, posa, giro, punto, distanza, inclinazione camera, giro camera, fov, squadra
import sys
S = dict(ponte=.78, cavaliere=.60, capofila=.74, richiamo=.76, padrone=.84, cercatore=.84)
SP = dict(ponte=.66, cavaliere=.62, capofila=.74, richiamo=.72, padrone=.82, cercatore=.70)
J = dict(
 ponte=[("hero","calm",18,"0,4.2,0",19,0,-48,38,0),("back","calm",74,"0,4.2,0",20,1,-52,38,0),("face","calm",6,"-3.0,4.4,0",7.4,0,-52,38,0),("order","order",14,"-1.0,4.2,2",21,1,-52,38,0),("split","split",12,"-.4,4.9,0",15.5,0,-52,38,0),("down","down",12,"0,1.6,0",18,8,-54,38,0)],
 cavaliere=[("hero","calm",18,"0,4.1,0",18.5,0,-48,38,0),("back","split",150,"0,3.8,0",18,6,-54,38,0),("face","calm",10,"0,6.9,0",7.4,0,-52,38,0),("order","order",16,"-.6,4.1,1.2",19,1,-52,38,0),("split","split",14,"0,3.8,.6",18,1,-52,38,0),("down","down",14,"0,2.0,.4",18,8,-54,38,0)],
 capofila=[("hero","calm",10,"0,4.3,0",19,0,-48,38,0),("back","calm",98,"0,4.3,0",19,2,-54,38,0),("face","calm",4,"-.4,5.7,0",8.4,0,-52,38,0),("order","order",10,"-1.0,4.4,1.8",20,1,-52,38,0),("split","split",10,"0,4.4,0",19,0,-52,38,0),("down","down",16,"0,2.0,.6",17,8,-54,38,0)],
 richiamo=[("hero","calm",14,"0,4.3,0",19,0,-48,38,0),("back","calm",142,"0,4.3,0",19,2,-54,38,0),("face","calm",12,"-1.2,6.3,0",9.0,0,-52,38,0),("order","order",16,"-.8,4.2,2",20,1,-52,38,0),("split","split",10,"0,4.4,.8",20,0,-52,38,0),("down","down",14,"0,2.0,.8",18,5,-54,38,0)],
 padrone=[("hero","calm",36,"0,4.3,0",19,0,-48,38,0),("back","calm",112,"0,4.3,0",19,2,-54,38,0),("face","calm",38,"-1.4,6.6,0",8.0,0,-52,38,0),("order","order",30,"-.8,4.4,1.4",20,1,-52,38,0),("split","split",48,"-.6,4.0,0",20,0,-52,38,0),("down","down",14,"0,1.6,1",17,8,-54,38,0)],
 cercatore=[("hero","calm",46,"0,4.0,0",19,0,-48,38,0),("back","calm",78,"0,4.0,0",19,1,-54,38,0),("face","split",10,"-2.4,5.4,0",9.0,0,-52,38,0),("order","order",44,"-.8,4.0,1.4",20,1,-52,38,0),("split","split",22,"0,4.5,.6",21,0,-52,38,0),("down","down",12,"0,1.6,1",18,8,-54,38,0)])
if __name__ == "__main__":
    for a in sys.argv[1:]:
        b, _, only = a.partition(":")
        for n, p, g, at, d, t, r, f, sq in J[b]:
            if only and n not in only.split("+"): continue
            d = round(d * (1.0 if n == "face" else .80), 2); print("%s_%s:%s_%s@%s:%s:%s:%s:%s:%s:%s:%s" % (b, n, b, p, (SP if p == "split" else S)[b], g, ",".join(str(float(q)) for q in at.split(",")), d, t, r, f, sq))
        if not only or "wide" in only: print("%s_wide:%s_calm@%s:-6:wide" % (b, b, S[b])); print("%s_wide2:%s_split@%s:-6:wide" % (b, b, SP[b]))
