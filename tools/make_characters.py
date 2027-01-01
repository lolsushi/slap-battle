"""등장인물을 관절이 있는 3D 모델로 만든다. 실행: python3 tools/make_characters.py [이름] [--shot 폴더]
관절 이름(torso, head, arm_l ...)은 scripts/actor.gd가 움직일 때 쓴다. 모두 앞(+z)을 보고 팔을 내린 자세다."""
import sys
from model_lib import *
from model_lib import _pw

INK = ("gloss_ink", "#181c24", 0.25)


def face(r, head, eye_x, eye_y, eye_r, skin, gap=0.02, lid=True, brow=(0.17, 0.03), brow_m=None, iris="#5a3a22", squash=1.12):
    """눈, 눈꺼풀, 눈썹. 눈동자(pupil)와 눈꺼풀(lid)은 따로 움직인다."""
    white = mat("eye_white", "#fbfcff", 0.12, coat=1.0)
    for s, n in ((-1, "r"), (1, "l")):  # 캐릭터 기준 왼쪽(l)이 화면에서 +x
        c = head.front(s * eye_x, eye_y, -eye_r * 0.62)
        r.joint("eye_" + n, c, "head")
        r.part("eye_" + n, ball((eye_r, eye_r * squash, eye_r * 0.92), c, white, 40))
        r.joint("pupil_" + n, c, "eye_" + n)
        z = c[2] + eye_r * 0.92
        r.part("pupil_" + n,
               ball((eye_r * 0.5, eye_r * 0.54, eye_r * 0.14), (c[0] - s * eye_r * 0.1, c[1], z - eye_r * 0.1), mat("eye_iris" + iris[1:], iris, 0.15, coat=1.0)),
               ball((eye_r * 0.3, eye_r * 0.33, eye_r * 0.12), (c[0] - s * eye_r * 0.1, c[1], z - eye_r * 0.02), mat("eye_dark", "#0b0c10", 0.08, coat=1.0)),
               ball(eye_r * 0.1, (c[0] - s * eye_r * 0.1 + eye_r * 0.16, c[1] + eye_r * 0.2, z + eye_r * 0.06), mat("eye_glint", "#ffffff", 0.1, glow=1.5), 12))
        if lid:
            r.joint("lid_" + n, c, "eye_" + n)
            k = Blob(c, (eye_r * 1.07, eye_r * squash * 1.06, eye_r * 1.02))
            r.part("lid_" + n, k.mesh(skin, 40, 28, keep=lambda x, y, z: y > c[1] + eye_r * 0.0 and True))
        by = eye_y + eye_r * squash + gap + brow[1]
        bc = head.front(s * eye_x, by, 0.02)
        r.joint("brow_" + n, bc, "head")
        pts = [head.front(s * (eye_x + d * brow[0]), by + h, 0.018) for d, h in ((-0.62, -0.012), (-0.1, 0.018), (0.62, -0.005))]
        r.part("brow_" + n, tube(pts, [brow[1] * 1.0, brow[1] * 1.15, brow[1] * 0.45], brow_m, flat=0.7))


def mouths(r, head, y, w, lip, teeth=True, fangs=False, sizes=None):
    """입 모양 세 가지를 만들고 하나만 보여준다: calm(다문 입), open(외치는 입), grit(악문 입)."""
    dark, tongue = mat("mouth_dark", "#3a0f18", 0.5), mat("gloss_tongue", "#e8697a", 0.25, coat=0.6)
    tooth = mat("gloss_tooth", "#fffdf5", 0.2, coat=0.6)
    for n in ("calm", "open", "grit"): r.joint("mouth_" + n, head.front(0, y), "head")
    F = lambda x, yy, o=0.008: head.front(x, yy, o)
    r.part("mouth_calm", tube([F(-w * 0.62, y - w * 0.05), F(-w * 0.2, y + w * 0.03), F(w * 0.25, y + w * 0.03), F(w * 0.62, y - w * 0.07)], [0.008, 0.013, 0.013, 0.008], lip, seg=12))
    def shape(n, hw, top, bot, teeth_h):
        up = lambda x: y + top * (1 - (x / hw) ** 2) ** 0.5 if abs(x) < hw else y
        half = lambda yy, s: s * hw * max(0.02, 1 - abs((yy - y) / (top if yy > y else bot)) ** 2.2) ** 0.5
        p = [head.patch(lambda yy: half(yy, -1), lambda yy: half(yy, 1), y - bot * 0.995, y + top * 0.995, dark, 0.004, 0.006, 20, 20)]
        edge = [F(half(y + top * math.sin(a), 1) * (1 if math.cos(a) >= 0 else -1), y + (top if math.sin(a) > 0 else bot) * 0.995 * math.sin(a), 0.006) for a in [math.tau * i / 36 for i in range(36)]]
        p.append(tube(edge, 0.013, lip, seg=10, steps=2, closed=True, cap=False))
        if n == "open":
            p.append(head.patch(lambda yy: half(yy, -1) * 0.8, lambda yy: half(yy, 1) * 0.8, y + top - teeth_h, y + top * 0.86, tooth, 0.012, 0.014, 16, 6))
            p.append(ball((hw * 0.55, bot * 0.42, 0.03), F(0, y - bot * 0.62, 0.0), tongue))
        else:
            for k, (a, b) in enumerate(((0.06, 0.82), (-0.82, -0.06))):
                p.append(head.patch(lambda yy: half(yy, -1) * 0.9, lambda yy: half(yy, 1) * 0.9, y + min(a, b) * (top if k == 0 else bot), y + max(a, b) * (top if k == 0 else bot), tooth, 0.012, 0.014, 16, 6))
            for k in range(-2, 3): p.append(tube([F(k * hw * 0.3, y - bot * 0.7, 0.021), F(k * hw * 0.3, y + top * 0.7, 0.021)], 0.003, mat("mouth_line", "#8d7f78", 0.6), seg=6))
        if fangs:
            for s in (-1, 1):
                a = F(s * hw * 0.58, y + top * 0.55, 0.014)
                p.append(tube([a, (a[0], a[1] - top * 0.55, a[2] + 0.006), (a[0] - s * 0.004, a[1] - top * 1.05, a[2] + 0.004)], [0.032, 0.022, 0.004], tooth, seg=12))
        r.part("mouth_" + n, *p)
    sz = sizes or ((0.62, 0.35, 0.75), (0.68, 0.32, 0.32))
    shape("open", w * sz[0][0], w * sz[0][1], w * sz[0][2], w * 0.2)
    shape("grit", w * sz[1][0], w * sz[1][1], w * sz[1][2], 0)


