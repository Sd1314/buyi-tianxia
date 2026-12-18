/* Black Wind · hand-authored pixel scenery. Rebuild with Node, no packages.
 * Cells 128×64, origins (64,48). PNG primitives mirror brush.cjs. */
"use strict";
const fs=require('node:fs'),z=require('node:zlib');
const crc=Array.from({length:256},(_,n)=>{for(let i=0;i<8;i++)n=(n>>>1)^(n&1?0xedb88320:0);return n});
function int(n){const b=Buffer.alloc(4);b.writeUInt32BE(n>>>0,0);return b}
function chunk(k,p){const b=Buffer.concat([Buffer.from(k),p]);let i=-1;for(const n of b)i=(i>>>8)^crc[(i^n)&255];return Buffer.concat([int(p.length),b,int(~i)])}
const W=640,H=128,b=Buffer.alloc(H*(1+4*W)),{round:r,floor:f,abs,cos,sin,PI}=Math;
let id=0;
function pixel(x,y,c){
 x=r(x)+64;y=r(y)+48;
 if(x<0||x>=128||y<0||y>=64) throw Error('cropped '+[id,x,y]);
 x+=id%5*128;y+=f(id/5)*64;
 b.writeUInt32BE(parseInt(c.length===6?c+'ff':c,16),y*(4*W+1)+1+4*x)
}
function box(x,y,w,h,c){for(let j=0;j<h;j++)for(let i=0;i<w;i++)pixel(x+i,y+j,c)}
function line(a,u,d,v,c,t=1){
 const n=Math.max(abs(a-d),abs(u-v),1);
 for(let i=0;i<=n;i++)box(a+(d-a)*i/n,u+(v-u)*i/n,t,t,c)
}
function poly(v,c){
 const low=Math.min(...v.map(o=>o[1])),high=Math.max(...v.map(o=>o[1]));
 for(let y=low;y<high;y++){
  let hits=[];
  for(let i=0,j=v.length-1;i<v.length;j=i++){
   const [x1,y1]=v[i],[x2,y2]=v[j];
   if((y1<=y&&y<y2)||(y2<=y&&y<y1))hits.push(r(x1+(y-y1)*(x2-x1)/(y2-y1)))
  }
  hits.sort((a,b)=>a-b);for(let i=0;i+1<hits.length;i+=2)box(hits[i],y,hits[i+1]-hits[i]+1,1,c)
 }
}
function oval(x,y,a,d,c){
 for(let j=-d;j<=d;j++){const s=r(a*Math.sqrt(1-(j/d)**2));box(x-s,y+j,2*s+1,1,c)}
}
const ink='251e2b',coal='514453',brown='905138',gold='ffca68',rope='e6a355',cream='fff2bb';
const granite=['302833','45414b','625c61','86766b','ab9680','dfc094'];
function stone(cx,cy,radius,angle){
 const vec=[[-4,-13],[7,-12],[13,-5],[12,6],[4,12],[-7,11],[-13,4],[-11,-6]];
 const t=angle*PI/4,rad=radius/13;
 const pt=([a,v],s=1)=>[r(cx+(a*cos(t)-v*sin(t))*rad*s),r(cy+(a*sin(t)+v*cos(t))*rad*s)];
 const polygon=vec.map(x=>pt(x)),inside=vec.map(x=>pt(x,.88)),ridge=pt([3,-4]);
 poly(polygon,ink);
 for(let i=0;i<8;i++){
  const p=inside[i],q=inside[(i+1)%8];
  const index=Math.max(1,Math.min(4,r(2.5+1.35*cos(PI/4*(i+angle+1)))));
  poly([p,q,ridge],granite[index]);line(...p,...q,granite[index])
 }
 if(radius>6){
  for(let i=0;i<8;i++){
   let p=inside[i],q=inside[(i+1)%8];
   if(p[1]+q[1] < cy*2-radius)line(...p,...q,granite[5]);
  }
  line(...inside[3],...pt([6,3]),granite[1]);line(...pt([6,3]),...pt([3,4]),granite[1]);
  line(...pt([7,5]),...pt([5,5]),granite[4]);pixel(...pt([-5,-7]),granite[5]);
 }
}
for(id=0;id<4;id++){
 stone(0,-14,14,id);stone(-18+id,-26-id*2,4,id);stone(16,-9-id*4,3,id+1);
 line(-6,-36,-6,-33,cream+'a0');line(9,-41,9,-33,cream+'a0');line(17,-39,17,-36,cream+'80')
}
id=4; // Root mat and broken bamboo; the lip excludes the two safe ways.
oval(0,2,40,10,'3026209c');oval(-1,1,34,7,'45302a');
for(let i=0;i<14;i++){
 const a=(i%2?1:-1),x=a*(7+i*1.9),y=3-(i*7)%12;
 line(x,y,x+a*(11-i%4),y+i%3-1,ink,2);line(x,y,x+a*(11-i%4),y+i%3-1,i%2?'96764e':'8e8344');
}
for(let [x,y,h,k] of [[-16,2,23,4],[-5,5,35,-1],[9,2,26,-4],[20,3,17,4],[0,5,14,-3]]){
 line(x-3,y-3,x+k-3,y-h,'1b3938',7);line(x-2,y-3,x+k-2,y-h,'426048',5);
 line(x-1,y-1,x+k-1,y-h,'819151',2);
 for(let j=8;j<h-3;j+=10){
  const u=x+r(k*j/h);box(u-3,y-j,7,2,'293d35');box(u-2,y-j,5,1,'d6bd67');
 }
 oval(x+k,y-h,3,1,'ecd997');box(x+k-1,y-h,3,1,'714c37')
}
for(let i=0;i<18;i++){
 let a=i%2?1:-1, x=a*(i*3%27),y=-i*13%25+1;
 poly([[x,y],[x+10*a,y-7],[x+(11+i%6)*a,y-8],[x+7*a,y-3]],['274939','59824a','93a657'][i%3])
}
for(id of [5,6]){
 const open=id===6;
 oval(0,1,23,5,'251d2aa6');oval(0,0,14,3,'342832');
 box(-11,-7,23,8,ink);box(-10,-6,21,6,'785037');box(-9,-5,15,1,rope);
 for(const x of [-9,4]){
  box(x,-29,6,27,ink);box(x+1,-28,4,25,brown);box(x+1,-28,1,24,rope);
  box(x,-29,6,2,'c99056');box(x,-22,6,2,ink);box(x,-11,6,2,ink)
 }
 box(-12,-22,25,8,ink);box(-11,-21,23,5,'754034');box(-11,-21,23,1,'fdd57a');
 for(let i=-4;i<=4;i+=2)line(i,-22,i+(open?0:1),-13,open?'684538':gold);
 if(!open){
  box(-2,-34,5,24,ink);box(-1,-31,3,19,'d78338');
  oval(0,-35,6,5,ink);oval(0,-35,5,4,gold);oval(0,-35,2,2,'834332');box(-3,-38,5,1,cream);
  poly([[-10,-26],[-25,-23],[-18,-30],[-25,-33],[-9,-29]],'811f2c');
  line(-20,-31,-9,-29,'fe6e41');box(-9,-30,4,5,'ce342f')
 } else {
  line(8,-4,21,-7,'73442e',3);line(7,-5,21,-8,'bb9650');oval(22,-8,3,2,'8e623c')
 }
}
id=7;
for(let i=-1;i<=1;i++){
 let x=i*8;
 poly([[x-7,-11],[x-3,-24],[x+1,-21],[x-2,-32-i*4],[x+7,-24],[x+6,-13]],'bd392c');
 poly([[x-5,-11],[x-1,-19],[x+2,-27],[x+4,-14]],'fa8237');
 poly([[x,-10],[x-2,-15],[x+2,-21],[x+2,-9]],'fff094')
}
poly([[-17,-15],[17,-15],[10,-3],[5,0],[-6,0],[-11,-3]],ink);
poly([[-15,-14],[15,-14],[9,-4],[5,-2],[-5,-2],[-10,-4]],'754034');
box(-17,-15,35,4,ink);box(-16,-14,33,2,rope);box(-15,-14,20,1,cream);
for(let i=-2;i<=2;i++)box(i*5,-9,2,2,gold);
for(let i=-1;i<=1;i++)line(i*9,-15,i*10,-33,ink,2)
id=8;
oval(0,0,38,10,'251e2b7d');
for(let i=1;i<17;i++){
 let x=(i%2?-1:1)*i*3,y=(i*13)%15-7;stone(x,y-i%3,2+i%4,i);
}
id=9;
oval(0,0,44,11,'251c2399');
for(let i=0;i<25;i++){
 const x=2*(i*23%45)-45,y=2*(i*13%9)-8;
 box(x,y,4+i%8,1,i%4===1?'8e392d':'35242b');
 if(i%4===1)box(x+3,y-1,2,1,'e97332')
}
fs.writeFileSync(__dirname+'/field_props.png',Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([int(W),int(H),Buffer.from([8,6,0,0,0])])),chunk('IDAT',z.deflateSync(b,{level:9})),chunk('IEND',Buffer.alloc(0))]));
