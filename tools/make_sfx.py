"""임시 효과음과 배경음을 계산으로 만드는 스크립트. 진짜 소리가 생기면 assets/sfx의 파일을 바꾸면 된다."""
import os, wave
import numpy as np
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sfx")
R = 44100
rng = np.random.default_rng(3)
t = lambda s: np.arange(int(R*s))/R
def env(n, a=.003, k=12.): x = np.arange(n)/R; return np.minimum(1, x/a)*np.exp(-k*x)
def noise(s, lo, hi):
    n = int(R*s); f = np.fft.rfft(rng.standard_normal(n)); q = np.fft.rfftfreq(n, 1/R)
    f *= np.exp(-(q/hi)**4)*(1-np.exp(-(q/lo)**4)); y = np.fft.irfft(f, n); return y/np.abs(y).max()
def sweep(s, a, b, k): x = t(s); f = b+(a-b)*np.exp(-k*x); return np.sin(2*np.pi*np.cumsum(f)/R)
def save(name, y, peak=.8):
    y = y/np.abs(y).max()*peak
    with wave.open(os.path.join(ROOT, name+".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((y*32767).astype("<i2").tobytes())
def at(out, y, s, g=1.): i = int(s*R); n = min(len(y), len(out)-i); out[i:i+n] += y[:n]*g
def pluck(f, s=1.2, k=4.): x = t(s); return sum(np.sin(2*np.pi*f*h*x)*np.exp(-k*h**.7*x)/h**1.4 for h in range(1, 7))*np.minimum(1, x/.004)

y = sweep(.3, 190, 52, 22)*env(int(R*.3), k=13) + .7*noise(.3, 300, 5000)*env(int(R*.3), k=38); save("hit", np.tanh(y*1.8))
y = sweep(.6, 150, 34, 11)*env(int(R*.6), k=7)*1.3 + .8*noise(.6, 120, 3500)*env(int(R*.6), k=16); save("heavy", np.tanh(y*2.2), .95)
y = sweep(.35, 120, 60, 15)*env(int(R*.35), k=12) + .6*noise(.35, 150, 1800)*env(int(R*.35), k=22); save("hurt", np.tanh(y*2))
n = int(R*.4); y = sum(np.sin(2*np.pi*f*t(.4))*np.exp(-k*t(.4)) for f, k in [(620, 14), (937, 18), (1480, 25)]) + 1.2*noise(.4, 500, 5000)*env(n, k=45); save("block", y, .6)
n = int(R*.55); y = noise(.55, 300, 3500)*np.sin(np.pi*np.arange(n)/n)**1.5*(.7+.3*np.sin(2*np.pi*23*t(.55))); save("burn", y, .55)
n = int(R*.13); save("draw", noise(.13, 1500, 8000)*np.sin(np.pi*np.arange(n)/n)**2, .28)
n = int(R*.2); save("play", noise(.2, 500, 4000)*np.sin(np.pi*np.arange(n)/n)**2, .4)
save("click", pluck(620, .15, 30), .35)
save("hover", pluck(880, .06, 70), .1)
y = np.zeros(int(R*.7)); [at(y, pluck(f, .5, 8), i*.07) for i, f in enumerate([392, 523, 659])]; save("buff", y, .45)
y = np.zeros(int(R*.7)); [at(y, pluck(f, .5, 8), i*.09) for i, f in enumerate([370, 294, 233])]; save("debuff", y, .45)
y = np.zeros(int(R*2.2)); [at(y, pluck(f, 1.5, 3), i*.13) for i, f in enumerate([392, 440, 523, 587, 784])]; save("win", y, .6)
y = np.zeros(int(R*2.4)); [at(y, pluck(f, 1.6, 2.5), i*.3) for i, f in enumerate([294, 262, 220, 147])]; save("lose", y, .6)
y = np.zeros(int(R*1.1)); at(y, sweep(1., 75, 48, 3)*env(int(R*1.), .05, 3), 0); at(y, noise(1., 60, 420)*env(int(R*1.), .08, 4), 0, .8); save("roar", np.tanh(y*2), .8)

# 32초 반복 배경음: 5음 음계 뜯는 소리와 낮은 북
beat = .5; total = 64*beat; L = int(R*total); out = np.zeros(L + R*4)
scale = [220, 261.63, 293.66, 329.63, 392, 440, 523.25, 587.33]
pat = [0, None, 3, None, 4, 3, None, 2, None, 0, None, 1, 2, None, None, None, 5, None, 4, 3, None, 4, None, 2, 3, None, 1, None, 0, None, None, None]
for b in range(64):
    p = pat[b % 32]
    if p is not None: at(out, pluck(scale[min(7, p + (2 if b >= 32 and b % 8 < 4 else 0))], 2.5, 2.2), b*beat, .5)
    if b % 8 in (0, 5): at(out, sweep(.5, 95, 50, 12)*env(int(R*.5), k=8), b*beat, .55)
    if b % 16 == 0:
        f = [110, 87.31, 98, 110][b//16]; x = t(9.); at(out, (np.sin(2*np.pi*f*x)+.5*np.sin(2*np.pi*f*1.5*x+.3*np.sin(2*np.pi*.3*x)))*np.sin(np.pi*x/9)**.7, b*beat, .16)
loop = out[:L]; loop[:len(out)-L] += out[L:]
save("music", loop, .6)
# music.wav는 ffmpeg로 music.ogg로 바꿔서 넣었다: ffmpeg -i music.wav -c:a libvorbis -q:a 4 music.ogg
