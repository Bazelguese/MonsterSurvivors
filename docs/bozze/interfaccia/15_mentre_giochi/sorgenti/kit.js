const Q=location.href.replace(/[^/]*$/,''),A=Q+'../../../../../art/',H=Q;
const BONE='#ecd9b6',DIM='#b5a88e',INK='#0b0707',OC='#e8902a',RED='#d8442e',COLD='#a9cfdc';
const EL={fire:'#ee6a4a',water:'#6d9fe8',earth:'#d39a4f',nature:'#8cc07a',air:'#a9d3e6',bolt:'#e6c24c',metal:'#a9b2bf',cor:'#d982b0'};
const DY=['#451d08','#80400d','#c76611','#ed8c1f'],DYD=['#2a1307','#4a240a','#6e3a0e','#8a4a12'],RAW=['#1a131a','#2a2128','#3a2f36','#4a3d44'];
const cv=document.getElementById('c'),g=cv.getContext('2d');const IM={};
const load=(k,u)=>new Promise(r=>{const i=new Image();i.onload=()=>{IM[k]=i;r()};i.onerror=()=>{console.log('MANCA '+u);r()};i.src=u});
function rnd(s){let t=s*7919+13;return()=>{t=(t*16807+11)%2147483647;return t/2147483647}}
function hash(x,y,s){let h=Math.sin(x*127.1+y*311.7+s*74.7)*43758.5453;return h-Math.floor(h)}
function noise(x,y,s){const a=Math.floor(x),b=Math.floor(y),u=x-a,v=y-b,f=t=>t*t*(3-2*t);const U=f(u),V=f(v);const p=hash(a,b,s),q=hash(a+1,b,s),r=hash(a,b+1,s),w=hash(a+1,b+1,s);return p+(q-p)*U+(r-p)*V+(p-q-r+w)*U*V}
const BAY=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5];const hex=h=>[1,3,5].map(i=>parseInt(h.slice(i,i+2),16));
function tex(w,h,s,pal,px=3,k=1){const W=Math.ceil(w/px),Hh=Math.ceil(h/px),c=document.createElement('canvas');c.width=W;c.height=Hh;const q=c.getContext('2d'),d=q.createImageData(W,Hh),P=pal.map(hex);
 for(let y=0;y<Hh;y++)for(let x=0;x<W;x++){let v=noise(x/22,y/9,s)*.6+noise(x/7,y/5,s+3)*.4;v=.5+(v-.5)*1.5*k+(.5-y/Hh)*.35;v=v*3+(BAY[(y&3)*4+(x&3)]/16-.5)*.9;const i=Math.max(0,Math.min(3,Math.round(v)));const o=(y*W+x)*4;d.data[o]=P[i][0];d.data[o+1]=P[i][1];d.data[o+2]=P[i][2];d.data[o+3]=255}
 q.putImageData(d,0,0);c.px=px;return c}
function put(t,x,y){g.imageSmoothingEnabled=false;g.drawImage(t,x,y,t.width*t.px,t.height*t.px)}
// nastro di stoffa: linea centrale, larghezza, quanto è tinto
function ribbon(x0,x1,mid,wid,o={}){const s=o.seed||1,pal=o.pal||DY,raw=o.raw||RAW,fr=o.frac??1;const T=[],B=[];for(let x=x0;x<=x1;x+=5){const j=noise(x/9,1,s)*5-2.5+(hash(x,2,s)>.93?4:0),k=noise(x/9,7,s)*5-2.5-(hash(x,5,s)>.93?4:0);T.push([x,mid(x)-wid(x)/2+j]);B.push([x,mid(x)+wid(x)/2+k])}
 const path=()=>{g.beginPath();T.forEach((p,i)=>i?g.lineTo(...p):g.moveTo(...p));B.slice().reverse().forEach(p=>g.lineTo(...p));g.closePath()};
 let mi=1e9,ma=-1e9;[...T,...B].forEach(p=>{mi=Math.min(mi,p[1]);ma=Math.max(ma,p[1])});
 g.save();g.translate(4,7);path();g.fillStyle='rgba(0,0,0,.55)';g.fill();g.restore();
 // frange
 const m=mid(x1),w=wid(x1);if(o.fringe!==0){for(let i=0;i<w/6;i++){const y=m-w/2+3+i*6,l=16+hash(i,3,s)*26;g.strokeStyle=fr<1?raw[2]:pal[1];g.lineWidth=3;g.beginPath();g.moveTo(x1-3,y);g.lineTo(x1+l,y+hash(i,9,s)*8-4);g.stroke()}}
 g.save();path();g.clip();put(tex(x1-x0+12,ma-mi+6,s,raw,3,.7),x0,mi-2);
 if(fr>0){const xe=x0+(x1-x0)*fr;g.save();g.beginPath();g.moveTo(x0-9,mi-9);if(fr>=1){g.lineTo(x1+9,mi-9);g.lineTo(x1+9,ma+9)}else for(let y=mi-3;y<=ma+6;y+=6)g.lineTo(xe+noise(y/7,3,s)*22-14+(hash(y,1,s)>.6?6:0),y);g.lineTo(x0-9,ma+9);g.closePath();g.clip();put(tex(x1-x0+12,ma-mi+6,s,pal),x0,mi-2);g.restore()}
 if(o.band)[x1-24,x1-40].forEach((x,i)=>{g.fillStyle='#29100c';g.fillRect(x,mi-9,i?5:10,ma-mi+20)});
 g.restore();}
