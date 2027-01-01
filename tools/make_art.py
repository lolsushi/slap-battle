"""임시 그림(SVG)을 만드는 스크립트. 진짜 그림이 생기면 assets의 파일을 바꾸면 된다."""
import os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")

def save(path, w, h, body, defs=""):
    with open(os.path.join(ROOT, path), "w", encoding="utf-8") as f:
        f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{defs}</defs>{body}</svg>')

def lin(i, *stops, x2=0, y2=1):
    s = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
    return f'<linearGradient id="{i}" x1="0" y1="0" x2="{x2}" y2="{y2}">{s}</linearGradient>'

def rad(i, *stops):
    s = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
    return f'<radialGradient id="{i}" cx="0.5" cy="0.5" r="0.5">{s}</radialGradient>'

INK = "#171233"
OUT = f'stroke="{INK}" stroke-width="7" stroke-linejoin="round" stroke-linecap="round"'

# ---------- 등불지기 (발끝이 아래 가운데) ----------
save("art/hero.svg", 440, 480, f'''
<path d="M150 455 L160 380 L200 380 L196 460 Z" fill="#2b2557" {OUT}/>
<path d="M225 460 L222 380 L262 380 L272 455 Z" fill="#2b2557" {OUT}/>
<path d="M210 165 C130 190 105 310 92 415 C150 440 270 442 318 412 C310 310 290 195 210 165 Z" fill="url(#coat)" {OUT}/>
<path d="M207 190 C190 270 192 350 200 430 L232 431 C232 350 228 270 216 190 Z" fill="#f2e6cf" opacity="0.9"/>
<path d="M105 330 C170 350 250 350 308 328 L312 352 C250 374 160 374 101 354 Z" fill="#d8543f" {OUT}/>
<path d="M268 215 C310 240 335 252 362 240 L372 262 C335 285 285 275 250 252 Z" fill="#4a5fb8" {OUT}/>
<circle cx="370" cy="250" r="15" fill="#ffd9b5" {OUT}/>
<path d="M130 245 C105 275 95 300 100 325 L128 322 C130 300 142 280 158 268 Z" fill="#3a4a9c" {OUT}/>
<ellipse cx="208" cy="142" rx="56" ry="52" fill="#ffd9b5" {OUT}/>
<path d="M232 138 v14" stroke="{INK}" stroke-width="9" stroke-linecap="round"/>
<path d="M200 138 v14" stroke="{INK}" stroke-width="9" stroke-linecap="round"/>
<path d="M210 166 q9 7 18 0" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>
<ellipse cx="186" cy="160" rx="9" ry="5" fill="#f59a86"/><ellipse cx="247" cy="160" rx="9" ry="5" fill="#f59a86"/>
<path d="M92 120 C130 95 165 30 208 22 C250 30 288 95 326 120 C270 138 145 138 92 120 Z" fill="url(#hat)" {OUT}/>
<path d="M208 24 C190 60 178 95 172 129 M208 24 C226 60 238 95 244 129" fill="none" stroke="#a9763a" stroke-width="4"/>
<path d="M372 110 L372 395" stroke="#6b4426" stroke-width="12" stroke-linecap="round"/>
<path d="M372 112 C385 92 405 92 408 116" fill="none" stroke="#6b4426" stroke-width="9" stroke-linecap="round"/>
<path d="M408 118 v14" stroke="{INK}" stroke-width="5"/>
<rect x="384" y="132" width="48" height="62" rx="18" fill="url(#lamp)" {OUT}/>
<path d="M408 146 C422 164 418 182 408 184 C398 182 394 164 408 146Z" fill="#fff6cf"/>
''', lin("coat", (0, "#5b74d6", 1), (1, "#33408f", 1)) + lin("hat", (0, "#f2c878", 1), (1, "#c98d45", 1)) + lin("lamp", (0, "#ffcf5c", 1), (1, "#ff7a2f", 1)))

