// Fusione: pezzi scolpiti a pixel, tagliati e buttati storti
const PX=3,LW=640,LH=360;const lc=document.createElement('canvas');lc.width=LW;lc.height=LH;const lg=lc.getContext('2d');let ID=null;
const IRON=['#0c0a10','#34323d','#6f6e79','#b4b3b8','#fbf8ee'].map(hex),GOLD=['#1a0d02','#5e3506','#b57410','#f2b62a','#fff0a8'].map(hex),DARK=['#070509','#15131a','#26232e','#3b3746','#57526a'].map(hex);
const E5={fire:['#4a0402','#a80c06','#f01a0c','#ff4a22','#ffb06a'],water:['#04164f','#0b3bb0','#1766ff','#3f9bff','#b5e4ff'],cor:['#4a0530','#a80f68','#f5269b','#ff62bb','#ffc4e6'],bolt:['#5a3a00','#c08a00','#ffd000','#ffe646','#fffbc0'],earth:['#4a2203','#a5540a','#f08a14','#ffb23e','#ffe2a0'],nature:['#04330c','#0d7a22','#1fc83c','#62ee62','#d0ffb8'],life:['#4a0204','#a80408','#f50a0a','#ff3a26','#ff9d7a'],focus:['#023244','#057a9e','#0cc4f0','#58e6ff','#d4fbff'],off:['#100e14','#1b1821','#28242f','#332e3d','#403a4c'],aria:['#1c4450','#4a93a8','#7fdcf5','#b8f2ff','#f2feff']};for(const k in E5)E5[k]=E5[k].map(hex);
function begin(){lg.clearRect(0,0,LW,LH);ID=lg.getImageData(0,0,LW,LH)}
function flush(){lg.putImageData(ID,0,0);g.imageSmoothingEnabled=false;g.drawImage(lc,0,0,1920,1080);begin()}
const setp=(x,y,c)=>{if(x<0||y<0||x>=LW||y>=LH)return;const o=(y*LW+x)*4;ID.data[o]=c[0];ID.data[o+1]=c[1];ID.data[o+2]=c[2];ID.data[o+3]=255};
const pick=(pal,v,x,y)=>pal[Math.max(0,Math.min(4,Math.round(v*4+(BAY[(y&3)*4+(x&3)]/16-.47)*.85)))];
function scan(P,fn){const Q=P.map(p=>[p[0]/PX,p[1]/PX]);const n=Q.length;let ar=0;for(let i=0;i<n;i++){const a=Q[i],b=Q[(i+1)%n];ar+=a[0]*b[1]-b[0]*a[1]}const sg=ar>0?1:-1;const xs=Q.map(p=>p[0]),ys=Q.map(p=>p[1]);
 for(let y=Math.floor(Math.min(...ys));y<=Math.max(...ys);y++)for(let x=Math.floor(Math.min(...xs));x<=Math.max(...xs);x++){const px=x+.5,py=y+.5;let ins=false,best=1e9,nx=0,ny=0;for(let i=0;i<n;i++){const a=Q[i],b=Q[(i+1)%n];if((a[1]>py)!=(b[1]>py)&&px<(b[0]-a[0])*(py-a[1])/(b[1]-a[1])+a[0])ins=!ins;const ex=b[0]-a[0],ey=b[1]-a[1],L=ex*ex+ey*ey;let t=((px-a[0])*ex+(py-a[1])*ey)/L;t=Math.max(0,Math.min(1,t));const d=Math.hypot(px-a[0]-t*ex,py-a[1]-t*ey);if(d<best){best=d;const l=Math.sqrt(L);nx=ey/l*sg;ny=-ex/l*sg}}if(ins)fn(x,y,best,nx,ny)}}
