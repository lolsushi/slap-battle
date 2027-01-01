"""카드 15장의 그림을 게임 속 3D 인물과 소품으로 촬영한다. 실행: python3 tools/make_cards.py [카드 ...]"""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from model_lib import *
from mathutils import Matrix

C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
SIZE = (612, 420)
LID = dict(calm=-52, angry=-40, shock=-88, tired=-16, shut=36, smug=-26, happy=-60)
BROW = dict(calm=(0, 0), angry=(-17, -.035), shock=(8, .07), tired=(9, -.01), shut=(9, 0), smug=(-8, .02), happy=(6, .05))


def turn(x, y, z):
    r = lambda a, ax: Matrix.Rotation(math.radians(a), 3, ax)
    return C @ (r(y, "Y") @ r(x, "X") @ r(z, "Z")) @ C.transposed()


def load(path, at=(0, 0, 0), rot=(0, 0, 0), size=1.0):
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, path))
    new = [o for o in bpy.data.objects if o not in old]
    hold = bpy.data.objects.new("hold", None); bpy.context.collection.objects.link(hold)
    for o in new:
        if o.parent is None: o.parent = hold
    hold.matrix_world = Matrix.Translation(B(at)) @ turn(*rot).to_4x4() @ Matrix.Scale(size, 4)
    return {o.name.split(".")[0]: o for o in new}


def prop(name, at, rot=(0, 0, 0), size=1.0): return load(f"assets/models/{name}.glb", at, rot, size)


def actor(name, pose, mood="calm", mouth="calm", gaze=(0, 0), at=(0, 0, 0), yaw=0, size=1.0):
    j = load(f"assets/characters/{name}.glb", at, (0, yaw, 0), size)
    pose = dict(pose)
    for s, f in (("l", 1), ("r", -1)):
        pose["lid_" + s] = (LID[mood], 0, 0); pose["pupil_" + s] = (gaze[0], gaze[1], 0)
        pose["brow_" + s] = (0, 0, -BROW[mood][0] * f); j["brow_" + s].location.z += BROW[mood][1]
    for k, a in pose.items():
        j[k].rotation_mode = "QUATERNION"; j[k].rotation_quaternion = turn(*a).to_quaternion()
    for m in ("calm", "open", "grit"):
        for o in [j["mouth_" + m], *j["mouth_" + m].children_recursive]: o.hide_render = m != mouth
    return j


def at_hand(j, side, off=(0, -.3, 0)):  # 손 위치 (게임 좌표)
    bpy.context.view_layer.update(); p = j["fore_" + side].matrix_world @ B(off); return (p.x, p.z, -p.y)


WORDS = dict(twin=(("네,", 118, 400, 40, 9), ("네!", 156, 424, 190, -6)))


def strike():
    actor("hero", dict(torso=(6, 14, 0), head=(-2, -10, 4), arm_r=(-66, 0, -16), fore_r=(-66, 0, 0), arm_l=(14, 0, 24), fore_l=(-50, 0, -40)), "angry", "grit")
    return (-.5, 1.75, 3.5), (-.12, 1.72, 0), 52
def guard():
    actor("hero", dict(head=(4, -8, 6), arm_l=(-12, 0, 104), arm_r=(-12, 0, -104), fore_l=(-8, 0, 104), fore_r=(-8, 0, -104)), "shut")
    return (.35, 1.95, 3.5), (0, 1.84, 0), 54
def spark():
    actor("hero", dict(torso=(18, 0, 0), head=(4, 0, 5), arm_l=(10, 0, 12), arm_r=(10, 0, -12)), "tired", "open", (8, 0), yaw=42)
    prop("puff", (1.35, 1.5, .7), (0, 0, 0), 1.25); prop("puff", (.86, 1.62, .7), (0, 50, 0), .6)
    return (.2, 1.8, 4.1), (.5, 1.74, 0), 48
