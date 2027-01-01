"""임시 그림(SVG)을 만드는 스크립트. 진짜 그림이 생기면 assets의 파일을 바꾸면 된다."""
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

# ---------- 김대리: 가방 메고 이미 반쯤 나간 직장인 ----------
save("art/hero.svg", 400, 480, "".join([
  pa("M95 200 C60 205 50 250 54 330 C56 360 90 365 125 352 L130 205 Z", "#f2a13b"), ln("M62 285 H112", INK, 5),
  pa("M142 360 L136 440 L182 440 L196 372 Z", "#3c4f66"), pa("M204 372 L222 440 L268 440 L252 360 Z", "#3c4f66"),
  pa("M128 438 H184 V462 H112 C112 448 118 440 128 438 Z", "#ffffff"), pa("M222 438 H270 C284 442 290 450 290 462 H222 Z", "#ffffff"),
  pa("M130 205 C118 260 122 330 132 376 C170 388 228 388 264 376 C274 330 276 260 262 205 C230 190 162 190 130 205 Z", "#f7fbff"),
  ln("M140 204 C146 250 146 300 140 350", "#d98321", 12), ln("M252 204 C246 250 246 300 252 350", "#d98321", 12),
  pa("M186 198 L206 198 L202 218 L212 290 L197 310 L182 290 L190 218 Z", "#3fb8a5", 5),
  ln("M214 206 C226 240 226 262 222 284", "#4a7fd6", 5), re(206, 282, 36, 46, 5, "#ffffff", 5), ci(224, 298, 8, "#f6c7a4", 0), ln("M214 318 H234", "#4a7fd6", 4),
  pa("M130 212 C98 232 84 280 98 322 L124 316 C118 286 128 262 146 246 Z", "#f7fbff"), ci(112, 328, 15, "#f6c7a4"),
  pa("M260 212 C292 226 306 246 336 226 L352 250 C318 284 276 272 250 250 Z", "#f7fbff"), ci(350, 232, 17, "#f6c7a4"),
  re(338, 176, 36, 58, 7, "#2f3e4e", 6), re(344, 184, 24, 38, 3, "#8fe3d4", 0),
  pa("M140 70 C124 120 130 196 197 196 C264 196 270 120 254 70 Z", "#f6c7a4"),
  pa("M122 128 C104 60 150 24 196 30 C214 14 262 26 258 50 C282 64 284 100 270 130 C262 112 256 100 244 92 C214 104 166 102 148 92 C140 102 132 114 122 128 Z", "#4b3429"),
  ln("M196 30 C190 14 204 6 216 8", "#4b3429", 9),
  ci(170, 132, 21, "#ffffff", 6), ci(226, 132, 21, "#ffffff", 6), ln("M191 130 H205", INK, 6), ci(176, 134, 6, INK, 0), ci(232, 134, 6, INK, 0),
  ln("M152 104 L182 108 M214 108 L244 102", INK, 7), ln("M182 170 Q198 164 216 172", INK, 6)]))

# ---------- 메신저 알림: 말풍선 괴물 ----------
save("art/messenger.svg", 400, 400, "".join([
  ln("M150 318 L140 378 L116 384 M238 318 L248 378 L274 384", INK, 20), ln("M150 318 L140 378 L116 384 M238 318 L248 378 L274 384", "#7a68e6", 8),
  ln("M52 190 C20 190 12 230 26 262 M336 190 C372 184 384 150 374 118", INK, 22), ln("M52 190 C20 190 12 230 26 262 M336 190 C372 184 384 150 374 118", "#7a68e6", 9),
  pa("M90 48 H300 C336 48 352 72 352 104 V252 C352 290 334 310 300 310 H176 L112 366 L118 310 H90 C56 310 40 290 40 252 V104 C40 72 56 48 90 48 Z", "url(#y)"),
  ln("M66 108 C66 86 78 76 98 76", "#ddd6ff", 10),
  ci(140, 152, 34, "#ffffff"), ci(250, 152, 34, "#ffffff"), ci(132, 158, 14, INK, 0), ci(242, 158, 14, INK, 0),
  ln("M96 104 L170 122 M294 104 L220 122", INK, 12),
  pa("M104 214 C150 228 240 228 288 214 C286 268 244 286 196 286 C146 286 106 268 104 214 Z", "#5a2430"),
  pa("M130 222 l11 22 l14 -19 Z M234 226 l14 20 l12 -24 Z", "#ffffff", 0), pa("M160 280 C164 254 226 254 232 280 C214 288 178 288 160 280 Z", "#ff8fa0", 4),
  ci(336, 62, 44, "#f0433f"), ln("M302 50 l10 -9 v42", "#ffffff", 9), ci(338, 50, 11, "none", 0), ln("M330 53 a11 11 0 1 1 15 8 q-8 4 -14 22 h20", "#ffffff", 8) ]),
  lin("y", (0, "#a99bff"), (1, "#6a58dc")))