# ---------- 청사초롱 도깨비 ----------
save("art/lantern.svg", 400, 440, f'''
<path d="M158 360 L150 425 L128 430 M242 360 L250 425 L272 430" fill="none" stroke="{INK}" stroke-width="20" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M158 360 L150 425 L128 430 M242 360 L250 425 L272 430" fill="none" stroke="#7d3b9b" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M140 92 C118 70 112 45 120 18 C142 32 162 55 172 84 Z M260 92 C282 70 288 45 280 18 C258 32 238 55 228 84 Z" fill="#ffe08a" {OUT}/>
<path d="M85 215 C40 220 28 255 34 290 M315 215 C360 210 372 180 366 148" fill="none" stroke="{INK}" stroke-width="22" stroke-linecap="round"/>
<path d="M85 215 C40 220 28 255 34 290 M315 215 C360 210 372 180 366 148" fill="none" stroke="#7d3b9b" stroke-width="10" stroke-linecap="round"/>
<path d="M130 100 C60 140 55 300 130 352 L270 352 C345 300 340 140 270 100 Z" fill="url(#red)" {OUT}/>
<path d="M76 226 C76 300 95 330 130 352 L270 352 C305 330 324 300 324 226 Z" fill="url(#blue)" {OUT}/>
<path d="M165 102 C140 170 140 290 165 350 M235 102 C260 170 260 290 235 350" fill="none" stroke="{INK}" stroke-width="3" opacity="0.35"/>
<rect x="122" y="84" width="156" height="24" rx="10" fill="#3a2b1e" {OUT}/>
<rect x="122" y="344" width="156" height="24" rx="10" fill="#3a2b1e" {OUT}/>
<circle cx="188" cy="186" r="46" fill="#fff7dc" {OUT}/><circle cx="176" cy="190" r="20" fill="{INK}"/><circle cx="169" cy="182" r="7" fill="#fff"/>
<path d="M140 146 L232 138" stroke="{INK}" stroke-width="13" stroke-linecap="round"/>
<path d="M118 252 C160 275 240 275 284 246 C280 315 235 330 200 330 C160 330 122 310 118 252 Z" fill="#2a0e2b" {OUT}/>
<path d="M140 262 l12 26 l14 -21 Z M236 267 l12 21 l14 -28 Z" fill="#fff7dc"/>
<path d="M170 322 C172 296 226 294 232 318 C226 345 205 385 184 376 C168 366 172 345 170 322Z" fill="#ff6f8f" {OUT}/>
''', lin("red", (0, "#ff8a5c", 1), (1, "#d63f4f", 1)) + lin("blue", (0, "#3f7fd0", 1), (1, "#27458f", 1)))

# ---------- 항아리 귀신 ----------
save("art/jar.svg", 400, 470, f'''
<path d="M150 235 C90 200 85 95 140 48 C175 15 245 18 275 55 C325 110 300 205 250 238 Z" fill="url(#ghost)" {OUT}/>
<path d="M112 150 C70 150 40 178 30 222 C52 216 60 222 66 240 C85 210 105 200 128 205 Z" fill="#bfe9ea" {OUT}/>
<path d="M292 150 C335 140 365 160 378 200 C356 198 346 206 342 224 C322 200 300 194 278 204 Z" fill="#bfe9ea" {OUT}/>
<ellipse cx="160" cy="118" rx="20" ry="27" fill="{INK}"/><ellipse cx="226" cy="116" rx="20" ry="27" fill="{INK}"/>
<circle cx="155" cy="112" r="7" fill="#8ff6ff"/><circle cx="221" cy="110" r="7" fill="#8ff6ff"/>
<ellipse cx="192" cy="180" rx="21" ry="28" fill="{INK}"/>
<path d="M132 78 l38 12 M254 74 l-38 14" stroke="{INK}" stroke-width="9" stroke-linecap="round"/>
<path d="M112 245 C40 290 50 420 122 458 L278 458 C350 420 360 290 288 245 Z" fill="url(#jar)" {OUT}/>
<path d="M62 335 C140 362 260 362 338 335" fill="none" stroke="#2b1713" stroke-width="6" opacity="0.6"/>
<path d="M100 385 q25 -28 50 0 t50 0 t50 0 t50 0" fill="none" stroke="#c98258" stroke-width="7" stroke-linecap="round"/>
<path d="M88 300 C78 325 76 345 78 362" fill="none" stroke="#e7ab83" stroke-width="10" stroke-linecap="round" opacity="0.7"/>
<rect x="96" y="222" width="208" height="34" rx="16" fill="#8a4a35" {OUT}/>
<path d="M262 258 l-14 34 l22 22 l-12 34" fill="none" stroke="#2b1713" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/>
''', lin("ghost", (0, "#eaffff", 1), (1, "#7cc3d2", 1)) + lin("jar", (0, "#8c4b36", 1), (1, "#4f2722", 1)))

