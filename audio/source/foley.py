#!/usr/bin/env python3
"""Render the foley bank. Original modal synthesis, formant synthesis and
filtered noise, not samples from a sound library. Rebuild: python3 source/foley.py.
One PCM file and offsets in *sample frames*, no seek at playback.
"""
from pathlib import Path
import json, wave, hashlib, struct
import numpy as np
from scipy import signal

ROOT = Path(__file__).resolve().parent.parent
SR = 24000
tau = 2*np.pi
rng = np.random.default_rng(89419)
pcm, idx, dup = [], {}, set()
end = 0

def rms(y):
    return np.sqrt(np.mean(y*y)+1.e-10)
class S:
    def __init__(self, length):
        self.a=np.zeros(round(length*SR))
    def add(self,start,y,amp):
        i=max(0,round(start*SR))
        n=min(len(y),len(self.a)-i)
        if n>0:
            self.a[i:i+n]+=y[:n]*amp
        return self
    def chime(self,f,amp,dt,start=0,decay=0.,pitch=None,attack=.001,timbre='round'):
        # Linear frequency ramp or gentle inharmonic detuning. No samples.
        t=np.arange(round(dt*SR))/SR
        b=(t*0+f) if pitch is None else np.interp(t,np.linspace(0,dt,len(pitch)),pitch)
        phase=tau*np.cumsum(b)/SR
        partials={
            'wood':[(1,.9),(1.465,.55),(2.27,.26),(3.11,.18)],
            'iron':[(1,.7),(1.33,.42),(2.42,.36),(2.99,.3),(3.91,.18),(5.17,.13)],
            'jade':[(1,.85),(2.012,.27),(2.78,.19),(3.971,.07)],
            'round':[(1,1),(2,.18),(3,.12)],
            'reedy':[(1,.90),(2,.53),(3,.37),(4,.16),(5,.13)],
            'pulse':[(1,1),(3,-.19),(5,.09),(7,-.042),(9,.02)]
        }[timbre]
        a=sum(v*np.sin(phase*r)*np.exp(-r*t*.85) for r,v in partials if np.max(b)*r<SR*.468)
        env=(1-np.exp(-t/attack))*(1-np.exp(-(dt-t)/.006))
        if decay>0:env*=np.exp(-t/decay)
        return self.add(start,a*env,amp)
    def noise(self,lo,hi,amp,dt,start=0,attack=.002,decay=0.,warp=0.):
        t=np.arange(round(dt*SR))/SR
        src=rng.normal(size=len(t))
        a=signal.sosfilt(signal.butter(2,[lo,hi],'bandpass',fs=SR,output='sos'),src)
        a/=rms(a)
        if warp:
            a=np.interp((t+warp*t*(1.-t/dt)),t,a)
        env=(1-np.exp(-t/attack))*(1-np.exp(-(dt-t)/.005))
        if decay: env*=np.exp(-t/decay)
        else:env*=np.sin(np.pi*t/dt)**1.5
        return self.add(start,a*env,amp)
    def puff(self,peak,amp,dt,start=0,sharp=.3):
        self.noise(peak*.43,peak*1.56,.56*amp,dt,start,.009,warp=.41)
        self.noise(peak*.70,peak*2.01,.21*amp,dt*.71,start+.08*dt,.008,warp=.58)
        self.chime(peak,.15*amp,dt*.65,start+dt*.15,dt*.29,
                   [peak*.77,peak*.52,peak*.24],.018,'round')
        if sharp:
            self.noise(2800,6400,amp*sharp,dt*.35,start+dt*.45,.006,warp=.21)
        return self
    def drum(self,f,amp,dt,start=0):
        self.chime(f,amp,dt,start,.26*dt,[f*2.5,f*1.3,f,f*.8,f*.75],.002,'round')
        self.noise(f*1.1,f*9.0,.33*amp,dt*.56,start,.001,.081*dt)
        self.noise(870,3800,.19*amp,.052,start,.0007,.009)
        return self
    def echo(self,delay,vol):
        n=round(delay*SR)
        self.a[n:]+=self.a[:-n].copy()*vol
        return self
    def salvo(self,notes,step,typ='jade',sustain=.21,amp=.44,start=0):
        for j,n in enumerate(notes):
            if n is not None:
                self.chime(440*2**((n-69)/12),amp,sustain,start+j*step,.31*sustain,
                            attack=.003,timbre=typ)
        return self
    def save(self,key):
        global end
        a=signal.sosfilt(signal.butter(2,44,'highpass',fs=SR,output='sos'),self.a)
        # Gentle limiter. Add short edge treatment before joining adjacent cues.
        a=np.tanh(a*(.186/rms(a)))
        a*=.85/max(.85,np.max(abs(a)))
        a[:12]*=np.linspace(0,1,12)
        a[-120:]*=np.linspace(1,0,120)
        raw=np.round(a*32767).astype('<i2').tobytes()
        h=hashlib.sha256(raw).digest()
        assert h not in dup and rms(a)>.02, key
        dup.add(h); pcm.append(raw)
        idx.setdefault(key,[]).append([end,end+len(a)])
        end+=len(a)
        return self

