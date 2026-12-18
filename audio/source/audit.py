#!/usr/bin/env python3
"""Verify decoded OGGs, PCM frame ranges, uniqueness and level. No file writes."""
from pathlib import Path
import subprocess, hashlib, json, wave
import numpy as np
BASE = Path(__file__).resolve().parent.parent
L=[]
clips=[]
dur=0
seen=set()
pyhash=hashlib.sha256
def db(x):
    return 20*np.log10(max(1e-12,x))
def level(x):
    return float(db(np.sqrt(np.mean(x**2))))
def check(x,key):
    h=pyhash(x.tobytes()).digest()
    assert h not in seen,key
    seen.add(h)
    assert np.isfinite(x).all() and np.max(abs(x))<.95 and -35 < level(x) < -9,key
idx=json.loads((BASE/'score.json').read_text())
assert len(idx)==26
for k, data in idx.items():
    path=BASE/data['source']
    s=subprocess.check_output(['ffmpeg','-v','error','-i',str(path),'-f','f32le','pipe:1'])
    x=np.frombuffer(s,dtype='<f4').reshape((-1,2))
    check(x,k)
    assert x.shape[0]==data['samples'],(k,x.shape,data['samples'])
    assert abs(x.shape[0]-data['bars']*4*60*44100/data['bpm'])<=1
    dur+=len(x)
    jump=float(np.max(abs(x[0]-x[-1])))
    q99=float(np.quantile(abs(np.diff(x,axis=0)),.999))
    L.append((level(x),float(abs(x).max()),jump,q99))
    print(f'{k:10} {len(x)/44100:6.3f}s rms={L[-1][0]:6.2f} dBFS pk={L[-1][1]:.3f} wrap={jump:.4f} near-max step={q99:.4f}')
    assert jump<=q99,(k,jump,q99)
f=json.loads((BASE/'foley.json').read_text())
with wave.open(str(BASE/'foley.wav'),'rb') as w:
    assert w.getsampwidth()==2 and w.getframerate()==f['sample_rate']==24000
    assert w.getnchannels()==1 and w.getnframes()==f['frames']
    samples=np.frombuffer(w.readframes(w.getnframes()),dtype='<i2').astype(np.float32)/32768.
assert len(f['bank'])==139
cursor=0
# New fourth combo variants were appended without changing old offsets.
# Validate adjacency in PCM order, not in the per-cue lookup order.
windows = [(a,b,k) for k,takes in f['bank'].items() for a,b in takes]
for start,stop,k in sorted(windows):
    assert start==cursor and start<stop<=f['frames'],k
    x=samples[start:stop]
    check(x,k)
    assert abs(x[0])+abs(x[-1])<.0001
    clips.append((level(x),float(np.max(abs(x)))))
    cursor=stop
assert len(clips)==201 and cursor==f['frames']
# Each player contact should peak within one simulation tick and leave
# a definite gap between accent and tail, not just a louder sustained drum.
for key, total in [('impact',16),('impact_hard',12)]:
    assert len(f['bank'][key])==total
    attack=[]
    for start,stop in f['bank'][key][4:]:
        x=samples[start:stop]
        edge=np.argmax(abs(x))/24
        assert edge < 8.33334 and level(x[:192]) > level(x[600:1440])+3.,(key,edge)
        attack.append(edge)
    print(f'{key}: {len(attack)} player contacts; latest PCM peak {max(attack):.2f} ms')
print(f'{len(idx)} scores: {dur/44100:.3f}s; RMS {min(i[0] for i in L):.2f}..{max(i[0] for i in L):.2f} dBFS; max pk {max(i[1] for i in L):.4f}, max seam {max(i[2] for i in L):.4f}.')
print(f'{len(clips)} foley clips in {len(f["bank"])} events: {cursor/24000:.3f}s; RMS {min(i[0] for i in clips):.2f}..{max(i[0] for i in clips):.2f} dBFS; pk {max(i[1] for i in clips):.4f}.')
print(f'PASS: {len(seen)} unique decoded signals.')