# ---------- 달 삼킨 두꺼비 ----------
warts = "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#8fbf74" stroke="{INK}" stroke-width="4"/>' for x, y, r in [(118,220,13),(92,275,17),(470,215,14),(505,280,18),(210,122,10),(385,120,11),(140,165,9)])
save("art/toad.svg", 600, 520, f'''
<path d="M90 380 C10 390 5 480 40 505 L175 505 C195 450 160 390 90 380 Z M510 380 C590 390 595 480 560 505 L425 505 C405 450 440 390 510 380 Z" fill="#3f7350" {OUT}/>
<path d="M150 130 C60 170 30 330 90 440 C130 505 470 505 510 440 C570 330 540 170 450 130 C400 105 200 105 150 130 Z" fill="url(#skin)" {OUT}/>
{warts}
<circle cx="300" cy="370" r="122" fill="url(#moon)" stroke="{INK}" stroke-width="7"/>
<circle cx="262" cy="345" r="20" fill="#e0a94c" opacity="0.55"/><circle cx="330" cy="400" r="28" fill="#e0a94c" opacity="0.5"/><circle cx="345" cy="325" r="12" fill="#e0a94c" opacity="0.5"/>
<path d="M95 225 C170 262 430 262 505 225 C480 290 380 302 300 302 C220 302 120 290 95 225Z" fill="#2a1230" {OUT}/>
<path d="M150 252 l15 24 l16 -18Z M420 258 l16 18 l15 -24Z" fill="#fff7dc"/>
<circle cx="190" cy="105" r="62" fill="#5b9a63" {OUT}/><circle cx="410" cy="105" r="62" fill="#5b9a63" {OUT}/>
<circle cx="190" cy="108" r="42" fill="#ffd75e" {OUT}/><circle cx="410" cy="108" r="42" fill="#ffd75e" {OUT}/>
<rect x="160" y="100" width="58" height="17" rx="8" fill="{INK}"/><rect x="380" y="100" width="58" height="17" rx="8" fill="{INK}"/>
<path d="M135 62 L238 82 M465 62 L362 82" stroke="{INK}" stroke-width="15" stroke-linecap="round"/>
<circle cx="282" cy="196" r="5" fill="{INK}"/><circle cx="318" cy="196" r="5" fill="{INK}"/>
<path d="M95 505 q-15 -40 12 -62 M130 505 q-5 -34 12 -52 M505 505 q15 -40 -12 -62 M470 505 q5 -34 -12 -52" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>
''', lin("skin", (0, "#6fb06d", 1), (1, "#356148", 1)) + rad("moon", (0, "#fffbe0", 1), (0.7, "#ffe28a", 1), (1, "#f5b84a", 1)))

# ---------- 배경 ----------
def house(x, y, s, c):
    return (f'<g transform="translate({x} {y}) scale({s})"><path d="M-130 0 C-90 -12 -60 -55 0 -60 C60 -55 90 -12 130 0 L100 8 L-100 8 Z" fill="{c}"/>'
            f'<rect x="-88" y="6" width="176" height="110" fill="{c}"/><rect x="-60" y="35" width="42" height="42" fill="#ffb454" opacity="0.75"/><rect x="18" y="35" width="42" height="42" fill="#ffb454" opacity="0.6"/></g>')
