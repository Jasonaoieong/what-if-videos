# Original background track (not a copy of any song): dreamy bedroom-pop, 94 BPM, F# major.
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfilt
SR=44100;D=float(__import__('json').load(open('timeline.json'))['duration'])+1;n=int(D*SR);R=np.random.default_rng(3)
F=lambda x,f,ty:sosfilt(butter(2,f,ty,fs=SR,output='sos'),x);T=lambda s:np.arange(int(s*SR))/SR
bpm=94;b=60/bpm;out=np.zeros(n)
def put(x,t,g=1.):i=int(t*SR);x=x[:max(0,n-i)];out[i:i+len(x)]+=x*g
def pluck(f,dur=1.2):  # Karplus-Strong clean guitar
    N=int(SR/f);buf=R.uniform(-1,1,N);y=np.zeros(int(dur*SR))
    for i in range(len(y)):y[i]=buf[i%N];buf[i%N]=.5*(buf[i%N]+buf[(i+1)%N])*.996
    return F(y,4500,'low')
def note(m):return 440*2**((m-69)/12)
# my own progression in F#: F#maj7 - D#m7 - Bmaj7 - C#sus4/C# (I-vi-IV-V colour)
prog=[[54,61,65,68,70],[51,58,61,66,70],[47,54,58,63,66],[49,56,61,66,68]]
pat=[0,2,3,4,1,3,2,4]  # arpeggio order, 8th notes
cache={}
bar=4*b;bars=int(D/bar)+1
for k in range(bars):
    ch=prog[k%4];t0=k*bar
    for j,idx in enumerate(pat):
        m=ch[idx]+(12 if (k//4)%2 and j in(3,7) else 0)
        if m not in cache:cache[m]=pluck(note(m))
        put(cache[m],t0+j*b/2,.22)
    # bass
    bt=T(bar*.95);bf=note(ch[0]-12);put(np.sin(2*np.pi*bf*bt)*np.exp(-bt/1.2)*np.minimum(1,bt/.01),t0,.35)
    # lo-fi drums: kick 1&3, snare 2&4, soft hats
    for q in range(4):
        kk=T(.3);put(np.sin(2*np.pi*np.cumsum(np.linspace(110,48,len(kk)))/SR)*np.exp(-kk/.09),t0+q*b,.5 if q%2==0 else 0)
        if q%2:sn=F(R.standard_normal(int(.2*SR)),1500,'low')*np.exp(-T(.2)/.07);put(sn,t0+q*b,.22)
        for e in(0,.5):hh=F(R.standard_normal(int(.05*SR)),7000,'high')*np.exp(-T(.05)/.012);put(hh,t0+(q+e)*b,.07)
# chorus + tape wobble + warmth
d=(0.006+0.002*np.sin(2*np.pi*.8*np.arange(n)/SR))*SR;idx=np.clip(np.arange(n)-d,0,n-1).astype(int)
out=out+.6*out[idx];out=F(out,6000,'low');out=out/np.abs(out).max()*.8
wavfile.write('music.wav',SR,(out*32767).astype(np.int16));print('ok',round(D,1))
