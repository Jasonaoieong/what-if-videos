import json,subprocess,librosa,numpy as np
L=json.load(open('lines.json'))
def dur(p):return float(subprocess.run(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",p],capture_output=True,text=True).stdout)
t=0.0;scenes=[];lines=[];huss=[]
for x in L:
    if 'say' in x:
        d=dur(f"vo/{x['id']}.wav");vo0=t+.1;vo1=vo0+d
        toks=x['say'].lower().split();wts=[len(w)+(4 if w.endswith('...') else 2.5 if w[-1] in ',.!?' else 1.5) for w in toks];tot=sum(wts);acc=vo0;words=[]
        for w,wt in zip(toks,wts):words.append({'w':w,'t0':round(acc,3)});acc+=d*wt/tot
        lines.append({'id':x['id'],'vo0':round(vo0,3),'vo1':round(vo1,3),'words':words});t1=vo1+.28
        scenes.append({'shot':x['shot'],'t0':round(t,3),'t1':round(t1,3)})
    else:
        f=f"huss/{x['clip']}.wav";d=dur(f);y,sr=librosa.load(f,sr=22050)
        on=librosa.onset.onset_detect(y=y,sr=sr,units='time',backtrack=True,delta=.12,wait=6)
        t1=t+d+.2;huss.append({'t':round(t+.05,3),'clip':f})
        scenes.append({'shot':x['shot'],'t0':round(t,3),'t1':round(t1,3),'beats':[round(o+.05,3) for o in on]})
    t=t1
json.dump({'duration':round(t,3),'scenes':scenes,'lines':lines,'huss':huss},open('timeline.json','w'),indent=1)
print('duration',round(t,2));[print(s['shot'],s.get('beats')) for s in scenes if 'beats' in s]
