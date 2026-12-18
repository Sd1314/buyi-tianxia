#!/usr/bin/env python3
"""Original single-player score for 布衣天下. Offline Python 3 + NumPy + SciPy + FFmpeg.
A period denotes sustain, '-' silence, 0..9 a pentatonic step, ABCD descending steps.
The same eight-pulse hunting call returns transformed, not just transposed, at home.
No third-party samples, performances, fonts or MIDI files.
"""
from __future__ import annotations
import os, sys, json, math, subprocess, shutil
from functools import lru_cache
from pathlib import Path
import numpy as np
from scipy import signal
BASE=Path(__file__).resolve().parent.parent
RATE=44100
tau=2*np.pi
SCALES={'yu':[0,3,5,7,10], 'gong':[0,2,4,7,9], 'zhi':[0,2,5,7,9],'shang':[0,2,5,7,10]}
# id: title, bpm, tonic (midi), mode, lead timbre, orchestration, bass steps, melody
SONGS={
 'title':('布衣天下·谁家灯火',88,62,'gong','dizi','silk','0B2A0B3A',
  '0.234.3. 2...0.A. 1.20A.B. A....-0A 0.235.43 2...012. 3.1.A.1. 0....---'),
 'village':('野火·阿野莫回头',110,62,'yu','huqin','march','003A22A0',
  '0.234.3. 20.1A.-B 0.02304. 31.0A.-B 2.34.54. 31010.A. 01.2.31. 0.-AB.-A'),
 'forest':('竹影落肩',124,64,'zhi','pipa','step','02A031A0',
  '-0123.1. A.01A.0. 123.5.6. 4.3.A.10 2.0213.5 3.2.-012 3.2.1021 0.AB0...'),
 'fort':('黑风叩门',126,59,'yu','suona','war','0A0012A0',
  '0.-0320. A.-A01.A 0.0.3.21 0.3.4.5. 2.-2654. 3.243.-A 013.230A 0.-00.-A'),
 'town':('安平短歌',97,65,'gong','pipa','step','03A02A30',
  '2.31-012 3...2.0. -A010.2. 1.0.A.B. 0.12-435 4...312. 30.12.0. 1.0...-1'),
 'docks':('芦叶和橹声',102,60,'zhi','dizi','tide','021A0B3A',
  '--302.10 A...0.12 3..2.1.A B...-A01 2..4.3.2 345.2..1 A..1.0.A 0.....--'),
 'river':('黄河歇马',82,60,'shang','huqin','tide','0B3A12A0',
  '3...4.21 A...-012 3.4.5.6. 4..3..2. 1..0.A.B 0.3...21 A...10.A 0...---A'),
 'shrine':('一坛符水',113,61,'yu','bell','ritual','003212A0',
  '0..3A..0 -2.A.30. 01.43..0 A...B.A. 3..65..4 -3.4.21. A.01A.BA 0..0..-B'),
 'snow':('暮雪朔州',76,61,'shang','dizi','snow','0A30B2A0',
  '5...31.0 3.....-- 2...A.0. 1...-01. 3.50A.B. A.....-0 12.3.1.A 0...---3'),
 'field':('麦浪过阵',121,62,'zhi','suona','march','0B00A230',
  '3.345.30 2...10.A 0.23-432 3.0.1.2. 3.456.53 2.10.1.2 345.3.10 0...-123'),
 'capital':('梁都万户',118,60,'yu','huqin','war','023021A0',
  '0..3.210 A..0..AB 0..3.245 3..2.01. 23.56.54 3..2.0.A B.A.2.1. 0...0.3.'),
 'camp':('添一双筷子',78,62,'gong','zheng','silk','0B2A3B10',
  '0..2.30. 1...--A. 0.12.43. 2....0A. 2.1.0.A. B...A.0. 1.02.1.A 0....---'),
 'home':('一盏灯未灭',75,65,'gong','dizi','silk','0B10A230',
  '3..2.1.0 A..0.... 1.23..4. 3..2...0 A..012.3 2..1...A 0.2.0.A. 0....---'),
 'boss':('执戟横江',142,57,'yu','suona','war','003A0230',
  '0.0.33.0 1.A.0.-3 22.34321 0.0.AB.A 5.5.67.5 3.2.1.0. 23.4321A 0.00A.-B'),
 'duel':('白马踏营',154,62,'shang','pipa','gallop','0A203A10',
  '0.030.2. -A0121.A 3.34.56. -4343.21 0.132.01 3.043.2. 56.4.321 0.-00.A.'),
 'final':('万军之外·天将明',148,59,'yu','huqin','gallop','0A03BA10',
  '5.530.3. 210.A.0. 3.345653 2.0.1.A. 5.65.307 6.50A.B. 0.234.3. 210.0.-B'),
 'ren':('天下大同·粥棚还在',85,67,'gong','dizi','silk','0B12A3A0',
  '0.234.3. 2..1.0.- 2.35.6.4 3....-01 2..0.2.3 4..3.2.0 1..A.01. 0.....--'),
 'ba':('霸业一统·独上城楼',84,57,'shang','huqin','ritual','0B3A02A0',
  '3...03.2 1...0.A. B.A.0... 3...--45 3.212.0. A...B.C. B..A.0.A 0....---'),
 'retire':('布衣归故里·柴刀上墙',70,62,'gong','zheng','silk','0B2A0B3A',
  '0.234.3. 2...0.A. 1.20A.B. A...--12 3..2.0.A B...A.0. 1..A.01. 0....---'),
 'fall':('众叛亲离·空席',66,60,'yu','bell','snow','0A0BB0A0',
  '0...2.3. 4...3... 2.0...A. B....--- -A..B..C D...C... B....A.. 0....---'),
 'final2':('困兽·旧日猎歌',164,59,'yu','suona','war','0A30AA10',
  '0.035.65 35.102.A 0.035.67 8.567.5. 47.65035 64.3201A 0.234.3. 20AB0.-A'),
 'campnight':('炊烟尽处·巡更人',69,62,'gong','bell','snow','0A2B10A0',
  '0....-A. B..0..1. 2...1.0. A...--B. 0.2.31.0 A...B... A..1.0.A 0....---'),
 'jun':('临河戏楼·一曲未散',108,67,'zhi','huqin','step','021A3A10',
  '-23.430. 1.0A0..A 31.232.1 0.1.2.3. 4.356.54 32.312.0 -AB.010A 0....-01'),
 # Append rather than insert: the order of the original scores seeds their
 # articulation. All three routes transform the village's 0 2 3 4 3 call.
 'p2ridge':('竹哨过岗',138,62,'yu','dizi','bamboo','003A2A30',
  '-0234.3- 201.-0A. 03-0356. 5.30A.-0 23.45.3- 654.3.2. 31-0AB.A 0..-30A-'),
 'p2ford':('渡头又涨三尺',112,60,'shang','huqin','ferry','0B210A30',
  '0..2.34. 3..1.-A. B.01.2.3 1...-A0. 2..3.56. 5.4.321. 0.A..B.A 0....-AB'),
 'p2store':('地窖听更',105,57,'yu','pipa','cellar','000A0B2A',
  '0.--203. -A.0--B. 0.-23.43 0...-A.B 0.-30.A- B.A.-10. 23.1.A.B 0...--A.'),
}
# A complete second period, individually written. The same tonic and pulse
# let each region change instrumentation without a seam on repeat.
REFRAIN={
 'title':('30A212A0','huqin','3...5.64 3..2.0.A B.01A.0. 1...--23 4.3.2.1. 0.A.B.0. A.01.20A 0....---'),
 'village':('3A120B30','pipa','3.21.034 5..6.543 21.010.A B.01A.B. -0.234.5 3.2010A. 23.1.0A. B.A.0.-B'),
 'forest':('3A130B20','dizi','5.321.23 4..3.10A 0.31.023 1...-AB. 0.1.345. 6.543.21 012.310A 0...--A0'),
 'fort':('0BA230A0','pipa','5.5.35.6 543.2.01 0.-0AB0. 3.21.A.B 0.01354. 33.210.A 23.4010A 0..B0.-3'),
 'town':('2B0A1030','dizi','3.243.2. 01.A.012 3.21.0.A B...-0.1 2.31-012 5..43.2. 01.AB.A. 0...-01.'),
 'docks':('3021B3A0','pipa','53.21.A. 3.02.31. 4..5.43. 2...-A0. 012.30.1 0..23.21 0.A.10.A 0....-0.'),
 'river':('1A3A2B00','dizi','A.0.A.B. 0......2 3.5.6.4. 3...2.10 1...0.A. B..0.1.2 3...210A 0.....-1'),
 'shrine':('3A1023A0','huqin','5...4.35 3.1.0.-B A.2.1.0. A...-0A. B..1.02. 3.545.3. 20.AB.A. 0...--AB'),
 'snow':('3B10A2A0','huqin','3...21.A 0.....-A B..1..0. A....--- 0.2.4.3. 5..6..4. 3...10.A 0.....--'),
 'field':('2B3A1A00','pipa','654.3456 5.321.0. 0.1.23.4 3.2.1.A. B.012.3. 4.561.20 3..10.A. 0...-012'),
 'capital':('300A2B10','suona','3...5.65 3.2.1.A. B..01.20 3...-012 3.45.675 43.2010. A.130.1A 0...--30'),
 'camp':('2B320A10','dizi','2.3..5.4 3...2.10 1.0.A... B...A.0. 2..10.A. B...0.2. 1..A.01. 0....---'),
 'home':('12B0A230','zheng','A..1.3.2 0....-0A B.01A.0. 1...--23 4.32.10. A.....B. A..0.1.A 0....---'),
 'boss':('320A33A0','pipa','0.0320A. 323.5.6. 7.650.35 43.210A. B.00A.0. -0345.30 A.130.2A 0.AB0.01'),
 'duel':('330A12B0','suona','3..21.0. 10.AB.03 4.3.567. 5.43.201 3...0.31 4.5.43.2 01.AB.A. 00.A0.-0'),
 'final':('3B0A2300','bell','5...3..1 0...A.B. A.012.34 5...7.6. 5.435.32 01.AB.01 2.1.0.A. 0.-A0.01'),
 'ren':('21A03B10','pipa','532.1.0. 1..0.A.B 0..2.31. 0...-01. 3..5.6.4 3..2.1.0 A...01.A 0.....--'),
 'ba':('0321B2A0','bell','A...0.12 3...2.01 A...B.A. 0....--- 3.4.5321 0...A.B. C.A.B.0. A.....--'),
 'retire':('21A03B10','dizi','0.234.3. 2...0.A. B.0.A.01 2...--23 4.302.1. 0...A.B. A.1.0.A. 0.....--'),
 'fall':('0BA102A0','zheng','0...A... B.....CD A..B..C. D....... B.01A.0. B...A... 0...AB.C D.....--'),
 'final2':('0B330A10','pipa','0.012345 653.210. 3.0.3.5. 7.655.3. 0.235.30 01.AB.01 21.A0.AB 0.A.003.'),
 'campnight':('2BA03A10','zheng','3...10.A 0...-0.A B...1.0. A...-01. 2..10.3. 2...0.A. B.A..10. 0....---'),
 'jun':('2BA30210','pipa','234.2.10 1.A.0.12 3..21.A0 1...-012 35.3.421 0.A.10.B 0.12.1.A 0...-0.1'),
 'p2ridge':('3A02B230','pipa','5.35.6-5 31-230A. 012.3012 3..-0.23 4.3.230. 5.653.2- 310.A.BA 0..-A.-B'),
 'p2ford':('3A1B0320','zheng','3.453.2. 1.0..A.B 0..1.203 1.-A.0.2 3.54.32. 1..A.B.0 A.0.123. 0...-0A.'),
 'p2store':('B0A210A0','bell','B...-0.A 0.-01.B. A...-0A. B.--B.0. 2.34.3.- A.012.0. B...-A.B 0...----'),
}
def step(c):
    return int(c) if c.isdigit() else -(ord(c)-64)