# The opening three strokes share a palette. The new fourth is rendered
# separately below so the original cues keep their seeds. Unlike a sample pitched
# at runtime, their attack, noise layers, fundamental curves and tails differ.
for arm,peak,depth,length in [('blade',1640,1060,.145),('spear',1210,692,.172),
                               ('heavy',520,235,.261),('bow',2200,315,.158)]:
    for i in range(3):
        p=peak*[1.,1.19,.79][i]; d=length*[1,.91,1.26][i]
        e=S(d+.031)
        if arm=='bow':
            e.noise(1120,3000,.2,d,attack=.021,warp=-.35)
            e.chime(depth,.49,d,0,.065,[215,246,332+i*31],.004,'wood')
        else:
            e.puff(p,.85,d,0,.10+.037*i)
            e.chime(depth,.32,d*.78,d*.12,.055,[depth*1.08,depth*.68,depth*.42],.006,'iron' if arm=='blade' else 'wood')
            if arm=='heavy':e.drum(95,.7,.153,d*.31)
            if i==2:e.puff(p*.78,.48,d*.46,d*.54,.21)
        e.save('swing_'+arm)
    e=S(.34).puff(peak*.7,.84,.279,.015,.18)
    e.chime(depth,.53,.29,0,.117,[depth*.49,depth,depth*.47,depth*.26],.022,'iron')
    e.drum(136 if arm!='heavy' else 78,.57,.194,.08).save('charged_'+arm)
    # Two named skill motifs, one air split and one broad follow-through.
    for j in [0,1]:
        e=S(.366+.102*j); step=.061+.008*j
        notes={'blade':[74,81,86],'spear':[62,69,74],'heavy':[43,50,55],'bow':[69,76,81]}[arm]
        if j:notes=[notes[2],notes[1],notes[0],notes[2]]
        e.salvo(notes,step,'iron' if arm in ['blade','heavy'] else 'jade',.18,.41)
        e.puff(peak,.72,.167+.071*j,.023,.21)
        if arm=='spear':
            for i in range(j+1):e.puff(2080,.41,.084,.185+i*.071,.14)
        if arm=='blade':e.puff(1140,.8,.123,.15+j*.071,.23)
        if arm=='heavy':e.drum(75,.91,.196,.125+j*.083)
        if arm=='bow':e.noise(3200,8200,.21,.27,.05,.008,warp=.58)
        e.echo(.069,.22).save(('a_' if j==0 else 'b_')+arm)
    # Strike-through: sparse, intentionally quieter than the flesh/armor hit.
    e=S(.176).noise(peak*.6,peak*2.2,.55,.074,0,.001,.023)
    e.chime(depth,.6,.151,.012,.033,[depth*1.09,depth*.65,depth*.53],.002,
            'jade' if arm=='bow' else 'iron' if arm=='blade' else 'wood')
    if arm=='heavy':e.drum(129,.9,.136,.006)
    e.save('end_'+arm)

for heavy in [False,True]:
    for i in range(4):
        f=[160,142,186,132][i]*(.63 if heavy else 1)
        d=.253 if heavy else .151
        e=S(d).drum(f,.97,d).chime(f*2.25,.59,d*.57,.012,.026,timbre='wood')
        e.noise(700,3060,.31,.078,.003,.0005,.018)
        e.noise(1370,8200,.17,.058,.025,.0006,.011)
        if heavy:
            e.drum(64,.71,.185,.053).noise(139,877,.26,.13,.067,.02,.064)
        e.save('impact_hard' if heavy else 'impact')
    for i in range(2):
        f=([812,965] if heavy else [1095,1260])[i]
        e=S(.287).chime(f,.93,.28,0,.061,timbre='iron')
        e.noise(460,3760,.48,.077,0,.001,.017).drum(244,.48,.139)
        e.chime(f*.743,.42,.176,.023,.069,timbre='jade').save('block_hard' if heavy else 'block')
S(.166).chime(674,.66,.16,0,.030,timbre='iron').puff(761,.31,.095).save('guard')
S(.419).noise(814,7342,.48,.101,0,.001,.029).chime(1030,.91,.41,0,.121,timbre='iron').chime(1553,.57,.291,.032,.10,timbre='jade').drum(140,.56,.16,.01).echo(.082,.2).save('parry')
e=S(.488).drum(91,.82,.339).noise(314,6020,.45,.161,0,.001,.053)
for i in range(7):
    e.chime(632+114*i,.44-i*.031,.21,.031*i,.052,timbre='iron')
    e.noise(537,8242,.19,.081,.032*i,.002,.011)
