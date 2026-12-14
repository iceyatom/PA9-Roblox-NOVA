"""Original stereo scores for NOVA. Render with numpy and ffmpeg."""
from pathlib import Path
import subprocess
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "assets" / "duel-music"
OUT.mkdir(parents=True, exist_ok=True)
SR = 44100
tau = 2*np.pi
sin = np.sin
exp = np.exp
rng = np.random.default_rng(771)

def clock(length):
    return np.arange(round(length*SR))/SR

def phase(note, t):
    return tau*440*2**((note-69)/12)*t

def env(t, attack, hold, decay):
    return np.minimum(1,t/attack)*exp(-np.maximum(0,t-hold)/decay)*np.clip((t[-1]-t)/.012,0,1)

def air(t):
    return np.diff(rng.normal(0,.45,len(t)),prepend=0)

class Mix:
    def __init__(self, duration):
        self.x = np.zeros((round(duration*SR),2),np.float32)

    def add(self, start, sound, gain, pan=0):
        i = round(SR*start) % len(self.x)
        a = (pan+1)*np.pi/4
        y = (sound*gain)[:,None]*np.array([np.cos(a),sin(a)])
        n = min(len(y),len(self.x)-i)
        self.x[i:i+n] += y[:n]
        self.x[:len(y)-n] += y[n:]

    def render(self, title):
        y = np.tanh(1.48*self.x)
        y *= .88/np.abs(y).max()
        file = OUT/(title.lower().replace(" ","-")+".mp3")
        subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(SR),"-ac","2",
                        "-i","pipe:0","-b:a","192k","-metadata","title="+title,str(file)],
                       input=y.astype("<f4").tobytes(),check=True)
        print(file, "RMS",np.sqrt(np.mean(y*y)),flush=True)

t = clock(.44)
kick = (sin(tau*(49*t+3.7*(1-exp(-t/.021))))+.15*air(t)*exp(-t/.008))*env(t,.001,.014,.096)
t = clock(.29)
snare = (.65*sin(tau*(187*t+.56*(1-exp(-t/.009))))*exp(-t/.05)
         + air(t)*sum((t>=p)*exp(-np.maximum(t-p,0)/.052) for p in [0,.013,.027])*.39)*env(t,.001,.14,.04)
t = clock(.27)
hat = air(t)+.13*sum(sin(tau*f*t) for f in (6421,8133,9242))
closed, opened = [hat*env(t,.001,.002,d) for d in (.02,.073)]

def bell(note, length, tone):
    t = clock(length+.45)
    x = phase(note,t)
    index = (1.25,.75,1.65)[tone]*exp(-t/.074)
    return (.68*sin(x+index*sin(2*x))+.19*sin(1.004*x)+.13*sin(3*x))*env(t,.004,length,.084)