def hand(r, joint, at, s, m, k=1.0, point=False, cuff=None):
    """손가락이 아래를 보는 손. s는 좌우(+1은 캐릭터의 왼손)."""
    x, y, z = at
    p = [Blob((x, y - 0.065 * k, z), (0.05 * k, 0.078 * k, 0.07 * k), (0.9, 0.85)).mesh(m, 28, 18)]
    for i in range(4):
        fz = z + (0.05 - i * 0.033) * k
        L = (0.1, 0.115, 0.108, 0.085)[i] * k
        curl = 0.75 if point and i > 0 else 0.12
        a = (x, y - 0.12 * k, fz)
        mid = (x - s * L * curl * 0.35, y - 0.12 * k - L * 0.55, fz * 1.0)
        end = (x - s * L * curl * 1.1, y - 0.12 * k - L * (1.25 if point and i == 0 else 0.95 - curl * 0.75), fz)
        p.append(tube([a, mid, end], [0.021 * k, 0.02 * k, 0.017 * k], m, seg=12))
    p.append(tube([(x - s * 0.01, y - 0.035 * k, z + 0.05 * k), (x - s * 0.035 * k, y - 0.085 * k, z + 0.085 * k), (x - s * 0.04 * k, y - 0.13 * k, z + 0.088 * k)], [0.024 * k, 0.022 * k, 0.018 * k], m, seg=12))
    r.part(joint, *p)


def shoe(r, joint, x, m, sole, k=1.0, lace=None):
    up = Blob((x, 0.085 * k, 0.06 * k), (0.095 * k, 0.085 * k, 0.185 * k), (0.8, 0.9), lambda t: (1 - 0.12 * t, 1 - 0.3 * max(0, t), -0.045 * k * max(0, t)))
    r.part(joint, up.mesh(m, 32, 20), Blob((x, 0.03 * k, 0.06 * k), (0.105 * k, 0.03 * k, 0.2 * k), (0.4, 0.9)).mesh(sole, 32, 12))
    if lace:
        for i in range(3):
            z = (0.1 + i * 0.035) * k
            r.part(joint, tube([(x - 0.045 * k, (0.15 - i * 0.014) * k, z), (x, (0.166 - i * 0.015) * k, z + 0.006), (x + 0.045 * k, (0.15 - i * 0.014) * k, z)], 0.007 * k, lace, seg=8))


def limbs(r, arm, leg):
    """팔다리 관절: 어깨-팔꿈치, 골반-무릎."""
    for s, n in ((1, "l"), (-1, "r")):
        r.joint("arm_" + n, (s * arm[0], arm[1], arm[4] if len(arm) > 4 else 0), "torso")
        r.joint("fore_" + n, (s * arm[0], arm[2], arm[4] if len(arm) > 4 else 0), "arm_" + n)
        r.joint("leg_" + n, (s * leg[0], leg[1], 0), "hips")
        r.joint("shin_" + n, (s * leg[0], leg[2], 0), "leg_" + n)