def smash():
    j = actor("hero", dict(torso=(-12, 0, 0), head=(6, 0, 0), arm_l=(-164, 0, 14), arm_r=(-164, 0, -14), fore_l=(-14, 0, 0), fore_r=(-14, 0, 0)), "angry", "open")
    prop("folder", (0, 2.95, .25), (-8, 0, 4), 3.0)
    return (-.9, 1.35, 4.6), (0, 2.25, 0), 46
def twin():
    actor("hero", dict(head=(8, 0, -9), arm_r=(-150, 0, -24), fore_r=(-20, 0, 0), arm_l=(-24, 0, 16), fore_l=(-70, 0, 0)), "smug", "calm", (-8, 12))
    return (.3, 1.85, 4.2), (.32, 1.9, 0), 50
def barrage():
    actor("hero", dict(torso=(10, -24, 0), head=(-4, 14, 0), arm_r=(-100, 0, -6), fore_r=(-8, 0, 0), arm_l=(36, 0, 24)), "angry", "open")
    rnd = random.Random(8)
    for i, (x, y, z) in enumerate(((-.62, 1.5, 1.9), (.55, 2.25, 1.5), (.62, 1.35, 1.2), (-.9, 2.35, .8), (1.15, 1.9, .5), (-1.25, 1.75, .5), (1.3, 2.6, -.4), (-1.5, 2.6, -.6), (.15, 1.15, 2.0))):
        prop("envelope", (x, y, z), (rnd.uniform(-35, 35), rnd.uniform(-40, 40), rnd.uniform(-30, 30)), 1.1)
    return (0, 1.9, 4.2), (0, 1.85, 0), 46
def counter():
    actor("hero", dict(torso=(10, 0, 0), arm_l=(-84, 0, 2), arm_r=(-84, 0, -2), fore_l=(-10, 0, 0), fore_r=(-10, 0, 0)), "smug", "calm", (0, 0), (-1.0, 0, 0), 66)
    actor("boss", dict(torso=(-14, 0, 0), head=(-6, 0, 0), arm_l=(-50, 0, 40), arm_r=(-50, 0, -40), fore_l=(-60, 0, 0), fore_r=(-60, 0, 0)), "shock", "open", (6, 0), (1.15, 0, -.1), -58)
    prop("folder", (.0, 1.42, .55), (0, 40, 8), 1.5)
    return (0, 1.9, 5.0), (.05, 1.75, 0), 50
def burst():
    actor("boss", dict(torso=(-8, 0, 0), head=(0, 0, 8), arm_l=(-40, 0, 46), arm_r=(-40, 0, -46), fore_l=(-80, 0, 0), fore_r=(-80, 0, 0)), "shock", "open", (0, 0))
    ice = mat("gloss_ice", "#a9e4ff", .08, coat=1.0); rnd = random.Random(2)
    for i in range(13):
        x = -1.5 + i * .25; h = rnd.uniform(.16, .5)
        tube([(x, 3.15, .9), (x, 3.15 - h * .5, .9), (x, 3.15 - h * 1.5, .9)], [.1, .07, .005], ice, seg=8)
    for i in range(26): ball(rnd.uniform(.015, .035), (rnd.uniform(-1.6, 1.6), rnd.uniform(1.0, 3), rnd.uniform(.5, 1.6)), ice, 10)
    return (0, 2.1, 4.2), (0, 2.12, 0), 46