function shadow(f,b=5){g.save();g.shadowColor='rgba(0,0,0,.95)';g.shadowBlur=b;g.shadowOffsetY=2;f();g.restore()}
function T(t,x,y,sz,c=BONE,al='left',o={}){g.save();g.globalAlpha=o.a??1;g.translate(x,y);if(o.r)g.rotate(o.r);g.font=(o.f||'')+sz+'px '+(o.raj?'Raj':'Got');g.textAlign=al;if(!o.flat){g.lineJoin='round';g.lineWidth=o.lw??Math.max(4,sz*.13);g.strokeStyle='rgba(9,7,8,.88)';g.strokeText(t,0,0)}g.fillStyle=c;g.fillText(t,0,0);g.restore()}
const R=(t,x,y,sz,c=BONE,al='left',o={})=>T(t,x,y,sz,c,al,{raj:1,...o});
const tw=(t,sz,raj)=>{g.font=sz+'px '+(raj?'Raj':'Got');return g.measureText(t).width};
// parole colorate in fila
function W(parts,x,y,sz,al='left'){let w=parts.reduce((s,p)=>s+tw(p[0],sz,1),0);if(al=='right')x-=w;if(al=='center')x-=w/2;parts.forEach(p=>{R(p[0],x,y,sz,p[1]||BONE);x+=tw(p[0],sz,1)})}
function spr(k,x,y,h,o={}){const i=IM[k];if(!i)return;const b=o.box||[0,0,i.width,i.height];const w=h*b[2]/b[3];g.save();g.imageSmoothingEnabled=!!o.smooth;g.globalAlpha=o.a??1;if(o.flt)g.filter=o.flt;g.translate(x,y);if(o.flip)g.scale(-1,1);g.drawImage(i,...b,-w/2,-h,w,h);g.restore()}
function key(t,x,y,sz=24,c=OC){R(t,x,y,sz,c)}
function line(pts,c,w,dash){g.save();g.strokeStyle=c;g.lineWidth=w;g.lineCap='butt';if(dash)g.setLineDash(dash);g.beginPath();pts.forEach((p,i)=>i?g.lineTo(...p):g.moveTo(...p));g.stroke();g.restore()}
function bar(x,y,w,h,f,c,o={}){g.fillStyle='rgba(6,5,7,.8)';g.fillRect(x-2,y-2,w+4,h+4);g.fillStyle=o.back||'rgba(236,217,182,.14)';g.fillRect(x,y,w,h);if(o.lost){g.fillStyle='#a5281f';g.fillRect(x+w*f,y,w*o.lost,h)}g.fillStyle=c;g.fillRect(x,y,w*f,h)}
function dia(x,y,r,c,full=1,o={}){g.save();g.beginPath();g.moveTo(x,y-r);g.lineTo(x+r,y);g.lineTo(x,y+r);g.lineTo(x-r,y);g.closePath();g.fillStyle='rgba(8,6,8,.85)';g.lineWidth=5;g.strokeStyle='rgba(8,6,8,.85)';g.stroke();g.fill();if(full){g.fillStyle=c;g.fill()}else{g.lineWidth=2;g.strokeStyle=c;g.globalAlpha=.7;g.stroke()}g.restore()}
function bg(k,d=0){g.imageSmoothingEnabled=true;g.drawImage(IM[k],0,0,1920,1080);if(d){g.fillStyle=`rgba(5,5,9,${d})`;g.fillRect(0,0,1920,1080)}}
function vig(x,y,rx,ry,a){g.save();g.translate(x,y);g.scale(rx,ry);const r=g.createRadialGradient(0,0,0,0,0,1);r.addColorStop(0,`rgba(4,4,7,${a})`);r.addColorStop(.6,`rgba(4,4,7,${a*.6})`);r.addColorStop(1,'rgba(4,4,7,0)');g.fillStyle=r;g.beginPath();g.arc(0,0,1,0,7);g.fill();g.restore()}
async function start(draw,frames){for(const[n,f]of[['Got','fonts/grenze_gotisch/GrenzeGotisch-Bold.woff2'],['Raj','fonts/rajdhani/Rajdhani-Bold.ttf'],['Gze',H+'grenze-latin-900-italic.woff2'],['Bar',H+'barlow-condensed-latin-900-italic.woff2'],['Kne',H+'knewave-latin-400-normal.woff2']]){const q=new FontFace(n,`url(${f.startsWith('fonts/')?A+f:f})`);await q.load();document.fonts.add(q)}
 const L=[];['furetto_mascherato','tasso_occhi','medusa_ciclope','lemure','lumaca_felce','tartaruga_cyborg','colibri_vortice','talpa_geode'].forEach(m=>[1,2,3].forEach(n=>L.push(load(m+n,`${A}sprites/${m}_${n}.png`))));
 L.push(load('hat',H+'hat.png'),load('bare',H+'bare.png'),load('hood',H+'hood.png'),load('page',A+'book/page.png'));Object.entries(frames).forEach(([k,f])=>L.push(load(k,H+f)));await Promise.all(L);draw();document.title='ok'}
