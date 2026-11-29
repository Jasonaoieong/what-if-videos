import json,numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfilt
SR=44100;R=np.random.default_rng(9);TL=json.load(open('timeline.json'));D=TL['duration'];n=int(D*SR)
SC={};[SC.setdefault(s['shot'],[]).append(s) for s in TL['scenes']]
F=lambda x,f,ty:sosfilt(butter(4,f,ty,fs=SR,output='sos'),x);T=lambda s:np.arange(int(s*SR))/SR;nz=lambda s:R.standard_normal(int(s*SR))
norm=lambda x,p=1:x/(np.abs(x).max()+1e-9)*p
def put(b,x,t,g=1.):i=int(t*SR);x=x[:max(0,n-i)];b[i:i+len(x)]+=x*g
bed=np.zeros(n);fx=np.zeros(n);mus=np.zeros(n)
# original lo-fi bed: soft electric-piano chords + light kick/hat, 88 bpm
bpm=88;beat=60/bpm;chords=[[261.6,329.6,392.0,493.9],[220.0,261.6,329.6,392.0],[174.6,220.0,261.6,329.6],[196.0,246.9,293.7,349.2]]
for bar in range(int(D/(beat*4))+1):
    c=chords[bar%4];t0=bar*beat*4;d=T(beat*4)
    pad=sum(np.sin(2*np.pi*f*d)*.5+np.sin(2*np.pi*f*2*d)*.12 for f in c)*np.exp(-d/2.2)*np.minimum(1,d/.02)
    put(mus,pad*.05,t0)
    for b in range(4):
        k=T(.3);put(mus,np.sin(2*np.pi*np.cumsum(np.linspace(110,45,len(k)))/SR)*np.exp(-k/.1)*(.35 if b%2==0 else .0),t0+b*beat)
        h=F(nz(.06),6000,'high')*np.exp(-T(.06)/.015);put(mus,h*.08,t0+b*beat+beat/2)
        if b%2==1:sn=F(nz(.2),1800,'low')*np.exp(-T(.2)/.06);put(mus,sn*.15,t0+b*beat)
mus=F(mus,4500,'low')
mus[:]=0  # old lo-fi bed replaced by music.wav (mixed in the final step)
# dance hall: swap to a muffled party beat
for s in SC.get('enter',[])+SC.get('stare',[]):
    a,b=int(s['t0']*SR),int(s['t1']*SR);d=np.arange(b-a)/SR;loop=np.zeros(b-a)
    for i in range(int(len(d)/SR/(60/120))):
        k=T(.25);j=int(i*.5*SR);kk=np.sin(2*np.pi*np.cumsum(np.linspace(120,45,len(k)))/SR)*np.exp(-k/.09);loop[j:j+len(kk)]+=kk[:len(loop)-j]
    mus[a:b]=F(loop,900,'low')*.45
stare=SC['stare'][0];a=int((stare['t0']+.05)*SR);b=int(stare['t1']*SR);mus[a:b]*=.08  # everyone stops
# court crickets removed (they sounded like beeping)
for j in range(0):
    d=T(.18);put(bed,np.sin(2*np.pi*4300*d)*(np.sin(2*np.pi*45*d)>0)*np.exp(-d/.06)*R.uniform(.03,.08),R.uniform(0,D))
# ball bounces synced with dribble(): ground hit when rate*t+ph is an integer
def thump():k=T(.18);return norm(np.sin(2*np.pi*np.cumsum(np.linspace(180,70,len(k)))/SR)*np.exp(-k/.05)+F(nz(.18),900,'low')*np.exp(-k/.02)*.6)
def bounces(s,rate,ph,g=.5,k0=0):
    t0=s['t0']+k0*(s['t1']-s['t0']);m=int(np.ceil(rate*t0+ph))
    while (m-ph)/rate<s['t1']:put(fx,thump(),(m-ph)/rate,g);m+=1
for nm,specs in [('huss',[(2.4,0,.55)]),('hussboth',[(2.4,0,.5),(2.4,.5,.35)]),('ending',[(2.4,0,.4),(2.4,.5,.3)]),('hussend',[(2.4,0,.5),(2.4,.5,.4)]),('reveal',[(2.2,0,.4)])]:
    for s in SC.get(nm,[]):
        for r,p,g in specs:bounces(s,r,p,g)
for s in SC.get('listen',[]):bounces(s,2.2,0,.35,.3)
def swish():k=T(.5);return norm(F(nz(.5),2500,'high')*np.exp(-k/.12))
for nm,kk in [('hussshoot',.85/1.15),('halfcourt',.85/1.25)]:
    s=SC[nm][0];put(fx,swish(),s['t0']+kk*(s['t1']-s['t0']),.5)
mix=bed+mus+fx
# the creator's huss clips (used with permission)
hc=np.zeros(n)
for h in TL['huss']:
    sr,x=wavfile.read(h['clip']);x=x.astype(np.float32)/32768;put(hc,x,h['t'],1.0)
e=int((D-.6)*SR);mix[e:]*=np.linspace(1,0,n-e)
wavfile.write('sfx.wav',SR,(np.clip(np.tanh(mix*1.3)*.5,-1,1)*32767).astype(np.int16))
vo=np.zeros(n)
for L in TL['lines']:
    sr,x=wavfile.read(f"vo/{L['id']}.wav");x=x.astype(np.float32)/32768;i=int(L['vo0']*SR);vo[i:i+len(x)]+=x[:n-i]
wavfile.write('vo.wav',SR,(np.clip(vo+hc,-1,1)*32767).astype(np.int16))
print('ok')