e.echo(.087,.17).save('break')
for i in range(2):
    S(.239).puff([575,849][i],.85,.216,.0,.093).noise(229,813,.33,.09,.139,.001,.024).save('dodge')
S(.435).puff(1660,.72,.16,.012,.10).salvo([86,93,98],.046,'jade',.265,.58).echo(.061,.33).save('perfect')
S(.396).drum(82,.87,.284).puff(1350,.81,.16).chime(850,.57,.232,.047,.12,[1078,602,376],.005,'iron').echo(.093,.28).save('execute')
S(.244).puff(434,.74,.186,0,.107).drum(128,.85,.13,.096).save('kill')
S(.531).chime(115,.82,.484,.0,.115,[145,105,86,51],.002,'wood').drum(119,.67,.22,.17).echo(.097,.20).save('down')
for f in [217,179,195]:
    S(.236).drum(141,.88,.181).chime(f,.61,.181,0,.083,[f*1.56,f,f*.66],.005,'reedy').noise(810,2900,.22,.153,.021,.007,.036).save('hurt')
S(.295).salvo([81,67],.072,'pulse',.192,.57).chime(626,.28,.173,.021,.06,timbre='wood').save('alarm')
S(.246).chime(530,.55,.21,0,.087,[521,764,781],.018,'jade').chime(1539,.27,.155,.062,.049,timbre='iron').save('warn_red')
S(.258).drum(162,.68,.173).chime(301,.46,.18,.065,.055,[301,256,193],.007,'wood').save('warn_amber')
for i,f in enumerate([1187,836,654]):
    S(.185).puff(f,.8,.162,0,.10).noise(375,2310,.25,.109,.034,.004,.023).save('enemy')
S(.271).puff(523,.84,.218,.0,.17).drum(105,.85,.158,.111).save('enemy_heavy')
S(.216).puff(1714,.71,.157,.0,.06).chime(1240,.34,.177,0,.036,[1721,715],.005,'iron').save('enemy_pierce')
e=S(.332)
for i in [0,.059,.151,.224]:
    e.drum(128+i*210,.52,.108,i).chime(359+i*410,.36,.084,i,.024,timbre='wood')
e.save('ride')
S(.267).chime(104,.66,.23,0,.082,[107,238,119,88],.009,'reedy').noise(271,995,.44,.206,.02,.012,.069).save('wolf')
S(.22).noise(1320,7400,.57,.17,0,.023,warp=.49).chime(2140,.26,.178,0,.083,[2120,1200,688],.02,'round').save('shot')
S(.337).noise(3600,7900,.3,.23,.01,.01,warp=.48).salvo([93,98,105],.025,'jade',.198,.41).echo(.076,.18).save('ice')
# Projected and ground effects differ even if they share an element.
for k,(f,notes) in {
    'fire':(344,[42,50]),'seal':(830,[74,77,81]),'coin':(1920,[91,95,100,86]),
    'quake':(124,[38,26]),'wall':(248,[50,52,43]),'storm':(1824,[82,66,59,47]),
    'shadow':(499,[71,76,69]),'rain':(2250,[77,86,89,93]),
    'smash':(173,[33,40,28]),'pierce':(1370,[81,88]),'turret':(732,[71,66,74]),
    'bond':(1270,[62,66,69,74,78])
}.items():
    e=S(.391 if k!='bond' else .588)
    typ='iron' if k in ['turret','pierce','wall','smash'] else 'jade'
    e.salvo(notes,.044,typ,.212,.55)
    if k in ['fire','quake','wall','smash']:
        e.drum(f*.54,.84,.29,.0).noise(110,1529,.43,.31,.012,.001,.091)
        for j in range(5):
            e.noise(1372,5768,.29,.081,.042*j,.001,.021)
    elif k in ['seal','bond','shadow']:
        e.puff(f,.39,.252,.011,.08).chime(f*.43,.45,.231,.016,.086,[f*.61,f*.27,f*.58],.013,'pulse')
    elif k in ['coin','rain','pierce','turret']:
        for j in range(len(notes)):
            e.puff(f+j*109,.48,.089,j*.057,.11)
            e.chime(f,.34,.143,j*.057,.034,timbre='wood' if k=='turret' else 'iron')
    else:
        e.noise(256,3900,.48,.301,.03,.008,warp=.63).drum(118,.7,.237,.068)
    e.echo(.077,.18).save('burst_'+k)
