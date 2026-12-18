/* 破阵墨谱 — original native-resolution combat cel painter.
 * Run with node combat/fx/brush.cjs. No network, dependencies, image inputs
 * or run-time generation. Every coordinate is relative to the point of impact.
 * The generated Godot index stores a tight bounding box and its anchor offset.
 */
'use strict';
const fs=require('node:fs'),z=require('node:zlib'),out=__dirname+'/';
const {max,min,sin,cos,round:r,floor:f,abs,PI,sqrt}=Math, turns=PI*2;
const crc=Array.from({length:256},(_,n)=>{for(let i=0;i<8;i++)n=(n>>>1)^(n&1?0xedb88320:0);return n});
function int(n){const buf=Buffer.alloc(4);buf.writeUInt32BE(n>>>0,0);return buf}
function chunk(k,p){const b=Buffer.concat([Buffer.from(k),p]);let i=-1;for(const n of b)i=(i>>>8)^crc[(i^n)&255];return Buffer.concat([int(p.length),b,int(~i)])}
function png(name,w,h,p) {
 const data=Buffer.alloc((w*4+1)*h);
 for(let y=0,n=0;y<h;y++){n++;for(let x=0;x<w;x++,n+=4)data.writeUInt32BE(p[y*w+x],n)}
 fs.writeFileSync(name,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([int(w),int(h),Buffer.from([8,6,0,0,0])])),chunk('IDAT',z.deflateSync(data,{level:9})),chunk('IEND',Buffer.alloc(0))]));
}
const scale=(v,a=0,b=1)=>max(a,min(v,b)),fade=(c,a)=>((c&0xffffff00)|r((c&255)*scale(a)))>>>0;
const pal=s=>s.split(' ').map(x=>(parseInt(x,16)*256+255)>>>0);
const jade=pal('182937 1c5557 409d8b 82e9c6 e5ffda'), bronze=pal('36202b 894035 d48038 ffc459 fff7c9'), ash=pal('271f29 60424a 936152 cd9161 f8cc81'), red=pal('331d27 742335 c33a36 ff7652 fff0b0'), blue=pal('20243b 30456d 487eaa 87d1e6 e2fff7'), violet=pal('2e2038 593158 944967 e69492 fffaba'), gold=pal('3f2927 9f5a29 cea244 f4da84 fffcd7'), leaf=pal('163436 2b5641 629e50 b9ed7a f5ffc2');
const white=bronze[4],K=0x221d2aff;
let W=544,H=386,cx=272,cy=232,b=new Uint32Array(W*H),l,t,right,btm,frames=[],clips={};
function clear(){b.fill(0);l=W;t=H;right=0;btm=0}
function pt(x,y,c) {
 if(!(c&255))return;
 x=r(x+cx);y=r(y+cy);
 if(x<0||y<0||x>=W||y>=H)throw Error('cel cropped '+[x,y]);
 const a=c&255,o=b[y*W+x];
 if(!o||a===255)b[y*W+x]=c;
 else{
  const ia=a/255,ib=(o&255)*(1-ia)/255,ab=ia+ib;
  const mix=n=>r((((c>>>n)&255)*ia+((o>>>n)&255)*ib)/ab);
  b[y*W+x]=((mix(24)<<24)|(mix(16)<<16)|(mix(8)<<8)|r(ab*255))>>>0;
 }
 l=min(l,x);t=min(t,y);right=max(right,x);btm=max(btm,y)
}
function rect(x,y,w,h,c){for(let i=0;i<h;i++)for(let j=0;j<w;j++)pt(x+j,y+i,c)}
function line(x,y,X,Y,c,d=1) {
 x=r(x);y=r(y);X=r(X);Y=r(Y);
 const dx=abs(X-x),dy=-abs(Y-y),xs=x<X?1:-1,ys=y<Y?1:-1;let e=dx+dy;
 while(true){
  if(d===1)pt(x,y,c);else rect(x-f(d/2),y-f(d/2),d,d,c);
  if(x===X&&y===Y)break;const p=2*e;
  if(p>=dy){e+=dy;x+=xs}if(p<=dx){e+=dx;y+=ys}
 }
}
function poly(c,v){
 let y0=H,y1=-H;for(const p of v){y0=min(y0,r(p[1]));y1=max(y1,r(p[1]))}
 for(let y=y0;y<=y1;y++){
  const s=[];for(let i=0,j=v.length-1;i<v.length;j=i++){
   const [x1,a]=v[i],[x2,b]=v[j];if((a<=y&&b>y)||(a>y&&b<=y))s.push(x1+(y-a)*(x2-x1)/(b-a));
  }
  s.sort((a,b)=>a-b);
  for(let j=0;j<s.length;j+=2)for(let x=r(s[j]);x<=r(s[j+1]);x++)pt(x,y,c)
 }
}
function flare(x,y,w,h,p=bronze,s=1){
 let a=fade(p[2],.55*s),u=fade(p[3],.96*s),n=fade(p[4],s);
 line(x-w,y,x+w,y,a,2);line(x,y-h,x,y+h,a,2);
 line(x-w*.78,y,x+w*.78,y,u);line(x,y-h*.78,x,y+h*.78,u);
 line(x-w*.3,y,x+w*.3,y,n);line(x,y-h*.36,x,y+h*.36,n);
 rect(x-1,y-1,3,3,n)
}
function ring(x,y,w,h,p,start=0,end=turns,d=1,shear=0){
 let ox,oy;const segs=f(5+abs(end-start)*2*sqrt(w));
 for(let i=0;i<=segs;i++){
  let a=start+(end-start)*i/segs,u=x+cos(a)*w,v=y+sin(a)*h+cos(a)*shear;
  if(i)line(ox,oy,u,v,p,d);
  ox=u;oy=v;
 }
}
function dash(x,y,X,Y,c,h){
 const dx=X-x,dy=Y-y,sz=Math.hypot(dx,dy)||1,nx=-dy*h/sz,ny=dx*h/sz;
 let bx=x+dx*.66,by=y+dy*.66;
 poly(c,[[x,y],[bx+nx,by+ny],[X,Y],[bx-nx,by-ny]]);
 if(h<1.1)line(x,y,X,Y,c);
}
// A tapered, overlapping brush edge with a broken dry-ink fringe.
function stroke(x,y,rx,ry,tilt,a0,a1,thickness,p,s=1,dry=true) {
 if(abs(a0-a1)<.013||s<=0)return;
 const n=max(8,r(abs(a0-a1)*14));
 const edge=(offset,from,to,c)=>{
  let points=[],inner=[];
  for(let j=from;j<=to;j++){
   const u=j/n,a=a0+u*(a1-a0),pulse=Math.pow(sin(PI*u),.74)*(.35+.9*u),v=thickness*pulse,dir=cos(a),rise=sin(a),r=offset(v,j);
   points.push([x+(rx+r[0])*dir,y+(ry+r[0]*.65)*rise+tilt*dir]);
   inner.push([x+(rx+r[1])*dir,y+(ry+r[1]*.65)*rise+tilt*dir]);
  }
  poly(c,points.concat(inner.reverse()))
 };
 edge((v,i)=>[1.1,-v*1.5+(dry?sin(i*4.7)*1.35:0)],0,n,fade(p[0],s*.55));
 edge(v=>[0,-v],0,n,fade(p[2],s*.78));
 edge(v=>[-.2,-v*.47],f(n*.12),n,fade(p[3],s));
 edge(v=>[0,-v*.21],f(n*.32),n,fade(p[4],s));
 if(dry) {
  ring(x,y,rx+4,ry+2,fade(p[3],s*.78),a0+(a1-a0)*.3,a0+(a1-a0)*.66,1,tilt);
  ring(x,y,rx-6,ry-4,fade(p[4],s*.62),a0+(a1-a0)*.04,a0+(a1-a0)*.24,1,tilt);
 }
}
function sparks(x,y,radius,q,p,n=9,spread=turns,tilt=0,gravity=12){
 for(let i=0;i<n;i++){
  const a=tilt+spread*((i+.5)/n-.5)+sin(i*7.6)*.14,v=.56+sin(i*8.12)*.35,travel=radius*v*(.3+1.16*q),len=radius*v*.46*(1-q);
  let X=x+cos(a)*travel,Y=y+sin(a)*travel*.78+q*q*gravity;
  if(q>.61&&i%3===0)continue;
  line(X-cos(a)*len,Y-sin(a)*len*.78,X,Y,fade(p[2],1-q*.78),i%3===0?2:1);
  rect(X,Y,i%3===0?2:1,1,fade(p[i%2===0?4:3],1-q*.6));
 }
}
function cloud(x,y,rad,q,p=ash,n=7,force=1) {
 for(let i=0;i<n;i++) {
  const a=sin(i*31.3+.1),u=(i/(n-1)*2-1);
  const X=x+rad*u*(.5+q*.72),Y=y+3*sin(i*17)-q*18*force*(.68+a*.3),w=(6+6*a*a)*(1-q*.6);
  if(q>.72&&i%3===0)continue;
  rect(X-w,Y,w*1.9,3,fade(p[1],.65*(1-q)));rect(X-w*.5,Y-2,w*1.34,3,fade(p[2],.75*(1-q)));
  line(X-w*.25,Y-3,X+w*.34,Y-3,fade(p[3],.88*(1-q)));
  rect(X+2,Y-q*16,2,2,fade(p[3],.86*(1-q)));
 }
}
function clip(key,n,paint) {
 const seq=[];if(clips[key])throw Error('duplicate '+key);
 for(let i=0;i<n;i++) {
  clear();let q=(i+.12)/n;
  paint(q,i,n);
  if(l>right)throw Error('no artwork: '+key+' '+i);
  let w=right-l+1,h=btm-t+1,bits=new Uint32Array(w*h);
  for(let j=0;j<h;j++)bits.set(b.subarray((t+j)*W+l,(t+j)*W+l+w),j*w);
  const item=[0,0,w,h,l-cx,t-cy];
  seq.push(item);frames.push({item,bits});
 }
 clips[key]=seq;
}
const end=q=>scale((1-q)*2.2),lift=q=>1-(1-q)**3;
function arc(q,reach,p,sign=1,weight=1,tip=.89) {
 const head=-.82+lift(scale(q*1.8+.25))*(tip+.82),tail=-1.56+q*q*1.94;
 const R=reach-3+4*q,fadeOut=end(q);
 stroke(2,-23,R,33+weight*6,sign*1.4,tail*sign,head*sign,11*weight,p,fadeOut);
 if(q<.58)flare(2+R*cos(head),-23+sin(head)*sign*(33+weight*6)+sign*1.4,5,4,p,fadeOut*.9);
 sparks(reach*.82,-22,23*weight,q,p,5,1.85,sign*.57);
}
function whirl(q,reach,p,sign=1,weight=1,layer=0) {
 let spin=q*3.9+.54;
 const size=reach*(.89+.11*lift(q)),fadeOut=end(q),tilt=sign*(10+layer*8);
 for(let i=0;i<2;i++){
  const ang=spin+PI*i;
  stroke(0,-22,size,21+weight*2,tilt,ang-2.58+q*.45,ang,8*weight,p,fadeOut);
  if(q<.62)flare(cos(ang)*size,-22+sin(ang)*21+cos(ang)*tilt,6,5,p,fadeOut);
 }
 sparks(0,-24,reach,q,p,9,turns,0,4);
}
function thrust(q,reach,p,dy=0,weight=1,offset=0) {
 const head=reach*(.79+.21*lift(scale(q*2))),tail=13+reach*q*q*.72,y=-23+offset,s=end(q),k=scale((head-tail)/35);
 dash(tail,y+dy*tail/head,head,y+dy,fade(p[0],.68*s),6.1*weight*k);
 dash(tail+1,y+dy*tail/head,head,y+dy,fade(p[2],.87*s),4.6*weight*k);
 dash(tail+6,y+dy*tail/head,head-1,y+dy,fade(p[3],s),2.6*weight*k);
 line(tail+(head-tail)*.25,y+dy*(.25+tail*.75/head),head-1,y+dy,fade(p[4],s),weight>1.2?2:1);
 for(let i=0;i<4;i++) {
  const u=.2+.15*i,sz=reach*(.19+.031*i)*(1-q),v=head*u,qy=y+dy*u+(i%2?1:-1)*(5+weight*1.7+i+q*5);
  line(v,qy,v+sz,qy+dy*sz/head,fade(p[2+i%3],.73*s));
 }
 if(q<.53)flare(head-4,y+dy,7,7*weight,p,.9*s);
}
function quake(q,x,w,p=bronze,depth=1,n=7) {
 const eased=lift(q),s=end(q);
 ring(x,-2,w*(.42+.59*eased),10+8*eased,fade(p[3],s*.76),.22,PI-.31,2);
 ring(x,-2,w*(.35+.56*eased),8+6*eased,fade(p[4],s*.75),.33,PI-.7);
 for(let i=0;i<n;i++){
  const k=i/(n-1)-.5,bump=.58+.42*sin(i*7.13+1)**2;
  const u=x+w*k*1.79*(.47+eased*.56),y=sin(i*27)*6,sz=1+4*bump,h=(1-q)*depth*28*bump;
  const z=u+k*26;
  line(u,y,u+8*k,y+3,fade(p[0],s),2);line(u+8*k,y+3,u+18*k,y,fade(p[0],s));
  if(q<.64){
   dash(u,y,z,y-h,fade(p[2],.74*s),sz*.82);
   line(u,y,z,y-h*.86,fade(p[4],.94*s),q<.33?2:1)
  }
  const Y=y-43*depth*bump*(q*3.4*(1-q)+.19);
  const X=u+k*q*31;
  poly(fade(ash[0],s),[[X-sz,Y],[X,Y-sz*1.27],[X+sz*.71,Y-sz*.64],[X+sz,Y+sz*.7],[X-sz*.66,Y+sz]]);
  line(X-sz,Y,X,Y-sz*1.27,fade(p[3],s),2);line(X,Y-sz,X+sz*.71,Y-sz*.64,fade(p[4],s));
 }
 cloud(x,-2,w,q,ash,n,1.3);
}
for(const [key,qsign] of [['blade1',1],['blade2',-1]])clip(key,5,q=>arc(q,68,jade,qsign));
clip('blade3',7,q=>whirl(q,74,jade));
clip('blade_heavy',8,q=>{arc(q,89,bronze,1,1.44,1.1);sparks(53,-7,49,q,gold,8,PI,-1.4,8)});
clip('blade_skill_a',8,q=>{whirl(q,94,jade,1,1.34);ring(0,-10,75,19,fade(gold[3],.85*end(q)),q*6,q*6+1.77,1,-10)});
clip('blade_skill_b',10,q=>{
 whirl(q,117,jade,-1,1.44,1);whirl(q,86,gold,1,1.19,1);
 for(let i=0;i<6;i++){
  const a=q*5+i*turns/6,x=cos(a)*(61+52*q),y=-28+sin(a)*23-q*30;
  dash(x+sin(a)*18,y-cos(a)*7,x,y,fade(leaf[3],end(q)),2)
 }
});
clip('spear1',5,q=>thrust(q,108,blue,-3));
clip('spear2',5,q=>thrust(q,108,blue,9,1.23,-7));
clip('spear3',6,q=>{thrust(q,114,blue,-12,1.35,6);sparks(95,-27,29,q,bronze,7,2.2,-.2)});
clip('spear_heavy',8,q=>{thrust(q,129,gold,-1,1.65);ring(74+25*q,-24,6+3*q,10+8*q,fade(gold[3],end(q)*.74),-1.58,1.36,2,-5)});
clip('spear_skill_a',8,q=>{thrust(q,172,blue,-2,1.98);sparks(87,-22,66,q,jade,8,1.4,0,6);cloud(25,0,64,q,ash,7)});
clip('spear_skill_b',8,q=>{thrust(q,147,blue,12,1.1,-16);thrust(q,139,gold,-16,1.1,14);thrust(q,151,jade,0,1)});
clip('heavy1',7,q=>{arc(q,76,bronze,1,1.38,1.19);cloud(52,0,29,q)});
clip('heavy2',7,q=>{arc(q,76,bronze,-1,1.4,1.19);sparks(48,-24,46,q,ash,8,1.97,-1.4)});
clip('heavy3',8,q=>{whirl(q,82,bronze,1,1.64);quake(q,0,68,ash,.76,5)});
clip('heavy_heavy',8,q=>{arc(q,97,gold,1,1.67,1.12);quake(q,56,42,bronze,1.33)});
clip('heavy_skill_a',9,q=>{arc(q,102,bronze,1,1.84,1.31);quake(q,60,52,gold,1.68,7)});
clip('heavy_skill_b',10,q=>{whirl(q,144,gold,1,1.66);for(const x of [-60,60])quake(q,x,52,bronze,1.45,5)});
clip('fletch',4,q=>{sparks(24,-24,19,q,bronze,5,1.84,0,1);ring(19+q*8,-24,4,7+5*q,fade(gold[4],end(q)*.68),-1.2,1.2,1)});
for (const [name,p,n] of [['arrow',bronze,21],['hostile',red,21],['frost',blue,22],['ally',jade,18],['cloud',gold,40]])clip(name,4,(q,i)=>{
 const len=n+f(q*6),weight=n>23?1.7:1;
 dash(-len,0,0,0,fade(p[1],.43),3.24*weight);line(0,0,-len,0,p[2],2);
 line(-1,0,-n*.72,0,p[4]);poly(p[1],[[2,0],[-6,-4],[-4,0],[-6,4]]);poly(p[3],[[1,0],[-5,-3],[-4,0],[-5,3]]);line(-3,0,1,0,p[4]);
 for(const j of [-1,1]){
  line(-n*.52,0,-n*.78,3*j,p[3]);line(-n*.61,0,-n*.84,j*2,p[2]);
  if(name==='frost'||name==='cloud')line(-n*(.4+q*.5),5*j,-n*(.72+q*.5),5*j,fade(p[3],.68));
 }
 if(i===0||i===2)pt(-n-3,1-i,p[3]);
 if(n>23)flare(-5,0,5,6,p,.89);
});
// Enemy motions follow their own contact frame. Dash trails are applied at
// the moving actor, not the old feet saved in the attack-start event.
clip('cut',5,q=>arc(q,53,red,1,.83));
clip('nip',5,q=>{for(let i=-1;i<=1;i++)dash(7,-39+i*6,47,-11+i*6,fade(red[3],end(q)),1.68*(1-q)+.7)});
clip('bash',5,q=>{stroke(11,-24,26,30,0,-1.06,1.05,12,bronze,end(q));cloud(3,0,23,q)});
clip('sweep',7,q=>whirl(q,95,red,1,1.34));
clip('slam',8,q=>{arc(q,77,red,1,1.44,1.24);quake(q,49,29,bronze,.84,5)});
clip('rush',6,q=>{arc(q,37,red,-1,.78);cloud(-19,0,32,q);line(-52,-19,-9,-19,fade(red[3],end(q)))});
clip('pounce',5,q=>{for(let i=-1;i<=1;i++)dash(9,-32+i*6,34,-11+i*6,fade(bronze[3],end(q)),1.9);cloud(-16,0,27,q)});
clip('stab',6,q=>thrust(q,56,red,1,1.1));
clip('flurry',6,q=>{thrust(q,56,red,-6,.95);thrust(q,54,bronze,8,1);cloud(-20,0,33,q)});
clip('follow',6,q=>thrust(q,128,red,1,1.18));
clip('ride',6,q=>{thrust(q,37,red,-3,1.35);cloud(-32,0,44,q);for(const i of [-1,1])dash(-94+i*11,-27+i*6,-12,-28+i*6,fade(bronze[3],end(q)),1.33)});
clip('hook',6,q=>{stroke(16,-25,84,19,-4,1.46,-.94-1.24*q,9,red,end(q));line(89-q*20,-38,97-q*20,-30,fade(red[4],end(q)))});
clip('counter',6,q=>{arc(q,37,red,-1,1.12);ring(6,-23,22,25,fade(bronze[3],end(q)*.78),-1.1,.6,2)});
clip('retreat',6,q=>cloud(-11,0,31,q));
clip('spikes',7,q=>{
 for(let i=-2;i<=2;i++){
  const x=i*16,y=4*sin(i*3.8),h=29*(1-q**2);
  poly(ash[0],[[x-5,y],[x,y-h],[x+5,y]]);line(x-4,y,x,y-h,bronze[3],2);line(x-3,y-2,x,y-h,bronze[4]);line(x,y-3,x+3,y-2,ash[2]);
 }
 cloud(0,2,32,q);
});
clip('retinue',8,q=>{
 for(let i=0;i<3;i++){
  let u=(q+i/3)%1,x=(i-1)*13,y=-22-u*39,s=sin(PI*u);
  for(const j of [-1,1])line(x,y,x+4*j,y+4,fade(red[3],s),2)
 }
});
clip('warning',6,(q,i)=>{
 const a=.45+.39*sin(q*turns),w=7+.86*cos(q*turns);
 flare(0,0,10,7,red,.81);ring(0,0,w,w,fade(red[2],a),0,turns,1);
 for(const n of [-1,1])line(3*n,4*n,5*n,7*n,fade(red[3],.82));
});
// Only the game clock drives active surfaces; burst is fired on actual pulses.
clip('fire',8,q=>{
 for(let i=0;i<7;i++){
  const x=(i-3)*15,y=sin(i*7.8)*6,u=(q+i*.41)%1,y1=y-(10+14*sin(u*PI)),w=5+4*cos(u*PI*.67),dx=sin(u*PI*2)*5;
  poly(fade(red[1],.76),[[x-w-3,y],[x-w,y-9],[x+dx,y1-4],[x+w,y-5],[x+w+3,y]]);
  poly(fade(red[3],.89),[[x-w,y],[x+dx*.47,y-10],[x+dx,y1],[x+w,y-3]]);
  poly(bronze[3],[[x-w*.73,y],[x+dx*.4,y-10],[x+w*.58,y]]);
  line(x-2,y,x+1,y-4,white,2);rect(x+dx,y1-u*11-3,2,2,fade(bronze[3],1-u));
 }
});
clip('embers',7,q=>{sparks(0,-9,54,q,red,11,3.6,-PI*.5,8);cloud(0,2,42,q,ash,6)});
clip('seal',8,q=>{
 const s=end(q),R=33+14*lift(q);
 for (const d of [-1,1]) {
  line(-R*.52,d*18,R*.52,-d*18,fade(violet[2],s),4);
  line(-R*.53,d*19,R*.53,-d*19,fade(violet[4],s));
  stroke(0,-2,R,20,0,d*PI*.47+q,d*PI*.47+q+2.54,5,violet,s)
 }
 for(let i=0;i<3;i++){
  let x=(i-1)*23,y=-6-q*(32+sin(i*5)*9);
  rect(x,y-8,6,13,fade(bronze[3],s));line(x+2,y-6,x+3,y+2,fade(red[1],s));line(x+1,y-2,x+4,y-3,fade(red[2],s))
 }
});
clip('coin',8,q=>{
 for(let i=-1;i<=1;i++){
  let x=i*(10+12*q),y=-16+(8*abs(i))-q*28+q*q*39,rx=3+4*abs(sin(i+q*5)),s=end(q);
  ring(x,y,rx,8,fade(ash[0],s),0,turns,4);ring(x,y,rx,8,fade(gold[3],s),0,turns,2);ring(x,y,rx*.72,7,fade(gold[4],s),3.11,4.7);
  rect(x-2,y-2,5,5,fade(ash[0],s));rect(x-1,y-1,3,3,fade(gold[2],s));
 }
 sparks(0,-8,32,q,gold,7,turns,0,3);
});
clip('quake',8,q=>quake(q,0,87,red,1.18,9));
clip('wall',8,q=>{
 const s=end(q);
 for(let i=0;i<12;i++){
  const x=(i-5.5)*32,Y=-44*(1-q**2)*(.75+.25*sin(i*10.19)**2);
  poly(fade(violet[0],.5*s),[[x-16,2],[x-11,Y+6],[x+9,Y],[x+15,2]]);line(x-10,1,x-10,Y,fade(red[2],.78*s),3);
  line(x-10,Y,x+10,Y-3,fade(bronze[3],s),2);line(x-8,Y+3,x+5,Y+1,fade(gold[4],s));line(x-2,Y+7,x+2,Y+13,fade(red[3],s),2);
 }
 for(const d of [-1,1])line(-181,d*3,181,d*3,fade(red[3],s*.82),2);
});
clip('storm',7,q=>{
 let x=1,y=-4,s=end(q);
 for(let i=0;i<6;i++){
  const X=sin(i*24.5+q*4)*16,Y=-16-i*16-36*q;
  line(x,y,X,Y,fade(violet[0],.7*s),7);
  line(x,y,X,Y,fade(violet[2],.89*s),4);line(x,y,X,Y,fade(violet[4],s),2);
  if(i%2===1)line(X,Y,X+sin(i*10)*24,Y+11,fade(violet[3],s));
  x=X;y=Y;
 }
 sparks(0,-6,41,q,violet,9,PI,-1.57,4);ring(0,0,39,16,fade(violet[3],s),q,q+PI,2)
});
clip('shadow',7,q=>{
 for(const n of [-1,1]){
  const y=n*(28+11*q);
  dash(-62,-27+y,62,-27-y,fade(violet[0],.76*end(q)),8);
  dash(-62,-27+y,62,-27-y,fade(violet[3],end(q)),2.24);
  line(-43,-27+y*.7,62,-27-y,fade(violet[4],end(q)))
 }
 sparks(0,-23,46,q,violet)
});
function rain(q,p,n,w,dy) {
 for(let i=0;i<n;i++) {
  const u=scale(q*1.6-i%3*.14),y0=sin(i*10.47)*13-1,sz=1-u*.42,x=w*(i/(n-1)-.5),y=y0-dy*(1-u)**3,X=x-(y-y0)*.34;
  if(q>=.63&&i%2===0)continue;
  const s=scale((1-q)*2.6);
  line(X,y,X+9*sz,y-28*sz,fade(p[0],s*.75),3);
  line(X,y,X+9*sz,y-28*sz,fade(p[3],s));line(X,y,X+3*sz,y-11*sz,fade(p[4],s),2);
  line(X+7*sz,y-22*sz,X+6*sz,y-27*sz,fade(p[2],s),2);
  if(u>.7&&q<.64)flare(X,y,6,4,p,.73);
 }
}
clip('rain',8,q=>rain(q,gold,7,166,48));
clip('smash',8,q=>quake(q,0,141,gold,1.25,11));
clip('pierce',6,q=>{
 const s=end(q);
 for(let i=-1;i<=1;i++){const y=-24+i*10;dash(-71,y-12,73,y+9,fade(i?blue[3]:jade[3],s),3.6);line(-51,y-9,73,y+9,fade(blue[4],s))}
 sparks(0,-22,58,q,gold,6,2.32,0,7)
});
clip('turret',7,q=>{rain(q,blue,4,119,31);ring(0,-4,32+34*q,14,fade(blue[3],.71*end(q)),q+1.5,q+6.8)});
clip('bond',8,q=>{whirl(q,101,gold,1,1.44);sparks(0,-23,103,q,jade,12,turns,0,7)});
// Contact and support. These are intentionally smaller than the weapon trails.
for(const [name,p,radius,count] of [['hit',bronze,25,6],['block',blue,22,6],['hurt',red,32,7],['crit',gold,45,10],['break',blue,49,11],['fall',ash,31,6],['execute',jade,48,9]])clip(name,7,(q,i)=>{
 const s=end(q),w=(1-q)*radius*.45;
 if(i<=3&&name!=='fall'){
  for(let j=0;j<4;j++){
   let a=j*PI/2+.51,l=w*(j%2?1:1.49);
   dash(cos(a)*l,sin(a)*l,0,0,fade(p[2],s*.86),w*.32);dash(cos(a)*l*.89,sin(a)*l*.89,0,0,fade(p[4],s),w*.147)
  }
  flare(0,0,w,w*.68,p,s);
 }
 if(name==='break'||name==='block'){
  for(let j=0;j<4;j++){
   const a=j*PI*.5+.24,qx=cos(a)*q*22,qy=sin(a)*q*17;
   ring(qx,qy,18,17,fade(p[3],s),a-.67,a+.67,name==='break'?3:1)
  }
 }
 if(name==='fall')cloud(0,4,23,q);
 sparks(0,0,radius,q,p,count,turns,.37,13)
});
clip('guard',6,q=>{
 stroke(0,-24,27,29,0,-1.29,1.27,7,jade,.91);ring(0,-24,31,32,fade(blue[4],.72),-.91,.85);
 flare(27,-24+sin(q*turns)*13,5,6,jade,.86);
});
clip('parry',9,q=>{
 let w=14+38*lift(q),s=end(q);
 ring(0,-1,w*.77,w*.84,fade(jade[2],s*.6),0,turns,3);ring(0,-1,w*.8,w*.86,fade(jade[4],s),0,turns);
 for(let i=0;i<4;i++){let a=i*PI/2+q;stroke(0,0,w,w,0,a-.82,a+.44,4.5,gold,s)}
 sparks(0,0,69,q,gold,15,turns,.47,4);
 if(q<.6)flare(0,0,42*(1-q),24*(1-q),gold,.87);
});
clip('perfect',8,q=>{
 let w=19+47*lift(q),s=end(q);
 for(let i=0;i<3;i++){let a=i*turns/3-q*3;
  stroke(0,-21,w,w*.56,13,a-1.07,a+.37,7,jade,s);line(w*cos(a),-21+w*.63*sin(a),w*.85*cos(a),-21+w*.54*sin(a),fade(gold[4],s),2)
 }
 for(let i=0;i<8;i++){let a=i*PI/4;line(w*cos(a),-21+w*.63*sin(a),w*.9*cos(a),-21+w*.57*sin(a),fade(jade[3],s),2)}
});
clip('dodge',6,q=>{cloud(-12,0,26,q);for(let i=0;i<3;i++)dash(-13-i*6,-9-i*9,11+38*q,-9-i*9,fade(jade[3+i%2],.72*end(q)),1.33)});
clip('charge',8,q=>{
 for(let i=0;i<6;i++){
  const a=i*turns/6+q*2.1,r=24*(1-(q+.322*i)%1)+3;
  line(r*cos(a),r*sin(a),(r+5)*cos(a),(r+5)*sin(a),fade(gold[3+i%2],.8),i%3===0?2:1)
 }
 flare(0,0,8+3*sin(q*turns),6,gold,.89)
});
clip('heal',10,q=>{
 const s=end(q);ring(0,0,27+7*q,6,fade(leaf[3],.79*s),q,q+5.2,2);
 for(let i=0;i<7;i++){
  const u=(q*1.27+.41*i)%1,x=sin(i*7.4+u*2.1)*21,y=-u*54,bright=sin(PI*u);
  if(i%2)flare(x,y,4,6,leaf,s*bright);
  else {line(x-3,y,x+3,y,fade(leaf[3],s*bright),2);line(x,y-3,x,y+3,fade(leaf[4],s*bright),2)}
 }
});
clip('ward',8,q=>{
 for(const j of [-1,1]){
  let a=j*PI*.5;ring(0,-22,23,30,fade(blue[3],.83),a+.66+q*PI,a+1.66+q*PI);
  line(j*22,-4,j*24,-10,blue[4]);line(j*24,-10,j*24,-16,blue[3],2)
 }
 ring(0,0,22,5,fade(blue[3],.63),0,PI);
});
clip('cold',8,q=>{
 for(let j=-2;j<=2;j++){
  const x=j*9,y=-8+4*sin(j*7+q*turns);poly(fade(blue[2],.77),[[x-4,1],[x,y],[x+4,1]]);line(x-4,1,x,y,blue[4]);line(x,0,x,y,blue[3])
 }
});
clip('snare',8,q=>{
 for(const sign of [-1,1]){
  ring(0,-12,24,7,fade(violet[3],.86),-.31,PI+.19,2,9*sign);flare(sign*23,-12+sin(turns*q)*8,3,4,violet,.7)
 }
});
clip('broken',8,q=>{
 for(let i=0;i<3;i++){let a=i*2.09+q*turns;flare(cos(a)*16,sin(a)*4,4,4,bronze,.76)}
});
clip('phase',10,q=>{
 const s=end(q),r=46+27*lift(q);
 for(const j of [-1,1]){
  stroke(0,-32,r,52,0,j*1.1,j*(.4-1.48*lift(q)),8,red,s);
  line(j*r,-40,j*(r+12),-40,fade(gold[3],s),2)
 }
 sparks(0,-28,83,q,red,17,turns,0,16);cloud(0,0,54,q)
});
clip('elite',8,q=>{
 for(let i=0;i<8;i++){
  const u=(i*.31+q)%1,x=(i%2?1:-1)*(13+13*abs(sin(i*6.59+u))),y=-u*50;
  line(x,y,x-1,y+4,fade(red[3],.84*sin(u*PI)),i%3?1:2)
 }
});
// The ten bond arts use different silhouettes, not colour swaps. Cels are
// layered behind the feet to leave enemy tells and critical hits legible.
clip('ox',10,q=>{
 const s=end(q),u=lift(q),r=52+39*u;
 for(const j of [-1,1]){
  stroke(0,-37,r,53,-10,j*.32,j*1.58,11,bronze,s);
  const x=j*(20+u*5),y=-49+q*12;
  let horn=[[x,y],[x+j*28,y-8],[x+j*49,y-34],[x+j*42,y-9],[x+j*27,y+3],[x,y+8]];
  poly(fade(ash[1],.67*s),horn);line(x,y,x+j*28,y-8,fade(gold[3],s),3);line(x+j*28,y-8,x+j*49,y-34,fade(white,s),2);
  dash(x,y+11,x-j*14,y+17,fade(red[3],s),3);
 }
 quake(q,0,92,bronze,.67,7)
});
clip('hunt',10,q=>{
 for(let i=-2;i<=2;i++){const x=116*(1-q),y=-22+i*15;
  dash(x-100,y-34,x+35,y+12,fade(jade[3],end(q)),4);line(x-57,y-20,x+35,y+12,fade(gold[4],end(q)));
  line(x+33,y+11,x+24,y+1,fade(gold[3],end(q)),2);
 }
 sparks(1,-24,79,q,gold,12,turns)
});
clip('tide',10,q=>{
 for(let i=-2;i<=2;i++){
  let x=36*i,y=-20-(1-abs(i)*.28)*34*lift(q),s=end(q);
  poly(fade(blue[1],s*.6),[[x-15,-13],[x-14,y],[x,y-7],[x+14,y],[x+16,-13],[x,3]]);
  line(x-14,y,x,y-7,fade(blue[4],s),2);line(x,y-7,x+14,y,fade(blue[3],s),2);
  line(x,y,x,-10,fade(gold[3],s));line(x+14,y+1,x+14,-11,fade(blue[3],s));
 }
 for(let i=0;i<3;i++)ring(0,-2,77+17*q+i*11,8+6*i,fade(blue[3+i%2],.7*end(q)),q+.09,PI+i*.18,2)
});
clip('song',10,q=>{
 for(let i=0;i<3;i++){
  const a=q*2.4+i*turns/3;stroke(0,-21,60+36*q,19+i*5,i*13-11,a-2,a-.12,7,i===1?leaf:jade,end(q))
 }
 for(let i=0;i<11;i++) {
  let x=91*sin(i*.91+q*.68),y=-3-(q+.13)*(.54+.4*cos(i*37.6))*83;
  if(i%2)flare(x,y,5,7,leaf,end(q));else dash(x,y,x+13,y-9,fade(jade[3],end(q)),3.11)
 }
});
clip('machine',10,q=>{
 for(let j=0;j<7;j++){
  const a=q*1.33+j*turns/7,u=sin(a),v=cos(a),R=72+21*q,x=v*R,y=-28+u*R*.57;
  dash(.23*x,-28+.23*u*R*.57,x,y,fade(blue[3],end(q)),4.6);line(.53*x,-28+.53*u*R*.57,x,y,fade(white,end(q)));
  line(x,y,x-v*11+u*4,y-u*9-v*4,fade(gold[3],end(q)),2)
 }
 ring(0,-27,57,31,fade(gold[3],.86*end(q)),q,q+turns)
});
clip('mountain',10,q=>{
 let s=end(q);
 for(let i=-2;i<=2;i++){
  const x=i*33,y=-lift(q)*(68-abs(i)*17),base=1+abs(i)*2;
  poly(fade(jade[1],s*.67),[[x-31,base],[x-11,y*.54],[x,y],[x+3,y*.58],[x+14,y*.71],[x+36,base]]);
  line(x-31,base,x-11,y*.54,fade(leaf[2],s),2);line(x-11,y*.54,x,y,fade(leaf[3],s),2);line(x,y,x+3,y*.58,fade(gold[4],s),2)
 }
 ring(0,-9,96,19,fade(gold[3],s),q,q+5.2,2);rain(q,gold,5,132,78)
});
clip('wheel',10,q=>{
 for(const j of [-1,1]){
  const x=j*(29+43*q),R=34+7*lift(q),s=end(q);
  for(let i=0;i<7;i++){
   const a=turns*i/7+q*4;stroke(x,-36,R,R,0,a-.7,a,7,bronze,s,false);
   dash(x+cos(a)*17,-36+sin(a)*17,x+cos(a-.43)*46,-36+sin(a-.43)*46,fade(gold[3],s),4);
   line(x+cos(a)*14,-36+sin(a)*14,x+cos(a)*29,-36+sin(a)*29,fade(bronze[3],s),2)
  }
  ring(x,-36,13,13,fade(gold[4],s),0,turns,2)
 }
});
clip('forge',10,q=>{
 for (const i of [-1,1]){
  const x=i*(65-42*lift(q)),y=-87+61*lift(q),s=end(q);
  line(x,y,x+i*53,y+32,fade(ash[1],s),7);line(x,y,x+i*53,y+32,fade(bronze[3],s),2);
  line(x-i*12,y+16,x+i*12,y-16,fade(ash[0],s),18);line(x-i*12,y+16,x+i*12,y-16,fade(blue[2],s),13);
  line(x-i*18,y+15,x+i*6,y-17,fade(gold[3],s),2)
 }
 sparks(0,-14,90,q,bronze,14,PI,-PI*.5,12);cloud(0,1,59,q)
});
clip('rice',10,q=>{
 const s=end(q);
 for(const i of [-1,1]){
  const r=41+31*lift(q);
  for(let j=0;j<6;j++){
   const a=j*.34,x=i*r*sin(a),y=-1-75*(1-cos(a))*.66;
   if(j>0)line(x,y,i*r*sin(a-.34),-1-75*(1-cos(a-.34))*.66,fade(gold[3],s),2);
   for(const side of [-1,1])dash(x,y,x+side*13*i*cos(a-1.55)+i*8,y+side*11*sin(a-1.55)-9,fade((j%2?leaf:gold)[3],s),3.1);
   if(j===5)flare(x,y-9,6,7,gold,s);
  }
 }
 ring(0,-2,71,12,fade(leaf[3],s),0,PI,2)
});
clip('country',10,q=>{
 for(let i=0;i<3;i++)stroke(0,-28,71+21*i,31+i*6,12-14*i,q*4+i*2-2.2,q*4+i*2,9,i===1?jade:gold,end(q));
 for(const j of [-1,1]){
  let x=j*(19+79*lift(q)),y=-94+20*q;
  line(x,y+7,x-j*29,y+26,fade(gold[3],end(q)),3);
  line(x-j*29,y+26,x-j*39,y+18,fade(gold[4],end(q)),2)
 }
 sparks(0,-23,95,q,gold,16,turns,.07,4)
});
// Dry brushed plaque for timing-sensitive cues.
clip('plaque',1,()=>{
 for(let y=-14;y<=14;y++){
  let right=91+sin(y*8)*5+3*cos(y*3.7)-abs(y)*.91,left=-right+sin(y*6.83)*7;
  line(left,y,right,y,fade(K,y===14?.69:.92));
  if(y%3===0){line(right+3,y,right+sin(y*3.43)*7+9,y,fade(ash[0],.81));line(left-1,y,left-sin(y*2.52)*6-8,y,fade(ash[0],.79))}
 }
 for (let j of [-1,1])line(-71,j*13,71,j*13,fade(bronze[3],.7));
});
// Keep the legacy pages byte-for-byte stable. New combat tracks get their
// own atlas and share the same lossless pixel brush and anchor arithmetic.
const arcadeStart=frames.length;
require('./arcade_brush.cjs')({clip,scale,lift,end,rect,pt,poly,ring,line,dash,stroke,sparks,cloud,flare,fade,jade,bronze,ash,blue,gold,leaf});
const formsStart=frames.length;
require('./form_brush.cjs')({clip,scale,lift,end,rect,pt,poly,ring,line,dash,stroke,cloud,fade,jade,bronze,ash,blue,gold,leaf});
const page2=['ox','hunt','tide','song','machine','mountain','wheel','forge','rice','country','bond'];
const specials=new Set(page2.flatMap(k=>clips[k]));
for(const page of [0,1,2,3]){
 const part=frames.filter((a,i)=>(i>=formsStart ? 3 : i>=arcadeStart ? 2 : Number(specials.has(a.item)))===page);
 let sheetW=page===3 ? 512 : 2048,sheetH=0,rows=[];
 part.sort((a,b)=>b.item[3]-a.item[3]);
 for(const {item} of part){
  let w=item[2],h=item[3];
  let row=rows.find(a=>a.rest>=w+2&&a.h>=h+2);
  if(!row){row={rest:sheetW,y:sheetH,h:h+2};rows.push(row);sheetH+=row.h;}
  item[0]=sheetW-row.rest+1;item[1]=row.y+1;row.rest-=w+2;item.push(page);
 }
 if(sheetH>2048)throw Error('atlas height '+sheetH);
 const sheet=new Uint32Array(sheetW*sheetH);
 for(const {item:[x,y,w,h],bits} of part)for(let j=0;j<h;j++)sheet.set(bits.subarray(j*w,(j+1)*w),(y+j)*sheetW+x);
 png(out+'ink'+page+'.png',sheetW,sheetH,sheet);
 console.log('ink'+page+': '+part.length+' trimmed cels / '+sheetW+'x'+sheetH+' RGBA / '+fs.statSync(out+'ink'+page+'.png').size+' bytes');
}
fs.writeFileSync(out+'ink_index.gd','extends RefCounted\n## Generated by brush.cjs · sx, sy, w, h, anchor-relative left and top, atlas page\nconst FRAMES := {\n'+Object.entries(clips).map(([k,v])=>'\t"'+k+'":'+JSON.stringify(v)).join(',\n')+'\n}\n');
console.log(Object.keys(clips).length+' effect families / '+frames.length+' trimmed cels');