def wall():
    j = actor("hero", dict(head=(-4, 0, 10), torso=(0, 0, -3), arm_l=(-30, 0, 20), fore_l=(-90, 0, -20), arm_r=(-30, 0, -20), fore_r=(-90, 0, 20)), "shut")
    teal, dark = mat("gloss_teal", "#22b39a", .2, coat=1.0), mat("rubber_d", "#22303c", .5)
    bpy.context.view_layer.update(); h = j["head"].matrix_world.copy(); new = []
    o = [Blob((s * .53, .44, .02), (.1, .19, .17)).mesh(teal) for s in (-1, 1)] + [Blob((s * .46, .44, .02), (.06, .2, .18)).mesh(dark) for s in (-1, 1)]
    o.append(tube([(.54 * math.sin(a), .47 + .68 * math.cos(a), 0) for a in [math.radians(d) for d in range(-90, 91, 15)]], .045, teal))
    for x in o: x.matrix_world = h @ x.matrix_world
    for x, y, s in ((.95, 2.1, .5), (-1.15, 2.1, .42)):
        n = mat("gloss_y", "#ffd23e", .25, coat=1.0)
        for d in (0, .3 * s * 1.4): ball(.14 * s, (x + d * 1.4, y + d * .25, .2), n); tube([(x + d * 1.4 + .12 * s, y + d * .25, .2), (x + d * 1.4 + .12 * s, y + .75 * s + d * .25, .2)], .03 * s, n)
        tube([(x + .12 * s, y + .74 * s, .2), (x + .12 * s + .42 * s * 1.4, y + .74 * s + .1 * s, .2)], .06 * s, n)
    return (0, 1.95, 3.9), (0, 1.97, 0), 52
def breath():
    j = actor("hero", dict(head=(-6, 10, 4), arm_r=(-52, 0, 8), fore_r=(-92, 0, 24), arm_l=(6, 0, 14)), "happy", "calm", (0, 10), yaw=-14)
    x, y, z = at_hand(j, "r"); prop("mug", (x + .05, y - .02, z + .1), (0, 30, 0), 2.1)
    for i in range(3): tube([(x - .05 + i * .1, y + .32, z + .1), (x + .0 + i * .1, y + .44, z + .1), (x - .06 + i * .1, y + .56, z + .1)], [.012, .02, .002], mat("cloth_steam", "#ffffff", 1), seg=8)
    prop("cooler", (1.15, 0, -.8), (0, -20, 0), 1.6)
    return (-.2, 1.85, 4.0), (.22, 1.75, 0), 50
def clock():
    actor("hero", dict(head=(-10, 24, -6), arm_r=(-20, 0, -14), fore_r=(-100, 0, 30), arm_l=(4, 0, 12)), "smug", "calm", (-10, 22), (-.72, 0, 0))
    prop("clock", (.72, 2.1, .35), (0, -12, 6), 1.55)
    for l, w, a, c in ((.5, .035, -330, "#2e3a46"), (.34, .055, -175, "#f0433f")):
        r = math.radians(a + 6); box((w, l, .02), (.72 - math.sin(r) * l * .42, 2.1 + math.cos(r) * l * .42, .5), mat("h" + c, c, .4), .004, (0, 0, a + 6))
    return (0, 1.95, 4.3), (.05, 1.98, 0), 50
def pack():
    actor("hero", dict(torso=(4, 0, 0), head=(0, -62, 0), arm_l=(-40, 0, 10), arm_r=(-150, 0, -26), fore_r=(-10, 0, 0)), "happy", "open", (0, -20), yaw=150)
    return (-.5, 1.75, 4.0), (-.05, 1.72, 0), 50
def yawn():
    p = dict(torso=(-8, 0, 0), head=(-14, 0, 8), arm_r=(-160, 0, -26), fore_r=(-30, 0, 0), arm_l=(-70, 0, 4), fore_l=(-112, 0, -22))
    actor("hero", p, "shut", "open", at=(-.55, 0, 0), yaw=12)
    actor("messenger", dict(arm_l=(-150, 0, 40), arm_r=(-150, 0, -40)), "shut", "open", at=(1.0, .55, -.5), yaw=-14)
    return (0, 1.95, 4.5), (.2, 1.85, 0), 47
def resolve():
    actor("hero", dict(torso=(-4, 20, 0), head=(-4, -14, 0), arm_r=(-88, 0, -34), fore_r=(-100, 0, 0), arm_l=(20, 0, 30), fore_l=(-60, 0, -40)), "angry", "grit", (-6, 0))
    return (-.45, 1.25, 3.5), (-.08, 1.85, 0), 52