# Announcements and cues. A small call in D recalls the opening tune.
for key,notes,gap,typ,delay in [
    ('loot',[83,90,95],.064,'jade',.236),('clear',[74,78,81],.071,'round',.219),
    ('heal',[74,81,86],.071,'jade',.281),('mend',[67,74,79],.056,'reedy',.236),
    ('assist',[67,69,74],.044,'pulse',.215),('combo',[62,69,74,78,81,86],.076,'iron',.342),
    ('swap',[81,83,78],.047,'iron',.176),('rally',[50,57,62],.071,'reedy',.241),
    ('phase',[47,54,59,66],.064,'iron',.322),('wave',[50,57],.070,'wood',.218),
    ('win',[74,78,81,83,81],.063,'jade',.257),('lose',[62,57,54],.087,'wood',.218),
    ('victory',[62,66,69,None,71,69,74,78,81],.096,'jade',.513),
    ('defeat',[57,None,54,50,None,45],.146,'round',.578)]:
    e=S(delay+(len(notes)-1)*gap+.11)
    e.salvo(notes,gap,typ,delay,.58)
    if key in ['wave','phase','rally','combo','victory','defeat']:
        e.drum(93,.61,.225).drum(142,.38,.196,gap)
    if key in ['combo','phase','assist','swap']:
        e.puff(920,.45,.188,.018,.09)
    if key in ['victory','defeat','phase']:
        e.chime(98,.37,.57,0,.236,timbre='iron')
    e.echo(.082,.19).save(key)
for f in [712,769]:
    S(.078).chime(f,.57,.067,0,.017,timbre='wood').chime(f*1.5,.29,.042,.016,.013,timbre='jade').save('select')
for f in [1780,2300,1920]:
    S(.127).noise(f*.48,f*2.4,.41,.083,0,.012,warp=.62).chime(670,.36,.058,.041,.019,timbre='wood').save('page')
S(.146).chime(284,.6,.084,0,.034,timbre='wood').chime(216,.48,.073,.069,.039,timbre='wood').save('error')
# Terrain-specific footsteps. A second, quieter contact sells heel-to-toe motion.
for k,(f,n,bright) in {'earth':(156,1450,.09),'leaves':(211,3740,.26),'wood':(364,2560,.10),
                      'paving':(466,3940,.16),'snow':(162,2790,.23),'water':(214,2120,.24)}.items():
    for j in range(3):
        p=f*[1.,.91,1.14][j]
        e=S(.16 if k!='water' else .196).drum(p*.82,.56,.089)
        e.noise(340,n,.38,.089,.006,.001,.027).noise(n,n*1.92,bright,.098,.026,.004,.033)
        if k in ['wood','paving']:e.chime(p,.53,.12,0,.023,timbre='wood').chime(p*1.41,.32,.082,.041,.019,timbre='wood')
        elif k in ['leaves','snow']:e.noise(490,4900,.22,.126,.012,.023,warp=.29)
        elif k=='water':
            for i in range(4):
                q=rng.uniform(408,1020)
                e.chime(q,.23,.085,.019+i*.027,.031,[q,1.9*q],.011,'round')
        e.save('step_'+k)

# Non-verbal character accents: synthetic breath + moving formant filters. Two
# articulations per companion: a short thinking sound and an assist exertion.
voices=[('石大牛',93,598,1020),('柳青禾',228,706,1732),('顾怀安',144,453,1573),('苏宛',199,489,1755),
        ('秦铁',112,630,1140),('马六',169,552,1644),('阿蛮',217,775,1511),('周重山',99,486,1121),
        ('沈青',243,546,1980),('裴元',133,654,1365),('墨羽',190,416,1891),('鹿鸣',157,550,1622)]
def vocal(f,F1,F2,d,fight,number):
    t=np.arange(round(d*SR))/SR
    y=np.zeros_like(t)
    accents=[[.78,1.15,1.0,.92],[1.10,.96,.81,.74],[.99,.89,1.09,1.17],[.9,1.03,1.03,.85]]
    contour=[.87,1.31,1.06,.73] if fight else accents[number%4]
    glot=np.interp(t,[0,.19*d,.58*d,d],contour)*f*(1.17 if fight else 1)
    glot*=1+.009*np.sin(tau*6.3*t)+rng.normal(0,.003,len(t))
    ph=tau*np.cumsum(glot)/SR
    a1=np.interp(t,[0,.26*d,.76*d,d],[.58,1.18 if fight else .88,.81,.49])*F1
    a2=np.interp(t,[0,.3*d,.8*d,d],[.85,.96,1.11,.9])*F2
    for h in range(1, min(41,int(5900/(f*1.3)))):
        z=h*glot
        amp=.17/h+.78*np.exp(-((z-a1)/175)**2)+.35*np.exp(-((z-a2)/242)**2)+.13*np.exp(-((z-2720)/457)**2)
        y+=np.sin(ph*h+.111*h)*amp/(h**.34)
    y+=.093*signal.sosfilt(signal.butter(2,[573,2410],'bandpass',fs=SR,output='sos'),rng.normal(size=len(t)))
    return y*np.sin(t*np.pi/d)**1.4*(.72+.28*np.exp(-t/.032))
