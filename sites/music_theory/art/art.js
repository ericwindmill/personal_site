const hex=h=>[1,3,5].map(i=>parseInt(h.slice(i,i+2),16)),mix=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*t),clamp=(v,a=0,b=1)=>Math.max(a,Math.min(b,v)),ss=(a,b,x)=>{x=clamp((x-a)/(b-a));return x*x*(3-2*x)};
const B4=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5],bay=(x,y)=>(B4[(y&3)*4+(x&3)]+.5)/16-.5;
const h2=(x,y)=>{let n=Math.imul(x|0,374761393)^Math.imul(y|0,668265263);n=Math.imul(n^(n>>>13),1274126177);return((n^(n>>>16))>>>0)/4294967296};
const vn=(x,y)=>{const i=Math.floor(x),j=Math.floor(y),u=ss(0,1,x-i),v=ss(0,1,y-j);return (h2(i,j)*(1-u)+h2(i+1,j)*u)*(1-v)+(h2(i,j+1)*(1-u)+h2(i+1,j+1)*u)*v};
const fbm=(x,y)=>vn(x,y)*.5+vn(x*2.1+7,y*2.1)*.3+vn(x*4.3,y*4.3+3)*.2;
const ramp=(r,t,x,y,d=.9)=>{const n=r.length-1;return r[clamp(Math.round(clamp(t)*n+bay(x,y)*d),0,n)]};
const R=a=>a.map(hex);
const COBALT=R(['#04052e','#080b4c','#0e1475','#1723a3','#2238cf','#3a5cf0','#7496ff']),LEM=R(['#7a4a2c','#b9782f','#e9ae45','#ffd766','#ffeb96','#fff8d2']),LIME=R(['#2f7a3d','#69b945','#b4ef62','#ecffc0']),SEA=R(['#101a78','#2446d8','#5a86ff','#b4ccff']);
const LX=-.5,LY=-.68,LZ=.54;
class Scene{constructor(W,H){this.W=W;this.H=H;this.p=new Float32Array(W*H*3);this.lights=[]}
 set(x,y,c,a=1){x|=0;y|=0;if(x<0||y<0||x>=this.W||y>=this.H)return;const i=(y*this.W+x)*3;for(let k=0;k<3;k++)this.p[i+k]+=(c[k]-this.p[i+k])*a}
 add(x,y,c,a){if(x<0||y<0||x>=this.W||y>=this.H)return;const i=(y*this.W+x)*3;for(let k=0;k<3;k++)this.p[i+k]=Math.min(255,this.p[i+k]+c[k]*a)}
 sky(cols,neb,seed=0,dens=1){const r=R(cols);for(let y=0;y<this.H;y++)for(let x=0;x<this.W;x++){let c=ramp(r,y/this.H*.95+.02,x,y,1);const n=fbm(x/70+seed,(y*1.5+x*.5)/70+seed);c=mix(c,hex(neb),Math.round((ss(.5,.8,n)*4+bay(x,y)*.9))/4*.5);this.set(x,y,c)}
  for(let i=0;i<this.W*this.H/420*dens;i++){const x=h2(i,seed+11)*this.W|0,y=h2(i,seed+23)*this.H|0,b=h2(i,5);const c=[[150,170,255],[255,240,190],[190,255,220]][i%3];this.set(x,y,c,.25+b*.5);if(b>.93){for(const[a,e]of[[1,0],[-1,0],[0,1],[0,-1]])this.set(x+a,y+e,c,.4);this.set(x,y,[255,255,255])}}}
 hill(cx,cy,rx,ry,{fog=0,fogc='#0a0c40',cr=[],seed=1,r=COBALT}={}){const W=rx*2+3|0,H=ry*2+3|0,x0=cx-rx-1|0,y0=cy-ry-1|0,F=hex(fogc);const cs=cr.map(([u,v,q])=>[u,v,Math.sqrt(Math.max(0,1-u*u-v*v)),q]);
  const bump=(u,v)=>{const w=Math.sqrt(Math.max(0,1-u*u-v*v));let b=(fbm(u*4+seed*9,v*4+seed)-.5)*.055;for(const[a,e,f,q]of cs){const d=Math.hypot(u-a,v-e,w-f)/q;if(d<1.7)b+=q*(Math.exp(-((d-1)**2)/.06)*.5-(1-ss(.35,.95,d))*.5)}return b};
  for(let j=0;j<H;j++)for(let i=0;i<W;i++){const x=x0+i,y=y0+j;if(x<0||y<0||x>=this.W||y>=this.H)continue;const u=(x-cx)/rx,v=(y-cy)/ry,d=u*u+v*v;if(d>1)continue;const e=1.2/rx,g=bump(u,v),gx=(bump(u+e,v)-g)/e,gy=(bump(u,v+e)-g)/e;let nx=u-gx*1.1,ny=v-gy*1.1,nz=Math.sqrt(1-d)+.12;const m=Math.hypot(nx,ny,nz);nx/=m;ny/=m;nz/=m;
   let l=clamp(nx*LX+ny*LY+nz*LZ)*.74+.13+(h2(x,y)-.5)*.05;if(d>.93&&v<0&&u<.35)l+=.12;let c=ramp(r,l,x,y);
   for(const q of this.lights){const lx=q.x-x,ly=q.y-y,D=Math.hypot(lx,ly);if(D<q.r){const k=(1-D/q.r)**2*clamp((nx*lx+ny*ly)/(D+1)*.6+nz*.5)*q.a;const f=Math.round(k*6+bay(x,y)*.9)/6;c=c.map((v,i)=>Math.min(255,v+q.c[i]*f*.62))}}
   this.set(x,y,fog?mix(c,F,fog):c)}}
 glow(x,y,r,c,a){c=hex(c);for(let j=-r;j<=r;j++)for(let i=-r;i<=r;i++){const d=Math.hypot(i,j)/r;if(d<1){const X=x+i|0,Y=y+j|0;this.add(X,Y,c,Math.max(0,Math.round((1-d)**2*7+bay(X,Y)*.9)/7)*a)}}}
 spark(x,y,r,cols,rot=0){for(let j=-r-1;j<=r+1;j++)for(let i=-r-1;i<=r+1;i++){const a=Math.atan2(j,i)+rot,d=Math.hypot(i,j),t=((a/(Math.PI/3)%1)+1)%1,e=Math.abs(t-.5)*2,b=r*(.52+.48*e**1.3);if(d<=b+.2){const side=t<.5?1:0;let k=(side?.62:.38)+(-(i+j*1.2)/r)*.3;if(d<r*.25)k=1;this.set(x+i,y+j,ramp(cols,k,x+i,y+j,.3))}}}
 flower(x,y,r,{lime=true,stalk=true}={}){if(stalk){const s=R(['#142a9c','#4f78ff']);for(let j=0;j<r*2.2;j++){const o=Math.round(Math.sin(j/3)*1);this.set(x+o,y+r*.6+j,s[0]);this.set(x+o-1,y+r*.6+j,s[1])}for(let k=0;k<r*.9;k++){this.set(x-2-k,y+r*2.1-k*.8,s[1]);this.set(x+2+k,y+r*2.3-k*.9,s[0])}}
  this.glow(x,y,r*5,lime?'#7ad845':'#2f5cff',lime?.42:.3);this.spark(x,y,r,lime?LIME:SEA,.25)}
 star(cx,cy,r,{rot=0,cols=LEM,key=.42,out='#5b3524'}={}){const o=hex(out),B=a=>{const t=((((a+rot+Math.PI/2)/(Math.PI*2/5))%1)+1)%1,e=t<.5?t*2:(1-t)*2;const A=Math.PI/5,q=e*A,S=key*Math.sin(A),C=key*Math.cos(A);return[r*S/((1-C)*Math.sin(q)+S*Math.cos(q)),t]};
  for(let j=-r-2;j<=r+2;j++)for(let i=-r-2;i<=r+2;i++){const d=Math.hypot(i,j),a=Math.atan2(j,i);let[b,t]=B(a);b=b*.94+r*.04;const tip=r*.95;if(d>tip)continue;if(d<=b){const lit=(t<.5?1:-1),arm=a-(t<.5?t:t-1)*Math.PI*2/5;const na=arm+lit*1.15,k=Math.cos(na)*LX+Math.sin(na)*LY;const q=d/b;let l=.66+k*.24*ss(.05,.5,q)-(q>.86?.12:0)-j/r*.1;if(q>.8&&k>.2)l+=.22;if(b-d<1.1){this.set(cx+i,cy+j,o);continue}this.set(cx+i,cy+j,ramp(cols,l,cx+i|0,cy+j|0,.8))}}}
 layer(fn,color,a=1){const c=new OffscreenCanvas(this.W,this.H),g=c.getContext('2d');g.fillStyle=g.strokeStyle='#fff';fn(g);const d=g.getImageData(0,0,this.W,this.H).data,k=typeof color=='string'?hex(color):color;for(let y=0;y<this.H;y++)for(let x=0;x<this.W;x++)if(d[(y*this.W+x)*4+3]>115)this.set(x,y,typeof k=='function'?k(x,y):k,a)}
 sleeper(cx,cy,r,o={}){this.glow(cx,cy,r*2.3|0,'#ffd35a',.34);this.star(cx,cy,r,{key:.52,rot:-.12,...o});const s=r/30,T=g=>{g.translate(cx,cy);g.scale(s,s);g.rotate(.12);g.lineCap='round';g.lineJoin='round'};
  this.layer(g=>{T(g);g.lineWidth=2.1;for(const e of[-6.5,6.5]){g.beginPath();g.arc(e,-1.5,3.4,.25,Math.PI-.25);g.stroke()}g.lineWidth=1.6;g.beginPath();g.arc(0,5,2,.3,Math.PI-.3);g.stroke()},'#4a2a2a');
  this.layer(g=>{T(g);for(const e of[-11.5,11.5]){g.beginPath();g.ellipse(e,4,2.6,1.6,0,0,7);g.fill()}},'#ff9c7a',.8);
  const cap=g=>{g.beginPath();g.moveTo(-9,-13);g.bezierCurveTo(-9,-24,-3,-33,7,-33);g.bezierCurveTo(19,-33,24,-25,23,-15);g.bezierCurveTo(19,-22,14,-23,11,-20);g.lineTo(10,-12);g.closePath()};
  this.layer(g=>{T(g);cap(g);g.fill();g.lineWidth=2.4;g.stroke()},'#2a1454');
  this.layer(g=>{T(g);cap(g);g.fill()},(x,y)=>ramp(R(['#4a2a86','#7044b8','#9a6be0','#c9a2ff']),.62-(x-cx-4*s)/(r*1.1)*.6-(y-cy+24*s)/(r)*.35,x,y,.8));
  this.layer(g=>{T(g);g.lineWidth=5.4;g.beginPath();g.moveTo(-9.5,-12);g.quadraticCurveTo(0,-15.5,10.5,-11.5);g.stroke();g.beginPath();g.arc(23,-12.5,4.4,0,7);g.fill()},(x,y)=>ramp(R(['#4fae9e','#8fe6cf','#dcfff0']),.75-(y-cy+13*s)/(9*s)*.4,x,y,.7))}
 zzz(x,y,s,c){this.layer(g=>{g.font=`700 ${s}px "Pixelify Sans"`;g.fillText('z',x,y);g.font=`700 ${s*1.5}px "Pixelify Sans"`;g.fillText('z',x+s*.8,y-s*.8);g.font=`700 ${s*2}px "Pixelify Sans"`;g.fillText('z',x+s*2,y-s*1.9)},c,.85)}
 png(alpha){const c=new OffscreenCanvas(this.W*2,this.H*2),g=c.getContext('2d'),I=g.createImageData(this.W*2,this.H*2);for(let y=0;y<this.H*2;y++)for(let x=0;x<this.W*2;x++){const i=((y>>1)*this.W+(x>>1))*3,o=(y*this.W*2+x)*4;for(let k=0;k<3;k++)I.data[o+k]=this.p[i+k];I.data[o+3]=255}g.putImageData(I,0,0);return c}}