def sequence(s):
    bars=s.split()
    assert len(bars)==8 and all(len(b)==8 for b in bars), (s,[len(b) for b in bars])
    a=''.join(bars)
    for i,e in enumerate(a):
        if e in '.-':continue
        j=i+1
        while j<len(a) and a[j]=='.': j+=1
        yield i,j-i,step(e)
def midi(tonic,mode,d):
    octv,r=divmod(d,5);return tonic+12*octv+SCALES[mode][r]
def hz(note):return 440*2**((note-69)/12)
def rms(a):return float(np.sqrt(np.mean(np.square(a))))
def time(s):return np.arange(max(1,int(round(s*RATE))),dtype=np.float64)/RATE
def floor_noise(t,seed,lo=700,hi=7300):
    x=np.random.default_rng(seed).normal(size=len(t))
    q=signal.sosfilt(signal.butter(2,[lo,hi],'bandpass',fs=RATE,output='sos'),x)
    return q/(rms(q)+1e-8)
def attack(t,n):return 1-np.exp(-t/(n or .0001))
def band(t,f,amps,phase=0.0,detune=0.0):
    y=0.
    for k,a in enumerate(amps,1):
        if f*k>=18000: break
        if a==0:continue
        y+=a*np.sin(t*tau*f*k*(1+detune*(k-1)**2)+phase*k)
    return y
