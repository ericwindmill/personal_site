// Draws the pictures the app uses: one sheet with everything that moves, and a strip of clouds that repeats sideways.
const HOLE='#ff00ff',cutScene=(w,h,draw)=>{const sc=new Scene(w,h);solid(sc,HOLE);draw(sc);const d=new Uint8ClampedArray(w*h*4);for(let i=0;i<w*h;i++){const p=sc.p.subarray(i*3,i*3+3);if(!(p[0]==255&&p[1]==0&&p[2]==255))d.set([p[0],p[1],p[2],255],i*4)}return{w,h,d}};
// A white shape, for the app to tint. `grow` adds one pixel all around, for the dark edge behind notes.
const mask=(w,h,draw,grow)=>{const c=new OffscreenCanvas(w,h),g=c.getContext('2d',{willReadFrequently:true});g.fillStyle=g.strokeStyle='#fff';draw(g);const a=g.getImageData(0,0,w,h).data,on=(x,y)=>x>=0&&y>=0&&x<w&&y<h&&a[(y*w+x)*4+3]>115,d=new Uint8ClampedArray(w*h*4);
 for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(on(x,y)||grow&&(on(x+1,y)||on(x-1,y)||on(x,y+1)||on(x,y-1)))d.set([255,255,255,255],(y*w+x)*4);return{w,h,d}};
