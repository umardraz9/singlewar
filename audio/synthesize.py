"""Rebuild the original mono effect bank using only Python's standard library."""
import math, random, wave, array
from pathlib import Path

RATE = 24000
rng = random.Random(41)
tau = math.tau
def S(x):
    return math.sin(tau*x)

def render(name, duration, sample):
    low = .0
    signal = []
    for i in range(round(RATE*duration)):
        t = i/RATE
        noise = rng.uniform(-1,1)
        low += .054*(noise-low)
        env = min(1,t*2200,(duration-t)*90)
        signal.append(math.tanh(sample(t,noise,low)*env))
    scale = 27300/max(abs(v) for v in signal)
    with wave.open(str(Path(__file__).with_name(name+'.wav')), 'wb') as f:
        f.setparams((1,2,RATE,0,'NONE','not compressed'))
        f.writeframes(array.array('h',(round(v*scale) for v in signal)).tobytes())

E = math.exp
for name, pitch, length, crunch in [('rifle',165,.145,.8),('rotary',112,.095,1.15),('arc',687,.217,.26),('nova',370,.28,.32)]:
    def shot(t,n,l):
        p = pitch*(.4*t+.027*(1-E(-42*t)))
        return (S(p)+.28*S(2.03*p)+crunch*(n+4*l))*E(-5*t/length) + n*E(-228*t)
    render(name,length,shot)

for name,d in [('boom',.54),('boss',1.38),('hit',.29)]:
    def blast(t,n,l):
        u=t/d
        return .87*S(47*t+2.1*(1-E(-41*t)))*E(-7*u)+n*.91*E(-25*u)+6*l*E(-4.2*u)
    render(name,d,blast)

for name, notes in [('join',[523,784,1047]),('upgrade',[392,523,659,784,1047]),('victory',[392,494,587,784,988,1175]),('defeat',[330,294,220,147])]:
    spacing = .054 if name in ('join','upgrade') else .135
    def tune(t,n,l):
        return sum((S(f*u)+.22*S(2*f*u))*min(1,400*u)*E(-12*u) for i,f in enumerate(notes) if (u:=t-i*spacing)>0)
    render(name,spacing*len(notes)+.36,tune)


render('alarm',.42,lambda t,n,l: .45*S(664*t+6*S(t*2))*E(-4*t))
render('lift',1.38,lambda t,n,l: (S(63*t+11*t*t)+4*l+.14*n)*(.5+.43*S(13*t))*min(t*4,1)*E(-1.4*t))
render('missile',.32,lambda t,n,l: (.55*n+S(940*t-1090*t*t))*E(-8*t))
render('cannon',.38,lambda t,n,l: (S(51*t+1.44*(1-E(-47*t)))+n*E(-24*t)+2*l)*E(-10*t))

# Telegraph releases. Emphasize separate pitch ranges for the three bosses.
render('drill',.64,lambda t,n,l: (4*l + S(43*t+2.1*(1-E(-35*t))) + .58*n*(.56+.44*S(t*21)))*E(-5.4*t))
render('warden',.70,lambda t,n,l: (S(960*t-528*t*t+.35*S(7*t))+.51*S(1450*t-890*t*t)+.31*l)*E(-4*t))
render('titan',.54,lambda t,n,l: (n*.58+5*l+S(433*t-335*t*t)*.42+S(70*t))*(.89-.32*S(13*t))*E(-5*t))
render('counter',.48,lambda t,n,l: (S(740*t)+.5*S(1480*t))*E(-20*t) + (S(1109*t)+.38*S(2218*t))*min(1,max(0,t-.067)*130)*E(-10*(t-.067)))