for i,(who,f,f1,f2) in enumerate(voices):
    for battle in [False,True]:
        d=.157+(i*7%11)*.008 if battle else .142+(i*3%8)*.009
        e=S(d+.058).add(.012,vocal(f,f1,f2,d,battle,i),.55)
        e.noise(940,4220,.23 if battle else .085,d*.47,0,.002,d*.22).echo(.045,.11)
        e.save(('call_' if battle else 'voice_')+who)
# Small, non-rhythmic environmental vignettes played on a separate timer.
for i in [0,1]:
    e=S(1.125)
    for k in range(3+i):
        f=[1690,2210][i]*(1+.066*k)
        e.chime(f,.53,.154,.22*k+.012*i,.132,[f,f*1.22,f*1.05],.032,'round')
    e.echo(.151,.18).save('bird')
e=S(1.7).noise(108,922,.31,1.67,.0,.21,warp=.31).noise(1184,2321,.086,1.15,.3,.24,warp=.47)
e.chime(337,.063,1.29,.11,.58,[329,310,355,319],.39,'round').save('wind')
e=S(1.7).noise(218,880,.22,1.61,.012,.18,warp=.18).noise(1974,4796,.087,1.33,.12,.23,warp=-.24)
for i in range(21):
    f=rng.uniform(499,1398)
    e.chime(f,rng.uniform(.025,.107),.093,rng.uniform(.1,1.47),.037,[f,f*1.83],.019)
e.save('brook')
e=S(1.74).noise(183,1086,.126,1.66,.05,.13)
for i in range(12):
    _,f,f1,f2=voices[i]
    e.add(rng.uniform(.09,1.25),vocal(f,f1,f2,.34,False,i),.117)
e.chime(829,.181,.23,.49,.071,timbre='wood').chime(841,.161,.23,.67,.067,timbre='wood').save('market')
e=S(1.54).noise(169,766,.26,1.51,.0,.15).noise(690,3700,.06,1.29,.09,.13)
for i in range(28):
    e.noise(850,4660,rng.uniform(.04,.21),.027,rng.uniform(.11,1.39),.00061,.0035)
e.save('embers')
e=S(1.57)
for t,f in [(0,1006),(.21,824),(.61,1398),(.82,1247)]:
    e.chime(f,.32,.68,t,.22,timbre='jade')
e.echo(.12,.15).save('bells')
# Arcade expansion. Append, never reseed old sounds or renumber sample offsets.
# Swing four telegraphs the upward motion. It never implies a confirmed lift.
rng = np.random.default_rng(90273)
for arm,f,tone,dt in [('blade',1020,'iron',.178),('spear',678,'wood',.195),
                      ('heavy',274,'iron',.249),('bow',471,'jade',.166)]:
    e=S(dt)
    e.noise(390,1980,.41,dt*.87,0,.009,warp=-.67)
    e.chime(f,.49,dt*.88,.007,dt*.46,[f*.34,f*.47,f*.92,f*1.17],.009,tone)
    if arm=='bow':
        e.chime(291,.66,.121,0,.041,[376,308,291,283],.001,'wood')
        e.noise(1900,6500,.2,.079,.054,.006,warp=-.46)
    elif arm=='heavy':
        e.drum(114,.56,.168).noise(109,567,.32,.151,.056,.014,warp=-.4)
    else:
        e.noise(1200,4610,.18,.089,dt*.38,.005,warp=-.62)
    e.save('swing_'+arm)

# Ground launch and targeted pursuit have different cloth/whistle contours.
# Footfall is deliberately light. The low drum is reserved for enemy contact.
for chase in [False, True]:
    e=S(.159 if chase else .192).drum(184,.41,.079)
    e.noise(420,2200,.39,.142,0,.014,warp=-.64)
    e.chime(250,.45,.134,.008,.093,[223,354,615,725] if chase else [166,217,334,407],.01,'pulse')
    if chase:
        e.chime(880,.42,.091,.034,.053,[586,880,882],.003,'jade')
    e.save('jump')
e=S(.215).noise(837,4190,.34,.139,0,.001,warp=-.69)
e.chime(327,.62,.157,0,.115,[281,376,722,880,885],.003,'iron')
e.chime(1175,.45,.126,.077,.046,timbre='jade').save('launch')
# Feiyan and Luoxing cut air, not armor. Their front edge and level match the
# 54/74 ms wind-ups; impact/block and the actual ground contact are separate.
e=S(.139).noise(820,3610,.39,.103,0,.005,warp=-.64)
e.chime(627,.38,.123,0,.058,[452,614,1236,1071],.004,'jade')
e.noise(2310,5810,.14,.058,.028,.005,warp=.37).save('air1')
e=S(.174).puff(933,.8,.144,0,.16)
e.chime(860,.63,.165,0,.076,[920,526,213,147],.003,'pulse')
e.noise(130,900,.27,.104,.053,.002,warp=.58).save('air2')
e=S(.128).noise(191,1480,.43,.081,0,.002,.037)
e.drum(156,.63,.103).chime(225,.21,.072,.038,.026,timbre='wood').save('land')
e=S(.268).drum(103,.85,.252).chime(172,.61,.177,.005,.046,timbre='wood')
e.noise(191,1640,.37,.117,0,.001,.041).noise(1858,5180,.13,.074,.044,.002,.025)
for i in range(3):
    e.chime([465,291,340][i],.32,.084,.054+.034*i,.022,timbre='wood')