def mix():
    j = actor("hero", dict(head=(4, -12, -5), arm_r=(-40, 0, -58), fore_r=(-64, 0, -22), arm_l=(6, 0, 14)), "happy", "open", (4, -22), (.4, 0, 0))
    x, y, z = at_hand(j, "r"); g, r, w = mat("gloss_mix", "#ffc21e", .22, .3, coat=1.0), mat("gloss_red", "#e6322f", .3), mat("gloss_w", "#fff6dd", .4)
    for dx, rz in ((-.07, 14), (.1, -4)):
        a = math.radians(rz); up = lambda d: (x + dx - math.sin(a) * d, y + .28 + math.cos(a) * d, z + .1)
        box((.12, .74, .05), up(0), g, .02, (0, 0, rz)); box((.125, .2, .055), up(.05), r, .01, (0, 0, rz)); box((.125, .05, .055), up(.345), w, .01, (0, 0, rz))
    return (-.3, 1.8, 3.7), (-.12, 1.82, 0), 50


SKY = dict(strike="#ff8a3c #b3202a", spark="#ff9d5c #93304a", smash="#ffb03c #b5261e", twin="#ff7f6b #a52149", barrage="#ffa53f #a8232f", counter="#ff8f5a #8e2346", burst="#8fd8ff #3a3f9c", guard="#6fc3f0 #1f4e96", wall="#4fd6c0 #14547f", breath="#8fe0d0 #1f6a8c", clock="#8cc9ff #2b489f", pack="#ffcf6b #2f6fa8", yawn="#a9b3ff #3b3f91", resolve="#ffd45c #2769a5", mix="#ffe08a #2b7a8f")


def finish(name, raw):
    import numpy as np
    w, h = SIZE; a, b = [np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], float) for c in SKY[name].split()]
    y, x = np.mgrid[0:h, 0:w]; dx, dy = x - w / 2, y - h * .5; d = np.clip(np.hypot(dx / w, dy / h) * 1.5, 0, 1)[..., None]
    ray = (np.sin(np.arctan2(dy, dx) * 14) > 0)[..., None] * np.clip(d * 1.4 - .1, 0, 1) * .1
    back = Image.fromarray(np.clip((a * (1 - d) + b * d) * (1 + ray), 0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1)).convert("RGBA")
    art = Image.open(raw).convert("RGBA"); al = art.getchannel("A")
    shade = Image.new("RGBA", SIZE, (20, 14, 40, 0)); shade.putalpha(al.filter(ImageFilter.GaussianBlur(16)).point(lambda v: v * .55)); back.alpha_composite(shade, (0, 0))
    line = Image.new("RGBA", SIZE, (255, 250, 235, 0)); line.putalpha(al.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1))); back.alpha_composite(line); back.alpha_composite(art)
    for word, px, x, y, deg in WORDS.get(name, ()):  # 그림 위에 얹는 굵은 글자
        t = Image.new("RGBA", SIZE, (0, 0, 0, 0))
        ImageDraw.Draw(t).text((x, y), word, "#ffd94a", ImageFont.truetype(os.path.join(ROOT, "assets/fonts/BlackHanSans.ttf"), px), stroke_width=9, stroke_fill="#22303c")
        back.alpha_composite(t.rotate(deg, Image.BICUBIC, center=(x + px * .7, y + px * .5)))
    os.makedirs(os.path.join(ROOT, "assets/cards"), exist_ok=True); back.convert("RGB").save(os.path.join(ROOT, f"assets/cards/{name}.png"))


if __name__ == "__main__":
    for name in sys.argv[1:] or SKY:
        reset(); cam, look, lens = globals()[name]()
        studio(cam, look, SIZE, f"/tmp/card_{name}.png", lens, 40, None, 62.0, True); finish(name, f"/tmp/card_{name}.png")
