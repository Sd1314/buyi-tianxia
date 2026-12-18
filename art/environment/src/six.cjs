// 布衣天下 · 六郡标景。Run node art/environment/src/six.cjs. No npm dependencies.
// Each 384×224 cell anchors at (192,186) behind the road; no UI or game objects.
"use strict";
const {seed,R,pick,start,palette,bake,box,stroke,pathline,poly,oval,dot,glow,lit,fade,mix,alpha,pine,curve,tower,steps,lantern,banner,crate,sill,shrub,stone,windowLattice,stockade}=require("./paint.cjs");
const ink="261e2f",tim="754335",red="ac392d",gold="eeb561",light="ffebad",jade="36726b",slate="42516b",snow="d6f1e6";
const pair = f=>[-1,1].forEach(f);
function beam(x,y,u,v,c=tim,t=6){
 stroke(x,y,u,v,ink,t+2);stroke(x,y,u,v,c,t);stroke(x-1,y-1,u-1,v-1,lit(c,.32));
}
function wheel(x,y,r,c=gold){
 for(let [z,h] of [[0,ink],[2,c],[4,fade(c,.64)],[6,ink]])oval(x,y,r-z,r-z,h);
 for(let j=0;j<12;j++){
  let a=j*Math.PI/6;stroke(x,y,x+Math.cos(a)*(r-3),y+Math.sin(a)*(r-3),c,2);
  oval(x+Math.cos(a)*(r-2),y+Math.sin(a)*(r-2),1,1,light);
 }
 oval(x,y,6,6,ink);oval(x,y,4,4,red);oval(x-1,y-1,2,2,light)
}
function crowntile(x,y,w,col=slate,trim=gold,h=22){
 curve(x-w/2,y,w,h,col,lit(col,.14),trim);
 pair(s=>{let u=x+s*(w/2-6);pathline([u-s*11,y-5,u,y-10,u+s*5,y-16,u+s*2,y-13,u+s*1,y-18],trim,2);dot(u+s*2,y-19,light)})
}
function base(x,y,w,c){
 sill(x-w/2,y-10,w,10,c);
 for(let i=0;i<10;i++)box(x-w/2+w*i/10,y-9,1,9,fade(c,.5))
}
function ropebridge(x,y){
 const deck=a=>y-77+Math.round(21*(1-a*a/13225));
 for(let u=-115;u<=115;u++){
  let v=deck(u);
  box(x+u,v,1,9,ink);box(x+u,v+1,1,5,u%9?tim:ink);
  dot(x+u,v,lit(tim,.5));dot(x+u,v-21,gold);dot(x+u,v-20,tim);dot(x+u,v-9,tim);
  if(u%14===0)beam(x+u,v+7,x+u,v-23,tim,2);
  if(u%47===0)poly([x+u,v+6,x+u+14,v+6,x+u+6,v+26],red);
 }
 pair(s=>{
  let u=x+s*124;
  stockade(u-27,y,54,44);tower(u,y,102);
  lantern(u-s*20,y-55,1.02);
  for(let j=0;j<6;j++)stone(u+R(-30,24),y+3,R(11,26),R(7,13),"49465a");
  shrub(u+s*23,y,.82);
 });
}
function warehouse(x,y){
 let u=x-65;
 base(u,y,161,tim);box(u-72,y-86,144,76,"492632");
 for(let i=-2;i<=2;i++)windowLattice(u+27*i-10,y-76,20,44,i%2===0,tim);
 for(let i=-72;i<=72;i+=24)beam(u+i,y-8,u+i,y-83,red,5);
 crowntile(u,y-83,190,jade);sill(u-80,y-82,160,5,tim);
 for(let i=-3;i<=3;i++)for(let j=0;j<R(1,3);j++)crate(u+i*19,y-9-18*j,18);
 for(let s of [-1,1])lantern(u+s*60,y-63);
 u=x+59;
 beam(u-21,y,u+21,y-105);beam(u+31,y,u+2,y-72);
 beam(u+1,y-52,u+69,y-104);beam(u-20,y-81,u+91,y-112,tim,8);
 wheel(u+8,y-39,21);wheel(u+78,y-107,10);
 for(let s of [-1,1]){
  stroke(u+78+6*s,y-107,u+78+6*s,y-69,ink,2);
  stroke(u+78,y-71,u+78+17*s,y-55,gold,2)
 }
 crate(u+78,y-21,34);base(u+6,y,86,tim);
}
function altar(x,y){
 base(x,y,256,"604059");steps(x-53,y,106,4,slate);
 box(x-66,y-96,132,79,"321f36");
 for(let a of [-1,1]){
  let u=x+a*69;beam(u,y-14,u,y-96,red,9);
  banner(x+a*111-12,y-9,93,"792e48");
  lantern(u+a*12,y-70,1.25);
 }
 crowntile(x,y-98,205,"392946",gold,24);sill(x-82,y-96,164,6,red);
 glow(x,y-56,75,55,"f4703e",.46);
 for(let [r,c] of [[35,ink],[34,gold],[32,"862e43"],[29,"f4a94c"],[27,ink],[24,light]])oval(x,y-56,r,r,c);
 for(let j=-23;j<=23;j++) {
  let w=Math.round(Math.sqrt(24*24-j*j)),n=Math.round(Math.sqrt(Math.max(0,144-(12-Math.abs(j))**2)));
  box(x-w,y-56+j,w+(j<0?n:-n),1,ink)
 }
 oval(x,y-68,4,4,light);oval(x,y-44,4,4,ink);
 for(let i of [-48,48])for(let j=0;j<4;j++)box(x+i-4,y-76+j*10,8,3,gold);
}
function frost(x,y){
 for(let s of [-1,1]){
  pine(x+s*123,y,114,"294757","698894",true);pine(x+s*146,y,86,"344e66","526e84",true)
 }
 for(let k=-5;k<=5;k++){
  let u=x+k*20,h=R(58,96)-Math.round((5-Math.abs(k))*7);
  poly([u-23,y,u-12,y-h+25,u+6,y-h,u+16,y-h+11,u+17,y],"536f89");
  poly([u-17,y,u-12,y-h+25,u+6,y-h,u-2,y-33],"80adc3");
  poly([u-12,y-h+25,u+6,y-h,u+16,y-h+11,u+7,y-h+6],snow)
 }
 pair(s=>{
  let u=x+s*76;beam(u,y,u,y-98,"43506a",10);
  beam(u-s*40,y-25,u,y-87,"475977");lantern(u+s*13,y-69,1.06)
 });
 for(let i=0;i<2;i++){
  let v=y-91+16*i;beam(x-95,v,x+95,v,"56526a",8);box(x-98,v-6,196,4,snow);
  for(let j=0;j<27;j++){
   let u=x+R(-93,93);poly([u,v-4,u+6,v-4,u+3,v+R(4,23)],pick([snow,"96c4da"]))
  }
 }
 banner(x-15,y+1,76,"3b6486");base(x,y,226,"576681");box(x-113,y-12,226,3,snow);
}
function muster(x,y){
 pair(s=>{
  for(let i=0;i<4;i++){
   let u=x+(64+i*27)*s-12;
   banner(u,y,125-i*15,i%2?"274862":"a2362c");
   stroke(u+3,y-119+i*15,u+33,y-116+i*15,gold);
  }
  for(let i=0;i<3;i++)beam(x+s*(42+i*4),y,x+s*(42+i*4),y-88,tim,3);
 });
 beam(x-55,y-83,x+55,y-83,red);base(x,y,151,tim);
 for(let [r,c] of [[41,ink],[39,red],[34,gold],[32,"7d3a31"],[30,"de9555"],[27,"f7c47a"]])oval(x,y-48,r,r,c);
 for(let j=0;j<20;j++)oval(x+36*Math.sin(j*Math.PI/10),y-48+36*Math.cos(j*Math.PI/10),1,1,light);
 for(let s of [-1,1]){beam(x-s*7,y-38,x+s*25,y-65,red,3);oval(x+s*25,y-65,5,5,ink);oval(x+s*25,y-66,4,4,red)}
}
function palace(x,y){
 base(x,y,310,"6d4650");steps(x-63,y,126,4,"74535b");
 box(x-131,y-85,262,72,"492337");
 for(let i of [-111,-74,74,111])windowLattice(x+i-12,y-70,24,49,true,red);
 for(let i=-3;i<=3;i++)if(i!==0){
  beam(x+i*42,y-9,x+i*42,y-81,red,10);
  for(let a of [16,72])sill(x+i*42-8,y-a,16,4,gold)
 }
 for(let s of [-1,1]){
  let u=x+s*18;box(u-17,y-74,34,58,"902d34");
  for(let i=-1;i<=1;i++)for(let j=0;j<6;j++)oval(u+i*10,y-69+j*9,1,1,gold);
  oval(x+s*8,y-42,5,5,gold);oval(x+s*8,y-41,3,3,ink)
 }
 box(x-78,y-113,156,26,"712635");
 for(let i=-6;i<=6;i++)box(x+i*12-2,y-110,4,17,gold);
 crowntile(x,y-108,205,"9c5035",gold,21);crowntile(x,y-79,326,"894833",gold,21);
 sill(x-141,y-79,282,5,red);
 for(let s of [-1,1])for(let j=0;j<3;j++)lantern(x+s*(54+j*42),y-51,1.19);
}
start(1152,448);
[ropebridge,warehouse,altar,frost,muster,palace].forEach((draw,i)=>{
 seed(6053+i*443);palette(["forest","docks","shrine","snow","field","capital"][i]);
 draw(192+384*(i%3),186+224*Math.floor(i/3))
});
bake("six_marks");