e.save('slam')

# Two separate events: gather on activation, crack only when the wave exists.
e=S(.191).noise(420,1820,.33,.163,.008,.015,warp=-.74)
e.chime(146,.49,.18,0,0,[146,204,294,588],.018,'pulse')
e.salvo([69,74,81],.039,'jade',.105,.45,.002).save('arcade_burst')
e=S(.402).drum(91,.74,.316).noise(191,2400,.33,.201,.0,.001,.064)
e.chime(294,.59,.352,0,.101,[330,298,294,291],.003,'iron')
e.chime(440,.35,.241,.029,.077,timbre='jade')
e.puff(548,.47,.195,.053,.08).echo(.077,.16).save('burst_arcade')
# Two advancing woodblock taps + the answer from the village D motif.
e=S(.421).chime(627,.42,.111,0,.028,timbre='wood')
e.chime(761,.47,.12,.081,.036,timbre='wood')
e.salvo([74,81,86],.081,'jade',.223,.59)
e.chime(586,.39,.211,.164,.077,timbre='pulse').echo(.063,.16).save('arcade_clear')

# Counterplay: a short shoe skid and closing clapper for the shift;
# a grounded heel and rising roll for the wake-up. Both end before the tell.
rng = np.random.default_rng(90726)
e=S(.115).noise(370,1780,.4,.089,0,.003,warp=.49)
e.chime(760,.52,.079,.008,.026,[871,652,541],.002,'wood')
e.chime(429,.49,.060,.049,.022,timbre='wood').save('brace')
e=S(.167).drum(145,.64,.114).noise(290,1180,.36,.145,.012,.005,warp=-.65)
e.chime(215,.45,.099,.057,.054,[215,360,420],.005,'wood').save('wake')
# The double reed rises in two separated syllables; no late tail is queued.
# If the player cuts in, the short high jade response resolves the phrase.
e=S(.211).chime(580,.5,.079,0,.05,[533,738,775],.003,'reedy')
e.chime(931,.49,.117,.088,.072,[832,1029,1164],.003,'reedy')
e.chime(1175,.23,.102,.096,.042,timbre='iron').save('counter_wind')
# Wind passing the ear: no drum, no implied contact. The actual hurt,
# guard and parry events retain their independent impact.
e=S(.126).noise(730,3020,.49,.116,0,.004,warp=.61)
e.chime(1260,.3,.099,.006,.047,[1284,776,312],.003,'pulse').save('counter_pass')
e=S(.195).noise(2100,6130,.35,.046,0,.001,.014)
e.chime(1557,.47,.087,0,.028,timbre='iron')
e.chime(1319,.61,.145,.04,.05,timbre='jade').save('interrupt')

# The ferryman knocks twice before a swell. A soft low rush follows on
# the active frame; do not use damage, hit, item or enemy alert samples.
# Keep every previous bank offset intact by appending after counterplay.
rng = np.random.default_rng(149216)
e=S(.322)
for t,f in [(0,603),(.132,790)]:
    e.chime(f,.62,.142,t,.040,[f*1.05,f,f*.985],.001,'wood')
    e.chime(f*.39,.34,.158,t,.061,timbre='round')
    e.noise(1610,3605,.091,.060,t,.0006,.014)
e.echo(.051,.14).save('ford_warn')
e=S(.692).noise(104,782,.36,.645,.0,.033,.31,.45)
e.noise(370,1921,.26,.446,.037,.037,.20,.34)
e.noise(1840,5790,.11,.422,.097,.018,.186,-.16)
for i in range(14):
    f=rng.uniform(327,928)
    e.chime(f,rng.uniform(.052,.132),.084,rng.uniform(.094,.55),.031,
            [f*.85,f*1.24,f*1.78],.003,'round')
e.echo(.095,.129).save('ford_surge')


# The six later acts: only append to keep earlier cue offsets and PCM intact.
# Brass triplet = timed danger, answering descending catch = apparatus disabled.
rng = np.random.default_rng(616042)
e=S(.421)
for t,f in [(0,559),(.099,559),(.200,838)]:
    e.chime(f,.56,.185,t,.055,[f*.95,f,f],.001,'iron')
    e.drum(156,.49,.109,t)