# ------------------------------------------------------------------ 김대리
def hero():
    r = Rig()
    skin, blush = mat("skin_hero", "#f3bd97", 0.48), mat("skin_blush", "#f2ab8b", 0.5)
    hair, shirt = mat("hair_hero", "#38241a", 0.42), mat("cloth_shirt", "#f4f6fa", 0.8)
    pants, white = mat("cloth_pants", "#33435c", 0.85), mat("rubber_white", "#f3f3ef", 0.55)
    bag, strap = mat("cloth_bag", "#f08a24", 0.75), mat("cloth_strap", "#c4661a", 0.8)
    tie, ink, steel = mat("cloth_tie", "#1fa08e", 0.5), mat(*INK), mat("metal_steel", "#c8ced6", 0.25, 1.0)
    r.joint("hips", (0, 0.92, 0)); r.joint("torso", (0, 0.95, 0), "hips"); r.joint("head", (0, 1.5, 0.01), "torso")
    r.scale["head"] = 1.16
    limbs(r, (0.335, 1.4, 1.13), (0.135, 0.88, 0.5))
    # 다리
    r.part("hips", Blob((0, 0.92, 0), (0.262, 0.14, 0.2), (0.75, 0.9)).mesh(pants), ring((0, 1.0, 0), 0.255, 0.022, mat("leather_belt", "#3b2417", 0.4), "y", 0.78), box((0.06, 0.05, 0.02), (0, 1.0, 0.212), steel, 0.006))
    for s, n in ((1, "l"), (-1, "r")):
        x = s * 0.135
        r.part("leg_" + n, tube([(x, 0.9, 0), (x, 0.7, 0.006), (x, 0.5, 0)], [0.128, 0.118, 0.1], pants))
        r.part("shin_" + n, tube([(x, 0.5, 0), (x, 0.34, -0.006), (x, 0.17, 0)], [0.1, 0.094, 0.092], pants), ring((x, 0.17, 0), 0.09, 0.017, pants, "y"),
               tube([(x, 0.16, 0), (x, 0.1, 0)], 0.055, mat("cloth_sock", "#ffcf3f", 0.85)))
        shoe(r, "shin_" + n, x, white, mat("rubber_sole", "#e9694b", 0.6), 1.0, mat("cloth_lace", "#e9694b", 0.8))
    # 몸통
    body = Blob((0, 1.21, 0), (0.315, 0.3, 0.222), (0.78, 0.9), lambda t: (1 - 0.1 * max(0, -t) - 0.1 * max(0, t) ** 2, 1 - 0.05 * t, 0.012 * (1 - t * t)))
    r.part("torso", body.mesh(shirt, 64, 40))
    r.part("torso", body.patch(lambda y: -0.021, lambda y: 0.021, 0.95, 1.44, shirt, 0.006, 0.01, 4, 20))
    for i in range(5): r.part("torso", ball((0.011, 0.011, 0.006), body.front(0.0, 1.0 + i * 0.07, 0.014), mat("gloss_button", "#cfd6de", 0.3, coat=0.5), 12))
    r.part("torso", body.patch(lambda y: 0.085, lambda y: 0.2, 1.22, 1.33, shirt, 0.008, 0.014, 8, 8), tube([(0, 1.42, 0), (0, 1.53, 0.005)], [0.105, 0.1], skin))
    for s in (-1, 1):  # 옷깃
        r.part("torso", mesh([(s * 0.012, 1.475, 0.155), (s * 0.15, 1.535, 0.05), (s * 0.175, 1.47, 0.085), (s * 0.085, 1.375, 0.222)], [(0, 1, 2, 3)], shirt, thick=0.016, bevel=0.005),
               mesh([(s * 0.15, 1.535, 0.05), (s * 0.13, 1.545, -0.1), (s * 0.15, 1.47, -0.11), (s * 0.175, 1.47, 0.085)], [(0, 1, 2, 3)], shirt, thick=0.016, bevel=0.005),
               mesh([(s * 0.13, 1.545, -0.1), (0, 1.55, -0.135), (0, 1.47, -0.15), (s * 0.15, 1.47, -0.11)], [(0, 1, 2, 3)], shirt, thick=0.016, bevel=0.005))
    r.joint("tie", (0, 1.44, 0.215), "torso")
    r.part("tie", Blob((0, 1.432, 0.205), (0.04, 0.036, 0.028), (0.6, 0.7), lambda t: (0.8 + 0.25 * t, 1, 0)).mesh(tie, 24, 16),
           body.patch(lambda y: -(0.034 + 0.03 * (1.4 - y) / 0.4) * min(1, (y - 0.985) / 0.05 + 0.02), lambda y: (0.034 + 0.03 * (1.4 - y) / 0.4) * min(1, (y - 0.985) / 0.05 + 0.02), 0.985, 1.41, tie, 0.022, 0.014, 8, 24))
    for i in range(4):
        y = 1.07 + i * 0.085
        r.part("tie", body.patch(lambda yy, y=y: -0.046 if False else -(0.03 + 0.03 * (1.4 - yy) / 0.4), lambda yy: (0.03 + 0.03 * (1.4 - yy) / 0.4), y, y + 0.02, mat("cloth_tie2", "#ffe08a", 0.5), 0.031, 0.004, 8, 2))
    # 사원증
    r.joint("badge", (0.1, 1.3, 0.24), "torso")
    lan = mat("cloth_lanyard", "#3f74d1", 0.6)
    r.part("torso", tube([(-0.1, 1.5, 0.06), body.front(-0.09, 1.38, 0.02), body.front(0.02, 1.2, 0.045)], 0.008, lan, seg=8), tube([(0.12, 1.5, 0.06), body.front(0.14, 1.38, 0.02), body.front(0.13, 1.2, 0.03)], 0.008, lan, seg=8))
    bx, by, bz = body.front(0.125, 1.12, 0.03)
    r.part("badge", box((0.105, 0.145, 0.012), (bx, by, bz), mat("gloss_card", "#ffffff", 0.2, coat=1.0), 0.006, (0, 20, 0)), box((0.045, 0.05, 0.006), (bx + 0.002, by + 0.022, bz + 0.009), mat("gloss_photo", "#9fd6ee", 0.3), 0.003, (0, 20, 0)), box((0.07, 0.012, 0.006), (bx + 0.002, by - 0.03, bz + 0.009), lan, 0.002, (0, 20, 0)))
    # 가방
    r.joint("bag", (0, 1.38, -0.2), "torso")
    pack = Blob((0, 1.18, -0.36), (0.27, 0.32, 0.17), (0.55, 0.55), lambda t: (1 - 0.08 * t, 1 - 0.12 * t, 0))
    r.part("bag", pack.mesh(bag, 56, 36), Blob((0, 1.06, -0.52), (0.19, 0.14, 0.06), (0.5, 0.5)).mesh(bag, 40, 20),
           tube([(-0.17, 1.12, -0.572), (0, 1.125, -0.582), (0.17, 1.12, -0.572)], 0.009, steel, seg=8), ring((0, 1.5, -0.33), 0.06, 0.017, strap, "z"),
           tube([(-0.265, 1.24, -0.38), (-0.2, 1.4, -0.5), (0, 1.44, -0.53), (0.2, 1.4, -0.5), (0.265, 1.24, -0.38)], 0.009, steel, seg=8), box((0.02, 0.07, 0.012), (0.1, 1.07, -0.59), strap, 0.005),
           tube([(0.28, 0.95, -0.36), (0.3, 1.02, -0.36), (0.3, 1.2, -0.36), (0.29, 1.24, -0.36)], [0.05, 0.052, 0.05, 0.025], mat("gloss_bottle", "#4fc3b0", 0.12, coat=1.0)))
    for s in (-1, 1):
        r.part("torso", tube([(s * 0.18, 1.44, -0.17), (s * 0.195, 1.525, -0.05), (s * 0.2, 1.48, 0.1), body.front(s * 0.215, 1.34, 0.014), body.front(s * 0.235, 1.15, 0.016), (s * 0.29, 1.03, 0.02), (s * 0.24, 0.98, -0.2)], 0.034, strap, flat=0.42, seg=14))
    # 팔
    for s, n in ((1, "l"), (-1, "r")):
        x = s * 0.335
        r.part("arm_" + n, tube([(s * 0.285, 1.415, 0), (x, 1.37, 0), (x, 1.25, 0), (x, 1.13, 0)], [0.098, 0.1, 0.094, 0.09], shirt), ring((x, 1.12, 0), 0.084, 0.02, shirt, "y"))
        r.part("fore_" + n, tube([(x, 1.15, 0), (x, 1.02, 0), (x, 0.9, 0)], [0.066, 0.064, 0.048], skin))
        hand(r, "fore_" + n, (x, 0.89, 0), s, skin, 1.12)
    r.part("fore_l", ring((0.335, 0.92, 0), 0.051, 0.014, mat("leather_watch", "#20242c", 0.4), "y"), Blob((0.392, 0.92, 0), (0.014, 0.036, 0.036), (0.5, 0.9)).mesh(steel, 24, 12))
    # 머리
    head = Blob((0, 1.93, 0.02), (0.385, 0.42, 0.365), (0.9, 0.92), lambda t: (1 - 0.17 * max(0, -t) ** 1.6, 1 - 0.1 * max(0, -t) ** 2, 0.02 * max(0, -t)))
    r.part("head", head.mesh(skin, 72, 48))
    for s in (-1, 1):
        r.part("head", Blob((s * 0.385, 1.89, 0.0), (0.05, 0.085, 0.065), (1, 1)).mesh(skin, 24, 16), ball((0.02, 0.045, 0.034), (s * 0.418, 1.89, 0.014), blush, 16), ball((0.062, 0.036, 0.012), head.front(s * 0.235, 1.77, -0.007), blush, 24))
    r.part("head", ball((0.036, 0.032, 0.04), head.front(0, 1.825, 0.008), skin, 24))
    face(r, head, 0.15, 1.915, 0.102, skin, 0.03, True, (0.16, 0.026), hair)
    mouths(r, head, 1.69, 0.17, mat("skin_lip", "#c9755f", 0.45))
    for s in (-1, 1):  # 안경
        c = head.front(s * 0.152, 1.91, 0.05)
        r.part("head", ring(c, 0.137, 0.0135, ink, "z", 0.95, 0.86), tube([(c[0] + s * 0.13, 1.93, c[2] - 0.01), (s * 0.37, 1.93, 0.2), (s * 0.405, 1.92, 0.0)], 0.011, ink, seg=10))
    r.part("head", tube([(-0.024, 1.935, head.front(0, 1.93, 0.062)[2]), (0, 1.945, head.front(0, 1.93, 0.07)[2]), (0.024, 1.935, head.front(0, 1.93, 0.062)[2])], 0.011, ink, seg=10))
    # 머리카락: 바탕 + 결을 따라 흐르는 가닥
    cap = Blob((0, 1.98, -0.012), (0.405, 0.43, 0.4), (0.92, 0.95))
    line = lambda x, z: 2.12 + 0.06 * abs(x) / 0.4 if z > 0.2 else 2.12 - (0.2 - z) * 0.75
    r.part("head", cap.mesh(hair, 72, 48, keep=lambda x, y, z: y > line(x, z)))
    rnd = random.Random(4)
    for i in range(64):
        a = math.tau * i / 64 + rnd.uniform(-0.05, 0.05)
        sx, cz = math.sin(a), math.cos(a)
        frontal = max(0, cz)
        y_end = 2.07 + 0.09 * rnd.random() if cz > 0.35 else 1.86 - 0.14 * max(0, -cz) + 0.05 * rnd.random()
        if abs(sx) > 0.75 and abs(cz) < 0.6: y_end = 1.9 + 0.05 * rnd.random()
        sweep = 0.24 * frontal
        back = max(0, -cz - 0.1); y_end -= 0.1 * back
        mid = (0.33 * sx + sweep * 0.35, 2.335, 0.32 * cz - 0.01)
        end = ((0.415 + 0.02 * rnd.random() - 0.13 * back) * sx + sweep, y_end, (0.41 + 0.03 * frontal - 0.13 * back) * cz)
        r.part("head", tube([(0.04 + 0.07 * sx, 2.435, -0.05 + 0.07 * cz), mid, (0.425 * sx + sweep * 0.75, 2.15, 0.42 * cz), end], [0.04, 0.062, 0.056, 0.008], hair, seg=10, flat=0.6, steps=4))
    for k, (dx, h, c) in enumerate(((0.05, 0.13, 0.12), (-0.02, 0.1, -0.1), (0.1, 0.08, 0.05))):
        r.part("head", tube([(dx * 0.5, 2.41, -0.05), (dx, 2.43 + h * 0.8, -0.04), (dx + c, 2.43 + h, -0.01)], [0.03, 0.022, 0.005], hair, seg=10))
    return r