// Trims the empty sides. x and y are where the middle of the thing is, from the corner of what is left.
const trim=(p,cx,cy)=>{let a=p.w,b=p.h,c=0,e=0;for(let y=0;y<p.h;y++)for(let x=0;x<p.w;x++)if(p.d[(y*p.w+x)*4+3]){a=Math.min(a,x);b=Math.min(b,y);c=Math.max(c,x+1);e=Math.max(e,y+1)}const w=c-a,h=e-b,d=new Uint8ClampedArray(w*h*4);for(let y=0;y<h;y++)d.set(p.d.subarray(((y+b)*p.w+a)*4,((y+b)*p.w+a+w)*4),y*w*4);return{w,h,d,x:cx-a,y:cy-b}};
const EIGHTH='M-.3 -.33C.1 -.2 .3 -.35 .42 -.55L0 1L.16 1L.68 -.85L.56 -.85C.4 -.6 .1 -.4 -.12 -.55z',QUARTER='M-.3 -1.5L.4 -.6C.05 -.2 .05 0 .5 .65C-.1 .4 -.35 .75 .1 1.4C-.75 .95 -.65 .2 0 .3L-.45 -.35C0 -.7 0 -1 -.3 -1.5z';
const BASS='M-1.13 -.05C-1.1 -.75 -.6 -1.06 0 -1.06C.75 -1.06 1.1 -.55 1.1 .1C1.1 1.3 .1 2.15 -1.15 2.62L-1.22 2.46C-.15 1.9 .52 1.15 .52 .1C.52 -.52 .32 -.87 -.12 -.87C-.52 -.87 -.85 -.66 -.86 -.25z';
const DIGIT={4:['fill','M.15 .08L.6 .08L.6 1.15L.95 1.15L.95 1.5L.6 1.5L.6 1.92L.2 1.92L.2 1.5L-.95 1.5L-.95 1.15zM.2 .62L-.38 1.15L.2 1.15z'],3:['stroke','M-.7 .5C-.55 .15 .62 .1 .58 .55C.55 .92 .1 .95 -.2 .95C.2 .95 .72 1 .7 1.42C.66 1.9 -.6 1.88 -.75 1.45'],2:['stroke','M-.7 .6C-.65 .12 .68 .1 .62 .62C.55 1.1 -.45 1.25 -.7 1.72L.82 1.72']};
function sheet(){const out={},N=80,at=(s,cx,cy,f)=>g=>{g.translate(cx,cy);g.scale(s,s);f(g)};
 for(const s of[5,6,7,9]){
  const add=(name,cy,f,edge=true)=>{out[`${name}.${s}`]=trim(mask(N,N,at(s,40.5,cy,f)),40.5,cy);if(edge)out[`${name}.edge.${s}`]=trim(mask(N,N,at(s,40.5,cy,f),1),40.5,cy)};
  // Heads are drawn twice: on a line their middle is the middle of a pixel, and in a space it can be between two.
  for(const[where,cy]of[['line',40.5],['space',40]]){const e=(g,w,h,r)=>{g.beginPath();g.ellipse(0,0,w,h,r,0,7);g.fill()},hole=g=>{g.globalCompositeOperation='destination-out'};
   add('full.'+where,cy,g=>{e(g,.68,.5,-.35)});add('half.'+where,cy,g=>{e(g,.68,.5,-.35);hole(g);e(g,.52,.24,-.47)});add('whole.'+where,cy,g=>{e(g,.84,.54,0);hole(g);e(g,.26,.4,-.6)})}
  add('flagUp',40,g=>{g.scale(1.05,1);g.fill(new Path2D(FLAG))},false);add('flagDown',40,g=>{g.scale(1.05,-1);g.fill(new Path2D(FLAG))},false);
  add('clef',40.5,g=>{g.lineWidth=.23;g.lineCap='round';g.stroke(new Path2D(CLEF));g.beginPath();g.arc(-.27,1.95,.24,0,7);g.fill()});
  // Its middle is the line for F, between the dots.
  add('bassClef',40.5,g=>{g.fill(new Path2D(BASS));g.beginPath();g.arc(-.78,-.02,.36,0,7);g.fill();const q=s<9?2:3,gap=.5+Math.round((s-1-q)/2),x=Math.round(1.4*s)-.5;for(const y of[-gap-q,gap])g.fillRect(x/s,y/s,q/s,q/s)});
  add('quarterRest',40.5,g=>g.fill(new Path2D(QUARTER)));add('eighthRest',40.5,g=>{g.fill(new Path2D(EIGHTH));g.beginPath();g.arc(-.3,-.6,.3,0,7);g.fill()});
  // The signs in front of a note. Their middle is the line or space of the note. All on whole pixels, because they are so thin.
  const box=(g,x,y,w,h)=>g.fillRect((x-.5)/s,(y-.5)/s,w/s,h/s),q=v=>Math.round(v*s),thin=1,bar=s<7?1:2;
  add('sharp',40.5,g=>{const a=Math.max(1,q(.22)),w=q(.5),h=q(1.3);box(g,-a,-h+1,thin,2*h);box(g,a,-h,thin,2*h);for(const y of[-q(.42),q(.42)])for(let x=-w;x<=w;x++)box(g,x,y-(x>0?1:0)-(bar>1?1:0)+(y>0?1:0),1,bar+(s>5?1:0))});
  add('natural',40.5,g=>{const a=Math.max(2,q(.3)),h=q(1.35),t=q(.45);box(g,-a,-h,thin,h+t+1);box(g,a,-t,thin,h+t+1);for(const y of[-t,t])for(let x=-a;x<=a;x++)box(g,x,y-(x>0?1:0)+(y>0?0:0),1,bar+(s>5?1:0)-(s>8?1:0))});
  add('flat',40.5,g=>{const x=-q(.4);box(g,x,-q(1.75),s<9?1:2,q(1.75)+q(.55)+1);g.lineWidth=.24;g.beginPath();g.moveTo(-.38,-.18);g.bezierCurveTo(.1,-.62,.52,-.4,.42,-.02);g.bezierCurveTo(.34,.24,0,.42,-.38,.6);g.stroke()});
  for(const n of[2,3,4])add('digit'+n,40,g=>{g.lineWidth=.4;DIGIT[n][0]=='fill'?g.fill(new Path2D(DIGIT[n][1]),'evenodd'):g.stroke(new Path2D(DIGIT[n][1]))});
  const r=Math.round(s*2.6),w=r*2+1,d=new Uint8ClampedArray(w*w*4);for(let y=0;y<w;y++)for(let x=0;x<w;x++){const q=Math.hypot(x-r,y-r)/r;if(q<1){const a=Math.max(0,Math.round((1-q)**2*7+bay(x,y)*.9)/7)*.75;d.set([255,255,255,a*255],(y*w+x)*4)}}out[`glow.${s}`]={w,h:w,d,x:r+.5,y:r+.5}}
 const star=(name,r,pose,rot)=>out[name]=trim(cutScene(r*6,r*6,sc=>buddy(sc,r*3,r*3,r,{pose,glow:0,rot,out:'#1a0c24'})),r*3,r*3);
 star('teach.9',30,'teach',0);star('teach.5',17,'teach',0);star('fly.9',18,'fly',.12);star('fly.7',14,'fly',.12);star('fly.6',12,'fly',.12);star('fly.5',10,'fly',.12);
 out.comet=trim(cutScene(40,40,sc=>sc.star(20,20,6,{key:.5,cols:R(['#ffd159','#ffe894','#fffbe0']),out:'#fffbe0'})),20.5,20.5);
 // Shelves, tallest first.
 const W=256,names=Object.keys(out).sort((a,b)=>out[b].h-out[a].h);let x=0,y=0,row=0;for(const n of names){const p=out[n];if(x+p.w>W){x=0;y+=row+1;row=0}p.left=x;p.top=y;x+=p.w+1;row=Math.max(row,p.h)}
 const c=new OffscreenCanvas(W,y+row),g=c.getContext('2d');for(const n of names)g.putImageData(new ImageData(out[n].d,out[n].w,out[n].h),out[n].left,out[n].top);
 const dart=`// Made by art/app.js. Every place in assets/sheet.png: left, top, width, height, and where its middle is.
const sheetPlaces = <String, (double, double, double, double, double, double)>{
${names.sort().map(n=>{const p=out[n];return`  '${n}': (${[p.left,p.top,p.w,p.h,p.x,p.y].join(', ')}),`}).join('\n')}
};
`;return{c,dart}}
// Three banks of cloud, as dark as the sky allows. The left and right edges meet.
function cloudStrip(W,H,k){const bank=(sc,{y,r,seed,body,rim,dip,depth})=>{const n=Math.round(W/(r*1.02)),cs=[];for(let i=0;i<n;i++){const x=(i+(h2(i,seed+3)-.5)*.35)*W/n,q=r*(.66+h2(i,seed)*.5),yy=y+(h2(i,seed+9)-.5)*r*.7+Math.cos(x/W*Math.PI*4)*dip+q*.45;for(const o of[-W,0,W])cs.push([x+o,yy,q])}
  const b=hex(body),e=hex(rim);for(let j=0;j<H;j++)for(let i=0;i<W;i++){let d=-1,up=0;for(const[a,c,q]of cs){const t=q-Math.hypot(i-a,j-c);if(t>d){d=t;up=(c-j)/q}if(j>c&&Math.abs(i-a)<q)d=Math.max(d,j-c+q*.6)}if(d<0){if(j>y+r*1.2)sc.set(i,j,b);continue}const t=d<1.2?1:up>-.1&&d<depth?(1-d/depth)*.55:0;sc.set(i,j,t==1?e:t+bay(i,j)*.8>.42?mix(b,e,.4):b)}};
 return cutScene(W,H,sc=>{bank(sc,{y:H*.25,r:30*k,seed:62,body:'#110a26',rim:'#2a1c55',dip:5*k,depth:8*k});bank(sc,{y:H*.47,r:34*k,seed:33,body:'#170f33',rim:'#35256a',dip:-6*k,depth:9*k});bank(sc,{y:H*.7,r:38*k,seed:41,body:'#1e1442',rim:'#43307f',dip:5*k,depth:10*k})})}
window.app=async()=>{const b64=async c=>{const u=new Uint8Array(await(await c.convertToBlob({type:'image/png'})).arrayBuffer());let t='';for(const v of u)t+=String.fromCharCode(v);return btoa(t)},pic=p=>{const c=new OffscreenCanvas(p.w,p.h);c.getContext('2d').putImageData(new ImageData(p.d,p.w,p.h),0,0);return c};
 const s=sheet();return JSON.stringify({'sheet.png':await b64(s.c),'clouds.png':await b64(pic(cloudStrip(640,128,1))),'clouds_small.png':await b64(pic(cloudStrip(320,80,.62))),dart:s.dart})};