e.echo(.038,.11).save('craft_warning')
e=S(.323).noise(292,1630,.30,.206,.01,.012,.123,.54)
e.salvo([74,67,55],.064,'wood',.134,.53).drum(113,.83,.18,.123)
e.chime(419,.54,.14,.137,.037,timbre='iron').save('craft_barrage')
# A ratchet coiling faster, then a taut line snapping free.
e=S(.458)
for j,t in enumerate([0,.071,.132,.18,.214]):
    e.chime(282+j*49,.61,.072,t,.023,timbre='wood')
    e.noise(1922,5016,.195,.056,t,.0006,.014)
e.chime(211,.42,.262,0,.318,[163,278,455],.031,'reedy')
e.puff(754,.68,.146,.203).drum(103,.98,.164,.287).save('craft_winch')
# Cloth unwrapping, two rounded drops, then an upward third.
e=S(.428).noise(376,2170,.34,.151,.0,.016,warp=.32)
for t,f in [(.061,358),(.129,501)]:
    e.chime(f,.46,.123,t,.052,[f*.68,f*1.32,f*1.54],.002,'round')
e.salvo([76,79],.089,'jade',.182,.44,.145).save('craft_supplies')
# A flint spark and a little call through the flame.
e=S(.584).chime(1408,.54,.082,.0,.017,timbre='iron')
e.noise(121,976,.42,.432,.01,.037,.224,.57).noise(1373,4911,.143,.163,.018,.01)
e.chime(333,.54,.131,.084,.14,[289,330,330],.023,'reedy')
e.chime(495,.49,.32,.209,.161,[483,494,492],.022,'reedy').echo(.059,.14).save('craft_beacon')
# Dry crackles over a small sliding, glassy tone. Only heard on ice entry.
e=S(.301).noise(1710,4630,.21,.238,.0,.014,.15,.44)
for t,f in [(0,1106),(.039,1479),(.123,973)]:
    e.noise(511,3043,.50,.041,t,.0006,.009)
    e.chime(f,.34,.156,t,.041,[f,f*.69],.002,'jade')
e.chime(575,.30,.227,.02,.124,[613,336],.004,'pulse').save('craft_ice')
# Two resonances: a heavy plate with a soft, long beating bell.
e=S(.704).drum(103,.84,.261)
for f,a in [(261,.52),(265,.31),(653,.30),(780,.18)]:
    e.chime(f,a,.635,.027,.26,timbre='iron' if f<270 else 'round')
e.noise(211,1075,.14,.43,.038,.070,warp=-.47).echo(.088,.19).save('craft_ward')


# Alternate finishes. Keep the short gather separate from the release: a
# counter can cancel the move, and the player may be under a haste effect.
# These are the motions themselves. Body, guard and launch remain event-driven.
rng = np.random.default_rng(491731)
# Blade: cloth pivots first. Two unequal metallic scrapes describe the
# near edge and the returning tip on opposite sides of one circular sweep.
e=S(.094).noise(330,1210,.28,.087,attack=.009,warp=-.48)
e.chime(784,.32,.074,.004,.032,[523,745,784],.003,'iron').save('gather_blade')
e=S(.259).noise(1120,5480,.46,.11,.0,.003,.046,.59)
e.chime(1230,.37,.138,.0,.052,[1560,947,657,512],.002,'iron')
e.noise(850,2860,.29,.139,.052,.009,warp=-.48)
e.chime(995,.27,.169,.074,.059,[724,1398,1421,1333],.008,'iron')
e.noise(2500,5900,.18,.086,.089,.001,.027,.21).save('form_blade')
# Spear: wooden butt tap, then a reed-like rising air column. Keep the
# fundamental below the separate airborne-enemy confirmation whistle.
e=S(.092).chime(310,.64,.086,.0,.018,[370,236],.001,'wood')
e.noise(410,1740,.23,.08,.008,.004,warp=-.44).save('gather_spear')
e=S(.246).noise(410,1480,.39,.195,.0,.007,warp=-.69)
e.chime(370,.54,.201,.002,.143,[236,294,490,843,934],.008,'round')
e.chime(811,.19,.158,.074,.067,[594,983,1174,1121],.005,'wood')
e.noise(2210,4380,.14,.091,.081,.008,warp=-.44).save('form_spear')
# Heavy: a tightening, descending breath followed by a padded low gong.
# The higher beating modes still carry the drop on small phone speakers.
e=S(.188).noise(145,858,.39,.184,.0,.013,warp=.56)
e.chime(224,.37,.177,.0,.089,[315,228,147,105],.004,'wood').save('gather_heavy')
e=S(.362).chime(89,.80,.352,.007,.129,[144,91,75,69,64],.008,'round')
e.noise(145,650,.49,.168,.003,.002,.045)
for i,f in enumerate([188,194,316,459]):
    e.chime(f,.37-i*.049,.283,.018+i*.008,.106,[f*1.19,f,f*.968,f*.943],.004,'wood')
for t,f in [(.047,1036),(.096,656),(.144,427)]:
    e.noise(f*.49,f*2.61,.25,.069,t,.002,.016)
