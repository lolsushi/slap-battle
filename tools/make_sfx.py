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
y = np.zeros(int(R*.55)); [at(y, (np.sin(2*np.pi*f*t(.06))+.6*noise(.06, 2000, 9000))*env(int(R*.06), .001, 70), i*.16) for i, f in enumerate([1900, 1400, 1900])]; save("stare", y, .5)
n = int(R*.13); save("draw", noise(.13, 1500, 8000)*np.sin(np.pi*np.arange(n)/n)**2, .28)
n = int(R*.2); save("play", noise(.2, 500, 4000)*np.sin(np.pi*np.arange(n)/n)**2, .4)
save("click", pluck(620, .15, 30), .35)
save("hover", pluck(880, .06, 70), .1)
y = np.zeros(int(R*.7)); [at(y, pluck(f, .5, 8), i*.07) for i, f in enumerate([392, 523, 659])]; save("buff", y, .45)
y = np.zeros(int(R*.7)); [at(y, pluck(f, .5, 8), i*.09) for i, f in enumerate([370, 294, 233])]; save("debuff", y, .45)
y = np.zeros(int(R*2.2)); [at(y, pluck(f, 1.5, 3), i*.13) for i, f in enumerate([392, 440, 523, 587, 784])]; save("win", y, .6)
y = np.zeros(int(R*2.4)); [at(y, pluck(f, 1.6, 2.5), i*.3) for i, f in enumerate([294, 262, 220, 147])]; save("lose", y, .6)
y = np.zeros(int(R*1.1)); at(y, sweep(1., 75, 48, 3)*env(int(R*1.), .05, 3), 0); at(y, noise(1., 60, 420)*env(int(R*1.), .08, 4), 0, .8); save("roar", np.tanh(y*2), .8)

# 메신저 알림음 느낌의 등장 소리
y = np.zeros(int(R*.8)); [at(y, pluck(f, .5, 9), i*.11) for i, f in enumerate([1047, 1319])]; save("ding", y, .4)

# 약 34초 반복 배경음: 통통 튀는 사무실 느낌의 장조 (마림바, 베이스, 가벼운 박자)
beat = 60/112/2; bars = 16; L = int(R*beat*8*bars); out = np.zeros(L + R*3)
def mallet(f): x = t(.7); return (np.sin(2*np.pi*f*x)*np.exp(-7*x)+.35*np.sin(2*np.pi*f*4*x)*np.exp(-22*x))*np.minimum(1, x/.002)
def bass(f): x = t(.32); return np.tanh(1.6*np.sin(2*np.pi*f*x))*np.exp(-6*x)*np.minimum(1, x/.005)
hz = lambda m: 440*2**((m-69)/12)
chords = [(48, [60, 64, 67, 69]), (45, [60, 64, 67, 69]), (41, [60, 65, 69, 72]), (43, [59, 62, 67, 71])]
tunes = [[2, None, 3, 2, None, 1, 0, None], [None, 2, None, 2, 3, None, 1, None], [3, None, None, 3, 2, None, 3, 2], [1, None, 2, None, 3, 3, None, None]]
for bar in range(bars):
    root, notes = chords[bar % 4]
    for i in range(8):
        s = (bar*8+i)*beat + (beat*.16 if i % 2 else 0)
        n = tunes[(bar + (bar//8)) % 4][i]
        if n is not None: at(out, mallet(hz(notes[n]+12)), s, .5)
        if i in (0, 3, 4): at(out, bass(hz(root if i != 3 else root+7)), s, .42)
        if i in (2, 6): at(out, noise(.06, 1200, 7000)*env(int(R*.06), .001, 60), s, .22)
        if i % 2: at(out, noise(.03, 5000, 14000)*env(int(R*.03), .001, 120), s, .1)
loop = out[:L].copy(); loop[:len(out)-L] += out[L:]
save("music", loop, .6)
# music.wav는 ffmpeg로 music.ogg로 바꿔서 넣었다: ffmpeg -i music.wav -c:a libvorbis -q:a 4 music.ogg
