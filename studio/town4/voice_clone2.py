# Narration cloned (with the creator's permission, per the user) from a cleaned 11 s sample of the reference video.
import json,subprocess,torchaudio,sys,os
from chatterbox.tts import ChatterboxTTS
P=sys.argv[1];m=ChatterboxTTS.from_pretrained(device='cpu')
for L in json.load(open('lines.json')):
    if 'say' not in L or os.path.exists(f"vo_raw/{L['id']}.wav"):continue
    w=m.generate(L['say'],audio_prompt_path=P,exaggeration=0.5,cfg_weight=0.4)
    torchaudio.save('t.wav',w,m.sr)
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i','t.wav','-af','silenceremove=start_periods=1:start_threshold=-42dB,areverse,silenceremove=start_periods=1:start_threshold=-42dB,areverse,loudnorm=I=-15:TP=-1.5','-ar','44100','-ac','1',f"vo_raw/{L['id']}.wav"],check=True)
    print(L['id'],flush=True)
print('done')