# ------------------------------------------------------------------ 팀장님
def boss():
    r = Rig()
    skin, blush = mat("skin_boss", "#eba883", 0.46), mat("skin_bossred", "#e99e7c", 0.48)
    suit, suit2 = mat("cloth_suit", "#46536b", 0.82), mat("cloth_lapel", "#39455b", 0.8)
    shirt, tie, tie2 = mat("cloth_bshirt", "#f2f5fb", 0.75), mat("cloth_btie", "#cf2f2c", 0.42), mat("cloth_btie2", "#ffc93a", 0.45)
    hair, ink, gold = mat("hair_boss", "#2a2d33", 0.4), mat(*INK), mat("metal_gold", "#e9b949", 0.22, 1.0)
    leather = mat("leather_shoe", "#4a2415", 0.25, coat=0.8)
    r.joint("hips", (0, 0.72, 0)); r.joint("torso", (0, 0.78, 0), "hips"); r.joint("head", (0, 1.72, 0.08), "torso")
    r.scale["head"] = 1.14
    limbs(r, (0.6, 1.52, 1.17), (0.22, 0.68, 0.38))
    r.part("hips", Blob((0, 0.74, 0), (0.43, 0.17, 0.36), (0.8, 0.95)).mesh(mat("cloth_slacks", "#323c4e", 0.85)))
    for s, n in ((1, "l"), (-1, "r")):
        x = s * 0.22
        sl = mat("cloth_slacks", "#323c4e", 0.85)
        r.part("leg_" + n, tube([(x, 0.7, 0), (x, 0.38, 0)], [0.2, 0.155], sl)); r.part("shin_" + n, tube([(x, 0.38, 0), (x, 0.14, 0)], [0.155, 0.14], sl), ring((x, 0.135, 0), 0.13, 0.024, sl, "y"))
        shoe(r, "shin_" + n, x, leather, mat("rubber_black", "#15161a", 0.5), 1.35)
    body = Blob((0, 1.17, 0), (0.63, 0.57, 0.55), (0.88, 0.98), lambda t: (1 - 0.22 * max(0, t) ** 1.5, 1 - 0.34 * max(0, t) ** 1.3, 0.05 * (1 - t * t)))
    r.part("torso", body.mesh(suit, 80, 52))
    v = lambda y: 0.02 + 0.235 * max(0, (y - 1.0) / 0.68) ** 0.9
    r.part("torso", body.patch(lambda y: -v(y), v, 1.0, 1.685, shirt, 0.004, 0.012, 20, 30))
    for s in (-1, 1):  # 깃
        L = lambda y, s=s: v(y) - 0.008
        W = lambda y: v(y) + (0.13 * min(1, (1.5 - y) / 0.05 if y > 1.45 else 1) if y < 1.5 else 0.0) * min(1, (y - 0.99) / 0.2) + (0.09 if y >= 1.5 else 0)
        lo, hi = (L, W) if s > 0 else ((lambda y: -W(y)), (lambda y: -L(y)))
        r.part("torso", body.patch(lo, hi, 1.0, 1.68, suit2, 0.02, 0.022, 10, 40))
        r.part("torso", body.patch((lambda y: 0.27) if s > 0 else (lambda y: -0.47), (lambda y: 0.47) if s > 0 else (lambda y: -0.27), 0.92, 0.97, suit2, 0.014, 0.02, 10, 4))
        r.part("torso", mesh([(s * 0.01, 1.66, 0.33), (s * 0.2, 1.75, 0.17), (s * 0.235, 1.67, 0.22), (s * 0.11, 1.555, 0.4)], [(0, 1, 2, 3)], shirt, thick=0.02, bevel=0.006))
    for y in (0.97, 0.84): r.part("torso", ball((0.026, 0.026, 0.012), body.front(0.0, y, 0.01), gold, 20))
    r.part("torso", body.patch(lambda y: -0.004, lambda y: 0.004, 0.68, 0.99, ink, 0.004, 0.004, 2, 20), tube([(0, 1.6, 0.05), (0, 1.75, 0.08)], [0.21, 0.2], skin),
           body.patch(lambda y: 0.3, lambda y: 0.43, 1.33, 1.345, suit2, 0.012, 0.014, 8, 2), mesh([body.front(0.32, 1.34, 0.014), body.front(0.35, 1.41, 0.02), body.front(0.38, 1.345, 0.014), body.front(0.4, 1.4, 0.02), body.front(0.42, 1.34, 0.014)], [(0, 1, 2), (2, 3, 4)], tie, thick=0.008))
    r.joint("tie", (0, 1.6, 0.38), "torso")
    tw = lambda y: (0.05 + 0.045 * (1.58 - y) / 0.5) * min(1, max(0.03, (y - 0.985) / 0.07))
    r.part("tie", Blob((0, 1.585, body.front(0, 1.585, 0.03)[2]), (0.058, 0.05, 0.036), (0.6, 0.7), lambda t: (0.8 + 0.25 * t, 1, 0)).mesh(tie, 24, 16), body.patch(lambda y: -tw(y), tw, 0.985, 1.56, tie, 0.026, 0.018, 10, 36))
    for i in range(5):
        y = 1.08 + i * 0.09
        pts = [body.front(x, y + x * 0.55, 0.037) for x in [(-1 + k / 4) * tw(y) * 0.95 for k in range(9)]]
        r.part("tie", tube(pts, 0.012, tie2, seg=8, flat=0.3))
    for s, n in ((1, "l"), (-1, "r")):
        x = s * 0.6
        r.part("arm_" + n, tube([(s * 0.47, 1.53, 0), (x, 1.46, 0), (x, 1.3, 0), (x, 1.17, 0)], [0.17, 0.168, 0.148, 0.135], suit))
        r.part("fore_" + n, tube([(x, 1.17, 0), (x, 1.02, 0), (x, 0.87, 0)], [0.135, 0.122, 0.112], suit), ring((x, 0.865, 0), 0.098, 0.016, suit2, "y"), tube([(x, 0.88, 0), (x, 0.835, 0)], [0.086, 0.085], shirt), ball((0.012, 0.012, 0.012), (x + s * 0.1, 0.93, 0.05), gold, 12))
        hand(r, "fore_" + n, (x, 0.83, 0), s, skin, 1.55, point=(n == "r"))
    r.part("fore_r", ring((-0.6, 0.845, 0), 0.092, 0.019, gold, "y"), Blob((-0.7, 0.845, 0), (0.02, 0.05, 0.05), (0.5, 0.9)).mesh(mat("gloss_dial", "#ffffff", 0.1, coat=1.0), 24, 12))
    # 서류철
    r.joint("prop", (0.6, 0.7, 0.03), "fore_l")
    r.part("prop", box((0.035, 0.5, 0.38), (0.545, 0.57, 0.06), mat("paper_folder", "#e3b15c", 0.8), 0.008), box((0.025, 0.48, 0.36), (0.57, 0.585, 0.06), mat("paper_white", "#fbfbf6", 0.85), 0.003))
    # 머리
    head = Blob((0, 2.1, 0.1), (0.42, 0.44, 0.4), (0.86, 0.92), lambda t: (1.0 + 0.1 * max(0, -t) ** 1.2 - 0.12 * max(0, t), 1 + 0.04 * max(0, -t) - 0.06 * max(0, t), 0.01))
    r.part("head", head.mesh(skin, 80, 52), Blob((0, 1.745, 0.16), (0.33, 0.1, 0.27), (1, 0.95)).mesh(skin, 48, 20))
    r.part("head", Blob((0, 2.04, head.front(0, 2.04)[2] + 0.055), (0.095, 0.082, 0.1)).mesh(skin, 32, 20))
    for s in (-1, 1):
        r.part("head", ball((0.045, 0.042, 0.05), (s * 0.075, 2.015, head.front(0.07, 2.02)[2] + 0.025), skin, 20), Blob((s * 0.43, 2.07, 0.06), (0.06, 0.105, 0.08)).mesh(skin, 24, 16), ball((0.024, 0.055, 0.042), (s * 0.472, 2.07, 0.08), blush, 16), ball((0.095, 0.065, 0.02), head.front(s * 0.27, 1.965, -0.012), blush, 24))
    face(r, head, 0.165, 2.165, 0.098, skin, 0.02, True, (0.2, 0.043), hair, "#3b2a1c", 1.0)
    mouths(r, head, 1.845, 0.3, mat("skin_blip", "#a84e40", 0.45), sizes=((0.66, 0.24, 0.52), (0.7, 0.2, 0.22)))
    for s in (-1, 1):
        c = head.front(s * 0.168, 2.155, 0.06)
        r.part("head", ring(c, 0.138, 0.0165, ink, "z", 0.78, 0.55), tube([(c[0] + s * 0.135, 2.18, c[2] - 0.01), (s * 0.41, 2.18, 0.28), (s * 0.44, 2.16, 0.06)], 0.014, ink, seg=10))
        rnd = random.Random(7 + s)
        for i in range(20):  # 옆머리
            k = i / 19
            z0 = 0.2 - 0.44 * k
            r.part("head", tube([(s * (0.375 - 0.1 * max(0, k - 0.55)), 2.24 + 0.03 * rnd.random(), z0), (s * (0.425 - 0.12 * max(0, k - 0.55)), 2.2, z0 - 0.05), (s * (0.44 - 0.15 * max(0, k - 0.5)), 2.11, z0 - 0.07), (s * (0.455 - 0.16 * max(0, k - 0.5)), 2.02 + 0.03 * rnd.random() - 0.1 * k, z0 - 0.09)], [0.016, 0.036, 0.034, 0.004], hair, seg=10, flat=0.7, steps=4))
    r.part("head", tube([(-0.02, 2.13, head.front(0, 2.15, 0.085)[2]), (0, 2.145, head.front(0, 2.15, 0.09)[2]), (0.02, 2.13, head.front(0, 2.15, 0.085)[2])], 0.014, ink, seg=10))
    for i in range(7):  # 소중한 몇 가닥
        z = 0.24 - i * 0.055
        r.part("head", tube([(-0.36, 2.33, z - 0.04), (-0.2, 2.5, z), (0.05, 2.56 + 0.012 * (i % 3), z + 0.01), (0.25, 2.49, z), (0.35, 2.38, z - 0.02)], [0.008, 0.013, 0.013, 0.011, 0.004], hair, seg=8))
    return r