def song(title,bpm,style,chords,motif):
    beat = 60/bpm
    mix = Mix(48*4*beat)
    patterns = [[0,4,8,12],[0,3,7,10,14],[0,6,8,11]]
    bass = [[2,5,6,10,13,14],[2,5,8,9,12,15],[1,3,5,7,10,13,15]]
    for bar in range(48):
        start = bar*4*beat
        section = bar//8
        rest = 20<=bar<24 or 38<=bar<40
        chord = chords[(bar//2 + (2 if section in (2,4) else 0))%4]
        root, notes = chord[0],chord[1:]
        def put(step,sound,gain,pan=0):
            mix.add(start+step*beat/4,sound,gain,pan)
        if bar%2==0:
            t = clock(8*beat+.55)
            pump = 1 if rest else .23+.77*(1-exp(-(t%beat)/.125))
            for i,n in enumerate(notes):
                x = phase(n,t)
                pad = (.46*sin(.997*x)+.37*sin(1.003*x)+.17*sin(2*x+sin(t*5)))
                put(0,pad*env(t,.14,8*beat-.17,.17)*pump,.107 if rest else .082,(i-1.5)*.44)
        if not rest:
            for j in patterns[style]:
                if j<12 or bar%8!=7:
                    put(j,kick,.74)
            for j in ([8] if style==2 else [4,12]):
                put(j+.035,snare,.35)
            for j in range(1,16):
                if j%4==2:
                    put(j,opened,.122,.28)
                elif j%2 and (section%2 or j%4==3):
                    put(j+.055,closed,rng.uniform(.04,.085),rng.uniform(-.55,.55))
            for j in bass[style]:
                note = root+(12 if (j+bar)%7==0 else 7 if j==15 and bar%4==3 else 0)
                t = clock(.48*beat)
                x = phase(note,t)
                sub = sin(x)+.43*sin(2*x)+.22*sin(3*x)+.17*sin(4*x)*exp(-t/.07)
                put(j,np.tanh(sub*1.4)*env(t,.006,.23*beat,.036),.31)
        if bar%8==7:
            for j in range(8):
                put(12+j*.5,snare[:3500]*np.linspace(1,0,3500),.04+.023*j,.38-j*.1)
            t = clock(2*beat)
            put(8,air(t)*np.sin(np.pi*t/(2*beat))**2,.066,-.25)
        if bar%8==0:
            t = clock(1.4)
            put(0,air(t)*env(t,.005,.02,.28),.13,.44)
        if section in (1,3,5) or rest:
            order = ([0,1,3,2,1,3,2,1],[2,0,1,3,2,1,3,1],[3,2,0,1,2,1,0,1])[style]
            for j,k in enumerate(order):
                put(j*2,bell(notes[k],.028,style),.054 if j%2 else .038,(-1)**j*.58)
        if not rest and bar%8!=7:
            for j,k,d in motif[bar%4]:
                note = notes[k%4]+12+12*(k//4)
                if section==4: note -= 12
                voice = bell(note,d*beat/4,style)
                for delay,gain,pan in [(0,.137,-.14),(3,.041,.56),(6,.019,-.6)]:
                    put(j+delay,voice,gain,pan)
                if section in (3,5) and d>=2:
                    put(j,bell(note-12,d*beat/4,style),.084,.31)
    mix.render(title)

def prelude():
    # Face-off impact at 0.62, countdown at 4.7, music downbeat at 7.7.
    m = Mix(7.7)
    t = clock(7.56)
    for i,n in enumerate([38,45,50,57,64,65]):
        x = phase(n,t)
        swell = (.4+.6*t/7.56)*env(t,.52,7.28,.08)
        m.add(0,(sin(.998*x)+sin(1.002*x))*swell,.067,(i-2.5)*.31)
    t = clock(1.9)
    m.add(.62,sin(tau*(41*t+2*(1-exp(-t/.045))))*env(t,.003,.04,.39),.45)
    for j in range(3):
        for i in range(2**(j+1)):
            m.add(4.7+j+i/2**(j+1),kick[:9702]*np.linspace(1,0,9702),.29)
        m.add(4.7+j,bell([74,77,81][j],.11,0),.35)
    t = clock(5.7)
    x = tau*np.cumsum(79*2**(4*(t/5.7)**2))/SR
    m.add(1.84,(sin(x)+.37*sin(2*x)+air(t))*(t/5.7)**2*env(t,.1,5.57,.048),.145)
    for i in range(14):
        m.add(.64+i*.13,bell([62,69,74,76,81,86,88][i%7],.015,2),.127*exp(-i/8),(-1)**i*.61)
    m.render("Final Signal")

prelude()
song("Grid Rush",134,0,[(42,54,57,61,64),(38,54,57,61,66),(33,52,57,59,61),(40,52,56,59,66)],
     [[(0,2,2),(3,1,1),(6,2,2),(10,3,3)],[(2,2,2),(6,1,1),(9,0,2),(14,1,1)],
      [(0,3,3),(5,2,1),(8,1,2),(11,2,3)],[(2,1,2),(6,0,2),(10,2,1),(12,3,2)]])
song("Phase Shift",142,1,[(36,55,58,62,63),(32,55,58,60,63),(39,53,55,58,62),(34,53,58,60,62)],
     [[(0,0,1),(3,2,2),(7,3,2),(13,1,1)],[(1,2,3),(7,1,1),(10,0,3)],
      [(0,1,2),(3,2,1),(6,3,2),(11,4,2),(14,3,1)],[(2,2,3),(9,1,1),(12,0,3)]])
song("Redline",150,2,[(38,53,57,60,64),(34,53,57,62,65),(41,53,57,60,67),(36,52,55,60,62)],
     [[(0,1,3),(6,0,1),(10,2,2),(13,1,1)],[(0,2,4),(7,1,2),(11,0,3)],
      [(2,0,2),(5,1,1),(8,2,2),(12,3,3)],[(0,2,2),(4,1,2),(9,0,1),(11,1,3)]])
