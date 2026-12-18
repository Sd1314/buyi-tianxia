/*
 * 归雁谱 · original combat marks for 布衣天下
 * Run brush.cjs to compile these drawings into ink2.png at game resolution.
 * Feet at (0,0); +x is forward, -y is upward. Never bake scenery or actors.
 */
'use strict';
module.exports = ({clip,scale,lift,end,rect,pt,poly,ring,line,dash,stroke,sparks,cloud,flare,fade,jade,bronze,ash,blue,gold,leaf}) => {
 const {sin,cos,PI,abs,round:r}=Math, tau=PI*2;
 // Turn the little ears of rice from the village into a repeating signature.
 // A dark broken dry edge and a hot centre keep the marks readable on snow.
 function grain(x,y,a,w,p,s) {
  const dx=cos(a)*w,dy=sin(a)*w;
  dash(x-dx*.61,y-dy*.61,x+dx*.7,y+dy*.7,fade(p[0],.75*s),1.92);
  dash(x-dx*.52,y-dy*.52,x+dx*.7,y+dy*.7,fade(p[3],s),1.54);
  line(x-dx*.3,y-dy*.3,x+dx*.6,y+dy*.6,fade(p[4],s));
 }
 function edge(x,y,X,Y,p,w,s) {
  dash(x,y,X,Y,fade(p[0],.62*s),w+2);
  dash(x,y,X,Y,fade(p[2],.89*s),w);
  dash(x,y,X,Y,fade(p[3],s),w*.58);
  line(x+(X-x)*.27,y+(Y-y)*.27,X,Y,fade(p[4],s),w>6?2:1);
 }
 // Compressed takeoff, outward scuff and pushed-up ground at the landing.
 // These marks don't imply a circle of damage on a plain movement event.
 clip('takeoff',7,q=>{
  cloud(-6,1,22,q,ash,6,.7);
  for(const d of [-1,1]){
   const x=d*(5+10*q),y=-24*lift(q),s=end(q);
   edge(x*.64+3,y+17,x+3,y-5,jade,2.1,s);
   line(d*(8+15*q),-1,d*(17+22*q),-3,fade(gold[3],s));
  }
 });
 clip('touchdown',6,q=>{
  cloud(0,1,22,q,ash,8,.52);
  for(const d of [-1,1]){
   const endX=d*(9+27*lift(q)),s=end(q);
   dash(endX*.48,0,endX,-1,fade(ash[0],s),2);
   line(endX*.45,-1,endX,-2,fade(gold[3],s));
   rect(endX,-2-9*sin(q*PI),2,2,fade(ash[3],s));
  }
 });
 // The actual hero's fourth pose rotates upward, through x=42, y=-29.
 // The spear is longer; the heavy paints a blunt double lip, not a recolour.
 const schools=[
  ['blade',jade,53,1.0],['spear',blue,79,.82],['heavy',bronze,60,1.5]
 ];
 for(const [name,p,w,k] of schools){
  // A held strike rises more slowly and carries two rolls of brass.
  clip(name+'_lift',9,(q,i)=>{
   const s=end(q),a=1.43-q*q*2.05,b=.17-lift(scale(q*1.8+.21))*1.62;
   const R=w+21+(name==='spear'?12:0),h=39+3*k;
   stroke(0,-24,R,h,0,a,b,16*k,gold,s);
   stroke(2,-22,R*.78,h*.84,6,a+.19,b+.1,9*k,p,s*.83);
   if(name==='spear'){
    edge(4,-20,122,-34-31*lift(q),blue,5,s);
    edge(22,-17,114,-19-31*lift(q),gold,3,s*.77);
   } else if(name==='heavy'){
    for(let j=0;j<4;j++){
     const x=14+14*j-7*q,y=5+sin(j*2.71)*4-28*sin(PI*q);
     poly(fade(ash[0],s),[[x-4,y],[x-2,y-6],[x+5,y-2],[x+3,y+2]]);
     line(x-3,y,x-2,y-5,fade(bronze[3],s),2);
    }
   }
   if(i<4)flare(R*cos(b),-24+h*sin(b),11,13,gold,s);
   sparks(R*.66,-27,48,q,gold,9,1.91,-1.47,3);
   cloud(25,-1,25,q,ash,6,.94);
  });
  clip(name+'4',8,(q,i)=>{
   const s=end(q),a=1.41-1.58*q*q,b=.22-1.49*lift(scale(q*1.7+.18)),h=35;
   stroke(0,-29,w,h,0,a,b,12*k,p,s);
   if(name==='heavy'){
    stroke(3,-28,w+9,h+9,-4,a-.04,b+.24,6,gold,s*.83);
    cloud(27,0,24,q,ash,5,.84);
   } else if(name==='spear'){
    edge(9,-18,103,-39-lift(q)*23,blue,4.3*(1-q),s);
    edge(34,-15,91,-25-lift(q)*20,gold,1.1,s*.74);
   } else {
    stroke(3,-25,w+7,h+9,5,a+.1,b+.4,4,gold,s*.95,false);
    for(let j=0;j<3;j++)grain(w-9+j*4-q*9,-14-j*14-q*37,-.86-j*.74+q,5,jade,s);
   }
   if(i<4)flare(w*cos(b),-29+h*sin(b),8,6,gold,s);
   sparks(w*.8,-31-18*q,33,q,gold,7,2.5,-1.52,1);
  });
  clip(name+'_air1',6,(q,i)=>{
   const s=end(q),t=lift(scale(q*1.89+.15));
   if(name==='spear'){
    edge(13+43*q,-31,98+17*t,-31,blue,7-4*q,s);
    for(const d of [-1,1])edge(19,-32+d*(9+8*q),94,-31+d*3,jade,2,s);
    ring(68+24*t,-31,7,11+8*q,fade(gold[4],s),-1.27,1.17,1,3);
   } else {
    const a=-2.0+q*1.9,b=-.3+1.51*t;
    stroke(0,-31,w+15,16+5*k,-7,a,b,12*k,p,s);
    stroke(0,-30,w+18,15,4,a+.4,b+.36,4,gold,s*.92,false);
    if(name==='heavy')ring(-2,-32,w+26,25,fade(gold[3],s),a+.47,b,2,-9);
   }
   if(i<3)flare(w+12,-32,6,5,p,s);
   for(let j=0;j<4;j++){
    const x=21+t*(14+j*11),y=-30+(j%2?-1:1)*(7+6*j-4*q);
    line(x-22*(1-q),y+2,x,y,fade(p[3+j%2],s));
   }
  });
  clip(name+'_air2',7,(q,i)=>{
   const s=end(q),a=-1.35+q*q*1.92,b=-.36+lift(scale(q*2+.21))*1.73;
   stroke(0,-30,w,36*k**.5,8,a,b,14*k,p,s);
   stroke(2,-34,w+8,46,10,a+.3,b-.1,5,gold,s,false);
   if(name==='spear')edge(9,-41,96,5+q*15,blue,6,s);
   if(name==='heavy')edge(18,-50,46+q*14,6+q*8,bronze,11,s*.86);
   if(i<=2)flare(w*cos(b),-27+sin(b)*33,7,11,gold,.94);
   sparks(w*.63,-9,34,q,gold,9,1.75,1.28,8);
  });
 }
 // Ground archery draws a small release flare, not a second projectile.
 for(const [name,tilt] of [['bow4',-.25],['bow_lift',-.04]]){
  clip(name,6,q=>{
   const s=end(q),x=21+6*lift(q),y=-29+18*tilt;
   for(let j=-1;j<=1;j++){
    const d=tilt+j*.31,R=16+q*17;
    line(x+cos(d)*R*q,y+sin(d)*R*q,x+cos(d)*R,y+sin(d)*R,fade(gold[3],s));
   }
   stroke(x,y,8+16*q,14+8*q,-4,-1.27+tilt,1.3+tilt,5,jade,s,false);
   flare(x,y,8,6,gold,s);
   if(name==='bow_lift')ring(x-2,y,6+11*q,19+10*q,fade(gold[3],s),-1.32,1.36,2);
  });
 }
 // In the air the hero swings the bow itself as a close-range crescent.
 // The double arc and string sit at the hand; neither fires a stray arrow.
 for(const stage of [1,2]){
  clip('bow_air'+stage,7,q=>{
   const s=end(q),t=lift(scale(q*1.58+.22)),b=stage===1?-.25+1.49*t:-.23+1.68*t;
   const a=-1.81+q*q*2.13,w=stage===1?65:54,h=stage===1?15:37;
   stroke(0,-28,w,h,3,a,b,10,jade,s);
   stroke(0,-28,w+6,h+5,3,a+.15,b-.32,4,gold,s,false);
   const X=w*cos(b),Y=-28+h*sin(b)+3*cos(b);
   line(X,Y,w*cos(a),-28+h*sin(a)+3*cos(a),fade(gold[3],.69*s));
   for(let j=0;j<4;j++)grain(42-6*j+q*9,-12-j*8+q*(stage===1?-14:18),j+q,6,leaf,s);
   if(q<.49)flare(X,Y,6,7,gold,s);
  });
 }
 // Contact crystals briefly mark an air-juggle in jade, a dive in gold.
 // They *replace* a normal contact cel, avoiding doubled flashes.
 for(const [key,p,angle] of [['catch_air',jade,-.58],['drive_down',bronze,.96],['chain_cut',gold,.15]]){
  clip(key,7,(q,i)=>{
   const s=end(q),reach=20+q*18;
   for(let j=0;j<6;j++){
    const a=angle+j*PI/3,u=cos(a),v=sin(a),rad=reach*(j%3?.56:1);
    const x=u*rad,y=v*rad;
    if(i<4)edge(x*q*.9,y*q*.9,x,y,p,(j%3?2:5)*(1-q),s);
    if(i>=2 && j%2)grain(x,y+7*q*q,a+q,4,p,s);
   }
   if(i<=2)flare(0,0,10-i,7-i,p,s);
   sparks(0,0,34,q,p,7,2.47,angle,7);
  });
 }
 clip('toss',7,q=>{
  const s=end(q);
  for(const d of [-1,1]){
   const t=lift(scale(q+.13)),x=14*d,y=-7-t*47;
   edge(x-d*8,y+34,x+d*4,y,jade,3.2*(1-q),s);
   line(x+d*7,y+17,x+d*9,y+4,fade(gold[3],s));
   grain(x+d*8,y+25,-.86+d*q,6,gold,s);
  }
  cloud(0,1,16,q,ash,5,.57);
 });
 // High/low particle streams are steered by the real vertical velocity.
 for(const [name,d,p] of [['rise_wake',1,jade],['dive_wake',-1,gold]]){
  clip(name,6,q=>{
   for(let i=0;i<6;i++){
    const t=(q+i*.43)%1,side=i%2?1:-1,s=sin(t*PI),x=side*(12+i*2+4*t),y=-21+d*t*25;
    line(x+side,y+d*(4+i%4),x,y,fade(p[0],.48*s),2);
    line(x+side,y+d*(4+i%4),x,y,fade(p[i%3?3:4],s));
    pt(x,y,fade(p[4],s));
   }
  });
 }
 // Blunt player landing and smaller target landings deliberately differ.
 clip('crater',10,(q,i)=>{
  const s=end(q),v=lift(q);
  for(let side of [-1,1]){
   let a=side*(10+50*v);
   edge(a*.5,1,a,-4,gold,(1-q)*4,s);
   if(i<4)edge(8*side,-3,side*(18+17*q),-29+12*q,bronze,(1-q)*5,s);
   for(let j=0;j<3;j++){
    const x=side*(13+v*(j+2)*11),y=(j%2?2:-2)-3-(j+2)*7*sin(.96*q*PI);
    poly(fade(ash[0],s),[[x-4,y],[x-2,y-4],[x+3,y-2],[x+2,y+2],[x-2,y+3]]);
    line(x-3,y,x-2,y-3,fade(bronze[3],s),2);line(x-2,y-3,x+2,y-2,fade(bronze[4],s));
   }
  }
  stroke(0,0,29+33*v,5+10*v,3,.01,3.13,4,gold,s,false);
  cloud(0,0,47,q,ash,9,.94);
 });
 clip('scatter',7,q=>{
  const s=end(q);
  for(const d of [-1,1])edge(d*5,-1,d*(17+18*lift(q)),-4,gold,1.7,s*.91);
  cloud(0,0,28,q,ash,6,.76);
  sparks(0,0,33,q,bronze,6,2.5,-1.55,11);
 });
 // A quiet foot-level twin ribbon signals a skill is charged.
 clip('full_qi',12,q=>{
  for(const d of [-1,1]){
   const a=q*tau+(d<0?PI:0);
   ring(0,0,21,5,fade(jade[0],.85),a-1.75,a,2);
   ring(0,0,21,5,fade(gold[3],.9),a-1.62,a);
   line(20*cos(a),5*sin(a),21*cos(a),5*sin(a)-1,gold[4],2);
   const y=-3-18*((q+.25*d+1)%1);
   rect(d*17,y,1,2,fade(jade[4],.81*abs(sin((q+.25*d)*PI))));
  }
 });
 // Pull inward at the hand. A dark halo never covers the hero's eyes.
 clip('gather_qi',9,(q,i)=>{
  const v=1-q*q,rad=5+24*v;
  for(let j=0;j<10;j++){
   const a=q*1.47+j*tau/10,k=1.54+.46*cos(11*j);
   const x=cos(a)*rad,y=sin(a)*rad*.82;
   edge(x*k,y*k,x*.44,y*.44,j%2?gold:jade,1.67,.7+.3*q);
  }
  for(let j=0;j<2;j++){
   const a=q*4+j*PI;
   stroke(0,0,rad,rad*.72,-3,a-1.63,a+.63,7,j?jade:gold,.9,false);
  }
  flare(0,0,5+12*q*q,5+11*q*q,gold,.7+.3*q);
 });
 // Four full-energy finishers. The field layer supplies a contour for the
 // actual rx/ry; these accents sit at the impact and never steer collision.
 clip('nova_blade',11,(q,i)=>{
  const s=end(q),t=lift(q),a=q*4.5;
  for(let j=0;j<2;j++){
   const b=a+PI*j,R=91+49*t;
   stroke(0,-21,R,28+15*t,j===0?-18:18,b-2.51+q,b+.37,15,j?jade:gold,s);
   stroke(0,-20,R-11,27+13*t,j===0?-18:18,b-2.69+q,b-.14,5,j?gold:jade,s*.86,false);
   if(i<6)flare(R*cos(b),-21+(28+15*t)*sin(b)+(j===0?-18:18)*cos(b),13,7,gold,s);
  }
  for(let j=0;j<13;j++){
   const u=j*tau/13+q*2.8,R=86+52*t;
   grain(R*cos(u),-18+26*sin(u)+14*cos(u)-q*34,u+2.1+q,8+(j%3),j%2?leaf:gold,s);
  }
 });
 clip('nova_spear',10,(q,i)=>{
  const s=end(q),v=lift(q);
  for(let j=-2;j<=2;j++){
   const w=164+10*v-abs(j)*15,x=-w+245*q*q,y=-26+j*(8+11*v),target=-28+4*j;
   edge(x,y,w,target,j%2?gold:blue,7-abs(j)*1.66,s);
   if(j%2===0 && i<5)flare(w,target,9,8,blue,s);
  }
  for(let j=0;j<3;j++){
   const x=-93+j*89+q*68;
   stroke(x,-28,10+5*v,22+5*j,8,-1.56,1.5,6,j%2?gold:blue,s,false);
   ring(x-6,-28,10,21+5*j,fade(gold[4],s),-1.36,1.32);
  }
 });
 clip('nova_heavy',11,(q,i)=>{
  const s=end(q),t=lift(q);
  for(const d of [-1,1]){
   for(let j=0;j<4;j++){
    const x=d*(23+j*32+t*15),y=-4+5*sin(8*j);
    const h=(30+sin(7.1*j)*25)*(1-q*q),dx=d*(11+j*3);
    const topY=y-h,topX=x+dx;
    if(i<8){
     poly(fade(ash[0],s*.87),[[x-11,y],[topX-4,topY],[topX+5,topY+6],[x+9,y+2]]);
     line(topX-4,topY,topX+5,topY+6,fade(gold[4],s),2);
     line(topX-4,topY,x-11,y,fade(bronze[3],s),3);
     line(topX,topY+10,x+3,y-4,fade(bronze[2],.84*s),2);
    }
    grain(x-4,y-17-28*sin(PI*q),j*3.17+q*2,6,bronze,s);
    edge(x+8,y,x+22*d,topY-10,gold,3.72*(1-q),s);
   }
  }
  stroke(0,-4,96+56*t,17+5*t,0,0,3.14,8,bronze,s);
  cloud(0,1,126,q,ash,12,1.12);
 });
 clip('nova_bow',11,(q,i)=>{
  const s=end(q),v=lift(q);
  for(let j=-5;j<=5;j++){
   const x=22*j,y=12*sin(j*2.19),alt=1-abs(j)*.085,h=(38+18*alt)*(1-q*.61);
   const u=scale(q*1.9-abs(j)*.09),drop=32*(1-lift(u)),X=x+drop*.48,Y=y-drop;
   edge(X+h*.46,Y-h,X,Y,j%2?gold:jade,3.7,s);
   for(const d of [-1,1])line(X+h*.41,Y-h*.9,X+h*.45+d*3,Y-h-6,fade(gold[3],s),2);
   if(i<7&&u>.31)flare(X,Y,6,8,gold,s);
   grain(x+q*12,y-19-v*18,j*.72+q,7,j%2?gold:leaf,s);
  }
  for(const d of [-1,1]){
   const a=d>0?0:PI;stroke(0,-5,107+15*v,16,9,a+.4,a+2.79,6,gold,s,false);
  }
 });
};