def hang(x, y, s=1.0):
    return (f'<g transform="translate({x} {y}) scale({s})"><path d="M0 -40 V-16" stroke="#0d0a22" stroke-width="3"/><circle r="74" fill="url(#halo)"/>'
            f'<rect x="-19" y="-20" width="38" height="46" rx="15" fill="#ff9340"/><rect x="-11" y="-12" width="22" height="30" rx="10" fill="#ffd27a"/><rect x="-13" y="-24" width="26" height="6" fill="#2a1a2c"/><rect x="-13" y="24" width="26" height="6" fill="#2a1a2c"/></g>')
stars = "".join(f'<circle cx="{(i*397)%1920}" cy="{(i*i*53+i*71)%430}" r="{1+(i%3)*0.8}" fill="#fff" opacity="{0.25+(i%5)*0.12}"/>' for i in range(90))
lamps = "".join(hang(90 + i*193, 150 + [0, 38, 58, 62, 50, 50, 62, 58, 38, 0][i], 0.85) for i in range(10))
boards = "".join(f'<path d="M{960+(i-10)*90} 700 L{960+(i-10)*240} 1080" stroke="#120d2b" stroke-width="3" opacity="0.5"/>' for i in range(21))
save("art/background.svg", 1920, 1080, f'''
<rect width="1920" height="1080" fill="url(#sky)"/>{stars}
<circle cx="960" cy="250" r="330" fill="url(#mhalo)"/><circle cx="960" cy="250" r="96" fill="#fdf1c9"/><circle cx="930" cy="225" r="16" fill="#e9d6a0"/><circle cx="990" cy="280" r="22" fill="#e9d6a0"/>
<path d="M0 560 C200 420 380 520 560 450 C760 370 900 520 1120 470 C1340 400 1500 510 1700 440 C1800 410 1880 450 1920 470 V800 H0 Z" fill="#221c52"/>
<path d="M0 620 C260 540 420 610 700 570 C980 540 1200 620 1500 560 C1700 530 1820 570 1920 560 V800 H0 Z" fill="#1b1644"/>
{house(150,590,1.25,"#151136")}{house(430,610,1.0,"#171239")}{house(1560,600,1.1,"#171239")}{house(1810,585,1.3,"#151136")}{house(690,630,0.75,"#1a1541")}{house(1270,632,0.75,"#1a1541")}
<rect y="690" width="1920" height="390" fill="url(#ground)"/>{boards}<rect y="690" width="1920" height="5" fill="#5b4a92" opacity="0.6"/>
<path d="M0 105 Q960 205 1920 105" fill="none" stroke="#0d0a22" stroke-width="4"/>{lamps}
''', lin("sky", (0, "#0e0b28", 1), (0.5, "#2a2166", 1), (1, "#56337a", 1)) + lin("ground", (0, "#35296b", 1), (0.5, "#1c1543", 1), (1, "#0d0a22", 1)) + rad("halo", (0, "#ffb454", 0.55), (1, "#ffb454", 0)) + rad("mhalo", (0, "#ffeeb8", 0.5), (0.35, "#c9a6ff", 0.2), (1, "#c9a6ff", 0)))

save("art/glow.svg", 256, 256, '<circle cx="128" cy="128" r="128" fill="url(#g)"/>', rad("g", (0, "#ffffff", 1), (0.3, "#ffffff", 0.45), (1, "#ffffff", 0)))
save("art/spark.svg", 32, 32, '<circle cx="16" cy="16" r="16" fill="url(#g)"/>', rad("g", (0, "#ffffff", 1), (0.4, "#ffffff", 0.9), (1, "#ffffff", 0)))
save("art/slash.svg", 420, 420, '<path d="M30 370 C110 190 220 80 395 30 C300 130 200 250 30 370 Z" fill="#ffffff"/>')

