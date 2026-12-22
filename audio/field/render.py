"""Recreate Signal Run's field recordings from synthesis. Requires NumPy + SciPy."""
from pathlib import Path
import wave
import numpy as np
from scipy.signal import butter, sosfilt

ROOT = Path(__file__).parent
RATE = 22050
rng = np.random.default_rng(9146)
pi = np.pi
exp = np.exp

def timeline(seconds):
    return np.arange(round(seconds * RATE)) / RATE

def note(hz, at=0):
    return np.sin(2*pi*hz*(t-at))

def band(low, high):
    signal = rng.normal(size=t.size)
    y = sosfilt(butter(2, [low, high], 'bandpass', fs=RATE, output='sos'), signal)
    return y / np.std(y)

def pulse(start, decay, attack=.001):
    u = np.maximum(t-start, 0)
    return (1-exp(-u/attack))*exp(-u/decay)

def save(name, samples, loop=False):
    if loop:
        n = round(RATE*1.5)
        f = np.linspace(0, pi/2, n)[:, None]
        samples[:n] = samples[:n]*np.sin(f)+samples[-n:]*np.cos(f)
        samples = samples[:-n]
        samples *= .14/np.std(samples)
    else:
        samples *= np.clip(np.minimum(t*3000, (t[-1]-t)*100), 0, 1)
        samples = np.tanh(samples)
        samples *= .86/np.max(abs(samples))
    with wave.open(str(ROOT/(name+'.wav')), 'wb') as out:
        out.setparams((2 if loop else 1, 2, RATE, 0, 'NONE', ''))
        out.writeframes((np.clip(samples, -.96, .96)*32767).astype('<i2').tobytes())

# Stereo loops share a low bed. Fine spray, foliage, wind and rain decorrelate.
def terrain(route):
    gust = .62+.17*note(.213)+.13*note(.39)+.1*note(.61)
    bed = band(69,260)*gust
    air = band(315,1700)
    fizz = band(2300,8300)
    if route == 'canyon':
        bed += (.41*air+.09*fizz)*gust**2 + .24*band(360,433)*(.5+.49*note(.17))
    elif route == 'snow':
        bed += .37*band(520,824)*gust**2 + .35*air*gust+.13*fizz
    elif route == 'jungle':
        bed = .45*bed+.42*air+.23*fizz+.22*band(1150,2100)*gust**2
        for at in [1.7,1.93,5.7,5.89,6.17]:
            bed += .24*pulse(at,.086,.021)*np.sin(2*pi*(2200*t+1100*(t-at)**2))
    elif route == 'port':
        bed = .58*bed+.5*air+.39*fizz+.14*band(3400,4800)*gust
        droplets = np.zeros_like(t)
        for at in rng.uniform(0,9.4,112):
            i = int(at*RATE)
            u = t[:600]
            droplets[i:i+600] += np.sin(2*pi*rng.uniform(690,3200)*u)*exp(-u*260)
        bed += .66*droplets
    elif route == 'lava':
        bed = .84*band(44,124)+.6*bed+.32*air*gust
        for at in rng.uniform(0,9.45,47):
            bed += (air+fizz)*.87*pulse(at,rng.uniform(.009,.066))
    elif route == 'metro':
        bed = .56*bed+.21*air+.44*band(115,345)
        bed += (.32*note(98)+.19*note(196))*(.6+.31*note(.62))
        bed += .56*band(481,550)*pulse(3.1,1.3,.59)
    elif route == 'dunes':
        bed += (.61*air+.28*fizz)*gust**3+.26*band(245,322)*gust
    elif route == 'drydock':
        waves = (.55+.34*note(.29)+.09*note(.7))
        bed = .57*bed+(.77*air+.36*fizz)*waves+.21*band(240,680)
        bed += (.39*note(146)+.2*note(219))*pulse(4.35,1.45,.27)
    else:
        bed = .48*bed+.32*air+.34*fizz*gust**2
        for at, hz in [(2.1,1175),(2.35,1568),(6.4,1318)]:
            bed += (.28*note(hz)+.12*note(hz*2.03))*pulse(at,.53,.007)
    return bed

t = timeline(9.5)
for route in ('canyon','snow','jungle','port','lava','metro','dunes','drydock','terraces'):
    common = terrain(route)
    save(route, np.stack([common+.48*terrain(route) for ch in range(2)], axis=1), True)

# Weapons have a short mechanical action, a body and a distant reflection.
for name, pitch, length in [('rifle',110,.34), ('rotary',82,.23), ('cannon',65,.79), ('boom',55,.85), ('boss',48,1.72)]:
    t = timeline(length)
    heavy = length>.5
    decay = length*.14
    low = band(55,240)
    mid = band(320,1280)
    crack = band(1900,8160)
    body = np.sin(2*pi*(pitch*t+1.68*(1-exp(-55*t))))
    out = (.84*body+.61*low)*pulse(.002,decay)+(.74*mid+.63*crack)*pulse(0,.016)
    out += (.43*low+.27*mid)*pulse(.045,length*.25,.02)
    out += (.29*mid+.14*crack)*pulse(length*.34,length*.11,.01)
    if heavy:
        for at in rng.uniform(.12,length*.8,11):
            out += (.24*mid+.12*crack+.14*low)*pulse(at,.052)
    else:
        out += (.36*crack+.31*note(1700))*pulse(.066,.009)
    save(name,out)

for j in range(2):
    t = timeline(.19)
    sole = band(100,370)*pulse(0,.034) + .54*band(1250,4600)*pulse(.008,.024)
    save('step'+str(j),sole+.37*band(490,920)*pulse(.057,.023))

# Short armor break for ordinary defeats, leaving room for cannon tails.
t = timeline(.275)
y = .78*band(130,425)*pulse(0,.039)+.61*band(520,2200)*pulse(.004,.032)
y += .52*note(109)*pulse(.008,.055)
for at in [.037,.067,.084,.14]:
    y += .21*band(1600,5200)*pulse(at,.014)
save('break',y)

t = timeline(.31)
save('metal',(.39*note(1760)+.29*note(2826)+.17*note(4121))*pulse(0,.056)+band(850,6900)*pulse(0,.017))
t = timeline(.11)
save('tap',.8*note(480)*pulse(0,.017)+.5*note(960)*pulse(.009,.021)+.47*band(580,3400)*pulse(0,.008))
t = timeline(2.6)
save('rumble',(.45*band(55,164)+.22*band(227,785))*pulse(0,.79,.13)+.3*band(72,202)*pulse(.63,.57,.09))
t = timeline(1.3)
save('swoop',(.41*band(120,490)+.13*band(680,2420))*np.sin(pi*t/1.3)**3)