const flat=(P,c)=>{c=hex(c);scan(P,(x,y)=>setp(x,y,c))};
// pezzo scolpito: cornice smussata b, dentro smalto pieno fino a f lungo l'asse a->b
let plate=function(P,b,o={}){const fr=o.frame||IRON,pal=o.pal||E5.off,[A,B]=o.axis||[P[0],P[1]];const ax=(B[0]-A[0]),ay=(B[1]-A[1]),L=ax*ax+ay*ay;const f=o.f??1,sl=o.slant??.35,h=o.h||40;if(o.drop!==0)flat(P.map(p=>[p[0]+6,p[1]+9]),'#07050a');
 scan(P,(x,y,d,nx,ny)=>{const X0=x*PX+1.5,Y0=y*PX+1.5;if(d<b){const t=d/b,li=-(nx*.45+ny*.9)*(t<.5?1:-1);const v=.6+li*.36+(noise(x/4,y/3,o.s||1)-.5)*.34;setp(x,y,pick(fr,Math.max(.27,v),x,y));return}
  const u=((X0-A[0])*ax+(Y0-A[1])*ay)/L,w=((X0-A[0])*-ay+(Y0-A[1])*ax)/Math.sqrt(L);const e=f+(w/h-.5)*-sl*h/Math.sqrt(L);
  if(u<e){let v=.74-(w/h)*.42+(noise(x/14,y/5,(o.s||1)+4)-.5)*.16;if(d<b+1.2&&ny>0)v-=.2;if(e-u<5/Math.sqrt(L)&&f<1)v=1;setp(x,y,pick(pal,v,x,y))}else{const v=.32+(noise(x/3,y/3,(o.s||1)+9)-.5)*.5-(d<b+1.5&&ny<0?.25:0);setp(x,y,pick(o.back||DARK,v,x,y))}})}
// gemma a quattro facce nella sua montatura
let gem=function(x,y,r,pal,full=1,o={}){const R=r+7;const D=q=>[[x,y-q],[x+q*.92,y],[x,y+q],[x-q*.92,y]];if(o.drop!==0)flat(D(R+4),'#07050a');const cx=x/PX,cy=y/PX;scan(D(R),(a,b,d,nx,ny)=>{const fr=o.frame||IRON;if(d<7/PX*.72){setp(a,b,pick(fr,.55-(nx*.4+ny*.85)*.45,a,b));return}const dx=a+.5-cx,dy=b+.5-cy;let v=dy<0?(dx<0?1:.62):(dx<0?.5:.22);if(!full)v*=.5;setp(a,b,pick(full?pal:DARK,v,a,b))})}
const rot=(P,cx,cy,a)=>P.map(([x,y])=>{const c=Math.cos(a),s=Math.sin(a);return[cx+(x-cx)*c-(y-cy)*s,cy+(x-cx)*s+(y-cy)*c]});
// lama: da (x,y) lunga w alta h, punta tagliata, storta di a
const lama=(x,y,w,h,a,t=26,b=0)=>rot([[x,y],[x+w-t,y],[x+w,y+h],[x+b,y+h]],x,y,a);
const Gz=(t,x,y,sz,c=WH,al='left',o={})=>{g.save();g.translate(x,y);if(o.r)g.rotate(o.r);g.font=sz+'px '+(o.f||'Gze');g.textAlign=al;if(o.sh!==0){g.fillStyle='#07050a';const q=o.sh||Math.max(2,sz*.055);g.fillText(t,q,q);g.fillText(t,q*.5,q*1.4)}g.fillStyle=c;g.fillText(t,0,0);g.restore()};
const gw=(t,sz,f='Gze')=>{g.font=sz+'px '+f;return g.measureText(t).width};
function shard(P,c='#0b0910'){flat(P,c)}
// muso ritagliato con ombra netta
function cut(k,b,x,y,w,o={}){const h=w*b[3]/b[2];if(o.sil!==0){head2(k,b,x+7,y+8,w,h,{...o,flt:'brightness(0)'})}head2(k,b,x,y,w,h,o)}
function head2(k,b,x,y,w,h,o){g.save();if(o.clip){g.beginPath();o.clip.forEach((p,i)=>i?g.lineTo(...p):g.moveTo(...p));g.clip()}g.imageSmoothingEnabled=false;if(o.flt)g.filter=o.flt;g.translate(x,y);if(o.r)g.rotate(o.r);if(o.flip)g.scale(-1,1);g.drawImage(IM[k],...b,-w/2,-h/2,w,h);g.restore()}
const FB={fire:['furetto_mascherato3',[0,40,160,150],204,'fire'],cor:['tasso_occhi3',[14,0,140,112],180,'cor'],water:['medusa_ciclope3',[2,14,250,175],206,'water'],bolt:['lemure3',[30,0,200,256],170,'bolt'],fire1:['furetto_mascherato1',[0,0,256,256],176,'fire'],water1:['medusa_ciclope1',[0,0,256,256],176,'water'],earth1:['talpa_geode1',[0,0,256,256],178,'earth']};
function tamer(o){
 shard([[-10,-10],[850,-10],[772,36],[560,84],[590,128],[470,168],[440,214],[262,176],[220,264],[90,276],[-10,220]]);
 plate(lama(150,36,620,58,-.035,50),3.6,{pal:E5.life,f:o.life,s:3,h:58,axis:[[232,33],[748,15]]});plate(lama(160,106,400,42,-.035,36),3.4,{pal:E5.focus,f:o.foc,s:5,h:42,axis:[[238,103],[540,92]]});
 plate([[122,2],[242,122],[122,242],[2,122]],6,{pal:o.life<.4?E5.life:E5.earth,s:7,axis:[[4,122],[242,122]],h:240});
 [0,1].forEach(i=>{const r=(o.res||[])[i];gem(300+i*74,176,27,r?E5[r[1]]:E5.off,1,{drop:0})});flush();
 cut(o.face,[20,o.face=='hat'?14:30,230,o.face=='hat'?200:190],124,o.face=='hat'?100:106,236,{clip:[[-20,-60],[270,-60],[242,122],[122,226],[16,122]]});
 (o.res||[]).forEach((r,i)=>r&&spr(r[0],300+i*74,202,60));
 Gz(o.lifeN,700,82,92,WH,'right',{r:-.035});Gz(o.focN,506,136,60,WH,'right',{r:-.035});Gz('livello '+o.lv,(o.res?.length||2)*0+440,188,30,'#ffe15a','left',{r:-.035})}