def smooth_tail(y,b=.022):
    count=min(len(y),round(b*RATE));y[-count:]*=np.linspace(1,0,count)**2
    return y
@lru_cache(384)
def voice(typ,note,duration,seed=0):
    """Articulated plucks, breath, bow pressure, discrete pulse, skin and bronze."""
    f=hz(note); d=float(duration)
    t=time(d+(.32 if typ not in ['gong','bell','zheng'] else .91))
    fade=np.exp(-np.maximum(t-d,0)/.060)
    if typ in ('pipa','zheng'):
        decay=.19 if typ=='pipa' else .39
        soft=(1. if typ=='zheng' else .7)
        fall=1.-0.004*np.exp(-t*30)
        p=t*fall
        tone=band(p,f,[1,.42,.15,.086,.05],detune=.00015)*np.exp(-t/decay)
        ping=band(t,2.004*f,[.25,.09,.05],detune=.0008)*np.exp(-t/.052)
        y=(tone+ping+floor_noise(t,seed,1600,8300)*np.exp(-t/.013)*.070)*attack(t,.0015)
        y*=np.exp(-np.maximum(t-d-.1,0)/soft)
    elif typ in ('dizi','huqin','suona'):
        vibrato={'dizi':5.7,'huqin':5.25,'suona':6.15}[typ]
        depth={'dizi':.0041,'huqin':.0072,'suona':.0032}[typ]
        air={'dizi':.024,'huqin':.015,'suona':.008}[typ]
        port={'dizi':-.028,'huqin':-.058,'suona':-.022}[typ]
        # Time-varying pitch integrated before summing harmonics.
        p=t+port*.031*attack(t,.031)+depth*np.sin(tau*vibrato*t)*attack(t,.16)/(tau*vibrato)
        harmonics={'dizi':[1,.24,.10,.07,.024], 'huqin':[.92,.44,.23,.17,.17,.08,.053,.023], 'suona':[.66,.76,.52,.38,.19,.12,.07,.05]}[typ]
        y=band(p,f,harmonics)+floor_noise(t,seed,1320,6700)*air
        y*=fade*attack(t,.027 if typ=='huqin' else .012)*(.98+.035*np.sin(t*tau*vibrato))*(.75+.25*np.exp(-t/.2))
        if typ=='suona': y*=.80
    elif typ=='pulse':
        y=band(t,f,[1,0,-.125,0,.053,0,-.027,0,.012])
        y=np.round(y*24)/24*fade*attack(t,.006)*np.exp(-t/.26)
    elif typ=='bass':
        y=band(t,f,[1,.28,.125,.056])*attack(t,.006)*fade*np.exp(-t/.61)
    elif typ in ['bell','gong']:
        y=np.zeros_like(t)
        for r,a in ([ (1,.9),(1.995,.28),(2.74,.22),(3.99,.14),(5.16,.057)] if typ=='bell' else [(1,.62),(1.42,.40),(1.93,.28),(2.17,.20),(2.87,.18),(3.49,.085),(4.03,.07),(6.29,.04)]):
            y+=a*np.sin(tau*f*r*(t+.0008*np.sin(t*17)))*np.exp(-t*(1.6+.56*r))
        y*=attack(t,.003)
    elif typ=='low' or typ=='high':
        k=1 if typ=='low' else 1.54
        p=t+.024*1.22*attack(t,.024)
        y=(np.sin(tau*74*k*p)+.39*np.sin(tau*116*k*t)+.16*np.sin(tau*147*k*t))*np.exp(-t/.128)
        y+=floor_noise(t,seed,380,4900)*.135*np.exp(-t/.024)
        y*=attack(t,.001)
    elif typ=='clack':
        y=(np.sin(tau*880*t)*.62+np.sin(tau*1660*t)*.37+floor_noise(t,seed,740,4200)*.23)*np.exp(-t/.022)*attack(t,.0007)
    elif typ=='shake':
        y=floor_noise(t,seed,4500,12000)*np.exp(-t/.038)*attack(t,.005)*.70
    else:raise Exception(typ)
    y=smooth_tail(y.copy())
    return y.astype(np.float32)