# ---------- 야근 서류탑 ----------
sheets = [(70, 372, 262, 46, "#ffffff"), (54, 330, 276, 44, "#e9f1f7"), (84, 288, 250, 44, "#ffffff"), (62, 200, 272, 90, "#f9fcff"), (88, 158, 236, 44, "#e9f1f7"), (70, 118, 254, 42, "#ffffff")]
save("art/papers.svg", 400, 450, "".join([
  ln("M70 250 C26 246 12 286 22 320 M334 250 C378 240 388 204 382 170", INK, 20), ln("M70 250 C26 246 12 286 22 320 M334 250 C378 240 388 204 382 170", "#9fb4c6", 8)]
  + [re(x, y, w, h, 8, c) for x, y, w, h, c in sheets] + [
  ln("M90 390 H240 M90 402 H200 M76 348 H220 M76 360 H260 M110 306 H300 M110 318 H240 M110 176 H290 M110 188 H220 M92 136 H200", "#b7c6d3", 4),
  re(268, 322, 60, 20, 4, "#f0433f", 5), re(44, 166, 62, 20, 4, "#3fb8a5", 5), re(288, 380, 62, 20, 4, "#ffcf3f", 5),
  pa("M130 226 L176 238 L172 262 C152 270 132 258 130 226 Z M268 226 L222 238 L226 262 C246 270 266 258 268 226 Z", "#ffffff", 6), ci(156, 248, 8, "#f0433f", 0), ci(242, 248, 8, "#f0433f", 0),
  pa("M122 292 C160 282 236 282 276 292 C270 326 236 336 198 334 C160 336 126 324 122 292 Z", "#4a2b3d", 6),
  pa("M140 291 l12 18 l14 -20 Z M182 288 l14 19 l14 -19 Z M228 288 l14 20 l12 -18 Z", "#ffffff", 0),
  pa("M108 118 L140 54 L306 62 L300 118 Z", "#ffe9a8"), ln("M150 80 H278 M144 96 H250", "#d8b45a", 5),
  re(186, 14, 34, 44, 8, "#d9534a", 6), re(164, 52, 78, 20, 5, "#a83a34", 6) ]))

# ---------- 팀장님 ----------
save("art/boss.svg", 560, 510, "".join([
  pa("M170 420 L160 486 H252 L262 430 Z M300 430 L310 486 H402 L392 420 Z", "#4a4f5c"), pa("M150 482 H254 V504 H132 C132 490 138 484 150 482 Z M308 482 H412 C424 484 430 490 430 504 H308 Z", "#6b3f2a"),
  pa("M150 250 C90 300 92 400 134 436 C200 458 362 458 428 436 C470 400 472 300 412 250 C350 222 212 222 150 250 Z", "#5d6b80"),
  pa("M222 236 L281 330 L340 236 C300 226 262 226 222 236 Z", "#ffffff"), pa("M266 262 H296 L304 284 L296 296 L312 400 L281 428 L250 400 L266 296 L258 284 Z", "#d9413b", 6),
  ln("M262 330 L302 314 M256 366 L306 346 M256 398 L308 376", "#ffcf3f", 7),
  pa("M222 236 L200 300 L236 306 L281 440 L206 310 Z M340 236 L362 300 L326 306 L281 440 L356 310 Z", "#4c586b", 6),
  pa("M150 256 C84 262 40 232 46 168 L82 164 C86 200 116 208 160 208 Z", "#5d6b80"), ci(64, 148, 26, "#f0b48c"), ln("M58 128 V86", INK, 27), ln("M58 128 V88", "#f0b48c", 15),
  pa("M412 256 C470 280 504 320 486 366 L450 360 C452 336 430 322 398 316 Z", "#5d6b80"),
  re(424, 356, 92, 112, 8, "#ffffff"), ln("M440 384 H500 M440 404 H500 M440 424 H480", "#9fb4c6", 6), ci(462, 360, 22, "#f0b48c"),
  pa("M182 120 C174 210 214 250 281 250 C348 250 388 210 380 120 C372 60 190 60 182 120 Z", "url(#face)"),
  pa("M180 150 C160 140 156 112 172 92 C182 100 190 112 192 128 Z M382 150 C402 140 406 112 390 92 C380 100 372 112 370 128 Z", "#39434f"),
  ln("M226 62 C250 40 312 40 336 64 M240 50 C262 32 306 30 326 48", "#39434f", 6),
  ci(178, 166, 17, "#f0b48c"), ci(384, 166, 17, "#f0b48c"),
  re(204, 128, 66, 44, 12, "#eaf6ff", 7), re(292, 128, 66, 44, 12, "#eaf6ff", 7), ln("M270 144 H292"), ci(240, 152, 9, INK, 0), ci(322, 152, 9, INK, 0),
  ln("M202 104 L262 122 M360 104 L300 122", INK, 14), pa("M268 168 C262 192 300 192 294 168", "#e59f78", 6),
  pa("M226 206 C250 196 312 196 336 206 C332 238 308 242 281 242 C254 242 230 238 226 206 Z", "#5a2430", 6), pa("M238 206 C262 200 300 200 324 206 L320 216 H242 Z", "#ffffff", 4),
  ln("M350 84 l16 -4 M352 84 l-3 15 M366 68 l4 -14", "#d9413b", 6) ]), lin("face", (0, "#f5a98a"), (1, "#f0b48c")))