// ---- music: a transparent layer of flat pixels
const CLEF='M.12 .45C-.45 .4 -.42 -.5 .15 -.52C.95 -.5 1.05 .95 .08 1C-1.35 1 -1.5 -.75 -.5 -1.65C.3 -2.4 .72 -2.9 .62 -3.75C.55 -4.4 .22 -4.35 .02 -3.85C-.22 -3.2 .02 -2.2 .15 -1.4L.55 1.55C.65 2.45 -.3 2.55 -.45 2',FLAG='M0 0C.1 .95 1.25 1.2 .8 2.9C.95 1.9 .4 1.5 0 1.3z';
class Music{constructor(W,H){this.W=W;this.H=H;this.d=new Uint8ClampedArray(W*H*4)}
 put(fn,color,{out,th=115,a=255}={}){const c=new OffscreenCanvas(this.W,this.H),g=c.getContext('2d',{willReadFrequently:true});g.fillStyle=g.strokeStyle='#fff';g.lineCap='butt';fn(g);const d=g.getImageData(0,0,this.W,this.H).data,W=this.W,on=(x,y)=>x>=0&&y>=0&&x<W&&y<this.H&&d[(y*W+x)*4+3]>th;const s=(x,y,k,al)=>{const i=(y*W+x)*4;const f=al/255;for(let q=0;q<3;q++)this.d[i+q]=this.d[i+3]?this.d[i+q]*(1-f)+k[q]*f:k[q];this.d[i+3]=Math.max(this.d[i+3],al)};const col=typeof color=='string'?hex(color):color,o=out&&hex(out);
  for(let y=0;y<this.H;y++)for(let x=0;x<W;x++){if(on(x,y))s(x,y,typeof col=='function'?col(x,y):col,a);else if(o&&(on(x+1,y)||on(x-1,y)||on(x,y+1)||on(x,y-1)))s(x,y,o,255)}}
 note(v,x,y,s,c,{up=true,stem=c,tip,flag=true,out}={}){x=Math.round(x)+.5;y=Math.round(y)+.5;const len=tip??(up?-3.4:3.4)*s;
  const sx=Math.round(up?.6*s:-.6*s);
  if(v!='w'){this.put(g=>{g.fillRect(x-.5+sx,Math.min(y,y+len),s>=9?2:1.0001,Math.abs(len));if(v=='e'&&flag){g.save();g.translate(x+sx+.5,y+len);g.scale(s*1.05,(up?1:-1)*s);g.fill(new Path2D(FLAG));g.restore()}},stem,{out})}
  this.put(g=>{g.translate(x,y);if(v=='w'){g.beginPath();g.ellipse(0,0,.84*s,.54*s,0,0,7);g.fill();g.globalCompositeOperation='destination-out';g.rotate(-.6);g.beginPath();g.ellipse(0,0,.26*s,.4*s,0,0,7);g.fill()}else{g.rotate(-.35);g.beginPath();g.ellipse(0,0,.68*s,.5*s,0,0,7);g.fill();if(v[0]=='h'){g.globalCompositeOperation='destination-out';g.beginPath();g.ellipse(0,0,.52*s,.24*s,-.12,0,7);g.fill()}}},c,{out});
  if(v[1]=='.')this.put(g=>{g.beginPath();g.arc(x+1.25*s,y-.3*s,Math.max(1.2,.2*s),0,7);g.fill()},c,{out})}
 png(){const c=new OffscreenCanvas(this.W*2,this.H*2),g=c.getContext('2d'),I=g.createImageData(this.W*2,this.H*2);for(let y=0;y<this.H*2;y++)for(let x=0;x<this.W*2;x++){const i=((y>>1)*this.W+(x>>1))*4,o=(y*this.W*2+x)*4;for(let k=0;k<4;k++)I.data[o+k]=this.d[i+k]}g.putImageData(I,0,0);return c}}