# ------------------------------------------------------------------ 메신저 알림
def messenger():
    r = Rig()
    skin, deep = mat("gloss_bubble", "#7f6bf0", 0.28, coat=1.0), mat("gloss_bubble2", "#5b46cf", 0.3, coat=1.0)
    glove, red, white = mat("rubber_glove", "#fafafa", 0.45), mat("gloss_red", "#ef3038", 0.18, coat=1.0), mat("gloss_text", "#ffffff", 0.3)
    r.joint("hips", (0, 0.5, 0)); r.joint("torso", (0, 0.55, 0), "hips"); r.joint("head", (0, 0.9, 0), "torso")
    limbs(r, (0.79, 1.22, 0.99), (0.24, 0.5, 0.29))
    b = Blob((0, 1.28, 0), (0.83, 0.66, 0.3), (0.42, 0.42), lambda t: (1, 1, 0))
    r.part("head", b.mesh(skin, 128, 80))
    r.part("head", tube([(-0.38, 0.75, 0.0), (-0.44, 0.58, 0.02), (-0.56, 0.38, 0.06)], [0.19, 0.12, 0.012], skin, flat=0.85))
    rim = [(0.845 * _pw(math.cos(a), 0.42), 1.28 + 0.675 * _pw(math.sin(a), 0.42), 0) for a in [math.tau * i / 96 for i in range(96)]]
    r.part("head", tube(rim, 0.05, deep, seg=14, steps=1, closed=True, cap=False))
    face(r, b, 0.31, 1.47, 0.185, skin, 0.0, True, (0.24, 0.05), mat("gloss_brow", "#2b1f78", 0.3, coat=0.6), "#ff5a3c")
    mouths(r, b, 1.02, 0.56, deep, fangs=True, sizes=((0.8, 0.22, 0.45), (0.78, 0.2, 0.22)))
    r.joint("badge", (0.72, 1.86, 0.16), "head")
    r.part("badge", Blob((0.72, 1.86, 0.18), (0.25, 0.25, 0.13), (0.8, 1)).mesh(red, 48, 28), text("99+", 0.22, (0.72, 1.855, 0.305), white, 0.003, "assets/fonts/BlackHanSans.ttf"))
    for s, n in ((1, "l"), (-1, "r")):
        x = s * 0.79
        r.part("arm_" + n, tube([(x, 1.22, 0), (x + s * 0.03, 1.1, 0), (x, 0.99, 0)], 0.055, deep)); r.part("fore_" + n, tube([(x, 0.99, 0), (x, 0.78, 0)], 0.053, deep), ring((x, 0.775, 0), 0.066, 0.03, glove, "y"))
        hand(r, "fore_" + n, (x, 0.765, 0), s, glove, 1.75)
        x = s * 0.24
        r.part("leg_" + n, tube([(x, 0.62, 0), (x, 0.29, 0)], 0.06, deep)); r.part("shin_" + n, tube([(x, 0.29, 0), (x, 0.1, 0)], 0.058, deep))
        shoe(r, "shin_" + n, x, red, mat("rubber_white", "#f3f3ef", 0.55), 1.35, glove)
    return r