# ---------- 작은 아이콘 ----------
FL = "M32 4 C40 18 54 26 52 42 C50 56 40 61 32 61 C22 61 12 54 12 41 C12 31 20 28 21 17 C26 20 29 24 29 29 C34 22 35 13 32 4 Z"
S = f'stroke="{INK}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"'
icons = {
 "attack": f'<path d="M50 6 L58 14 L28 44 L20 36 Z" fill="#eef1ff" {S}/><path d="M14 34 L30 50 L25 55 L9 39 Z" fill="#ff8a3d" {S}/><path d="M16 48 L6 58" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>',
 "block": f'<path d="M32 5 L56 13 C57 36 50 51 32 60 C14 51 7 36 8 13 Z" fill="#62b6ff" {S}/><path d="M32 13 V51 C20 44 15 34 15 19 Z" fill="#b5deff"/>',
 "burn": f'<path d="{FL}" fill="#ff7a2f" {S}/><path d="M32 34 C38 42 41 46 39 52 C37 56 28 56 26 52 C24 46 30 43 32 34Z" fill="#ffe08a"/>',
 "mark": f'<circle cx="32" cy="32" r="26" fill="#e0526b" {S}/><path d="M34 6 L26 24 L38 32 L26 42 L33 58" fill="none" stroke="#2a0e2b" stroke-width="6" stroke-linejoin="round"/>',
 "weak": f'<circle cx="32" cy="32" r="26" fill="#7ac9a0" {S}/><path d="M32 16 V44 M20 34 L32 47 L44 34" fill="none" stroke="#123b2a" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>',
 "power": f'<circle cx="32" cy="32" r="26" fill="#ffc24d" {S}/><path d="M32 48 V20 M20 30 L32 17 L44 30" fill="none" stroke="#5a2c00" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>',
}
for k, v in icons.items():
    save(f"icons/{k}.svg", 64, 64, v)
save("icons/app.svg", 256, 256, f'<rect width="256" height="256" rx="56" fill="#221c52"/><circle cx="128" cy="134" r="118" fill="url(#g)"/><rect x="78" y="66" width="100" height="130" rx="40" fill="#ff8a3d" {OUT}/><g transform="translate(70 76) scale(1.8)"><path d="{FL}" fill="#fff1b8"/></g><rect x="94" y="52" width="68" height="18" rx="8" fill="#3a2b1e" {OUT}/><rect x="94" y="192" width="68" height="18" rx="8" fill="#3a2b1e" {OUT}/>', rad("g", (0, "#ffb454", 0.8), (1, "#ffb454", 0)))

# ---------- 카드 그림 (200x130) ----------
W = f'stroke="{INK}" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"'
def flame(x, y, s, c="#ff7a2f"): return f'<g transform="translate({x-32*s} {y-32*s}) scale({s})"><path d="{FL}" fill="{c}" {S}/><path d="M32 34 C38 42 41 46 39 52 C37 56 28 56 26 52 C24 46 30 43 32 34Z" fill="#ffe08a"/></g>'
def lamp(x, y, r=0, s=1.0): return f'<g transform="translate({x} {y}) rotate({r}) scale({s})"><rect x="-22" y="-28" width="44" height="56" rx="17" fill="#ff8a3d" {W}/><rect x="-10" y="-15" width="20" height="30" rx="9" fill="#ffe7a3"/><rect x="-14" y="-35" width="28" height="9" rx="3" fill="#3a2b1e"/><rect x="-14" y="26" width="28" height="9" rx="3" fill="#3a2b1e"/></g>'
def arc(x, y, s=1.0, c="#fff"): return f'<path transform="translate({x} {y}) scale({s})" d="M0 60 C10 20 40 -5 90 -10 C55 10 30 30 0 60Z" fill="{c}" opacity="0.9"/>'
def stones():
    out = ""
    for r, y in enumerate([98, 72, 46]):
        for c in range(5):
            x = 22 + c*34 - (r % 2)*14
            out += f'<rect x="{x}" y="{y}" width="33" height="25" rx="8" fill="{["#9aa3cf","#8089bb","#b3bbdf"][(r+c)%3]}" {S}/>'
    return out
