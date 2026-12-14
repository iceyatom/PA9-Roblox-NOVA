"""Make two short original UI transients with damped resonances and noise."""
from pathlib import Path
import math
import random
import struct
import subprocess

out = Path(__file__).resolve().parents[1] / "assets" / "button-audio"
out.mkdir(exist_ok=True, parents=True)
rate = 44100
rng = random.Random(42)


def render(name, parts):
    samples = []
    for i in range(round(.15 * rate)):
        value = 0
        for start, volume, pitch, noise in parts:
            t = i / rate - start
            if t < 0:
                continue
            x = math.tau * pitch * t
            ring = sum(gain * math.sin(x*k) * math.exp(-t/decay)
                       for k, gain, decay in [(1, .55, .007), (2.21, .32, .004),
                                               (3.68, .24, .003), (5.4, .13, .002)])
            snap = noise * rng.uniform(-1, 1) * math.exp(-t/.0026)
            value += volume * min(1, t/.00028) * (ring + snap)
        samples.append(value)
    scale = .8 / max(map(abs, samples))
    pcm = struct.pack(f"<{len(samples)}f", *(v*scale for v in samples))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(rate),
                    "-ac", "1", "-i", "pipe:0", "-b:a", "192k", str(out / (name+".mp3"))],
                   input=pcm, check=True)


render("hover", [(0, 1, 1470, .19)])
render("click", [(0, 1, 830, .9), (.003, .68, 485, .46), (.044, .55, 1130, .82)])