function squad(o){const n=o.sq.length,st=o.st||(n>3?326:366),x0=36,DY=[0,14,-8,8],bw=st-150;
 o.sq.forEach((m,i)=>{const F=FB[m.e],x=x0+i*st,y=926+DY[i],a=-.06,dim=m.ko||m.off,pal=m.ko?E5.off:m.off?E5[F[3]].map(c=>c.map(v=>v*.42|0)):E5[F[3]];
  shard([[x-20,y-52],[x+132,y-96],[x+150,y-40],[x+126,y+112],[x-34,y+96]],dim?'#3a3646':'#fbf8ee');
  shard([[x-8,y-36],[x+118,y-76],[x+160,y-50],[x+st-46,y-62],[x+st-70,y-22],[x+st-14,y+4],[x+st-54,y+58],[x+226,y+84],[x+190,y+122],[x+104,y+104],[x-20,y+108]]);
  plate(lama(x+112,y+34,bw+6,46,a,34,8),3.6,{pal,f:m.ko?0:m.l,s:11+i,h:46,axis:[[x+150,y+32],[x+112+bw-22,y+22]]});
  m.cd.forEach((q,j)=>gem(x+158+j*39,y+96-j*3+(j%2?6:0),15,m.off?E5.off:E5.aria,q&&!m.ko,{drop:0}))});flush();
 o.sq.forEach((m,i)=>{const F=FB[m.e],x=x0+i*st,y=926+DY[i],w=F[2],h=w*F[1][3]/F[1][2];
  cut(F[0],F[1],x+(m.e=='fire'?80:66),y+100-h/2,w,{r:-.03,clip:[[x-60,y-240],[x+190,y-240],[x+168,y+20],[x+134,y+104],[x-60,y+106]],flt:m.ko?'grayscale(1) brightness(.45)':m.off?'brightness(.42)':null});
  Gz(m.ko?'a terra':m.hp+'',x+st-66,y+18,m.ko?50:80,m.ko||m.l<.35?'#ff5a3a':m.off?'#8d8799':WH,'right',{r:-.06})});
 begin();o.sq.forEach((m,i)=>gem(x0+i*st+2,926+DY[i]+88,27,dimp(m),1));flush();o.sq.forEach((m,i)=>Gz(i+1+'',x0+i*st+1,926+DY[i]+105,50,WH,'center',{sh:3}))}