e.echo(.069,.14).save('form_heavy')
# Bow: the existing 'shot' event gives one initial dry snap, even though
# three arrows leave. Sustain the vibrating string, then part three wakes.
e=S(.131).noise(821,1980,.16,.12,.005,.003,warp=-.44)
e.chime(280,.38,.124,.002,.078,[206,274,322,399],.013,'wood').save('gather_bow')
e=S(.294).chime(431,.48,.231,.004,.065,[478,384,394,380],.001,'reedy')
e.chime(776,.20,.21,.009,.073,[827,761,753],.002,'round')
for t,f,warp in [(.013,1840,.36),(.068,2640,.54),(.129,3390,.64)]:
    e.noise(f*.61,f*1.71,.34,.123,t,.007,warp=warp)
    e.chime(f,.16,.108,t,.049,[f,f*.83,f*.47],.012,'round')
e.echo(.046,.12).save('form_bow')


# Preserve the first 181 PCM cuts. One pre-mixed voice per contact, not a
# stack of simultaneous crack/bass/sweetener players. Take order is shared
# with Director: 3 ground touches and 2 separate accents (fourth, charged)
# per school. The falling pitch lives under a short bark in the small-speaker
# band; a hard attack must still register with no useful response below 250Hz.
rng = np.random.default_rng(184420)
for arm,body,length in [('blade',170,.117),('spear',188,.119),
                        ('heavy',118,.153),('bow',209,.098)]:
    for beat in range(5):
        force = beat >= 3
        shape = [1.,1.09,.88,.76,.69][beat]
        pitch = body*shape
        d = length*[1.,.92,1.10,1.46,1.61][beat]
        e = S(d)
        # Sharp first edge, a compressed concussive mid, then weight.
        e.noise(1100,4900,.80,.022,0,.00017,.0038)
        e.noise(530,1900,.57,.042,.0004,.00045,.0085)
        e.noise(210,770,.38,.063,.0014,.0007,.015)
        e.chime(pitch,1.05,d-.004,.0012,d*.22,
                [pitch*2.34,pitch*1.10,pitch*.89,pitch*.80,pitch*.77],.00045,'round')
        # At the same level and duration, the four silhouettes differ in
        # edge, resonant material, pitch motion, and the shape of the tail.
        if arm == 'blade':
            e.noise(2800,8100,.49,.047,.001,.0005,.011,.54)
            e.chime(890,.51,.080,.001,.013,[1540*shape,980,780],.00032,'iron')
            e.noise(980,3190,.29,.051,.009,.0018,.012,.56)
        elif arm == 'spear':
            e.chime(512,.83,.065,0,.014,[784*shape,462,388],.0002,'wood')
            e.chime(1490,.48,.049,.002,.009,[1590,1120,984],.00031,'jade')
            e.noise(560,2310,.52,.036,.009,.00028,.0058)
        elif arm == 'heavy':
            e.chime(323,.82,d*.53,.0004,.022,[525*shape,311,212],.00038,'iron')
            e.noise(410,1400,.61,.048,.0033,.0008,.016)
            e.chime(97,.79,.112,.011,.033,[174,105,84,72],.00055,'wood')
        else:
            e.noise(2700,7200,.52,.023,.0,.00015,.0035)
            e.chime(688,.80,.050,.0005,.008,[925*shape,464,393],.0002,'wood')
            e.chime(402,.49,.071,.008,.014,[528,354,413,376],.0004,'pulse')
            e.noise(1040,3100,.33,.032,.014,.0003,.0058)
        if force:
            # A subdued subsidence after contact. No delayed second attack
            # or added melodic cue to compete with the launch whistle.
            e.chime(122,.66,d-.019,.012,.035,[235,118,97,72],.003,'wood')
            e.noise(183,1150,.46,.092,.011,.0028,.021)
            e.noise(1250,3400,.31,.046,.005,.001,.012)
        elif beat == 2:
            e.noise(280,1300,.33,.051,.007,.0009,.011)
        e.save('impact_hard' if force else 'impact')

with wave.open(str(ROOT/'foley.wav'),'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes(b''.join(pcm))
# A RIFF INFO tag survives filesystem copies; it does not change sample offsets.
info=b'Original synthesis for Buyi Tianxia; see audio/source/foley.py\0'
info+=b'\0'*(len(info)%2)
payload=b'INFOICMT'+struct.pack('<I',len(info))+info
wav=ROOT/'foley.wav'
body=wav.read_bytes()[8:]+b'LIST'+struct.pack('<I',len(payload))+payload
wav.write_bytes(b'RIFF'+struct.pack('<I',len(body))+body)
(ROOT/'foley.json').write_text(json.dumps({'sample_rate':SR,'frames':end,'bank':idx},indent=1,ensure_ascii=False)+'\n',encoding='utf8')
print(f'{len(idx)} distinct cue ids / {len(pcm)} clips / {end/SR:.3f}s / {end*2/1024**2:.2f} MiB')
