"""상태와 행동 아이콘(SVG)을 만드는 스크립트."""
import math, os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")

def save(path, w, h, body, defs=""):
    with open(os.path.join(ROOT, path), "w", encoding="utf-8") as f:
        f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{defs}</defs>{body}</svg>')

def lin(i, *stops):
    return f'<linearGradient id="{i}" x1="0" y1="0" x2="0" y2="1">' + "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops) + "</linearGradient>"

INK = "#1f2d3a"
def st(w=7): return f'stroke="{INK}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"'
def ln(d, c=INK, w=7): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def pa(d, fill, w=7): return f'<path d="{d}" fill="{fill}" {st(w)}/>'
def re(x, y, w, h, r, fill, s=7): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" {st(s) if s else ""}/>'
def ci(x, y, r, fill, s=7): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" {st(s) if s else ""}/>'

# ---------- 연출용 ----------
pow_ = " ".join(f'{"M" if i == 0 else "L"}{210+math.cos(i*math.pi/12)*(200 if i%2==0 else 112)*(1 if i%4 else .86):.0f} {210+math.sin(i*math.pi/12)*(200 if i%2==0 else 112)*(1 if i%4 else .86):.0f}' for i in range(24)) + " Z"
save("art/pow.svg", 420, 420, pa(pow_, "#ffffff", 9))

# ---------- 상태와 행동 아이콘 ----------
S = st(4)
icons = {
 "attack": pa("M34 3 L40 20 L58 14 L48 30 L62 40 L44 42 L46 60 L32 48 L18 60 L20 42 L2 40 L16 30 L6 14 L24 20 Z", "#f0433f", 4),
 "block": pa("M32 5 L56 13 C57 36 50 51 32 60 C14 51 7 36 8 13 Z", "#4a9be8", 4) + '<path d="M32 13 V51 C20 44 15 34 15 19 Z" fill="#a9d4fb"/>',
 "stare": pa("M3 32 C14 14 50 14 61 32 C50 50 14 50 3 32 Z", "#ffffff", 4) + ci(32, 32, 12, "#8a5bd6", 4) + ci(32, 32, 4, INK, 0) + ln("M14 12 L18 18 M32 7 V14 M50 12 L46 18", INK, 4),
 "mark": ci(32, 32, 27, "#ff9f3f", 4) + ci(23, 26, 5, INK, 0) + ci(41, 26, 5, INK, 0) + ci(32, 44, 7, INK, 0) + pa("M50 6 C58 16 58 22 52 24 C45 22 45 16 50 6 Z", "#8fd3ff", 3),
 "weak": ci(32, 32, 27, "#9db7c9", 4) + ln("M16 28 H27 M37 28 H48 M24 44 Q32 38 40 44", INK, 5) + ln("M46 6 H58 L46 18 H58", INK, 4),
 "power": ci(32, 32, 27, "#ffcf3f", 4) + ln("M32 48 V20 M20 30 L32 17 L44 30", INK, 7),
 "coffee": pa("M10 20 H46 V44 C46 54 38 58 28 58 C18 58 10 54 10 44 Z", "#ffffff", 4) + ln("M46 27 C60 25 60 45 46 44", INK, 4) + '<path d="M14 26 H42 V32 C34 38 22 28 14 34 Z" fill="#8a5a3b"/>' + ln("M20 4 q5 5 0 11 M33 4 q5 5 0 11", INK, 4),
}
for k, v in icons.items(): save(f"icons/{k}.svg", 64, 64, v)
save("icons/app.svg", 256, 256, re(8, 8, 240, 240, 56, "#ffcf3f", 10) + ci(128, 128, 84, "#ffffff", 10) + ln("M128 128 V76", INK, 14) + ln("M128 128 V176", "#f0433f", 16) + ci(128, 128, 10, INK, 0))