# ---------- 배경: 해가 남아 있는 오후의 사무실 ----------
city = "".join(re(x, 470 - h, w, h + 40, 3, c, 0) for x, w, h, c in [(250,90,120,"#8fb6d6"),(330,120,210,"#a5c6e0"),(440,80,150,"#8fb6d6"),(520,130,250,"#9cc0dc"),(660,90,130,"#8fb6d6"),(760,110,190,"#a5c6e0"),(880,90,280,"#8fb6d6"),(980,140,170,"#9cc0dc"),(1120,90,230,"#a5c6e0"),(1215,120,140,"#8fb6d6"),(1340,100,220,"#9cc0dc"),(1450,120,160,"#a5c6e0"),(1570,110,120,"#8fb6d6")])
wins = "".join(re(x, y, 12, 16, 2, "#d5e8f5", 0) for x in range(345, 440, 26) for y in range(280, 440, 34)) + "".join(re(x, y, 14, 18, 2, "#d5e8f5", 0) for x in range(534, 640, 30) for y in range(240, 440, 38)) + "".join(re(x, y, 12, 18, 2, "#d5e8f5", 0) for x in range(892, 960, 24) for y in range(210, 440, 38)) + "".join(re(x, y, 12, 16, 2, "#d5e8f5", 0) for x in range(1352, 1430, 26) for y in range(270, 440, 34))
def cloud(x, y, s): return f'<g transform="translate({x} {y}) scale({s})" fill="#ffffff" opacity="0.9"><circle cx="0" cy="0" r="34"/><circle cx="42" cy="-16" r="44"/><circle cx="92" cy="0" r="34"/><rect x="0" y="-2" width="92" height="36"/></g>'
def desk(x, flip=1): return f'<g transform="translate({x} 560) scale({flip} 1)">' + re(-150, 60, 300, 20, 6, "#c99b6b", 0) + re(-136, 80, 16, 60, 0, "#a87d52", 0) + re(120, 80, 16, 60, 0, "#a87d52", 0) + re(-60, -40, 120, 78, 8, "#53657a", 0) + re(-52, -32, 104, 60, 4, "#bfe3ee", 0) + re(-10, 38, 20, 22, 0, "#53657a", 0) + re(-118, 26, 44, 34, 3, "#ffffff", 0) + re(-112, 16, 44, 12, 3, "#e3ebf1", 0) + re(84, 34, 26, 26, 5, "#3fb8a5", 0) + "</g>"
ticks = "".join(f'<path d="M{1785+math.sin(a)*58:.0f} {190-math.cos(a)*58:.0f} L{1785+math.sin(a)*66:.0f} {190-math.cos(a)*66:.0f}" stroke="{INK}" stroke-width="5"/>' for a in [i*math.pi/6 for i in range(12)])
tiles = "".join(f'<path d="M{960+(i-12)*85} 690 L{960+(i-12)*230} 1080" stroke="#c3cdd3" stroke-width="3"/>' for i in range(25)) + "".join(f'<path d="M0 {y} H1920" stroke="#c3cdd3" stroke-width="3"/>' for y in (735, 800, 895, 1020))
save("art/background.svg", 1920, 1080, "".join([
  '<rect width="1920" height="1080" fill="#f4ead8"/><rect width="1920" height="64" fill="#e6d9c2"/>',
  '<rect x="220" y="90" width="1480" height="420" fill="url(#sky)"/>', ci(1290, 330, 62, "#fff2b8", 0), cloud(360, 180, 1.1), cloud(1010, 160, .8), cloud(1480, 220, .9), city, wins,
  '<rect x="220" y="490" width="1480" height="24" fill="#ffffff"/>',
  "".join(f'<rect x="{x}" y="90" width="16" height="410" fill="#ffffff"/>' for x in (212, 584, 952, 1320, 1692)), '<rect x="212" y="80" width="1496" height="16" fill="#ffffff"/>',
  '<path d="M600 690 L760 510 H940 L900 690 Z M1000 690 L980 510 H1290 L1420 690 Z" fill="#fff8d8" opacity="0.45"/>',
  ci(1785, 190, 84, "#3fb8a5", 0), ci(1785, 190, 72, "#ffffff", 0), ticks, ln("M1785 190 L1787 226", INK, 9), ln("M1785 190 L1763 144", INK, 6), ci(1785, 190, 7, "#f0433f", 0),
  re(40, 150, 140, 170, 6, "#c99b6b", 0), re(50, 160, 120, 150, 3, "#e8c79a", 0), re(62, 174, 44, 44, 2, "#ffe04a", 0), re(116, 180, 42, 42, 2, "#ff9f9a", 0), re(70, 236, 42, 42, 2, "#9fe0d2", 0), re(122, 240, 36, 50, 2, "#ffffff", 0),
  '<rect y="640" width="1920" height="50" fill="#d9cbb1"/>', desk(190), desk(860), desk(1130, -1), desk(1740, -1),
  '<rect y="690" width="1920" height="390" fill="url(#floor)"/>', tiles, '<rect y="690" width="1920" height="6" fill="#aebac2"/>',
  f'<path d="M1822 690 l10 -70 h56 l10 70 Z" fill="#e8734a"/><path d="M1860 622 C1800 590 1806 520 1820 500 C1850 530 1862 570 1860 622 C1862 560 1880 520 1910 510 C1916 560 1900 600 1860 622 C1850 560 1850 500 1866 470 C1884 510 1880 570 1860 622" fill="#4fa868"/>']),
  lin("sky", (0, "#7cc7f0"), (.65, "#c9e9f5"), (1, "#ffe6b8")) + lin("floor", (0, "#dfe6ea"), (1, "#b9c6ce")))

