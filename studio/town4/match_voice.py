# Match cloned lines to the reference narrator: one global pitch shift (x1.085 -> ~159-160 Hz, the
# narrator's median), spectral envelope kept (WORLD), equal loudness without clipping.
import numpy as np,librosa,soundfile as sf,pyworld as pw,json,os
SR=44100;ids=[L['id'] for L in json.load(open('lines.json')) if 'say' in L];os.makedirs('vo',exist_ok=True)
outs={}
for i in ids:
    y=librosa.load(f'vo_raw/{i}.wav',sr=SR)[0].astype(np.float64)
    f0,t=pw.harvest(y,SR,f0_floor=60,f0_ceil=500,frame_period=5);sp=pw.cheaptrick(y,f0,t,SR);ap=pw.d4c(y,f0,t,SR)
    z=pw.synthesize(f0*1.085,sp,ap,SR,frame_period=5);outs[i]=z/np.sqrt(np.mean(z[np.abs(z)>np.abs(z).max()*.05]**2))
pk=max(np.abs(z).max() for z in outs.values())
for i,z in outs.items():sf.write(f'vo/{i}.wav',z/pk*.95,SR,subtype='PCM_16')
print('ok')