# ------------------------------------------------------------------ 야근 서류탑
def papers():
    r = Rig()
    rnd = random.Random(11)
    sheet = [mat("paper_white", "#fbfaf4", 0.85), mat("paper_grey", "#e6ecf1", 0.85), mat("paper_cream", "#f4e9cf", 0.85)]
    col = [mat("paper_blue", "#3f78c9", 0.6), mat("paper_red", "#dd4a41", 0.6), mat("paper_teal", "#2ea392", 0.6), mat("paper_yellow", "#f4b93a", 0.6)]
    steel, dark, rubber = mat("metal_steel", "#c8ced6", 0.25, 1.0), mat(*INK), mat("rubber_black", "#15161a", 0.5)
    r.joint("hips", (0, 0.3, 0)); r.joint("torso", (0, 0.34, 0), "hips"); r.joint("head", (0, 1.2, -0.36), "torso")
    # 바퀴 달린 수레
    r.part("hips", box((1.25, 0.06, 0.95), (0, 0.27, 0), mat("metal_cart", "#4b8fd0", 0.35, 0.3), 0.02), tube([(-0.66, 0.28, -0.42), (-0.7, 1.0, -0.5), (-0.7, 1.35, -0.52)], 0.025, steel, seg=12), tube([(0.66, 0.28, -0.42), (0.7, 1.0, -0.5), (0.7, 1.35, -0.52)], 0.025, steel, seg=12), tube([(-0.7, 1.35, -0.52), (0, 1.37, -0.53), (0.7, 1.35, -0.52)], 0.032, rubber, seg=12))
    for x in (-0.5, 0.5):
        for z in (-0.34, 0.34):
            r.part("hips", Blob((x, 0.1, z), (0.035, 0.1, 0.1), (0.5 if False else 1, 0.9)).mesh(rubber, 24, 20), box((0.05, 0.14, 0.03), (x + 0.05, 0.17, z), steel, 0.005))
    def stack(joint, y, top, w, d):
        while y < top:
            kind = rnd.random()
            tw, off = rnd.uniform(-7, 7), (rnd.uniform(-0.035, 0.035), rnd.uniform(-0.03, 0.03))
            if kind < 0.16:  # 파일철
                h = rnd.uniform(0.05, 0.075); c = rnd.choice(col)
                r.part(joint, box((w + 0.05, 0.012, d + 0.03), (off[0], y + 0.006, off[1]), c, 0.004, (0, tw, 0)), box((w, h - 0.024, d - 0.01), (off[0], y + h / 2, off[1]), sheet[0], 0.003, (0, tw, 0)), box((w + 0.05, 0.012, d + 0.03), (off[0], y + h - 0.006, off[1]), c, 0.004, (0, tw, 0)))
                y += h
            else:
                for _ in range(rnd.randint(2, 4)):
                    h = rnd.uniform(0.012, 0.03)
                    r.part(joint, box((w * rnd.uniform(0.95, 1.02), h * 0.93, d * rnd.uniform(0.95, 1.02)), (off[0] + rnd.uniform(-0.012, 0.012), y + h / 2, off[1] + rnd.uniform(-0.012, 0.012)), rnd.choice(sheet[:2] + sheet), 0.003, (0, tw + rnd.uniform(-2.5, 2.5), 0)))
                    y += h
            if rnd.random() < 0.45:
                s = rnd.choice((-1, 1)); r.part(joint, box((0.13, 0.006, 0.08), (rnd.uniform(-0.4, 0.4), y - 0.01, d / 2 + 0.03), rnd.choice(col), 0.002, (0, rnd.uniform(-12, 12), 0)))
        return y
    stack("torso", 0.31, 1.1, 1.0, 0.76)
    # 입: 벌어지는 틈과 종이 이빨
    r.part("torso", box((0.92, 0.1, 0.66), (0, 1.12, -0.03), mat("mouth_dark", "#3a0f18", 0.5), 0.02), ball((0.24, 0.045, 0.2), (0, 1.165, 0.2), mat("gloss_tongue", "#e8697a", 0.25, coat=0.6)))
    tooth = mat("paper_tooth", "#ffffff", 0.6)
    for i in range(7):
        x = -0.39 + i * 0.13
        r.part("torso", mesh([(x - 0.055, 1.1, 0.37), (x + 0.055, 1.1, 0.37), (x, 1.215, 0.375)], [(0, 1, 2)], tooth, False, 0.014))
    for i in range(6):
        x = -0.33 + i * 0.13
        r.part("head", mesh([(x - 0.058, 1.235, 0.385), (x + 0.058, 1.235, 0.385), (x, 1.11, 0.39)], [(0, 1, 2)], tooth, False, 0.014))
    y = stack("head", 1.2, 1.94, 0.98, 0.74)
    # 꼭대기 서류와 집게
    for i in range(4):
        v, f = [], []
        for a in range(9):
            for b in range(7):
                u, w_ = a / 8 - 0.5, b / 6 - 0.5
                v.append((u * 0.86 + 0.02 * i, y + 0.01 + i * 0.006 + 0.15 * max(0, u - 0.05) ** 2 * 4 * (1 + i * 0.25) + 0.05 * max(0, w_ * 1.6) ** 2, w_ * 0.64))
        for a in range(8):
            for b in range(6): f.append((a * 7 + b, a * 7 + b + 1, a * 7 + b + 8, a * 7 + b + 7))
        o = mesh(v, f, sheet[i % 3], thick=0.004); o.rotation_euler[2] = 0.07 * (i - 1.5); r.part("head", o)
    r.part("head", box((0.3, 0.11, 0.13), (-0.2, y + 0.045, 0.3), mat("gloss_clip", "#d8322f", 0.2, coat=1.0), 0.03), ring((-0.2, y + 0.16, 0.25), 0.075, 0.011, steel, "z", 1.25), ring((-0.2, y + 0.0, 0.41), 0.06, 0.01, steel, "y", 1.0))
    # 눈: 서류 사이로 튀어나온 눈
    f = Blob((0, 1.58, 0.0), (0.56, 0.6, 0.4), (0.3, 0.3))
    face(r, f, 0.23, 1.58, 0.145, mat("paper_lid", "#b9c7d3", 0.8), 0.02, True, (0.24, 0.045), dark, "#d9262b", 1.0)
    for n in ("calm", "open", "grit"): r.joint("mouth_" + n, (0, 1.15, 0.3), "torso")
    # 종이를 말아 만든 팔
    limbs(r, (0.6, 1.16, 0.9), (0.3, 0.3, 0.15))
    for s, n in ((1, "l"), (-1, "r")):
        x = s * 0.6
        r.part("arm_" + n, tube([(s * 0.45, 1.17, 0), (x, 1.15, 0), (x, 0.9, 0)], [0.05, 0.062, 0.058], sheet[1]), ball(0.075, (x, 0.9, 0), col[0]))
        r.part("fore_" + n, tube([(x, 0.9, 0), (x, 0.62, 0)], [0.056, 0.066], sheet[0]))
        for k in range(4): r.part("fore_" + n, ring((x, 0.67 + k * 0.05, 0), 0.066, 0.006, col[1] if k % 2 else sheet[1], "y"))
        hand(r, "fore_" + n, (x, 0.61, 0), s, mat("paper_hand", "#f6efe0", 0.8), 1.6)
    return r


if __name__ == "__main__":
    args = sys.argv[1:]
    shot = args[args.index("--shot") + 1] if "--shot" in args else None
    only = [a for a in args if a in ("hero", "boss", "messenger", "papers")]
    os.makedirs(os.path.join(ROOT, "assets/characters"), exist_ok=True)
    for name, build in dict(hero=hero, boss=boss, messenger=messenger, papers=papers).items():
        if only and name not in only: continue
        reset()
        objs = build().build()
        export(f"assets/characters/{name}.glb")
        if shot:
            for m in ("open", "grit"):
                if ("mouth_" + m) in objs: objs["mouth_" + m].hide_render = True
            for n in "lr":
                if "lid_" + n in objs: objs["lid_" + n].rotation_euler[0] = -0.75
            bpy.ops.object.select_all(action="DESELECT")
            floor = box((30, 0.1, 30), (0, -0.05, 0), mat("floor", "#dfe5ea", 0.5), 0)
            studio((1.5, 1.95, 3.9), (0, 1.35, 0), (640, 760), f"{shot}/{name}.png", 58, 40, key=11)
