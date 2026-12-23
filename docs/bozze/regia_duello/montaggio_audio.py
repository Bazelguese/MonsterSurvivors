import subprocess
W=[(1.05,1.12,.3),(9.75,9.80,.12),(9.80,9.95,.5),(10.55,10.62,.1),(10.62,11.0,.42),(14.6,14.66,.1),(14.66,14.95,.4)]
c=0;n=0;T=[]
while c<=16.5:
    r=next((w[2] for w in W if w[0]<=c<w[1]),1); c+=r/30; n+=1; T.append((c,n/30))
rt=lambda s: next((b for a,b in T if a>=s),T[-1][1])
D='/home/user/MonsterSurvivors/audio/'
ev=[(.55,'elite_warning',0),(1.05,'elite_impact',2),(1.1,'announce',0),(3.05,'focus_open',-2),(4.15,'menu_move',-2),(4.8,'menu_move',-2),(5.55,'monster_swap',0),(6.02,'attack_neutral',-6),(6.9,'menu_move',-2),(7.72,'menu_select',0),(7.85,'technique_queued',0),(8.3,'technique_fire',-3),(8.74,'cut_in',2),(9.36,'attack_fire',0),(9.76,'hit_weak',2),(9.8,'attack_fire',-2),(10.2,'attack_air',-4),(10.56,'burst_finale',2),(10.56,'technique_fire',1),(10.66,'reaction',0),(11.62,'attack_neutral',-6),(12.35,'announce',-3),(12.72,'attack_neutral',-8),(13.0,'elite_warning',0),(13.5,'duel_ring',0),(13.76,'elite_impact',1),(13.9,'attack_corruption',-2),(14.6,'duel_parry',3),(15.03,'elite_knockdown',0)]
a=['ffmpeg','-v','error','-y','-framerate','30','-pattern_type','glob','-i','hi/*.jpg']; f=[]; m=[]
for t,s,g in ev:
    a+=['-i',f'{D}sfx/{s}.wav']; k=len(m)+1; ms=int(rt(t)*1000); f.append(f'[{k}:a]aresample=48000,aformat=channel_layouts=stereo,volume={g-4}dB,adelay={ms}|{ms}[a{k}]'); m.append(f'[a{k}]')
for i in (1,2,3,4,5):
    a+=['-ss','25.6','-i',f'{D}music/battle_{i}.ogg']; k=len(m)+1; st=int(rt(1.1)*1000); f.append(f'[{k}:a]aresample=48000,aformat=channel_layouts=stereo,atrim=0:22,volume=-13dB,adelay={st}|{st}[a{k}]'); m.append(f'[a{k}]')
L=T[-1][1]
f.append(''.join(m)+f'amix=inputs={len(m)}:normalize=0:duration=longest,alimiter=limit=0.9,afade=t=out:st={L-1.2:.2f}:d=1.1,atrim=0:{L:.2f}[o]')
a+=['-filter_complex',';'.join(f),'-map','0:v','-map','[o]','-c:v','libx264','-preset','veryfast','-crf','20','-maxrate','12M','-bufsize','20M','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-movflags','+faststart','m/out/A3_girata_nel_motore.mp4']
subprocess.run(a,check=True); print(L,rt(9.75),rt(14.6))