const dimp=m=>m.off||m.ko?E5.off:E5[FB[m.e][3]];
function xpbar(f){flat([[0,1062],[1920,1062],[1920,1080],[0,1080]],'#0b0910');flat([[0,1068],[1920*f,1068],[1920*f,1080],[0,1080]],'#ffd000');flush()}
function disc(o={}){const cx=1776,cy=136,r=112;shard([[1640,-10],[1930,-10],[1930,270],[1850,262],[1800,286],[1700,240],[1628,120]]);const N=[];for(let i=0;i<12;i++){const a=i/12*6.283+.2,q=r+(hash(i,3,5)-.5)*14;N.push([cx+Math.cos(a)*q,cy+Math.sin(a)*q])}plate(N,6,{pal:DARK,s:31,axis:[[cx-r,cy],[cx+r,cy]],h:220});flat([[cx,cy+6],[cx-58,cy-84],[cx+58,cy-84]],'#3f3a55');const f=rnd(9);for(let i=0;i<70;i++){const a=f()*6.3,d=22+f()*66;const x=cx+Math.cos(a)*d,y=cy+Math.sin(a)*d;flat([[x,y],[x+6,y],[x+6,y+6],[x,y+6]],'#b36bff')}flat([[cx,cy-14],[cx+11,cy+11],[cx,cy+5],[cx-11,cy+11]],'#fbf8ee');(o.m||[[-2.45,'water'],[-1.35,'cor'],[-.35,'earth'],[1.05,'nature']]).forEach(([a,e])=>gem(cx+Math.cos(a)*(r-3),cy+Math.sin(a)*(r-3),14,E5[e]));flush();Gz(o.t||'19:36',1640,204,66,WH,'right',{r:-.03})}
function allout(f){const P=[[1400,948],[1930,908],[1930,1048],[1376,1056]];shard([[1372,926],[1470,900],[1500,930],[1930,884],[1930,1070],[1350,1074]],f>=1?'#fbf8ee':'#0b0910');plate(P,5,{pal:E5.bolt,f,s:41,h:130,frame:f>=1?GOLD:IRON,axis:[[1400,948],[1920,908]]});gem(1398,930,36,E5.life,1);flush();Gz('Q',1397,949,54,WH,'center',{sh:3});Gz('ALL-OUT',1892,1028,112,f>=1?'#120b02':WH,'right',{r:-.045,sh:f>=1?.01:6})}
function place(t,n,f,sub,e='fire',o={}){const sz=o.sz||80,w=Math.max(500,gw(t,sz)+230),x=o.x||840,y=26,iw=gw(t[0],sz)+8;shard([[x-34,y-2],[x+120,y-40],[x+w-60,y-40],[x+w+56,y+14],[x+w-6,y+122],[x+w*.62,y+126],[x+w*.55,y+146],[x+20,y+140]]);
 plate(lama(x-6,y+84,w+10,44,-.02,38,12),3.6,{pal:E5[e],f,s:51,h:44});shard(rot([[x-14,y-6],[x+iw-8,y-12],[x+iw-2,y+82],[x-18,y+88]],x,y+40,-.05),'#fbf8ee');flush();
 Gz(t[0],x-4,y+72,sz,'#0b0910','left',{r:-.02,sh:.01});Gz(t.slice(1),x+iw+2,y+70,sz,WH,'left',{r:-.02});Gz(n,x+w+2,y+68,92,o.nc||'#ff4326','right',{r:-.02});if(sub)Gz(sub,x+34,y+166,36,'#ffe15a','left',{r:-.02})}

function avviso(k,b,t,s,y=372,x=1392){shard([[x+16,y-34],[x+110,y-58],[1930,y-66],[1930,y+74],[x+130,y+84],[x+84,y+66],[x-16,y+76]],'#fbf8ee');shard([[x+38,y-24],[x+116,y-46],[1930,y-54],[1930,y+62],[x+134,y+70],[x+92,y+52],[x+12,y+62]]);flush();Gz(t,x+160,y+4,44,WH,'left',{r:-.02});Gz(s,x+164,y+44,30,'#8fdcff','left',{r:-.02});cut(k,b,x+62,y-2,170,{r:-.08})}
function strillo(t,s,y=790){const w=gw(t,96)+gw(s,42)+110,x=960-w/2;shard([[x-40,y-70],[x+90,y-104],[x+w,y-112],[x+w+50,y-60],[x+w+10,y+34],[x+70,y+52],[x-20,y+36]]);plate(rot([[x,y-70],[x+w,y-76],[x+w-24,y+16],[x+18,y+24]],960,y,-.02),5,{pal:E5.bolt,s:61,h:92,frame:GOLD});flush();Gz(t,x+40,y,96,'#120b02','left',{r:-.03,sh:.01});Gz(s,x+w-44,y-10,42,'#120b02','right',{r:-.03,sh:.01})}
