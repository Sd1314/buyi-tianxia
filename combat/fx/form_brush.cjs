/*
 * 布衣天下 · 衔招笔迹. Built by node combat/fx/brush.cjs.
 * Wind-ups are heel relative, in lockstep with form_hero.cjs. Release
 * cels are relative to the tool tip, not the victim. No hit spark here:
 * only a combat hit/block event can produce one, even for the bow fan.
 */
'use strict';
module.exports=({clip,scale,lift,end,rect,pt,poly,ring,line,dash,stroke,cloud,fade,jade,bronze,ash,blue,gold,leaf})=>{
 const {PI,cos,sin,round:r}=Math;
 function brush(x,y,X,Y,p,w,s){
  dash(x,y,X,Y,fade(p[0],.67*s),w+1);
  dash(x,y,X,Y,fade(p[2],.9*s),w);
  line(x+(X-x)*.27,y+(Y-y)*.27,X,Y,fade(p[4],s));
 }
 // 燕回身. Two halves of a horizontal ellipse; leave a dry gap over
 // the face and an open centre so the turn reads even in a crowd.
 clip('form_draw_blade',3,(q,i)=>{
  const [x,y,start]=[[-5,-47,-.27],[-39,-32,-1.44],[-34,-9,-2.19]][i];
  stroke(2,-24,44,24,1,start,[-1.72,-2.83,-3.8][i],5,jade,.75);
  brush(x+6,y-4,x-3,y+1,gold,1.8,.82);
 });
 clip('form_blade',10,(q,i)=>{
  const s=end(q),spin=4.65*q,rad=50+26*lift(q),tilt=-5*lift(q);
  const a=-spin,b=a+PI;
  stroke(-50,0,rad,16,tilt,a+2.92-1.25*q,a,9.4-3*q,jade,s);
  stroke(-50,-1,rad*1.04,17,tilt,b+1.34,b-.02,5.5,gold,s*.83,false);
  ring(-50,0,rad+6,20,fade(jade[3],s*.85),a+.44,a+1.42,1,tilt);
  ring(-50,0,rad+3,19,fade(jade[4],s*.9),b+.12,b+.63,1,tilt);
  if(i<6){
   const x=-50+rad*cos(a),y=16*sin(a)+tilt*cos(a);
   brush(x-8*sin(a),y+5*cos(a),x+6*sin(a),y-4*cos(a),gold,2,.86*s);
  }
  // The end of each ribbon splits into two swallow-tail strokes.
  for(const j of [-1,1]){
   const t=a+.25+(j===1?0:PI),x=-50+(rad+9)*cos(t),y=20*sin(t)+tilt*cos(t);
   for(const v of [-1,1]){
    const X=x+sin(t)*10+v*7*cos(t),Y=y-cos(t)*5+v*3*sin(t);
    brush(x,y,X,Y,j>0?jade:gold,1.2,s*.78);
   }
  }
 });
 // 挑云势. The first 4 release keys track the point up and in. Long,
 // fine diagonals stay off the face, then split into two dry wisps.
 clip('form_draw_spear',3,(q,i)=>{
  const [x,y]=[[45,-18],[44,-5],[57,-6]][i];
  brush(x-14,y-8,x,y+1,blue,2,.85);
  brush(x-20,y+3,x-4,y+1,gold,1,.6);
 });
 clip('form_spear',8,(q,i)=>{
  const s=end(q),a=[-.30,-.55,-.84,-1.08,-1.23,-1.35,-1.44,-1.49][i],b=.24-1.55*q*q;
  stroke(-52,16,55,55,0,b,a,9,blue,s);
  stroke(-50,16,61,59,0,b+.03,a+.09,3.8,gold,s*.85,false);
  const x=-52+55*cos(a),y=16+55*sin(a);
  if(i<5)brush(x-6,y+7,x+3,y-5,blue,2.1,s);
  // Simulated reach exceeds the actual pole; extend only a whisper
  // of air in the line, never a second rising body or a fake victim.
  for(let j=0;j<3;j++){
   const x0=7+j*12-8*q,y0=27-j*7-42*q;
   brush(x0-9,y0,x0+4,y0-17-5*j,j===1?gold:blue,2.4-q,s*(.89-.14*j));
   line(x0+7,y0-9,x0+10,y0-15,fade(blue[3],s*.7));
  }
 });
 // 震关落. Deliberate cock, iron drop, travelling ground seam. A shower
 // of small, weighty chips arcs down instead of floating over combatants.
 clip('form_draw_heavy',5,(q,i)=>{
  const [x,y,h]=[[-33,-38,1],[-36,-44,1],[-25,-60,2],[-2,-68,3],[35,-58,4]][i];
  brush(x-8,y+5,x+8,y-3,bronze,h*.65,.85);
  if(i===4)stroke(0,-22,52,48,0,-1.74,-.73,8,bronze,.88);
  else if(i>1)stroke(-3,-25,41,47,0,-2.46,i===2?-2.09:-1.58,5,bronze,.71);
  if(i>=2)cloud(-10,0,11,q-.35,ash,3,.54);
 });
 clip('form_heavy',12,(q,i)=>{
  const s=end(q),e=lift(q);
  if(i<4){
   stroke(-42,-17,47,50,0,-.94+.31*i,.35,14-2*i,bronze,1-i*.21);
   stroke(-43,-16,54,52,0,-.84+.27*i,.29,5,gold,.8-i*.2,false);
  }
  const radius=15+38*e;
  for(const sign of [-1,1]){
   const x=radius*sign,y=4+(sign>0?2:-2);
   brush(x*.19,y,x,y-1,bronze,2.8-1.9*q,s);
   line(.51*x,y+3,.8*x,y+2,fade(gold[3],.76*s));
   for(let k=0;k<3;k++){
    const dx=sign*(6+(12+13*k)*(.22+q*.94)),dy=3-(.72+.28*k)*17*4*q*(1-q);
    const w=k===1?3:2;
    poly(fade(ash[0],s),[[dx-w,dy],[dx-w+1,dy-w-1],[dx+w,dy-w],[dx+w,dy],[dx,dy+2]]);
    line(dx-w+1,dy-w,dx+w-1,dy-w+1,fade(ash[3],s));
    pt(dx,dy,fade(ash[2],s));
   }
   if(i<6)brush(5*sign,2,sign*(12+15*e),-4-14*e,bronze,2.6*(1-q),.83-q);
  }
  cloud(1,3,41,q,ash,8,.81);
  ring(0,3,radius,4+4*e,fade(gold[3],s*.64),.07,PI-.13,1,1);
 });
 // 退雁分翎. A feather settling back on the string, not another shot.
 clip('form_draw_bow',4,(q,i)=>{
  const [x,y]=[[15,-23],[12,-28],[11,-32],[11,-30]][i];
  for(const sign of [-1,1]){
   brush(x+6+8*(1-q),y+sign*(19+3*q),x+3,y+sign*10,leaf,1.8,.48+q*.5);
  }
  brush(-13,-1,-25+q*8,-3,gold,1.6,.9-q*.56);
 });
 clip('form_bow',6,(q,i)=>{
  const s=end(q);
  for(const sign of [-1,1]){
   const a=sign*.24,b=sign*(1.3-.46*q);
   stroke(-7-4*q,0,14+5*q,19+6*q,0,b,a,4.6,leaf,s,false);
   brush(12-9*q,sign*(9+9*q),4-13*q,sign*(12+11*q),gold,1.4,s*.85);
  }
 });
 // Pre-tilted pixel arrows. Sample the true simulation velocity sign;
 // centre and both outer lanes use the same sight line and vanish with
 // each projectile. The waveform is a trailing pennant, not motion.
 for(const d of [-1,0,1])clip('form_arrow_'+['up','level','down'][d+1],4,(q,i)=>{
  const y=x=>r(x*d*112/455), p=d===0?gold:leaf;
  const tail=-22-r(3*sin(q*PI*2)),tip=8;
  brush(tail,y(tail),3,y(3),p,1.3,.57);
  line(-14,y(-14),tip, y(tip),fade(p[0],.97),3);
  line(-13,y(-13),tip,y(tip),p[4]);
  for(const k of [-1,1]){
   const X=-16-(i%2),Y=y(X)+k*3;
   line(X,Y,-9,y(-9),p[0],3);line(X,Y,-9,y(-9),p[3]);
  }
  poly(p[0],[[1,y(1)-4],[10,y(10)],[1,y(1)+4]]);
  poly(p[3],[[2,y(2)-3],[tip+1,y(tip+1)],[2,y(2)+3]]);
  line(1,y(1),tip,y(tip),p[4]);
 });
};