// notes: [bar, beat, step, value]
const TUNE=[[0,0,-2,'q'],[0,1,0,'q'],[0,2,2,'h'],[1,0,3,'e',1],[1,.5,2,'e',2],[1,1,0,'q'],[1,3,5,'q'],[2,0,5,'q']],HELD=[2,1,4,'q'],RESTS=[[1,2,'q'],[2,2,'h'],[3,1.5,'w']];
function staff(m,o){const{x,y,w,s,per,pitch,line,ink,rest,held,out,color,trail}=o,lead=s*3.6,time=s*2.6;const bw=(w-lead-time)/per;
 const X=(b,t)=>x+lead+time+(b%per)*bw+s*1.5+t*(bw-s*1.6)/4,Y=(b,st)=>y+Math.floor(b/per)*pitch+(8-st)*s/2;
 for(let r=0;r<4/per;r++){const top=y+r*pitch;m.put(g=>{for(let i=0;i<5;i++)g.fillRect(x,top+i*s,w,1);for(let b=1;b<=per;b++){const e=r==4/per-1&&b==per;g.fillRect(Math.round(x+lead+time+b*bw)-(e?3:1),top,e?3:1,s*4+1)}},line);
  m.put(g=>{g.translate(x+s*1.7,top+s*3+.5);g.scale(s,s);g.lineWidth=.23;g.lineCap='round';g.stroke(new Path2D(CLEF));g.beginPath();g.arc(-.27,1.95,.24,0,7);g.fill()},ink,{out});
  if(!r)m.put(g=>{for(const q of[0,2]){g.save();g.translate(x+s*4.4,top+s*q);g.scale(s,s);g.fill(new Path2D('M.15 .08L.6 .08L.6 1.15L.95 1.15L.95 1.5L.6 1.5L.6 1.92L.2 1.92L.2 1.5L-.95 1.5L-.95 1.15zM.2 .62L-.38 1.15L.2 1.15z'),'evenodd');g.restore()}},ink,{out})}
 for(const[b,t,v]of RESTS){const rx=X(b,t),ry=Y(b,4);m.put(g=>{if(v=='q'){g.translate(rx,ry);g.scale(s,s);g.fill(new Path2D('M-.3 -1.5L.4 -.6C.05 -.2 .05 0 .5 .65C-.1 .4 -.35 .75 .1 1.4C-.75 .95 -.65 .2 0 .3L-.45 -.35C0 -.7 0 -1 -.3 -1.5z'))}else g.fillRect(rx-.6*s,Math.round(v=='w'?ry-s+1:ry-s*.5),1.3*s,Math.round(s*.5))},rest)}
 const C=st=>color?color(st):ink;const tip=Y(1,3)-3.3*s;
 // tie across the bar line
 const a=[X(1,3),Y(1,5)],z=[X(2,0),Y(2,5)];m.put(g=>{g.lineWidth=1.3;const cv=(x1,x2,yy)=>{g.beginPath();g.moveTo(x1,yy-s*.75);g.quadraticCurveTo((x1+x2)/2,yy-s*1.6,x2,yy-s*.75);g.stroke()};if(per==4)cv(a[0],z[0],a[1]);else{cv(a[0]+2,x+w,a[1]);cv(X(2,0)-s*2.2,z[0],z[1])}},ink);
 m.put(g=>{const x1=X(1,0),x2=X(1,.5),k=Math.round(.6*s);g.fillRect(Math.round(x1)+k,tip,Math.round(x2-x1)+1,Math.max(2,s*.45))},color?o.stem:ink,{out});
 for(const[b,t,st,v,bm]of TUNE){const nx=X(b,t),ny=Y(b,st);if(st==-2)m.put(g=>g.fillRect(nx-s,ny,s*2.1,1),color?o.stem:ink);m.note(v,nx,ny,s,C(st),{up:st<4,out,stem:color?o.stem:ink,flag:!bm,...(bm?{tip:tip-Math.round(ny)}:{})})}
 const hx=X(HELD[0],HELD[1]),hy=Y(HELD[0],HELD[2]);if(trail)trail(m,hx,hy,s);m.note('q',hx,hy-0,s,held,{up:false,out:o.heldOut??out});return{hx,hy}}