save("art/shadow.svg", 256, 64, '<ellipse cx="128" cy="32" rx="124" ry="28" fill="#1f2d3a" opacity="0.25"/>')
save("art/dot.svg", 32, 32, '<circle cx="16" cy="16" r="15" fill="#ffffff"/>')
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

# ---------- 카드 그림 (200x130) ----------
def g(x, y, s, body, r=0): return f'<g transform="translate({x} {y}) rotate({r}) scale({s})">{body}</g>'
def mail(c="#ffffff"): return re(-32, -22, 64, 44, 5, c, 5) + ln("M-30 -19 L0 6 L30 -19", INK, 5)
eye = icons["stare"]
def clock(r, h, m): return ci(0, 0, r, "#ffffff", 5) + ln(f"M0 0 L{math.sin(h)*r*.5:.0f} {-math.cos(h)*r*.5:.0f}", INK, 7) + ln(f"M0 0 L{math.sin(m)*r*.75:.0f} {-math.cos(m)*r*.75:.0f}", "#f0433f", 5)
def bubble(x, y, w, h, c, t=""): return pa(f"M{x} {y+14} Q{x} {y} {x+14} {y} H{x+w-14} Q{x+w} {y} {x+w} {y+14} V{y+h-14} Q{x+w} {y+h} {x+w-14} {y+h} H{x+38} L{x+18} {y+h+18} L{x+18} {y+h} H{x+14} Q{x} {y+h} {x} {y+h-14} Z", c, 5) + t
art = {
 "strike": ci(100, 66, 50, "#ffffff", 6) + ln("M72 38 L128 94 M128 38 L72 94", "#f0433f", 15),
 "guard": ci(100, 70, 44, "#f6c7a4", 5) + pa("M56 62 C58 24 142 24 144 62 C124 46 78 46 56 62 Z", "#4b3429", 5) + ln("M76 70 H90 M110 70 H124 M90 92 q10 -5 20 0", INK, 5) + g(40, 42, 1, ln("M0 0 q7 -14 14 0 v22", "#ffffff", 6)) + g(152, 34, 1.1, ln("M0 0 q7 -14 14 0 v22", "#ffffff", 6)),
 "spark": ci(66, 64, 42, "#f6c7a4", 5) + ln("M42 54 L58 58 M90 54 L74 58", INK, 5) + ci(76, 84, 9, "#5a2430", 4) + pa("M98 84 C114 66 130 76 134 84 C150 72 174 82 168 98 C160 114 126 110 98 96 Z", "#e6f3fb", 5),
 "smash": re(44, 10, 112, 108, 6, "#ffffff", 5) + "".join(re(52 + c*34, 20 + r*24, 28, 18, 3, ["#a9d4fb","#ffe08a","#9fe0d2"][(r+c)%3], 0) for r in range(4) for c in range(3)) + g(146, 92, 1, ln("M0 0 L12 12 L34 -18", "#f0433f", 11)),
 "twin": bubble(16, 18, 78, 50, "#ffffff", ln("M40 43 H70", INK, 7)) + bubble(104, 46, 78, 50, "#ffe04a", ln("M128 71 H158", INK, 7)),
 "barrage": g(48, 44, .9, mail(), -14) + g(108, 30, .75, mail("#ffe9a8"), 10) + g(158, 62, .9, mail("#cfe8fb"), 16) + g(92, 92, 1.0, mail(), -4) + ln("M10 84 H34 M14 104 H44", "#ffffff", 5),
 "counter": re(22, 36, 76, 64, 6, "#ffe9a8", 5) + pa("M22 44 V30 H54 L62 40 H98", "#ffe9a8", 5) + ln("M112 68 H176 M154 46 L178 68 L154 90", "#ffffff", 13),
 "burst": "".join(ln(f"M{100+math.cos(a)*48:.0f} {65+math.sin(a)*34:.0f} L{100+math.cos(a)*80:.0f} {65+math.sin(a)*56:.0f}", "#ffffff", 6) for a in [i*math.pi/6 for i in range(12)]) + g(62, 27, 1.2, eye),
 "wall": ln("M52 84 C44 6 156 6 148 84", INK, 18) + ln("M52 84 C44 6 156 6 148 84", "#ffffff", 9) + re(36, 66, 34, 50, 14, "#3fb8a5", 5) + re(130, 66, 34, 50, 14, "#3fb8a5", 5) + ln("M94 58 v26 M94 58 l16 -5 v26", "#ffe04a", 5) + ci(89, 86, 6, "#ffe04a", 0) + ci(105, 80, 6, "#ffe04a", 0),
 "breath": g(52, 18, 1.55, icons["coffee"]) + ln("M20 112 H180", "#ffffff", 5),
 "clock": g(100, 66, 1, clock(52, 5.9*math.pi/6, 11*math.pi/6)),
 "pack": pa("M52 48 C52 22 148 22 148 48 V112 H52 Z", "#f2a13b", 5) + ln("M84 28 C84 6 116 6 116 28", INK, 6) + re(70, 68, 60, 34, 6, "#ffd08a", 5) + ln("M52 56 H148", INK, 5) + g(162, 40, .5, eye) + g(8, 40, .5, eye),
 "yawn": ci(84, 68, 46, "#f6c7a4", 5) + ln("M58 54 q8 6 16 0 M94 54 q8 6 16 0", INK, 5) + '<ellipse cx="84" cy="86" rx="13" ry="17" fill="#5a2430"/>' + ln("M138 62 h18 l-18 20 h18 M164 22 h24 l-24 26 h24", "#ffffff", 7),
 "resolve": re(108, 12, 62, 106, 4, "#2f9e62", 5) + pa("M108 12 L146 26 V126 L108 118 Z", "#c9f2d8", 5) + ci(136, 76, 5, INK, 0) + ln("M24 68 H84 M64 46 L86 68 L64 90", "#ffffff", 13),
 "mix": pa("M84 12 L120 22 L98 116 L62 106 Z", "#ffcf3f", 5) + pa("M84 12 L120 22 L116 38 L80 28 Z", "#8a5a3b", 5) + ln("M82 62 L102 68 M78 78 L98 84", "#8a5a3b", 6) + ln("M138 34 l10 -10 M142 60 h16 M136 86 l12 10", "#ffffff", 6),
}
for k, v in art.items(): save(f"icons/card_{k}.svg", 200, 130, v)