def burst(x, y, r, c): 
    import math
    return "".join(f'<path d="M{x+math.cos(a)*r*.35:.1f} {y+math.sin(a)*r*.35:.1f} L{x+math.cos(a)*r:.1f} {y+math.sin(a)*r:.1f}" stroke="{c}" stroke-width="5" stroke-linecap="round"/>' for a in [i*math.pi/5 for i in range(10)])
art = {
 "strike": arc(20, 50, 1.3) + lamp(138, 62, 25, 1.15),
 "guard": f'<path d="M100 14 C60 24 46 70 38 122 H162 C154 70 140 24 100 14Z" fill="#4a5fb8" {W}/><path d="M78 24 L106 76 L124 24" fill="none" stroke="#f2e6cf" stroke-width="13" stroke-linejoin="round"/><path d="M106 76 L100 122" stroke="#f2e6cf" stroke-width="10"/>',
 "spark": flame(60, 76, .8) + flame(108, 52, .65, "#ff9d3d") + flame(152, 78, .5, "#ffb84d"),
 "smash": f'<path d="M100 4 V60" stroke="#6b4426" stroke-width="13" stroke-linecap="round"/>' + lamp(100, 62, 0, 1.1) + f'<path d="M30 118 L60 100 L80 116 L100 102 L122 117 L142 99 L170 118" fill="none" stroke="#ffe08a" stroke-width="7" stroke-linejoin="round" stroke-linecap="round"/>',
 "twin": arc(10, 40, .9) + arc(95, 66, .9) + lamp(68, 62, -25, .95) + lamp(134, 62, 25, .95),
 "fireworks": burst(58, 50, 40, "#ff7a8f") + burst(140, 42, 34, "#8fe3ff") + burst(104, 92, 30, "#ffe08a"),
 "counter": f'<path d="M78 14 L122 28 C124 74 108 100 78 116 C48 100 32 74 34 28 Z" fill="#62b6ff" {W}/><path d="M104 64 H168 M148 44 L170 64 L148 84" fill="none" stroke="#fff1b8" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/>',
 "burst": burst(100, 66, 62, "#ffb454") + flame(100, 64, 1.35, "#ff5a2f"),
 "wall": stones(),
 "breath": '<path d="M26 46 H112 C140 46 138 16 116 20 M26 70 H146 C178 70 174 106 148 100 M26 94 H92 C112 94 110 120 92 116" fill="none" stroke="#d6f0ff" stroke-width="10" stroke-linecap="round"/>',
 "oil": f'<path d="M52 20 C44 48 30 54 32 78 C34 104 92 104 94 78 C96 54 82 48 76 20 Z" fill="#8a4a35" {W}/><path d="M94 46 C124 44 128 66 130 84" fill="none" stroke="#ffc24d" stroke-width="10" stroke-linecap="round"/>' + flame(140, 92, .8),
 "fan": f'<path d="M100 112 L34 46 C70 6 130 6 166 46 Z" fill="#f2e6cf" {W}/><path d="M100 112 L66 24 M100 112 L100 16 M100 112 L134 24" stroke="#d8543f" stroke-width="5"/><circle cx="100" cy="110" r="10" fill="#6b4426" {S}/>',
 "shout": f'<path d="M34 50 L84 26 V106 L34 84 Z" fill="#ffc24d" {W}/><path d="M108 46 Q122 66 108 86 M130 32 Q154 66 130 100 M152 20 Q184 66 152 112" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/>',
 "resolve": f'<circle cx="100" cy="66" r="52" fill="#ffc24d" opacity="0.28"/><path d="M100 112 C40 74 46 30 74 28 C90 27 97 40 100 48 C103 40 110 27 126 28 C154 30 160 74 100 112Z" fill="#e0526b" {W}/>' + flame(100, 62, .7, "#ffb84d"),
 "ember": f'<path d="M30 74 C50 118 150 118 170 74 C140 88 60 88 30 74Z" fill="#ffd9b5" {W}/>' + flame(100, 54, 1.0) ,
}
for k, v in art.items():
    save(f"icons/card_{k}.svg", 200, 130, v)
