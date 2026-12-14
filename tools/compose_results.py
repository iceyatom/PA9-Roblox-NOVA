"""Render the two NOVA result stings using oscillators and noise."""
from pathlib import Path
import subprocess
import numpy as np

out = Path(__file__).resolve().parents[1]/"assets"/"duel-music"
out.mkdir(parents=True,exist_ok=True)
sr = 44100
t = np.arange(2*sr)/sr
rng = np.random.default_rng(518)

def osc(f):
    return np.sin(2*np.pi*np.cumsum(f)/sr)

for win in (True,False):
    title = "Victory" if win else "Defeat"
    boom = osc(48+156*np.exp(-t/.038))*np.exp(-t/.2)
    mix = np.repeat(boom[:,None],2,axis=1)
    mix += rng.normal(size=mix.shape)*(.34*np.exp(-t/.067)+.08*np.exp(-t/.28))[:,None]
    for j,n in enumerate([50,57,62,66,69,74] if win else [38,45,50,53,48,45]):
        u = np.maximum(t-max(0,j-2)*.095,0)
        f = 440*2**((n-69)/12)*(1 if win else 1-.18*(1-np.exp(-u/.53)))
        env = np.minimum(1,u/.013)*np.exp(-u/.46)
        voice = sum(osc(f*h)/h**1.55 for h in range(1,7))
        mix += (.26*voice*env)[:,None]*np.array([1,.68])[::(-1)**j]
    mix = np.tanh(mix)*np.minimum(1,t/.003)[:,None]*np.minimum(1,(2-t)/.22)[:,None]
    subprocess.run(["ffmpeg","-y","-v","error","-f","f32le","-ar",str(sr),"-ac","2","-i","pipe:0",
                    "-b:a","192k",str(out/(title.lower()+".mp3"))],input=mix.astype("<f4").tobytes(),check=True)
