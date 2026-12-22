"""Build four takes per weapon from Signal Run's original short transients."""
from pathlib import Path
import wave
import numpy as np
from scipy.signal import butter, sosfilt
root = Path(__file__).parent
rng = np.random.default_rng(412)
rate = 24000

def save(path, y):
    with wave.open(str(path), 'wb') as f:
        f.setparams((1, 2, rate, 0, 'NONE', ''))
        f.writeframes((np.clip(y, -.98, .98)*32767).astype('<i2').tobytes())

def shot(name, length, source, body, decay, crack):
    t = np.arange(round(length*rate))/rate
    def env(t0, dur, attack=.0002):
        u = np.maximum(t-t0,0)
        return np.exp(-u/dur)*(1-np.exp(-u/attack))
    def noise(lo,hi):
        y = sosfilt(butter(2,[lo,hi],fs=rate,btype='band',output='sos'),rng.normal(size=len(t)))
        return y/np.std(y)
    with wave.open(str(root.parent/(source+'.wav')),'rb') as f:
        sample = np.frombuffer(f.readframes(f.getnframes()),'<i2')/32768.
    original = np.interp(t*rate*rng.uniform(.96,1.04),np.arange(len(sample)),sample,right=0)
    heavy = name=='cannon'
    y = original*.93*np.exp(-t/(.072 if heavy else .036))
    y += crack*noise(1200,9300)*env(0,.005)
    y += .49*noise(350,1540)*env(.001,decay*.5)
    y += .53*noise(body*.57,body*2.2)*env(.002,decay)
    y += .38*np.sin(2*np.pi*(body*t+.43*(1-np.exp(-160*t))))*env(.001,decay*.83)
    # Short bolt movement, then softer outdoor reflections with no fixed pitched ring.
    at = rng.uniform(.038,.064) if not heavy else .16
    y += (.125*noise(2200,7300)+.09*noise(510,1300))*env(at,.004)
    for delay, gain in [(.029,.16),(.067,.105),(.113,.045)]:
        k = int(rate*delay*rng.uniform(.84,1.16)*(1.65 if heavy else 1))
        y[k:] += gain*sosfilt(butter(2,2850,fs=rate,output='sos'),y[:-k])
    y += (.115*noise(110,680)+.039*noise(680,2280))*env(.012,length*.21,.014)
    if heavy:
        y += .28*noise(43,119)*env(.024,.181,.013)
    y = np.tanh(y*1.32)*np.clip((length-t)*65,0,1)
    return .91*y/max(abs(y))

for key,params in {
    'rifle':(.36,'rifle',167,.023,.59),
    'rotary':(.235,'rotary',119,.018,.42),
    'cannon':(.92,'cannon',74,.071,.51),
    'arc':(.31,'rifle',228,.021,.74),
    'nova':(.48,'cannon',105,.038,.55)
}.items():
    for i in range(4):
        save(root/f'{key}{i}.wav',shot(key,*params))