PATTERNS={
'silk': ('0..3.2..','l....c..','........'),
'tide': ('0.24.21.','l..c..h.','...s...s'),
'step': ('0.3.24.3','l..h.lc.','.s...s.s'),
'march':('0.23.4.2','l.h.l.hh','.s.s.s.s'),
'war':  ('00.34.32','lhl.h.lh','.s.ss.ss'),
'ritual':('0..34..3','l..c.hh.','...s.s..'),
'snow': ('0...3...','l.......','.......s'),
'bamboo':('0.30.243','l..c.lhc','.s.s..s.'),
'ferry':('0..3.24.','l..h..c.','..s..s.s'),
'cellar':('0..2...3','l....c..','........'),
'gallop':('003.2343','lhlhl.hl','.ss.s.ss')}
def track(key,seed):
    title,bpm,tonic,mode,lead,style,roots,melody=SONGS[key]
    eighth=30/bpm
    b_roots,b_lead,reply=REFRAIN[key]
    roots+=b_roots
    N=round(eighth*128*RATE)
    # Circular mixing and circular early reflections carry the tail into the downbeat.
    out=np.zeros((N,2),dtype='float32')
    seq=list(sequence(melody))+[(64+i,d,n) for i,d,n in sequence(reply)]; rng=np.random.default_rng(seed+153)
    def place(ip,ins,degree,dur,gain,pan=0.0,oct=0):
        y=voice(ins,midi(tonic,mode,degree)+oct,round(eighth*dur,4),seed%7)
        point=round(ip*eighth*RATE)%N
        amp=np.array([np.sqrt(.5-.5*pan),np.sqrt(.5+.5*pan)],dtype='float32')*gain
        l=min(N-point,len(y))
        out[point:point+l] += y[:l,None]*amp
        if l < len(y):out[:len(y)-l]+=y[l:,None]*amp
    arp,drum,shaker=PATTERNS[style]
    energetic=style in ['war','gallop','march','bamboo']
    soft=style in ['snow','silk','tide','ferry','cellar']
    for b,c in enumerate(roots):
        r=step(c); j=b*8
        # Root, fifth and suspended color; sparse open intervals behind the lead.
        place(j,'bass',r,4.8,.47,0,-24 if tonic+r>=60 else -12)
        if style not in ['snow','silk','cellar']:
            place(j+4.1,'bass',r+3,2.9,.29,0,-24)
        if style not in ('gallop','war','step','bamboo','cellar'):
            place(j,'huqin',r,6.8,.088,-.45,-12)
            place(j+.35,'dizi',r+3,6.1,.065,.56,-12)
        for k,octnote in enumerate(arp):
            if octnote=='.':continue
            n=r+int(octnote)
            place(j+k+(.03 if (k%2 and not energetic) else 0),'zheng' if soft else 'pipa',n,1.6 if soft else 1.1,.21 if energetic else .259,-.32,-12)
            if (k%2 or not k) and style not in ('silk','snow'):
                place(j+k+.065,'pulse',n+3,1.0,.105,.33,-12)
        for k,v in enumerate(drum):
            if v=='.':continue
            ins={'l':'low','h':'high','c':'clack'}[v]
            if style=='snow' and b%2: continue
            place(j+k,ins,0,.39, [.115,.095][k%2] if soft else [.43,.26][k%2],(-.2 if k%4==0 else .13))
        for k,c in enumerate(shaker):
            if c=='s':place(j+k+.03,'shake',0,.23,.044 if soft else .075,.4)
        if style=='bamboo':
            # Two alternating bamboo taps answer the ridge call. The first
            # reply anticipates the next downbeat and returns on the right.
            if b%2:
                place(j+5.5,'clack',0,.21,.132,-.56)
                place(j+6.25,'clack',0,.19,.104,.51)
            if b>=8 and b%4!=3:
                place(j+1,'dizi',r+5,2.7,.167,-.37)
        elif style=='ferry':
            # A three-three-two rowing ostinato under the held bow notes.
            for t,n in [(0,r),(3,r+2),(6,r+3)]:
                place(j+t,'low',0,.31,.152 if t==0 else .103,.03)
                place(j+t+.23,'zheng',n,1.9,.186,.40)
            if b%2 and b<=7:
                place(j+5,'dizi',r+2,2.36,.154,-.35)
        elif style=='cellar':
            # Low plucks and the last two knocks of each four-bar phrase.
            place(j+.14,'zheng',r,3.1,.32,.21,-12)
            if b%4==3:
                place(j+6.5,'clack',0,.16,.18,-.40)
                place(j+7.2,'clack',0,.19,.11,.45)
            if b%2==0:place(j,'gong',r,2.6,.13,-.18,-12)
        if b in [0,4,8,12] and not soft:
            place(j,'gong',r,1.2,.18 if energetic else .11,.05,-12)
        if b in [7,15] and not soft:  # lead-in cadence
            for i in range(3):
                place(j+6.5+.5*i,'high',0,.34,.14+.05*i,-.22)
    for i,(p,d,n) in enumerate(seq):
        # Short shifts and expressive plucks rather than fixed arpeggios.
        if p>=64:lead=b_lead
        gain=(.54 if energetic else .57)*float(rng.uniform(.92,1.06))
        if lead in ('pipa','zheng','bell'):gain*=1.15
        if p%8==0:gain*=1.052
        if d>=3 and p not in [0,63] and (i+seed)%3==0:
            place(p-.18,'pipa',n-1,.18,gain*.38,-.08)
        place(p+.028*(p%2),lead,n,d*(.88 if d>=2 else .72),gain,.085)
        if d>=3 or p in [0,32]:
            place(p+min(1.0,d*.45),'zheng' if lead!='zheng' else 'bell',n,1.7,.16,-.4,12 if n<=2 else 0)
        if (p%64)>=32 and i%3==0:
            place(p+.04,'huqin' if lead!='huqin' else 'dizi',n-3,min(1.75,d),.115,.36)
    if style in ('tide','snow','silk','ferry'):
        for k in range(2):
            bandwind=signal.sosfilt(signal.butter(2,[205,1180],'bandpass',fs=RATE,output='sos'),rng.normal(size=N))
            # slow pressure fluctuations with matching cycle endpoints
            out[:,k]+=bandwind*.023*(.45+.42*np.sin(tau*np.arange(N)/N*3+.47*k))
    dry=out.copy()
    reflections=[(0.052,.083),(.103,.066),(.176,.052),(.251,.041),(.373,.037),(.542,.024)]
    if style=='cellar':
        reflections=[(.037,.142),(.081,.125),(.121,.105),(.194,.075),(.257,.066),(.415,.047)]
    for dt,a in reflections:
        out+=np.roll(dry[:,::-1],int(dt*RATE),axis=0)*a
    out-=out.mean(axis=0)
    out=np.tanh(out*.125/max(.005,rms(out)))
    out*=min(.83/np.max(abs(out)),1.0)
    path=BASE/'score'/f'{key}.ogg'
    cmd=['ffmpeg','-v','error','-y','-f','f32le','-ar',str(RATE),'-ac','2','-i','pipe:0','-c:a','libvorbis','-q:a','1.55','-metadata','title='+title,'-metadata','artist=布衣天下 / 木火小集',str(path)]
    subprocess.run(cmd,input=out.astype('<f4').tobytes(),check=True)
    print(key,title,f'{N/RATE:.3f}s {path.stat().st_size//1024}KiB',flush=True)
    return {'name':title,'bpm':bpm,'scale':mode,'tonic':tonic,'lead':SONGS[key][4],'reply':b_lead,'bars':16,'samples':N,'source':'score/'+key+'.ogg'}
if __name__=='__main__':
    for record in SONGS.values():list(sequence(record[7]))
    for k in SONGS:list(sequence(REFRAIN[k][2]))
    if len(sys.argv)>1:
        for k in sys.argv[1:]:track(k,list(SONGS).index(k))
    else:
        catalog={k:track(k,i) for i,k in enumerate(SONGS)}
        (BASE/'score.json').write_text(json.dumps(catalog,ensure_ascii=False,indent=1)+'\n',encoding='utf8')
