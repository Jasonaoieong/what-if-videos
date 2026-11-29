# Match the cloned lines to the reference narrator: same median pitch (one global shift for all lines),
# same long-term spectrum (tone/EQ), consistent loudness.
import numpy as np,librosa,soundfile as sf,pyworld as pw,json,glob,os,subprocess,sys
REF=sys.argv[1];SR=44100
ids=[L['id'] for L in json.load(open('lines.json')) if 'say' in L]
def f0med(y,sr):
    f0,v,_=librosa.pyin(y,fmin=70,fmax=450,sr=sr,frame_length=2048);f=f0[v&~np.isnan(f0)];return np.median(f)
def ltas(y,sr):
    S=np.abs(librosa.stft(y,n_fft=2048,hop_length=512))**2;r=np.sqrt(np.mean(S,axis=0));m=r>np.percentile(r,40)
    return np.sqrt(np.mean(S[:,m],axis=1))
ref,_=librosa.load(REF,sr=SR);rf=f0med(ref,SR);rl=ltas(ref,SR)
Y={i:librosa.load(f'vo_raw/{i}.wav',sr=SR)[0] for i in ids}
allc=np.concatenate(list(Y.values()));cf=f0med(allc,SR);ratio=rf/cf
cl=ltas(allc,SR);g=20*np.log10((rl+1e-9)/(cl+1e-9));fr=librosa.fft_frequencies(sr=SR,n_fft=2048)
g=np.convolve(g,np.ones(9)/9,'same');g-=np.median(g[(fr>300)&(fr<3000)]);g=np.clip(g,-8,8);g[fr<70]=-12;g[fr>9000]=np.minimum(g[fr>9000],0)
print('ref f0',round(rf,1),'clone f0',round(cf,1),'shift x',round(ratio,3))
os.makedirs('vo',exist_ok=True)
for i,y in Y.items():
    x=y.astype(np.float64);f0,t=pw.harvest(x,SR,f0_floor=60,f0_ceil=500,frame_period=5);sp=pw.cheaptrick(x,f0,t,SR);ap=pw.d4c(x,f0,t,SR)
    z=pw.synthesize(f0*ratio,sp,ap,SR,frame_period=5)
    Z=librosa.stft(z,n_fft=2048,hop_length=512);Z*=10**(g[:,None]/20);z=librosa.istft(Z,hop_length=512,length=len(z))
    sf.write('t.wav',z/np.abs(z).max()*.9,SR)
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i','t.wav','-af','loudnorm=I=-15:TP=-1.5','-ar','44100','-ac','1',f'vo/{i}.wav'],check=True)
os.remove('t.wav')
out=np.concatenate([librosa.load(f'vo/{i}.wav',sr=SR)[0] for i in ids]);print('result f0',round(f0med(out,SR),1))
