/* 布衣天下 · 山川卷
 * Original native-resolution pixel scenery. No network, stock photos, AI textures,
 * canvas, or build-time packages. This crafts and bakes the layered sprites;
 * the distributable only needs the PNGs and fields.gd. Node 20+.
 */
"use strict";
const fs=require("node:fs"),path=require("node:path"),z=require("node:zlib");
const out=path.join(__dirname,"..");
let s=181;
function seed(k){s=k>>>0}
function random(){s=(1664525*s+1013904223)>>>0;return s/4294967296}
function R(a,b){return a+Math.floor(random()*(b-a+1))}
const pick=a=>a[R(0,a.length-1)], chance=f=>random()<f;
function bytes(n){let b=Buffer.alloc(4);b.writeUInt32BE(n>>>0,0);return b}
function chunk(key,data){let v=Buffer.concat([Buffer.from(key),data]);let m=0xffffffff;for(let n of v){m^=n;for(let k=0;k<8;k++)m=(m>>>1)^((m&1)?0xedb88320:0)}return Buffer.concat([bytes(data.length),v,bytes(~m)])}
let colors={};
function col(c){
 if(Array.isArray(c))return c;
 if(colors[c])return colors[c];
 let v=parseInt(c,16);
 return colors[c]=[(v>>16)&255,(v>>8)&255,v&255,255];
}
function mix(a,b,r=.5){let c=col(a),d=col(b);r=Math.min(1,Math.max(0,r));return [0,1,2,3].map(i=>Math.round(c[i]+r*(d[i]-c[i])))}
function alpha(c,a){const x=col(c);return [x[0],x[1],x[2],Math.round(255*Math.min(1,Math.max(0,a)))]}
const fade=(c,r)=>mix(c,'201a2b',r),lit=(c,r)=>mix(c,'ffe2a0',r);
const Ink="251d2a",Ink2="3f3040",gold="ebb364",scarlet="b3372b",light="ffebbb";
let W,H,B,wrap=false;
function start(w,h,repeat=false){W=w;H=h;B=Buffer.alloc(W*H*4);wrap=repeat}
function dot(x,y,c){
 x=Math.round(x);y=Math.round(y);if(y<0||y>=H)return;if(wrap)x=(x%W+W)%W;
 if(x<0||x>=W)return;let i=(y*W+x)*4,d=col(c);
 if(d[3]===255||B[i+3]===0){B[i]=d[0];B[i+1]=d[1];B[i+2]=d[2];B[i+3]=d[3];return}
 let a=d[3]/255,b=B[i+3]/255*(1-a),v=a+b;if(!v)return;
 for(let k=0;k<3;k++)B[i+k]=Math.round((d[k]*a+B[i+k]*b)/v);
 B[i+3]=Math.round(v*255);
}
function box(x,y,w,h,c){
 x=Math.round(x);y=Math.round(y);c=col(c);
 let x1=x+Math.round(w),y1=Math.min(H,y+Math.round(h));
 if(!wrap){x=Math.max(0,x);x1=Math.min(W,x1)}
 for(let j=Math.max(0,y);j<y1;j++)for(let i=x;i<x1;i++)dot(i,j,c);
}
function stroke(x,y,u,v,c,r=1){
 let dx=u-x,dy=v-y,n=Math.max(1,Math.ceil(Math.max(Math.abs(dx),Math.abs(dy))));
 c=col(c);
 for(let i=0;i<=n;i++){
  let a=x+i/n*dx,b=y+i/n*dy;
  if(r===1)dot(a,b,c);else box(a-(r>>1),b-(r>>1),r,r,c)
 }
}
function pathline(pts,c,r=1){for(let i=2;i<pts.length;i+=2)stroke(pts[i-2],pts[i-1],pts[i],pts[i+1],c,r)}
function poly(pts,c){
 let lo=H,hi=0;for(let i=1;i<pts.length;i+=2){lo=Math.min(pts[i],lo);hi=Math.max(pts[i],hi)}
 c=col(c);
 for(let y=Math.max(0,Math.ceil(lo));y<Math.min(H,hi);y++){
  let xx=[];for(let j=0,i=pts.length-2;j<pts.length;i=j,j+=2){
   let ya=pts[i+1],yb=pts[j+1];
   if((ya<=y&&yb>y)||(ya>y&&yb<=y))xx.push(pts[i]+(y-ya)/(yb-ya)*(pts[j]-pts[i]))
  }
  xx.sort((a,b)=>a-b);
  for(let i=0;i+1<xx.length;i+=2)box(Math.ceil(xx[i]),y,Math.ceil(xx[i+1])-Math.ceil(xx[i]),1,c)
 }
}
function oval(x,y,rx,ry,c){c=col(c);ry=Math.max(1,Math.round(ry));for(let i=-ry;i<=ry;i++){let r=Math.round(Math.sqrt(1-(i/ry)**2)*rx);box(Math.round(x)-r,Math.round(y)+i,2*r+1,1,c)}}
function glow(x,y,rx,ry,c,f=.25){let a=col(c);for(let j=-ry;j<=ry;j++)for(let i=-rx;i<=rx;i++){let t=1-Math.sqrt((i/rx)**2+(j/ry)**2);if(t>0)dot(x+i,y+j,alpha(a,Math.round(18*t*t)*f/18))}}
function grad(y,y2,a,b,n=16,x=0,end=W){for(let yy=y;yy<=y2;yy++)box(x,yy,end-x,1,mix(a,b,Math.round((yy-y)*n/(y2-y))/n))}
function bake(name){
 let data=Buffer.alloc(H*(1+W*4));
 for(let i=0;i<H;i++)B.copy(data,i*(1+W*4)+1,i*W*4,(i+1)*W*4)
 let png=Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),chunk('IHDR',Buffer.concat([bytes(W),bytes(H),Buffer.from([8,6,0,0,0])])),chunk('IDAT',z.deflateSync(data,{level:9})),chunk('IEND',Buffer.alloc(0))]);
 fs.writeFileSync(path.join(out,name+'.png'),png);
}
function stripe(x,y,w,h,c,n,colormix=0){
 for(let i=0;i<n;i++)box(x+R(0,w),y+R(0,h),R(1,Math.max(1,Math.round(w/6))),R(1,2),colormix?mix(c,light,random()*colormix):c);
}
function sprig(x,y,size,c){
 for(let i=-2;i<=2;i++)stroke(x+R(-1,1),y,x+i*size/2+R(-1,1),y-R(2,size+2),c)
}
// heavens, amber lit clouds, distant ink, hill shade/lit, leafy shade/sun, walls, roof, earth
let palettes={
 village:"5c485d b76656 ffbc67 fff1af 95504a 65404a 9a5340 56383b 9c5638 b07450 6b4136 b18b65",
 home:"74a2ae d0c49a f9dfa3 fff3ca 8f9d86 596d62 809361 364d3f 879943 c4996f 936041 b69c73",
 forest:"355769 82988c e0cf91 fff5d1 697d6b 466158 506e59 233d39 84944f 988662 60513e 9a956e",
 fort:"1e243f 4c4867 bd7062 f2d89f 594458 3f344a 5f4351 2a2638 775044 89513b 4a3b3e 816758",
 town:"52788e b49d92 fbd1a2 fff2c1 a48674 796970 948575 494b48 a69651 d0a47a 444454 b59272",
 docks:"503d5c b05f60 f3a655 ffdf82 9b5d4f 6e4350 8c5749 403039 9e593d b66a45 59424a a17a5e",
 river:"657d86 a4b6ac e1d7b0 f4e9c7 83968b 5c7679 748781 395351 899765 b89c73 596368 9e9370",
 shrine:"282f4a 566675 cbb675 f2e0a3 68636a 3c414a 6d6753 2a3539 7c794d 9f7040 373443 887662",
 snow:"6a7e9a adb7c7 e3d5c5 fff5e1 93a2b2 5a6e85 96a8ba 394855 738893 b9886f 555967 b7c5c9",
 field:"6d8891 daba83 f7d99e fff4c1 be9562 847252 998252 614931 b6933f b18953 6a5542 c4a064",
 capital:"1e2944 575175 d5866b ffe6af 65506a 453956 644359 32283c 694a44 a55a44 393649 846d6b",
 camp:"52485c be7353 f9bb72 fbe6b4 915953 67494a 865449 47383a 925737 ac7952 4e3b3c ac8665",
};
let sky1,sky2,sky3,sun,haze,rock,ridge,leaf0,leaf1,wall,tile,earth,key,night,snow,sun_x,sun_y;
function palette(k){
 [sky1,sky2,sky3,sun,haze,rock,ridge,leaf0,leaf1,wall,tile,earth]=palettes[k].split(" ");key=k;
 night=['capital','shrine','fort'].includes(k);
 snow=k==='snow';
 [sun_x,sun_y]=({village:[343,84],home:[297,80],forest:[249,50],fort:[372,58],town:[253,67],docks:[365,83],river:[449,72],shrine:[325,49],snow:[331,66],field:[226,65],capital:[394,60],camp:[293,77]})[k]
}
function cloud(x,y,w,h,shadow,bright){
 // Flat wind-shorn clouds with scalloped rims. 
 let lobes=[];
 for(let i=0;i<13;i++){
  let u=i/12,shift=R(-3,3);
  lobes.push([x+w*(u-.5),y+shift/3,w*R(3,13)/100, Math.max(1,Math.sin(u*Math.PI)*h*(.32+random()*.6))])
 }
 for(let [u,v,a,b] of lobes)oval(u,v,a,b,bright);
 for(let [u,v,a,b] of lobes)oval(u+3,v-2,a,b,shadow);
 for(let i=0;i<8;i++)box(x+R(-w*.65,w*.4),y+R(-3,6),R(4,Math.floor(w*.45)),1,pick([bright,shadow]));
}
function skies(){
 start(640,208);
 grad(0,72,sky1,sky2,16);grad(73,146,sky2,sky3,15);box(0,147,640,62,sky3);
 if(night)for(let i=0;i<150;i++){let u=R(0,640),v=R(0,82);dot(u,v,alpha(sun,random()*.65));if(chance(.07))stroke(u-1,v,u+1,v,alpha(sun,.38))}
 let r=night?18:key==='village'||key==='docks'?24:17;
 glow(sun_x,sun_y,150,124,sun,night?.18:.52);
 oval(sun_x,sun_y,r+3,r+3,alpha(sun,.27));
 oval(sun_x,sun_y,r,r,sun);
 if(night)for(let i=0;i<14;i++){let a=R(-r*.5,r*.5),b=R(-r*.6,r*.7);oval(sun_x+a,sun_y+b,R(1,4),R(1,2),alpha(sky2,.15))}
 for(let i=0;i<32;i++){
  let x=R(-15,645),y=R(-6,123),w=R(32,157);
  if(Math.abs(x-sun_x)<80&&Math.abs(y-sun_y)<r-4)continue;
  let h=R(3,14),v=mix(sky1,sky3,y/150),dark=mix(v,night?sky2:haze,random()*.58);
  cloud(x,y,w,h,dark,mix(v,sun,.2+random()*.25))
 }
 for(let i=0;i<45;i++){
  let x=R(0,W),y=R(18,113);
  if(Math.abs(x-sun_x)<55&&Math.abs(y-sun_y)<r-1)continue;
  box(x,y,R(4,68),1,alpha(sun,.15));
 }
 box(sun_x-r-13,sun_y+r-5,2*r,1,alpha(sky2,.5));
 box(sun_x-6,sun_y+r-3,r+19,2,alpha(sky2,.6));
 if(!night)box(sun_x-r,sun_y+r+3,r+80,2,alpha(sun,.4));
 bake(key+"_sky");
}
function mountain(cx,base,w,h,body,face,highlight,rugged){
 let top=cx+R(-Math.floor(w*.16),Math.floor(w*.1)),y=base-h;
 let pts=[cx-w*.55,base,cx-w*.34,y+h*.74,top-w*.17,y+h*.49,top-w*.06,y+h*.13,top,y,top+w*.09,y+h*.19,cx+w*.17,y+h*.42,cx+w*.26,y+h*.60,cx+w*.51,base];
 let outline=[];
 for(let m=0;m<pts.length-2;m+=2){
  let u=pts[m],v=pts[m+1],a=pts[m+2],b=pts[m+3],n=Math.ceil(Math.hypot(a-u,b-v)/6);
  for(let i=0;i<n;i++){let t=i/n,d=R(-3,3);outline.push(u+(a-u)*t+(i?d:0),v+(b-v)*t+(i?R(-3,3):0))}
 }
 outline.push(cx+w*.53,base,cx-w*.55,base);
 poly(outline,body);
 let split=outline.indexOf(top);
 if(split<2)return;
 let x1=top+w*.04,y1=y+h*.38;
 poly([...outline.slice(0,split+2),top-3,y+9,x1,y1,x1-w*.08,y+h*.33,top-w*.14,y+h*.63,top-w*.125,y+h*.64,top-w*.03,y+h*.55,cx-w*.24,y+h*.92,cx-w*.4,base],face);
 if(rugged){
  let snowcolor=snow?mix(phase(body),sun,.45):highlight;
  poly([top-w*.062,y+h*.17,top-4,y+5,top,y,top+w*.051,y+h*.13,top+w*.03,y+h*.12,top+w*.032,y+h*.175,top-1,y+4,top-2,y+h*.22,top-4,y+h*.16,top-w*.08,y+h*.28],snowcolor)
 }
 for(let j=0;j<15;j++){
  let r=random()*.72+.15,xx=top+r*w*(random()*.4-.22),yy=y+h*r;
  stroke(xx,yy,xx-R(-2,11),yy+R(2,Math.ceil(h*.12)),alpha(pick([face,body,highlight]),random()*.65));
 }
}
const phase=c=>mix(c,sky3,.45);
function pine(x,y,h,c,edges,snowy=false){
 let dx=R(-2,2);
 stroke(x,y,x+dx,y-h,c,Math.max(1,Math.round(h/23)));
 for(let j=0;j<7;j++){
  let u=j/7,v=y-h+u*h*.72,d=h*(.04+u*.19);
  let o=x+dx*(1-u);poly([o,v-2,o+d*.6,v+h*.08,o+d+R(-1,2),v+h*.14,o+d*.3,v+h*.12,o+d*.45,v+h*.16,o,v+h*.14,o-d*.8,v+h*.16,o-d,v+h*.14,o-d*.32,v+.064*h],c);
  if(d>1)stroke(o,v,o-d,v+h*.14,edges);
  if(snowy&&d>1)stroke(o,v,o+d*.9,v+h*.13,mix(edges,sun,.31),R(1,2));
 }
}
function hills(){
 start(1280,208,true);
 let flat=['field','docks','river','town','capital'].includes(key);
 for(let layer=0;layer<3;layer++){
  let body=[mix(haze,sky3,.34),haze,rock][layer];
  let bright=[mix(haze,sky3,.56),mix(haze,sky3,.21),ridge][layer];
  let base=[147,166,188][layer]+(flat?-6:0);
  let x=-20;
  for(let j=0;j<18;j++,x+=R(65,107)){
   let h=R(34+layer*3,90-layer*7)+(snow?16:0)-(flat?20:0);
   if(Math.abs(x-sun_x)<132)h=Math.min(h,base-sun_y-30);
   if(key==="village"&&j===1)h=94;
   mountain(x,base,R(133,306),h,body,bright,mix(bright,sky3,.38),layer<2)
  }
  box(0,base,1280,208-base,body);
  if(layer>0&&key!=="field"){
   for(let i=0;i<210;i++)pine(R(0,W),base-R(0,9),R(7,21),body,bright);
  }
  let mist=mix(sky3,body,.42);
  for(let y=base-27;y<=base;y++)box(0,y,W,1,alpha(mist,(y-base+27)/40));
  for(let i=0;i<23;i++){
   let y=base-R(1,26);box(R(0,W),y,R(35,189),R(1,4),alpha(mist,.35))
  }
 }
 // Slivers of watch towers and bannered hill towns
 if(key!=="forest"&&key!=="home"&&key!=="field")for(let [x,y,h] of [[66,114,23],[217,153,16],[463,126,33],[526,142,24],[710,127,29],[937,146,31],[1168,132,18]]){
  let c=mix(rock,haze,.33);hillPagoda(x,y,h,c)
 }
 if(!["field","river","docks"].includes(key))for(let i=0;i<66;i++){let x=R(0,W);pine(x,185,R(20,58),rock,mix(rock,ridge,.4),snow)}
 bake(key+"_ridge")
}
function hillPagoda(x,y,h,c){
 let w=h*.55;box(x-w*.45,y,w*.9,174-y,c);
 for(let i=0;i<3;i++){
  let u=y-i*h*.27,d=w*(.95-i*.15);
  box(x-d*.43,u-h*.25,d*.86,h*.3,c);
  poly([x-d,u-4,x-d*.84,u-2,x-d*.4,u-h*.2,x,u-h*.36,x+d*.41,u-h*.2,x+d*.82,u-2,x+d,u-4,x+d*.8,u+1,x-d*.85,u+1],c);
  if(!i)box(x-d*.16,u+2,d*.32,6,mix(c,haze,.8));
  for(let j=-1;j<=1;j++)if(chance(.77))box(x+j*d*.27,u+1,1,2,mix(c,sky3,.7));
 }
 stroke(x,y-h*.82,x,y-h*1.1,c);
 poly([x-w*.45,y,x-w*2.1,174,x+w*3,174,x+w*.51,y+5],c);
 for(let j=0;j<8;j++)pine(x+R(-w*1.6,w*1.6),158,R(13,29),c,c)
}
// Every tree starts with timber and large masses, followed by tapered ink clusters.
// At native resolution the broken contours make the leaves read as one brushstroke.
function bough(pts,diam,c,c2){
 for(let i=0;i<pts.length-2;i+=2){
  let w=Math.max(1,Math.round(diam*(1-i/(pts.length))));
  stroke(pts[i],pts[i+1],pts[i+2],pts[i+3],c,w);
  if(w>=3)stroke(pts[i]-w*.26,pts[i+1]-1,pts[i+2]-w*.26,pts[i+3]-1,c2,Math.max(1,Math.round(w/4)));
 }
}
function pad(x,y,w,h,a,b,c){
 let n=Math.max(5,Math.ceil(w*.6)),lay=[];
 for(let j=0;j<n;j++){
  let r=R(-w,w),v=y+R(-h,h)*Math.sqrt(Math.max(0,1-r*r/(w*w)));
  let d=R(3,Math.ceil(w*.42));lay.push([x+r,v,d,Math.max(2,Math.round(d*.48))])
 }
 oval(x,y,w,h,a);
 for(let [u,v,d,e] of lay)oval(u,v,d,e,a);
 for(let [u,v,d,e] of lay){
  if(v>y+h*.28&&chance(.8))continue;
  oval(u-1,v-1,d-1,e-1,b);
  if(chance(.65)){
   box(u-d*.67,v-e,d*.7,1,c);box(u-d*.67+2,v-e-1,R(1,3),2,c);
   box(u-d*.67-2,v-e+2,R(1,2),1,c);
  }
 }
 for(let i=0;i<w*.9;i++){
  let j=R(-w,w),k=R(-h-3,h+2);
  box(x+j,y+k,R(1,3),R(1,2),k<0?pick([c,b,c]):pick([a,b,a]));
 }
}
function tree(x,y,h,variant="wide",a=leaf0,b=leaf1){
 let willow=variant==="willow",bare=variant==="bare",lean=R(-19,4);
 let branch=fade(a,.5),shine=mix(wall,a,.5),crowns=[];
 const tr=(u,v)=>[x+h*u*.01,y-h*v*.01];
 let trunk=[...tr(0,0),...tr(3,20),...tr(-2,42),...tr(lean*.7,67),...tr(lean,90)];
 poly([...tr(-15,0),...tr(-4,7),...tr(-4,18),...tr(6,22),...tr(8,5),...tr(16,0)],branch);
 for(let j=0;j<7;j++){
  let xx=trunk[2+2*R(0,2)];
  let u=(j%2?1:-1)*R(11,42),v=R(53,98),[ix,iy]=tr(u,v);
  let begin=j<5?4:6;
  let pts=[trunk[begin],trunk[begin+1],...tr(u*.48,v-18),...tr(u*.83,v-16),ix,iy];
  bough(pts,Math.ceil(h*.047),branch,shine);
  for(let k=0;k<4;k++){
   let jx=ix+R(-12,12),jy=iy-R(1,10);
   pathline([ix,iy+3,jx,iy-3,jx+R(-7,7),jy],branch);
  }
  crowns.push([ix,iy]);
 }
 bough(trunk,Math.ceil(h*.091),branch,shine);
 if(bare)return;
 crowns.push(tr(lean,93));
 let middle=mix(a,b,.54);
 for(let [u,v] of crowns){
  let w=R(14,26)*h/103;
  if(willow)for(let j=0;j<10;j++){
   let lx=u+R(-w,w),len=R(.1*h,.53*h),sway=R(-3,1);
   for(let k=0;k<len;k++){
    let xx=lx+sway*k/len+1.35*Math.sin(Math.PI*k/len);
    if(chance(.83))box(xx,v+k,1,2,a);
    if(chance(.56))box(xx-1,v+k,1,2,chance(.3)?b:middle);
    if(chance(.42))dot(xx+1,v+k+1,middle);
   }
  }
  pad(u,v,Math.floor(w),Math.max(3,Math.round(w*.42)),a,middle,b)
 }
}
function bamboo(x,y,h,dense=false){
 for(let i=0;i<(dense?11:6);i++){
  let bx=x+R(-20,20),dx=R(-31,32),top=y-h+R(-20,25),m=R(2,6);
  let c=pick([leaf0,mix(leaf0,rock,.48),fade(leaf0,.38)]);
  stroke(bx,y,bx+dx,top,c,m);
  stroke(bx-m*.26,y,bx+dx-m*.26,top,mix(c,leaf1,.52));
  for(let yy=top;yy<y-5;yy+=R(9,19)){
   let u=bx+dx*(y-yy)/(y-top);
   box(u-m*.5-1,yy,m+1,1,fade(c,.4));box(u-m*.5-1,yy+1,m,1,mix(c,leaf1,.65));
   if(chance(.74)&&yy<y-20){
    let d=pick([-1,1]),xx=u+R(13,40)*d,v=yy-R(6,18);
    stroke(u,yy,xx,v,c);
    for(let j=0;j<12;j++){
     let amount=R(3,12)/10,k=u+(xx-u)*amount,l=yy+(v-yy)*amount;
     let ex=k+d*R(4,18),ey=l+R(-7,13);
     let pc=pick([leaf0,mix(c,leaf1,.46),c,leaf1]);
     poly([k,l,(k+ex)/2,l-3,ex,ey,(k+ex)/2,l+1],pc);
    }
   }
  }
 }
}
function stone(x,y,w,h,base){
 let pts=[x-w*.5,y,x-w*.44,y-h*.52,x-w*.2,y-h,x+w*.24,y-h*.93,x+w*.44,y-h*.63,x+w*.5,y];
 poly(pts,fade(base,.43));
 poly([x-w*.5,y,x-w*.44,y-h*.52,x-w*.2,y-h,x+w*.22,y-h*.93,x+.17*w,y-h*.74,x-w*.12,y-h*.48,x-w*.16,y],base);
 poly([x-w*.44,y-h*.52,x-w*.2,y-h,x+w*.22,y-h*.93,x+.17*w,y-h*.74,x-w*.1,y-h*.7],snow?'dbe3dc':lit(base,.26));
 stroke(x-w*.2,y-h,x+w*.22,y-h*.93,snow?'edede1':lit(base,.47));
}
function shrub(x,y,sz=1){
 let a=mix(leaf0,rock,.14),b=mix(leaf0,leaf1,.49); 
 for(let i=0;i<5;i++)pad(x+R(-17,17)*sz,y-R(2,12)*sz,R(4,13)*sz,R(3,7)*sz,a,b,leaf1);
}
function fence(x,y,w,h=22,b=wall){
 let c=fade(b,.63);
 for(let j=0;j<2;j++){
  let yy=y-h*(j===0?.75:.35);box(x,yy,w,4,c);box(x,yy,w,1,b)
 }
 for(let i=0;i<w;i+=18){
  let u=x+i,ry=y-h-R(1,6),d=R(-3,1);
  stroke(u,y,u+d,ry,c,5);stroke(u-1,y,u+d-1,ry,b);box(u+d-2,ry,4,1,lit(b,.25));
  box(u-3,y-h*.75,5,2,fade(b,.24));
 }
}
function steps(x,y,w,count=3,c=wall){
 for(let j=0;j<count;j++){box(x-j*3,y-count*4+j*4,w+j*6,4,fade(c,.4));box(x-j*3,y-count*4+j*4,w+j*6,1,lit(c,.26))}
}
function lantern(x,y,s=1){
 let w=Math.round(5*s),h=Math.round(7*s);
 stroke(x,y-h-8,x,y-h,Ink);
 glow(x,y,w*7,h*5,'fea036',.29);
 oval(x,y,w+1,h+1,fade(scarlet,.39));
 oval(x,y,w,h,'dc5934');oval(x-1,y,w*.62,h,'fa9951');
 box(x-w*.36,y-h*.69,2,h*1.35,'ffdc83');
 box(x-w*.85,y-h,w*1.6,2,Ink2);box(x-w*.83,y+h-1,w*1.6,2,Ink2);
 box(x-1,y+h+1,2,R(4,8),scarlet);dot(x,y+h+2,gold)
}
function sill(x,y,w,h,paint=wall,c=Ink2){
 box(x-1,y-1,w+2,h+2,fade(c,.62));
 box(x,y,w,h,paint);
 box(x,y,w,1,lit(paint,.37));
 for(let j=0;j<3;j++)box(x+R(0,w*.7),y+R(0,h-1),Math.floor(w*.23),1,fade(paint,.15));
}
function windowLattice(x,y,w,h,glowOn=true,c=tile){
 box(x-3,y-3,w+6,h+6,fade(c,.68));
 box(x-2,y-2,w+4,h+4,mix(wall,c,.38));box(x-1,y-1,w+2,h+2,fade(c,.5));
 let color=glowOn?(night?'f7af53':'dfa360'):fade(rock,.55);
 grad(y,y+h-1,color,glowOn?lit(color,.65):fade(c,.72),4,x,x+w);
 for(let j=2;j<w;j+=4)box(x+j,y,1,h,fade(c,.5));
 for(let j=2;j<h;j+=5)box(x,y+j,w,1,fade(c,.55));
 box(x+Math.floor(w/2),y,2,h,fade(c,.74));
 box(x-4,y+h+1,w+7,2,fade(c,.56));box(x-3,y+h+1,w+3,1,wall);
 if(glowOn)glow(x+w*.5,y+h*.6,w*1.35,h*1.8,'ff984d',.22)
}
function curve(x,y,w,rise,c1,c2,c3,straw=false){
 // Sweep from ridge line down to the curling, bracketed eaves.
 const off=u=>Math.max(0,(Math.abs(u-.5)-.25)*4);
 const edge=u=>y-Math.ceil((straw?2:10)*off(u)**2);
 let body=straw?mix(c1,'dfa24c',.28):c1;
 let outline=[];
 for(let k=0;k<=w;k+=2)outline.push(x+k,edge(k/w));
 poly([x+w*.81,y-rise,x+w*.19,y-rise,...outline],fade(body,.28));
 for(let u=0;u<w;u++){
  let t=u/w,v0=y-rise,xx=x+w*.19+u*.62,y1=edge(t),x1=x+u;
  let color=u%4===1?fade(body,.15):u%4===3?c2:body;
  if(straw)color=pick([c2,c2,body,fade(body,.22),mix(c1,c2,.43)]);
  let end=straw?y1+R(0,5):y1;
  stroke(xx,v0,x1,end,color);
  if(straw&&chance(.5)){
   let amt=random()*.43+.5;
   stroke(xx+(x1-xx)*amt,v0+(end-v0)*amt,x1,end,mix(c2,gold,.3))
  }
  if(!straw&&u%4===0){
   let v=R(0,8);
   stroke(xx,v0+1,x1,y1,fade(body,.43));
   if(v<6)stroke(xx+(x1-xx)*.67,v0+(end-v0)*.69,x1,end,c2);
   box(x1-1,y1,3,3,fade(c1,.64));box(x1-1,y1,3,1,c2);
  }
 }
 if(!straw)for(let u=0;u<w;u++){
  let t=u/w,e=edge(t);
  box(x+u,e+2,1,3,fade(c1,.63));dot(x+u,e+3,c3);
  if(u%6===0)box(x+u,e+5,3,3,fade(c1,.48));
  if(u%6===0)box(x+u,e+5,2,1,c3);
 }
 for(let d of[-1,1]){
  let k=x+(d===-1?0:w),b=x+w*(d===-1?.19:.81),v=y-rise;
  let pts=[b,v,b*.7+k*.3,v+rise*.39,b*.35+k*.65,v+rise*.69,k-d*4,edge(1)+1,k,edge(1)-1];
  if(straw)pts=[b,v,k,edge(1)+2];
  pathline(pts,fade(c1,.5),straw?3:5);pathline(pts,straw?c2:c3,2);
  if(!straw){
   let tip=[k-3*d,edge(1),k+2*d,edge(1)-2,k+4*d,edge(1)-8,k+7*d,edge(1)-8,k+5*d,edge(1)-10];
   pathline(tip,fade(c1,.48),3);pathline(tip,c3);
   let g=[b,v+1,b+3*d,v-2,b+4*d,v-8,b+6*d,v-5,b+7*d,v-3];pathline(g,fade(c1,.74),4);pathline(g,c3,2)
  }
 }
 sill(x+w*.18,y-rise-2,w*.64,3,straw?fade(c2,.35):fade(c1,.25));
 if(straw)for(let i=0;i<6;i++){
  let u=i*.18+.06;
  stroke(x+w*(.19+u*.62),y-rise-2,x+w*u,y-R(0,5),fade(c1,.55));
 }
 if(snow)for(let u=2;u<w-2;u++){let yy=edge(u/w)-R(1,3);box(x+u,yy,1,R(2,4),'d2dcd8')}
}
function rustic(cx,base,w=128,h=54,straw=true,glowOn=true){
 let x=Math.round(cx-w/2),y=base-h,paint=straw?wall:lit(wall,.19);
 let frame=fade(wall,.59);
 // Recessed little side room, striped plinth and dust-streaked plaster.
 box(x-2,y-3,w+4,h+3,Ink);box(x,y,w,h-5,paint);
 box(x,y,w,h*.24,fade(paint,.36));
 for(let i=0;i<47;i++){
  let u=R(0,w-7),v=R(6,h-7);
  box(x+u,y+v,R(1,6),R(1,3),v>h-14?fade(paint,.25):mix(paint,frame,.16))
 }
 for(let i=0;i<w;i+=10){box(x+i,base-6,9,5,fade(rock,.2));box(x+i,base-6,9,1,mix(rock,wall,.61))}
 let rw=Math.round(w*.24);
 box(cx-rw/2-4,base-h*.75-3,rw+8,h*.75,frame);
 for(let i=0;i<rw;i+=4){
  box(cx-rw/2+i,base-h*.75,4,h*.75-2,fade(wall,R(38,71)/100));
  box(cx-rw/2+i,base-h*.75,1,h*.75-2,fade(wall,.78))
 }
 box(cx-2,base-h*.75,4,h*.75-3,glowOn?mix(gold,frame,.3):Ink);
 box(cx-2,base-3,9,1,gold);box(cx-rw/2-6,base-h*.75-6,rw+12,4,frame);
 for(let t of [.025,.335,.665,.975]){
  box(x+w*t-3,y-1,6,h+1,frame);box(x+w*t-2,y+3,1,h-8,wall);
  box(x+w*t-4,base-7,8,5,fade(rock,.3));box(x+w*t-4,base-7,8,1,lit(rock,.35))
 }
 for(let j of [0,1])windowLattice(x+w*(.08+j*.645),y+h*.33,Math.floor(w*.19),Math.floor(h*.31),glowOn&&(j===0||chance(.6)));
 sill(x-4,y+1,w+8,4,fade(wall,.51));
 if(straw){
  let chimney=x+w*.75;box(chimney-2,y-h*.8,10,h*.66,frame);box(chimney-3,y-h*.85,12,5,Ink2);box(chimney-2,y-h*.8,3,h*.46,wall)
 }
 curve(x-12,y,w+24,Math.round(h*.6),straw?fade(wall,.31):tile,straw?lit(wall,.12):lit(tile,.21),straw?gold:lit(tile,.44),straw);
 steps(cx-rw*.62,base+3,Math.ceil(rw*1.26),2,rock);
 if(glowOn&&!straw)lantern(x+w*.68,y+13,.77)
}
function banner(x,y,height=72,c=scarlet,mark=true){
 let w=Math.floor(height*.26);
 stroke(x,y,x,y-height,fade(wall,.58),3);stroke(x-1,y,x-1,y-height,wall);
 stroke(x-3,y-height+4,x+w+5,y-height+4,Ink,3);stroke(x-3,y-height+3,x+w+4,y-height+3,gold);
 oval(x,y-height,2,2,gold);
 let u=x+2,v=y-height+6,h=Math.round(height*.57);
 poly([u,v,u+w,v,u+w,v+h,u+w*.65,v+h-4,u+w*.4,v+h,u+w*.22,v+h-2,u,v+h+1],fade(c,.28));
 box(u+1,v+1,w-3,h-5,c);
 box(u+2,v+2,1,h-5,lit(c,.43));box(u+w-4,v+2,1,h-5,fade(c,.25));box(u+4,v+1,1,h-8,lit(c,.09));
 if(mark){
  let mx=u+w*.5-1,my=v+h*.46;
  let d=Math.max(2,Math.floor(w*.34));
  poly([mx,my-d*1.4,mx+d,my,mx,my+d*1.4,mx-d,my],gold);
  poly([mx,my-d*1.1,mx+d-1,my,mx,my+d*1.1,mx-d+1,my],fade(c,.27));
  stroke(mx,my-d*.6,mx,my+d*.6,gold);stroke(mx-2,my,mx+2,my,gold)
 }
}
function hall(cx,base,w=164,h=65,floors=1){
 let x=cx-w/2,y=base-h,red=key==="shrine"?"966538":mix(wall,scarlet,.62),board=fade(wall,.66);
 box(x-3,y-4,w+6,h+4,Ink);
 box(x,y,w,h,board);
 for(let j=0;j<6;j++){
  let u=x+w*(j+.055)/6;
  box(u,y+6,w*.148,h-14,j===2||j===3?fade(board,.5):fade(red,.64));
  if(j===2||j===3)continue;
  windowLattice(u+4,y+14,Math.floor(w/6)-9,Math.floor(h*.41),true,board);
  for(let k=0;k<2;k++){let v=y+h*.69+5*k;box(u+4,v,w/6-8,3,fade(red,.23));box(u+4,v,w/6-8,1,red)}
 }
 for(let j=0;j<7;j++){
  if(j===3)continue;
  let u=x+w*j/6;box(u-4,y-2,8,h,fade(red,.68));box(u-3,y+2,5,h-6,red);box(u-2,y+8,1,h-12,lit(red,.29));box(u-5,base-10,10,7,fade(rock,.22));box(u-5,base-10,10,1,lit(rock,.32));
  for(let a=0;a<3;a++)box(u-8+2*a,y+2+a*3,16-a*4,3,a===1?wall:board)
 }
 box(x-5,y-5,w+10,10,board);box(x-5,y+2,w+10,2,red);
 steps(x-3,base+2,w+6,2,rock);
 steps(cx-w*.21,base+6,w*.42,4,mix(rock,wall,.3));
 for(let d of [-1,1]){
  lantern(cx+d*w*.145,y+19,1.08);
  lantern(cx+d*w*.465,y+14,.86)
 }
 if(floors>1)hall(cx,y-8,w*.70,Math.floor(h*.78),floors-1);
 curve(x-14,y,w+28,Math.floor(w*.165),tile,mix(tile,haze,.4),lit(tile,.45));
 box(cx-22,y-3,44,14,Ink);box(cx-21,y-2,42,12,gold);box(cx-20,y-1,40,10,fade(tile,.39));
 // Tiny sky / civitas bronze diamond seal: a designed ornament, not fake text.
 for(let j=0;j<3;j++){
  let a=cx-12+j*12;
  pathline([a-4,y+4,a,y+1,a+4,y+4,a,y+7,a-4,y+4],gold);dot(a,y+4,gold)
 }
}
let markers={},register=false;
function mark(id,x,y,s=1){
 if(register)markers[key].push([id,Math.round(x),Math.round(y),s])
}
function fire(x,y,n=1){
 mark("fire",x,y,n);
 glow(x,y-10*n,Math.round(66*n),Math.round(50*n),"ff7a31",.78);
 glow(x,y-5*n,Math.round(33*n),Math.round(24*n),"fddc62",.66);
}
function pennant(x,y,size=1,tint=scarlet){
 let h=Math.floor(43*size);
 stroke(x,y,x,y-h,Ink,3);stroke(x-1,y,x-1,y-h,gold);oval(x,y-h,2,2,gold);
 mark(tint===scarlet?'red':'yellow',x,y-h+4,size)
}
function tower(x,y,h,watch=false){
 let w=Math.round(h*.36), yy=y-h, frame=fade(wall,.62),shine=fade(wall,.29);
 for(let j of [-1,1]){
  stroke(x+j*w*.47,y,x+j*w*.39,yy+15,frame,7);
  stroke(x+j*w*.47-2,y,x+j*w*.39-2,yy+15,shine,2);
  stroke(x+j*w*.44,y-11,x-j*w*.42,yy+35,frame,4)
 }
 for(let i=0;i<3;i++){
  let v=yy+27+i*(h-36)/3;
  sill(x-w*.6,v,w*1.2,4,shine)
 }
 box(x-w*.59,yy-5,w*1.18,34,frame);
 box(x-w*.52,yy+1,w*1.04,19,Ink);
 for(let j of[-1,0,1]){box(x+j*w*.51-2,yy-4,4,32,shine);box(x+j*w*.51-2,yy+1,1,24,wall)}
 for(let j=0;j<10;j++)box(x-w*.6+j*w*.12,yy+18,Math.floor(w*.12)-1,8,shine);
 sill(x-w*.69,yy+17,w*1.38,3,wall);sill(x-w*.72,yy+26,w*1.44,4,shine);
 curve(x-w*.92,yy,w*1.84,h*.18,tile,mix(tile,wall,.31),lit(tile,.34));
 if(watch)lantern(x-w*.15,yy+10,.72);
 pennant(x+w*.18,yy-h*.19,.68)
}
function stockade(x,y,w,h=50){
 let dark=fade(wall,.74),mid=fade(wall,.4);
 for(let u=x;u<x+w;u+=9){
  let v=y-h+R(-5,3);
  let wood=pick([mid,mix(mid,dark,.23),mix(mid,dark,.4)]);
  poly([u,y,u,v,u+4,v-7,u+9,v,u+9,y],dark);
  box(u+1,v,7,y-v-1,wood);
  poly([u,v,u+4,v-7,u+7,v,u+4,v+1],chance(.7)?wall:mix(wall,mid,.4));
  box(u+1,v,1,y-v,lit(wood,.15));
  stripe(u+2,v+4,4,h-10,fade(wood,.3),8);
 }
 for(let j of [.14,.74]){
  let yy=y-h*j;
  sill(x,yy,w+4,5,fade(wall,.52));
  for(let i=2;i<w;i+=18)box(x+i,yy+1,2,2,Ink)
 }
}
function barricade(x,y,w,h=60){
 let body=mix(rock,'554453',.5),hi=lit(body,.3),sh=fade(body,.42);
 box(x,y-h,w,h,sh);
 for(let j=0;j<h;j+=7){
  let u=x;
  while(u<x+w){
   let length=Math.min(x+w-u,R(14,21)),v=y-h+j;
   box(u,v,length-1,6,mix(sh,body,.4+random()*.6));
   if(chance(.37))box(u,v,R(4,length),1,body);
   if(chance(.2))dot(u+3,v+3,hi);
   u+=length;
  }
 }
 sill(x-2,y-h-2,w+4,6,body);
 for(let j=x;j<x+w;j+=22){
  box(j,y-h-12,14,10,body);box(j,y-h-12,14,2,snow?"d1dcd8":hi);box(j+10,y-h-10,4,8,sh);
 }
}
function gate(x,y,w,h,red=false){
 let timber=red?mix("b94533",wall,.32):wall, board=fade(timber,.57);
 let v=y-h;
 box(x-w*.43,v,w*.86,h,Ink);
 box(x-w*.38,v+5,w*.76,h-6,board);
 for(let j=0;j<12;j++){
  let u=x-w*.36+w*j*.06;
  box(u,v+8,w*.06-1,h-8,fade(timber,R(19,45)/100));
  box(u,v+9,1,h-10,fade(timber,.12))
 }
 for(let i=0;i<4;i++){
  let yy=v+h*(.22+.2*i);
  sill(x-w*.36,yy,w*.72,4,board);
  for(let j=0;j<12;j++)box(x-w*.35+w*j*.06,yy,2,2,gold)
 }
 box(x-2,v+7,4,h-6,Ink);
 for(let d of[-1,1]){
  let xx=x+d*w*.405;
  box(xx-9,v+1,18,h,fade(board,.56));
  box(xx-7,v+2,13,h-9,timber);box(xx-6,v+3,3,h-12,lit(timber,.16));box(xx+3,v+3,2,h-12,fade(timber,.28));
  sill(xx-10,y-12,20,11,rock);
  oval(x+d*10,y-h*.44,4,4,gold);oval(x+d*10,y-h*.44+1,3,3,board);
  lantern(xx-d*10,v+18,.95)
 }
 sill(x-w*.49,v-5,w*.98,11,board);
 curve(x-w*.55,v,w*1.1,h*.36,tile,mix(tile,haze,.41),lit(tile,.5));
 if(red)hall(x,v-15,w*.68,48);
 if(red)curve(x-w*.55,v,w*1.1,h*.36,tile,mix(tile,haze,.41),lit(tile,.5));
 else pennant(x,v-h*.37,1.16,scarlet);
 sill(x-26,v-5,52,16,fade(board,.48));
 for(let d of[-1,0,1]){
  let xx=x+d*13;
  pathline([xx-3,v+4,xx,v,xx+3,v+4,xx,v+7,xx-3,v+4],gold)
 }
}
function canopy(x,y,w=80,h=42,c=scarlet){
 let shadow=fade(wall,.6),f=fade(c,.41);
 for(let d of[-1,1]){
  box(x+w*.41*d-2,y-h,5,h,Ink);box(x+w*.41*d-1,y-h,1,h,wall)
 }
 let v=y-h-4;
 sill(x-w*.5,v,w,3,shadow);
 box(x-w*.4,v+5,w*.8,h*.63,fade(f,.5));
 for(let i=0;i<8;i++){
  let u=x-w*.52+w*i*.13,k=i%2?c:lit(c,.42);
  poly([x+(i-4)*w*.1,v,x+(i-3)*w*.1,v,u+w*.13,v+13,u+w*.13,v+19,u+w*.065,v+21,u,v+19,u,v+13],k);
  box(u,v+13,w*.13,2,f);
 }
 sill(x-w*.53,y-15,w*1.06,6,wall);sill(x-w*.44,y-10,w*.88,10,shadow);
 for(let i=0;i<4;i++){
  let u=x-w*.41+w*i*.23,b=pick([gold,scarlet,'8b9851','b8ad7c']);
  for(let j=0;j<11;j++){
   let v=R(-6,6);
   oval(u+v,y-17-R(0,Math.floor((7-Math.abs(v))*.65)),2,2,pick([fade(b,.33),b,lit(b,.3)]))
  }
 }
 lantern(x+w*.38,v+24,.63)
}
function cart(x,y,wide=1){
 let base=fade(wall,.56),v=y-23;
 for(let i=0;i<3;i++){
  let xx=x+(i-1)*12;
  oval(xx,v-2,9,10,fade(wall,.18));oval(xx-1,v-3,8,10,lit(wall,.38));box(xx-4,v-13,6,2,base);box(xx-1,v-15,3,2,wall)
 }
 box(x-24,v,48,13,base);
 for(let i=0;i<3;i++)box(x-22,v+i*4+1,44,3,wall);
 for(let i=0;i<5;i++)box(x-22+i*11,v-2,3,15,base);
 stroke(x+20,y-12,x+45,y-6,base,3);stroke(x+20,y-13,x+45,y-7,wall);
 for(let u of [x-10]){
  for(let r=11;r>=9;r--)for(let j=0;j<64;j++)dot(u+Math.cos(j*.1)*r,y-11+Math.sin(j*.1)*r,r===10?wall:Ink);
  for(let j=0;j<8;j++)stroke(u,y-11,u+10*Math.sin(j*.7854),y-11+10*Math.cos(j*.7854),base,2);
  oval(u,y-11,3,3,wall);dot(u,y-11,Ink)
 }
}
function marquee(x,y,w=84,h=55,c='ae9470'){
 let d=fade(c,.45),b=fade(c,.17),v=y-h,hi=lit(c,.28);
 stroke(x,v+1,x,v-8,Ink,3);
 poly([x-3,v-3,x+3,v-3,x+w*.29,v+h*.52,x+w*.5,v+h*.62,x+w*.45,y,x-w*.45,y,x-w*.5,v+h*.62,x-w*.3,v+h*.49],d);
 poly([x-3,v-3,x-1,v-3,x-w*.08,v+h*.54,x-w*.15,y,x-w*.45,y,x-w*.5,v+h*.62,x-w*.3,v+h*.49],c);
 poly([x-1,v-3,x+w*.31,v+h*.57,x+w*.4,y,x+w*.14,y,x+w*.02,v+h*.48],b);
 poly([x,v+h*.43,x+w*.15,y,x-w*.15,y],Ink);
 pathline([x-w*.5,v+h*.62,x,v+h*.52,x+w*.5,v+h*.62],d,4);
 pathline([x-w*.5,v+h*.62,x,v+h*.52,x+w*.5,v+h*.62],scarlet,2);
 for(let s of [-1,1]){
  stroke(x+s*w*.4,v+h*.61,x+s*w*.61,y,hi);
  stroke(x+s*w*.59,y-6,x+s*w*.61,y,Ink,2);
  stroke(x,v,x+s*w*.21,y,s>0?d:hi);
 }
}
function skiff(x,y,w,h,sail=true){
 let c=fade(wall,.43),d=fade(wall,.73),mast=fade(wall,.67);
 if(sail){
  let v=y-h;
  stroke(x,y-5,x,v,mast,3);stroke(x-1,y-5,x-1,v,wall);
  stroke(x-w*.45,y-h*.2,x,v+4,mast);stroke(x+w*.42,y-h*.13,x,v+5,mast);
  let canvas=pick(['bf6b43','cda66b','974333','8c6247']);
  for(let j=0;j<7;j++){
   let yy=v+h*(.16+j*.09),k=w*(.22+j*.016),a=x-k*.8,b=x+k;
   poly([a,yy-2,b,yy-6,b+w*.025,yy+h*.09-4,a-w*.01,yy+h*.09],j%2?canvas:lit(canvas,.13));
   poly([a,yy-2,x,yy-4,x,yy+h*.09-5,a-w*.01,yy+h*.09],fade(canvas,.18));
   stroke(a-1,yy-2,b+1,yy-6,mast);dot(a,yy-1,gold)
  }
  poly([x,v,x+w*.19,v+2,x+w*.09,v+4,x+w*.19,v+7,x,v+6],scarlet)
 }
 box(x-w*.32,y-h*.25,w*.22,h*.15,c);
 box(x-w*.33,y-h*.28,w*.26,3,mast);
 for(let i=0;i<3;i++)box(x-w*.3+i*w*.069,y-h*.22,w*.038,4,gold);
 poly([x-w*.5,y-h*.2,x-w*.35,y-h*.13,x+w*.32,y-h*.13,x+w*.49,y-h*.23,x+w*.35,y,x-w*.4,y],d);
 pathline([x-w*.5,y-h*.2,x-w*.35,y-h*.13,x+w*.32,y-h*.13,x+w*.49,y-h*.23],c,3);
 box(x-w*.38,y-2,w*.72,1,wall);box(x-w*.33,y-5,w*.62,1,c)
}
function reeds(x,y,h){
 for(let i=0;i<22;i++){
  let u=x+R(-19,19),dx=R(-13,9),v=y-R(8,h);
  let c=pick([leaf0,mix(leaf0,leaf1,.5),leaf1]);
  stroke(u,y,u+dx,v,c);
  stroke(u,y-1,u+dx*.67,v+4,c);
  if(chance(.54))stroke(u+dx,v,u+dx*1.12,v-4,lit(c,.41),2)
 }
}
function bridge(x,y,w,h){
 const deck=u=>y-Math.cos(u*Math.PI)*h;
 for(let j=0;j<w;j++){
  let p=j/w-.5,yy=deck(p);
  let jx=x+j-w/2;
  let floor=Math.max(yy+7,y-h*.74*Math.sqrt(Math.max(0,1-(p/.365)**2)));
  box(jx,yy,1,floor-yy+1,fade(rock,.3));
  if(j%11<10)box(jx,yy+1,1,floor-yy-4,mix(rock,ridge,.4));
  box(jx,yy,1,2,lit(ridge,.31));box(jx,yy-9,1,2,fade(rock,.48));
  if(j%10===0){box(jx,yy-11,3,11,fade(rock,.37));box(jx,yy-12,3,2,lit(ridge,.36))}
 }
}
function fountain(x,y,w,h){
 for(let i=-w;i<w;i++){
  let n=i/w;
  let top=y-h+Math.ceil(n*n*8)+R(-1,2);
  let c=mix(mix('95aca3',sky2,.41),sky3,random()*.60);
  let bottom=y-R(1,8);
  box(x+i,top,1,bottom-top,c);box(x+i,top+R(1,Math.floor(h*.60)),1,R(1,Math.floor(h*.41)),alpha(sun,.32))
 }
 for(let j=0;j<16;j++)oval(x+R(-w*1.4,w*1.4),y-3,R(3,8),R(2,5),mix(sun,sky2,random()*.5));
 mark('mist',x,y,1)
}
function well(x,y){
 let c=fade(wall,.42);
 for(let u of [x-16,x+16]){box(u,y-42,5,39,Ink);box(u+1,y-42,2,39,c)}
 stroke(x,y-39,x,y-8,lit(wall,.26));
 oval(x,y-18,4,5,fade(wall,.32));
 box(x-21,y-10,42,10,fade(rock,.45));
 for(let i=0;i<5;i++)box(x-20+i*8,y-10,7,6,ridge);
 box(x-23,y-13,46,4,rock);box(x-23,y-13,46,1,lit(rock,.47));
 curve(x-23,y-41,50,12,tile,lit(tile,.25),lit(tile,.34),true)
}
function waystone(x,y,n=1){
 let w=18*n,h=38*n;
 let c=mix(rock,"6b685b",.47);
 poly([x-w/2,y,x-w*.46,y-h+7,x-w*.21,y-h,x+w*.37,y-h+2,x+w*.53,y],fade(c,.36));
 poly([x-w/2,y,x-w*.46,y-h+7,x-w*.21,y-h,x+w*.25,y-h+2,x+w*.28,y],lit(c,.27));
 pathline([x-w*.48,y-5,x-w*.42,y-h+7,x-w*.2,y-h,x+w*.28,y-h+1],lit(c,.64),2);
 for(let i=0;i<3;i++){
  let u=y-h+10+6*i;
  stroke(x-4,u,x+1,u-1,fade(c,.36));
  stroke(x-2,u-3,x-2,u+1,fade(c,.36));dot(x-4,u+2,fade(c,.36))
 }
 sill(x-w*.77,y-5,w*1.54,5,c)
}
function kiln(x,y){
 oval(x,y-4,20,5,fade(rock,.44));
 for(let i=0;i<7;i++)stone(x-18+i*6,y,8,R(5,8),ridge);
 for(let d of [-1,1]){stroke(x+15*d,y-5,x+4*d,y-34,Ink,3);stroke(x+15*d-1,y-5,x+4*d-1,y-34,wall)}
 stroke(x-11,y-31,x+12,y-31,Ink2,2);stroke(x,y-30,x,y-21,Ink2,2);
 oval(x,y-16,10,7,fade(rock,.65));box(x-11,y-20,22,2,rock);box(x-10,y-20,9,1,lit(rock,.44));
 fire(x,y-4,.51);mark('smoke',x,y-25,.7)
}
function layerRainfall(d=1){
 // Long mist streaks recede into the valley.
 for(let y=111;y<182;y++)box(0,y,W,1,alpha(sky3,Math.round((y-111)/5)*.021*d));
 for(let i=0;i<60;i++)box(R(0,W),R(123,161),R(31,162),R(1,4),alpha(sky3,.12*d));
}
function treeLine(y=181){
 for(let i=0;i<135;i++){
  let a=mix(rock,leaf0,.32),b=mix(rock,leaf1,.35);
  pad(R(0,W),y-R(2,11),R(11,26),R(4,10),a,b,mix(b,sky3,.21))
 }
}
function riverbed(y=154){
 let c=mix(rock,'5b8787',night?.1:.34);if(key==='docks'||key==='village')c=mix(haze,wall,.4)
 grad(y,195,mix(sky3,rock,.22),c,11);
 for(let k=0;k<620;k++){
  let u=R(0,W),v=R(y,194);
  box(u,v,R(2,31),1,alpha(pick([sun,sky3,rock,haze]),.43));
 }
 for(let j=0;j<3;j++){
  let x=sun_x+j*640;
  glow(x,y+15,70,25,sun,.5);
  for(let i=0;i<53;i++){
   let v=R(0,35);box(x+R(-14-v,14+v),y+v,R(2,14),1,alpha(sun,.7))
  }
 }
}
function foliageFoot(){
 for(let i=0;i<124;i++){
  let u=R(0,W),a=R(172,192);
  if(chance(.34))stone(u,a,R(7,24),R(3,9),mix(rock,ridge,.27));else sprig(u,a,R(2,12),pick([leaf0,leaf1,mix(leaf1,leaf0,.5)]))
 }
}
function smokeTrail(x,y,n=1){
 let startX=x,mode=key==="village"||key==="fort";
 for(let i=0;i<21*n;i++){
  let d=i/(21*n),cy=y-i*3,cx=startX-d**1.46*68*n+R(-4,4),decay=1-d*.88;
  let c=mode?mix('473849',sky1,d*.7):mix('f1dbba',sky2,d*.6);
  oval(cx,cy,R(4,9)+(i*.54),R(4,7)+i*.24,alpha(c,.22*decay))
 }
 mark('smoke',x,y,n)
}
function yoke(x,y){
 let c=fade(wall,.33),guide=fade(wall,.63); 
 stroke(x,y,x,y-89,guide,6);stroke(x-2,y,x-2,y-89,c,2);
 stroke(x-18,y-57,x+62,y-99,guide,6);stroke(x-18,y-59,x+62,y-101,c,2);
 stroke(x,y-22,x+39,y-86,guide,4);
 oval(x+57,y-95,5,5,c);
 stroke(x+60,y-93,x+60,y-43,wall);stroke(x+60,y-43,x+51,y-36,wall);stroke(x+60,y-43,x+69,y-36,wall);
 crate(x+60,y-19,19);
}
function crate(x,y,w=22){
 let c=fade(wall,.64),v=y-w;
 box(x-w*.5,v,w,w,c);
 for(let i=0;i<4;i++){
  let xx=x-w*.5+i*w*.25;
  box(xx+1,v+2,w*.25-1,w-4,wall);box(xx+1,v+2,1,w-4,lit(wall,.2))
 }
 stroke(x-w*.5+2,v+2,x+w*.5-2,y-2,c,4);stroke(x-w*.5+2,v+2,x+w*.5-2,y-2,lit(wall,.16),2);
 sill(x-w*.5,v+1,w,2,fade(wall,.23));sill(x-w*.5,y-3,w,2,fade(wall,.3))
}
function stageVillage(){
 let setting=key==="home";
 riverbed(157);
 for(let j of [0,950]){
  // Back lane: small houses beyond the fishpond and a stone bridge.
  if(!setting){
   smokeTrail(j+205,122,1.35);smokeTrail(j+562,98,1.37);smokeTrail(j+727,132,.87);
  }else smokeTrail(j+205,122,.9);
  for(let [x,w,h] of [[83,74,32],[205,88,28],[252,53,23],[491,76,30],[601,95,31],[744,103,37],[821,63,32]])rustic(j+x,161,w,h,true,!setting);
  bridge(j+366,174,195,32);
  box(j+321,147,78,8,alpha(rock,.15));
  riverbedBand(j+318,147);
  reeds(j+272,191,22);reeds(j+434,186,29);
  tree(j+414,174,68,"willow",mix(leaf0,rock,.6),mix(leaf1,sky3,.18));
  if(!setting){fire(j+194,120,.8);fire(j+221,125,.62);fire(j+737,109,1)}
  rustic(j+532,183,122,54,true,!setting);
  rustic(j+689,185,146,50,true,!setting);
  tree(j+613,182,135,"wide");tree(j+775,178,98,"willow");
  if(!setting){
   for(let [x,y,n] of [[489,116,.71],[503,105,1.17],[517,97,1.2],[531,99,.79],[547,101,1.01],[556,113,.83],[571,119,.58],[689,109,.58]])fire(j+x,y,n);
   smokeTrail(j+531,93,1.4)
  }else{
   smokeTrail(j+564,90,1.16);banner(j+447,180,58,"a8362a",false)
  }
  tree(j+72,184,123,"wide");
  rustic(j+139,183,141,57,true,true); 
  tree(j+20,187,151,"willow");
  lantern(j+182,139,.64);
  if(!setting)fire(j+55,178,.83);
  well(j+834,186);tree(j+909,187,156,"wide");shrub(j+856,190);
  fence(j+185,187,65,17);fence(j+328,190,111,14);fence(j+556,189,120,22);
  fence(j+715,187,71);fence(j+889,185,74);
  for(let x of [0,56,82,222,258,455,613,772,879,902])shrub(j+x,188,.83);
  for(let x of [143,374,477,791]){let xx=x+j;pole(xx,191,33)}
  cart(j+695,192);kiln(j+26,190);
  if(!setting){stone(j+457,188,31,13,rock);fence(j+18,191,47,19)}
 }
}
function riverbedBand(x,y){for(let i=0;i<8;i++)box(x+R(0,64),y+R(9,26),R(4,15),1,alpha(sun,.47))}
function stageForest(){
 for(let i=0;i<75;i++){
  let x=R(0,W),h=R(50,137);
  if((x%640)>208&&(x%640)<388)continue;
  pine(x,178,h,rock,mix(rock,ridge,.59))
 }
 layerRainfall(1.2);
 for(let i of [0,640,1280]){
  let a=mix(rock,leaf0,.33);
  for(let x of [i+52,i+110,i+465,i+524,i+609]){
   stone(x,180,R(102,180),R(40,97),a);pine(x-15,174,R(62,129),mix(leaf0,rock,.38),ridge);
  }
  if(i!==640){
   stone(i+432,176,98,96,rock);
   fountain(i+421,173,14,87);
   for(let x of [i+389,i+416,i+461])stone(x,183,36,R(11,25),leaf0)
  }else{
   hall(i+364,177,120,45);banner(i+285,184,53);banner(i+438,184,53)
  }
  for(let x of [65,195,488,600])bamboo(i+x,182,R(101,171),true);
  for(let x of [8,141,531])tree(i+x,190,R(119,163),x===141?"wide":"willow");
  for(let x of [76,241,321,508])shrub(x+i,182);
  fence(i+183,187,148,18,fade(wall,.31));waystone(i+349,190,1.21);
  lantern(i+175,133,.63);banner(i+72,184,63,fade(scarlet,.24));
  let c=alpha("f7e6b9",.085);
  for(let k=0;k<4;k++){
   let u=R(155,316)+i,w=R(10,40);
   poly([u,0,u+w,0,u+w+100,190,u+87,190],c)
  }
 }
}
function pole(x,y,h,torch=false){
 let c=fade(wall,.61);box(x-3,y-h,6,h,c);box(x-2,y-h,1,h,wall);sill(x-4,y-h-1,8,3,wall);
 for(let i=0;i<3;i++)box(x-4,y-h+5+i*2,8,1,lit(wall,.14));
 if(torch){box(x-6,y-h-2,13,4,Ink);fire(x,y-h,.68)}
}
function stageFort(){
 treeLine(162);
 for(let j=0;j<2;j++){
  let i=j*960;
  for(let [x,w,h] of [[72,96,44],[333,135,51],[513,164,59],[808,116,62]])marquee(i+x,170,w,h,wall);
  tower(i+119,174,99,true);tower(i+841,184,112,true);tower(i+654,168,64,true);
  if(j)hall(i+500,164,152,58,2);
  stockade(i,183,960,j?48:56);
  for(let x of [11,175,234,612,784,895])banner(i+x,182,R(68,88),x%2?scarlet:"885634");
  gate(i+451,186,j?189:163,j?83:70,!!j);
  for(let x of [41,322,574,755])pole(i+x,191,R(31,52),true);
  for(let x of [98,149,215,258,613,702,743,829,897])stone(i+x,191,R(25,56),R(8,21),rock);
  fence(i+61,188,144);fence(i+694,190,89);
  if(!j){cart(i+273,187);marquee(i+691,184,78,58,wall)}
  if(j){banner(i+309,188,106);banner(i+573,190,106)}
  for(let x of [17,522,791,944])shrub(i+x,190,.65)
 }
}
function stageTown(){
 treeLine(164);
 for(let j=0;j<2;j++){
  let i=j*960;
  if(j)hall(i+638,160,105,48,2);
  for(let x of [44,209,506,749,914])rustic(i+x,165,R(99,157),R(40,54),false);
  tree(i+311,175,102,"wide");tree(i+825,173,86,"willow");
  for(let [x,w,h] of [[43,92,67],[165,126,58],[387,147,62],[576,155,50],[736,151,68],[871,112,59]]) {
   if(j&&(x===576||x===736))continue;
   rustic(i+x,184,w,h,false,true);
  }
  if(j){
   barricade(i+478,185,325,43);gate(i+634,183,180,76,true);
   for(let x of [517,733])banner(i+x,183,76);
  }
  for(let [x,c] of [[97,scarlet],[239,'53686b'],[443,'975132'],[771,'486d71'],[893,'ae8043']]){
   if(j&&x===771)continue;canopy(i+x,188,R(63,93),R(39,47),c)
  }
  if(!j){
   tree(i+513,191,143,"wide");marquee(i+590,181,79,36,"936641");cart(i+633,187)
  }
  for(let x of [177,320,477,854])shrub(i+x,189,.67);
  well(i+319,187);
  for(let [u,v,w,h] of [[40,57,211,69],[218,81,405,59],[763,78,923,85]]){
   let old=[i+u,v];
   for(let k=1;k<=9;k++){
    let xx=i+u+(w-u)*k/9,yy=v+(h-v)*k/9+18*Math.sin(Math.PI*k/9);
    stroke(old[0],old[1],xx,yy,Ink2);if(k%2===1)lantern(xx,yy+9,.68);
    old=[xx,yy];
   }
  }
 }
}
function stageWater(){
 let dock=key==='docks';
 riverbed(144);
 for(let j=0;j<2;j++){
  let i=j*960;
  for(let [x,y,w,h] of [[222,158,56,40],[351,152,32,22],[593,158,67,49],[915,151,56,36]])skiff(i+x,y,w,h,dock||x===593);
  if(dock){
   skiff(i+83,178,154,136);skiff(i+474,174,131,114);skiff(i+779,168,114,102);
   for(let x of [189,607])yoke(i+x,185);
   for(let x of [252,563,889])crate(i+x,183,R(15,24));
   for(let x of [12,86,167,345,547,713,807,905])pole(i+x,190,R(29,39));
   for(let x of [19,299,699,908])reeds(i+x,188,25)
  }else{
   bridge(i+160,172,257,48);tree(i+52,185,134,"willow");
   skiff(i+459,178,108,96);skiff(i+611,182,63,26,false);
   tree(i+736,188,118,"willow");rustic(i+825,184,114,45,true,true);
   for(let x of [1,84,152,264,296,387,567,677,762,871,935])reeds(i+x,189,R(21,41));
   fence(i+631,188,76,14);lantern(i+713,147,.72)
  }
  for(let x of [28,351,562,672])riverbedBand(i+x,146)
 }
}
function stageShrine(){
 treeLine(153);
 for(let j=0;j<2;j++){
  let i=j*960;
  for(let x of [48,216,535,720,821,901])pine(i+x,168,R(77,154),mix(leaf0,rock,.32),ridge);
  for(let x of [25,99,737,827])stone(i+x,179,R(111,180),R(50,88),rock);
  let altar=i+(j===0?442:389);
  hall(altar,167,179,62,j===1?2:1);
  steps(altar-116,184,232,5,rock);
  for(let d of [-1,1]){
   tower(altar+d*163,182,82,true);
   for(let u of [119,204,233])banner(altar+u*d,186,R(70,98),"bd8b2c");
   pole(altar+d*82,190,41,true);
   waystone(altar+d*61,184,1.18)
  }
  for(let x of [0,148,696,834])tree(i+x,182,R(93,163),"bare");
  for(let x of [33,56,198,674,743,885,909])shrub(i+x,186,.78);
  for(let x of [64,731,842]){waystone(i+x,189,1.38);lantern(i+x+16,154,.65)}
  marquee(i+903,182,84,63,"a7874a");
  glow(altar,137,94,61,gold,.19);
  kiln(altar,186);
 }
}
function stageSnow(){
 for(let i=0;i<37;i++)pine(R(0,W),168,R(45,139),mix(leaf0,rock,.6),ridge,true);
 riverbed(160);
 for(let j=0;j<2;j++){
  let i=j*960;
  for(let x of [11,133,361,715,870,942])stone(i+x,180,R(62,145),R(43,85),rock);
  for(let x of [51,129,617,721,829])pine(i+x,183,R(72,143),leaf0,ridge,true);
  if(!j){
   marquee(i+371,176,94,64,"b6aaa0");
   tower(i+544,184,119);banner(i+486,185,88);waystone(i+265,185,1.3);
   fence(i+223,185,206,19);pole(i+408,189,32,true);cart(i+775,183);
  }else{
   barricade(i+133,187,552,52);gate(i+389,183,179,83,true);tower(i+623,181,101,true);banner(i+232,189,112);banner(i+521,189,110)
  }
  for(let x of [27,201,795]){tree(i+x,184,R(78,122),"bare");pole(i+x-9,185,39,true)}
  for(let x of [11,77,99,174,263,458,601,667,695,741,872,941])stone(i+x,189,R(19,51),R(10,26),ridge);
  pennant(i+57,178,1.8);pennant(i+847,173,1.6)
 }
}
function stageField(){
 for(let y=128;y<190;y+=11){
  let c=mix(rock,leaf1,(y-115)/71);
  for(let x=0;x<W;x+=123){
   let n=R(-6,6);poly([x-21,y+11,x,y+n,x+72,y+n-R(0,6),x+150,y+n+5,x+173,y+21,x,y+24],pick([lit(c,.17),c,fade(c,.12)]));
   box(x,y+n,R(46,128),1,lit(c,.41))
  }
 }
 for(let i=0;i<1303;i++){
  let u=R(0,W),y=R(145,189),h=R(4,13),c=pick([leaf1,lit(leaf1,.32),lit(leaf1,.53),'c28530']);
  stroke(u,y,u+3,y-h,c);stroke(u+3,y-h,u+6,y-h-4,c,2)
 }
 for(let j=0;j<2;j++){
  let i=j*960;
  tree(i+13,184,143,"wide");tree(i+551,188,123,"wide");
  if(!j){rustic(i+707,174,99,42,true,true);well(i+615,185);cart(i+816,186)}
  else{tower(i+717,183,96);stockade(i+603,184,241,30);banner(i+654,184,71)}
  fence(i+132,186,193,16);fence(i+409,184,119,19);
  for(let x of [75,180,334,463,590,764,860])reeds(i+x,191,21);
  banner(i+99,188,80);pennant(i+492,185,1.76);
  marquee(i+927,177,66,47,"9c7c54")
 }
}
function stageCapital(){
 treeLine(165);
 for(let j=0;j<2;j++){
  let i=j*960;
  for(let [x,w,h] of [[29,130,45],[180,175,55],[590,112,53],[811,157,51]])hall(i+x,154,w,h,2);
  barricade(i-1,187,965,61);
  for(let x of [45,95,144,543,623,794,870]){pennant(i+x,113,1.02,scarlet);lantern(i+x+19,131,.69)}
  if(!j){
   gate(i+393,183,211,83,true);
   banner(i+264,184,102);banner(i+514,184,102);
   for(let x of [28,222,567,760])pole(i+x,189,51,true)
  }else{
   hall(i+390,179,244,71,2);
   steps(i+285,190,210,5,rock);banner(i+234,185,110);banner(i+531,185,110)
  }
  for(let x of [3,186,700])tree(i+x,188,R(90,112),"wide");
  for(let x of [68,139,212,572,631,704,847,914])shrub(x+i,189,.8);
  canopy(i+806,184,110,54,"834338");cart(i+899,184)
 }
}
function stageCamp(){
 treeLine(166);
 for(let j=0;j<2;j++){
  let i=j*960;
  tower(i+727,177,91,true);
  for(let x of [37,219,324,540,800])marquee(i+x,174,R(63,101),R(43,67),lit(wall,.28));
  hall(i+434,172,139,54);
  fence(i+474,182,154,22);fence(i+33,181,218,23);
  tree(i+29,188,153,"wide");tree(i+624,185,113,"willow");
  marquee(i+144,186,117,77,"bd9765");banner(i+245,186,81);banner(i+566,187,76);
  canopy(i+789,189,104,49,"a14b37");well(i+486,184);kiln(i+329,186);
  cart(i+847,185);shrub(i+16,189);shrub(i+532,187);
  for(let x of [71,270,601,697,904])pole(i+x,188,46,true);
 }
}
function scene(){
 start(1920,202,true);register=true;markers[key]=[];
 layerRainfall(.93);
 ({village:stageVillage,home:stageVillage,forest:stageForest,fort:stageFort,town:stageTown,docks:stageWater,river:stageWater,shrine:stageShrine,snow:stageSnow,field:stageField,capital:stageCapital,camp:stageCamp})[key]();
 foliageFoot();
 let c=key==='docks'?fade(wall,.53):snow?'93a4ae':fade(earth,.46);
 box(0,188,W,14,c);
 for(let i=0;i<400;i++){
  let x=R(0,W),y=R(184,194);
  if(key==='docks'){box(x,y+3,R(6,49),R(1,2),mix(earth,c,.36));continue}
  box(x,y,R(5,31),R(2,5),pick([c,mix(c,earth,.43),mix(c,ridge,.67)]));
  if(chance(.6))sprig(x,y+1,R(2,7),snow?pick(['dfdfd9',ridge]):pick([leaf0,leaf1,fade(leaf1,.32)]))
 }
 for(let y=147;y<193;y++)box(0,y,W,1,alpha(night?rock:haze,(y-146)*.0038));
 register=false;bake(key+"_scene")
}
function road(){
 start(1024,174,true); // begins at y186
 const y=12,c=earth,hi=lit(c,.21),shade=fade(c,.24),dark=fade(c,.54);
 const brick=["capital","shrine","town"].includes(key), boards=key==="docks",grass=key==="field"||key==="forest"||key==="village"||key==="home"||key==="river";
 let rim=grass?mix(leaf0,earth,.37):shade;
 grad(y,57,shade,lit(c,.07),9);grad(58,107,lit(c,.07),c,9);grad(108,173,c,dark,7);
 for(let i=0;i<155;i++){
  let u=R(0,W),v=R(13,138),w=R(15,133),ox=R(-23,28);
  poly([u,v,u+w,v,u+w+ox,v+R(2,7),u+ox,v+4],alpha(pick([hi,shade,dark]),.14))
 }
 if(brick||boards){
  for(let j=13;j<152;){
   let h=boards?R(9,15):Math.round(7+j*.086),z=0;
   box(0,j,W,1,fade(earth,.3));box(0,j+1,W,1,lit(earth,.13));
   while(z<W){
    let w=Math.min(W-z,boards?R(88,198):R(h*2.5,h*5));
    box(z,j,w,h,alpha(pick([shade,hi,shade]),.16));
    box(z,j,1,h,fade(earth,.27));box(z+1,j+1,1,h-2,lit(earth,.12));
    if(boards){
     for(let i=0;i<3;i++)box(z+R(0,w/2),j+R(2,h-1),R(7,w*.45),1,alpha(dark,.32));
     for(let d of [5,w-6]){box(z+d,j+3,2,2,fade(c,.55));dot(z+d,j+5,hi)}
    }else if(chance(.27)){
     let u=z+R(2,w-6);pathline([u,j,u+3,j+3,u+1,j+5,u+5,j+8],alpha(shade,.55))
    }
    z+=w;
   }
   j+=h
  }
 }
 for(let i=0;i<740;i++){
  let u=R(0,W),v=R(8,116),w=R(1,chance(.7)?6:19),color=chance(.6)?shade:hi;
  box(u,v,w,R(1,2),alpha(color,brick||boards?.3:.5))
 }
 // Wheel tracks, a few worn light scars: never use the same noise over the whole lane.
 if(!boards&&!brick){
  for(let j=0;j<2;j++)for(let u=-20;u<W;){
   let w=R(17,93),v=49+j*16+Math.sin(u*.01227)*4;
   box(u,v,w,2,alpha(shade,.34));box(u+R(1,8),v+2,w*.6,1,alpha(hi,.46));
   u+=w+R(6,20)
  }
  for(let j=0;j<31;j++){
   let x=R(0,W),v=R(20,113);oval(x,v,R(4,9),1,alpha(shade,.5));stroke(x-3,v-1,x,v-2,lit(c,.23));dot(x+6,v+2,shade)
  }
 }
 for(let i=0;i<180;i++){
  let u=R(0,W),v=R(8,14),w=R(6,46);
  box(u,v,w,R(1,4),pick([rim,dark,shade]));
 }
 for(let i=0;i<89;i++){
  let u=R(0,W),v=R(13,25);
  if(grass&&chance(.65))sprig(u,v,R(2,9),pick([leaf1,rim,shade]));
  else box(u,v,R(1,6),1,pick([hi,dark,shade]))
 }
 // Dappled amber stage lights in front of doorways.
 let lamplight=snow?'f1e5c7':night?"ffa158":"f6ce8e";
 for(let i=0;i<4;i++){
  let u=R(0,W),v=R(69,99);
  poly([u-20,14,u+20,14,u+76,v,u-105,v],alpha(lamplight,.046));
  glow(u,34,69,27,lamplight,.15)
 }
 for(let i=0;i<69;i++){
  let u=R(0,W),v=R(105,131);
  box(u,v,R(3,46),R(1,3),pick([shade,dark]));
 }
 bake(key+"_road");
}
function foreground(){
 start(1024,80,true);
 let body=fade(earth,.54),near=mix(leaf0,Ink,.51),plain=key==="town"||key==="capital"||key==="docks";
 for(let i=0;i<1024;i++){
  let v=29+Math.round(Math.sin(i*.0245437)*4+Math.cos(i*.067495)*3);
  box(i,v,1,H,body)
 }
 for(let i=0;i<260;i++){
  let u=R(0,W),v=R(22,49);box(u,v,R(3,40),R(1,5),pick([body,near,fade(earth,.37)]))
 }
 if(plain){
  for(let i of [14,88,261,481,725,811,922]){
   let h=R(17,30);
   pole(i,55,h);if(chance(.5))crate(i+21,60,R(16,29))
  }
  fence(41,67,194,21);fence(602,70,141,22);fence(767,68,217,21)
 }else{
  for(let i=0;i<187;i++){
   let x=R(0,W),y=R(27,61),sz=R(3,18);
   if(chance(.15))stone(x,y,R(13,49),sz,body);
   else sprig(x,y,sz,pick([near,fade(leaf1,.42),fade(leaf0,.45)]))
  }
  for(let x of [0,94,124,342,500,651,784,970]){
   let u=R(27,50);
   pad(x,u,29,12,near,mix(near,leaf1,.29),snow?"cbd1d2":mix(near,leaf1,.55));
   for(let i=0;i<8;i++)sprig(x+R(-18,18),u+12,R(4,15),near)
  }
 }
 for(let y=27;y<H;y++)box(0,y,W,1,alpha(Ink,Math.min(.91,(y-27)/52)));
 for(let x=0;x<W;x+=R(13,24)){
  let y=R(59,76);oval(x,y,R(15,29),R(13,22),fade(near,.65));sprig(x,y-11,R(6,18),fade(near,.6));
 }
 bake(key+"_near");
}
function chest(x,y,open){
 let base="6f3c29",mid="b66431",hi="ffc670",edge="462934";
 oval(x,y,18,3,alpha(Ink,.44));
 box(x-15,y-17,30,17,Ink);box(x-14,y-15,28,13,mid);box(x-13,y-13,26,11,base);
 for(let i of [-12,-8,-4,0,4,8,12])box(x+i,y-13,2,11,fade(mid,.22));
 box(x-14,y-4,28,2,mid);
 box(x-14,y-10,28,2,hi);box(x-14,y-8,28,1,edge);
 for(let d of [-11,9]){box(x+d,y-15,3,14,hi);box(x+d+1,y-4,1,1,edge)}
 if(open){
  box(x-15,y-22,30,12,Ink);box(x-14,y-21,28,6,base);
  for(let d of [-11,9])box(x+d,y-21,3,6,fade(gold,.13));
  box(x-14,y-15,28,1,gold);box(x-14,y-11,28,1,gold)
 }else{
  box(x-14,y-17,28,2,hi);box(x-13,y-18,26,1,edge);box(x-4,y-12,8,7,edge);box(x-3,y-11,6,5,hi);dot(x,y-9,Ink);
  glow(x,y-12,21,17,'ffcf67',.18)
 }
}
function closeProps(){
 palette("town");
 start(8*112,2*80);
 const types=["chest","opened","signal","cart","stone","lantern","altar","crate","tent","hearth","boat","bell","rack","well","stall","tree"];
 for(let i=0;i<types.length;i++){
  let x=56+112*(i%8),y=74+80*Math.floor(i/8);
  if(i>1)oval(x,y,24,3,alpha(Ink,.34));
  switch(types[i]){
   case "chest": chest(x,y,false);break;
   case "opened":chest(x,y,true);break;
   case "signal":banner(x-7,y,61,scarlet);break;
   case "cart":cart(x,y);break;
   case "stone":waystone(x,y,1.12);break;
   case "lantern":pole(x-6,y,54);sill(x-12,y-52,27,3,fade(wall,.42));lantern(x+8,y-36,1.13);break;
   case "altar":
    for(let d of[-19,15])box(x+d,y-19,4,19,Ink2);
    sill(x-24,y-22,48,6,fade(scarlet,.44));box(x-9,y-20,18,15,"b78335");box(x-6,y-19,12,11,scarlet);
    oval(x,y-25,7,4,gold);box(x-8,y-29,16,2,Ink2);
    for(let d of[-4,0,4])stroke(x+d,y-28,x+d,y-39,fade(scarlet,.33));
    for(let d of[-17,17]){box(x+d-2,y-32,4,10,scarlet);oval(x+d,y-35,2,3,gold);dot(x+d,y-34,sun)}
    break;
   case "crate":crate(x-8,y,22);crate(x+11,y-1,18);crate(x-2,y-21,17);break;
   case "tent":marquee(x,y,82,58,"bc8550");break;
   case "hearth":kiln(x,y);break;
   case "boat":skiff(x,y,91,49,false);break;
   case "bell":
    for(let d of[-20,16])sill(x+d,y-47,4,47,fade(wall,.42));sill(x-26,y-48,52,5,Ink2);sill(x-22,y-44,44,3,wall);
    stroke(x,y-45,x,y-34,Ink,3);oval(x,y-23,9,13,fade(gold,.34));box(x-12,y-15,24,4,Ink2);box(x-11,y-15,22,2,gold);box(x-9,y-24,18,2,gold);box(x-5,y-31,2,13,gold);oval(x,y-10,2,2,Ink2);break;
   case "rack":
    for(let d of [-27,24])sill(x+d,y-43,4,43,fade(wall,.48));
    sill(x-32,y-41,64,4,fade(wall,.43));
    for(let k of [0,1,2]){
     let u=x-20+14*k,c=["6f8981","bc5836","b1a373"][k];
     box(u,y-39,12,23+k*2,c);box(u+2,y-37,3,20,lit(c,.19));box(u+10,y-39,2,24+k*2,fade(c,.31));box(u,y-18+k*2,12,1,fade(c,.29))
    }
    break;
   case "well":well(x,y);break;
   case "stall":canopy(x,y,78,47);break;
   case "tree":tree(x,y,62,"wide");break;
  }
 }
 bake("props")
}
function effects(){
 start(8*64,6*64);
 for(let i=0;i<8;i++){
  let x=32+64*i,p=i*Math.PI/4;
  let y=60;
  for(let j=-3;j<=3;j++){
   let a=x+j*4,tipx=a+Math.cos(p+j)*6-4,ty=33+Math.abs(j)*5+7*Math.sin(p+j);
   let fy=ty+5;
   poly([a-6,y-1,a-7,y-9,a-4,fy+4,tipx,ty-3,tipx+5,ty+3,a+7,y-9,a+5,y-1],"d44425");
   poly([a-4,y,a-6,y-5,a-1,fy+7,tipx+2,ty+3,tipx+5,ty+7,a+6,y-8,a+3,y],"f28731")
  }
  for(let j=-2;j<=2;j++){
   let u=x+j*5,h=13+Math.sin(p*2+j)*6;
   poly([u-5,y,u-4,y-8,u-1,y-h,u-4,y-h-4,u+5,y-h+3,u+5,y-3,u+3,y],"fbc44d")
  }
  oval(x,y-2,8,2,"ffe399");
  for(let j=0;j<7;j++){
   let u=x+R(-18,20),v=R(9,37);
   box(u,v,R(1,2),R(1,4),pick(["ffca4c","f57827"]))
  }
  glow(x,y-12,28,23,"ffbc32",.28);
  for(let r=1;r<=2;r++){
   let ox=x-25,oy=64*r+8,c=r===1?"bb382b":"b98829";
   for(let j=0;j<45;j++){
    let f=j/45,n=2+Math.sin(j*.157-p*1.0)*f*5+8*f*f,yy=oy+n;
    let d=Math.max(1,19-5*f-(j>28?Math.min(45-j,j-28)*1.17:0));
    box(ox+j,yy,1,d,fade(c,.43));
    box(ox+j,yy+1,1,d-2,Math.cos(j*.13-p)>0?c:fade(c,.16));
    dot(ox+j,yy+2,gold);dot(ox+j,yy+d-3,gold)
   }
   pathline([ox+9,oy+11,ox+14,oy+6,ox+19,oy+11,ox+14,oy+16,ox+9,oy+11],light);
   stroke(ox+14,oy+8,ox+14,oy+14,light)
  }
  // Smoke puffs, scudding swallows and glitter motes.
  for(let j=0;j<13;j++){
   let u=x+Math.sin(p+j)*9,v=64*3+35+Math.cos(p*2+j)*8;
   oval(u,v,R(4,9),R(4,9),alpha('6e5a5e',.11))
  }
  let by=64*4+32,d=Math.round(6*Math.sin(p));
  for(let facing of [-1,1]){
   let u=x+facing*6,v=by+d;
   pathline([x,by+2,x+facing*3,by+d*.66,u,v],Ink2,2);
   stroke(u,v,x+facing*11,v+2,Ink2);
  }
  box(x-2,by,5,2,Ink2);
  let sy=64*5+32,r=Math.round((Math.sin(p)+1)*3);
  glow(x,sy,13,13,'ffdc82',.61);
  stroke(x-r,sy,x+r,sy,gold);stroke(x,sy-r-1,x,sy+r+1,gold);
  box(x-1,sy-1,3,3,light);
 }
 bake("effects")
}
function generate(){
 let i=0;
 for(let k of Object.keys(palettes)){
  seed(91281+(i++)*383);palette(k);skies();hills();scene();road();foreground();
 }
 seed(1536);closeProps();effects();
 fs.writeFileSync(path.join(out,"anchors.json"),JSON.stringify(markers));
 console.log("山川卷: "+Object.keys(palettes).length+" scene sets, 16 object poses + 48 FX frames.")
}
if(require.main===module)generate();

// Extend the same pixel brush / seeded RNG for the first chapter; no runtime JS.
module.exports = {
 seed, R, pick, chance, start, palette, mark, bake, box, stroke, pathline, poly, oval, dot,
 glow, grad, lit, fade, mix, alpha, reeds, fence, bamboo, pine, tree, hillPagoda,
 curve, tower, steps, lantern, gate, banner, skiff, rustic, crate, sill,
 shrub, stone, windowLattice, stockade, sprig, yoke, fire, pole, pennant,
 rgba(){return {B,W,H,out,chunk,bytes}}
};
