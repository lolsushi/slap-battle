"""make_models.py에 더해 쓰는 소품과, 던지는 물건을 만든다. 실행: python3 tools/make_props.py"""
from model_lib import *

W = lambda: mat("paper_white", "#fbfaf4", 0.8)
BOOK = ["#3f78c9", "#dd4a41", "#2ea392", "#f4b93a", "#7f6bf0", "#39455b", "#e9e4d8"]


def shelf():
    wood = mat("wood_oak", "#b98a58", 0.5)
    for x in (-0.95, 0.95): box_(wood, (0.05, 2.3, 0.42), (x, 1.15, 0))
    for y in (0.06, 0.62, 1.18, 1.74, 2.28): box_(wood, (1.9, 0.045, 0.42), (0, y, 0))
    box_(wood, (1.9, 2.3, 0.02), (0, 1.15, -0.2))
    rnd = random.Random(3)
    for y in (0.085, 0.645, 1.205, 1.765):
        x = -0.9
        while x < 0.84:
            if rnd.random() < 0.13: x += rnd.uniform(0.1, 0.25); continue
            w, h = rnd.uniform(0.035, 0.085), rnd.uniform(0.3, 0.44)
            c = rnd.choice(BOOK); d = rnd.uniform(0.24, 0.31)
            box_(mat("paper_book" + c[1:], c, 0.55), (w, h, d), (x + w / 2, y + h / 2, 0.02), 0.006)
            box_(W(), (w * 0.6, 0.05, 0.004), (x + w / 2, y + h * 0.72, 0.022 + d / 2), 0.001)
            x += w + 0.004
    ball(0.1, (0.55, 2.4, 0.02), mat("gloss_globe", "#4aa3e0", 0.15, coat=1.0)); ring((0.55, 2.4, 0.02), 0.125, 0.008, mat("metal_gold", "#e9b949", 0.25, 1.0), "z")
    box_(mat("wood_dark", "#6b4528", 0.5), (0.16, 0.03, 0.16), (0.55, 2.3, 0.02))
    tube([(-0.5, 2.3, 0), (-0.5, 2.42, 0)], [0.07, 0.085], mat("rubber_white", "#f3f3ef", 0.5))
    for i in range(7): tube([(-0.5, 2.42, 0), (-0.5 + math.cos(i * 0.9) * 0.1, 2.56, math.sin(i * 0.9) * 0.08), (-0.5 + math.cos(i * 0.9) * 0.24, 2.5 - 0.03 * (i % 3), math.sin(i * 0.9) * 0.18)], [0.012, 0.03, 0.004], mat("leaf_green", "#3f9a5c", 0.5), seg=8, flat=0.3)


def box_(m, size, at, bevel=0.01, rot=(0, 0, 0)): return box(size, at, m, bevel, rot)


def vending():
    red = mat("gloss_vend", "#d93a3f", 0.22, coat=1.0)
    box_(red, (1.1, 2.15, 0.8), (0, 1.1, 0), 0.05)
    box_(mat("rubber_black", "#15161a", 0.5), (0.72, 1.5, 0.03), (-0.13, 1.3, 0.4), 0.02)
    box_(mat("glow_vend", "#eaf7ff", 0.3, glow=1.6), (0.66, 1.42, 0.01), (-0.13, 1.3, 0.412), 0.005)
    rnd = random.Random(5)
    for r_ in range(5):
        box_(mat("metal_steel", "#c8ced6", 0.25, 1.0), (0.66, 0.02, 0.1), (-0.13, 0.66 + r_ * 0.28, 0.45), 0.004)
        for c in range(6):
            col = BOOK[(r_ * 2 + c) % 6]
            tube([(-0.4 + c * 0.108, 0.69 + r_ * 0.28, 0.46), (-0.4 + c * 0.108, 0.83 + r_ * 0.28, 0.46)], 0.036, mat("gloss_can" + col[1:], col, 0.2, 0.2, coat=1.0), seg=14)
    box_(mat("metal_dark", "#39414c", 0.4, 0.5), (0.2, 0.5, 0.03), (0.4, 1.45, 0.405), 0.01)
    box_(mat("glow_screen", "#7be0c8", 0.3, glow=1.4), (0.15, 0.1, 0.01), (0.4, 1.6, 0.425), 0.004)
    for i in range(6): ball(0.014, (0.36 + (i % 2) * 0.08, 1.48 - (i // 2) * 0.06, 0.425), W(), 10)
    box_(mat("rubber_black", "#15161a", 0.5), (0.66, 0.2, 0.04), (-0.13, 0.33, 0.395), 0.02)


def whiteboard():
    st = mat("metal_steel", "#c8ced6", 0.25, 1.0)
    box_(st, (2.3, 1.3, 0.05), (0, 0, 0), 0.02); box_(mat("gloss_board", "#fdfdfd", 0.18, coat=0.8), (2.2, 1.2, 0.02), (0, 0, 0.024), 0.004)
    def line(c, pts, r_=0.009): tube([(x, y, 0.038) for x, y in pts], r_, mat("ink" + c[1:], c, 0.6), seg=8, flat=0.4)
    line("#d8322f", [(-0.95, -0.35), (-0.7, -0.28), (-0.5, -0.05), (-0.3, -0.12), (-0.05, 0.2), (0.15, 0.38)], 0.013)
    line("#d8322f", [(0.0, 0.37), (0.15, 0.38), (0.13, 0.22)], 0.013)
    line("#2b3442", [(-1.0, 0.45), (-1.0, -0.45), (0.25, -0.45)])
    for i in range(4): line("#3f78c9", [(0.45, 0.4 - i * 0.2), (0.7 + 0.1 * (i % 2), 0.41 - i * 0.2), (0.98 - 0.08 * i, 0.4 - i * 0.2)])
    for i in range(3): box_(mat("paper_note" + str(i), ["#ffe04a", "#ff9f9a", "#9fe0d2"][i], 0.8), (0.17, 0.17, 0.006), (0.5 + i * 0.2, -0.42, 0.04), 0.001, (0, 0, i * 5 - 4))
    box_(st, (0.9, 0.03, 0.09), (0, -0.67, 0.05), 0.008)
    for i, c in enumerate(("#d8322f", "#2b3442", "#3f78c9")): tube([(-0.3 + i * 0.17, -0.64, 0.06), (-0.17 + i * 0.17, -0.64, 0.06)], 0.014, mat("gloss_pen" + c[1:], c, 0.3), seg=10)


def sofa():
    c, leg = mat("cloth_sofa", "#2ea392", 0.9), mat("wood_dark", "#6b4528", 0.5)
    Blob((0, 0.33, 0), (1.05, 0.17, 0.45), (0.35, 0.3)).mesh(c)
    for s in (-1, 1):
        Blob((s * 0.5, 0.54, 0.05), (0.49, 0.12, 0.4), (0.5, 0.35)).mesh(c); Blob((s * 0.5, 0.86, -0.3), (0.48, 0.3, 0.15), (0.45, 0.4)).mesh(c); Blob((s * 1.08, 0.5, 0), (0.13, 0.28, 0.45), (0.45, 0.4)).mesh(c)
        for z in (-0.32, 0.32): tube([(s * 0.9, 0.2, z), (s * 0.95, 0.02, z)], [0.03, 0.02], leg)
    o = Blob((0, 0, 0), (0.24, 0.22, 0.09), (0.6, 0.5)).mesh(mat("cloth_cushion", "#f4b93a", 0.9)); o.location = B((-0.62, 0.84, 0.02)); o.rotation_euler = (-0.35, 0.25, 0)


def partition():
    box_(mat("metal_steel2", "#aab4bd", 0.4, 0.6), (2.2, 1.5, 0.07), (0, 0.78, 0), 0.02)
    for z in (-0.03, 0.03): box_(mat("cloth_panel", "#5f86a8", 0.95), (2.08, 1.3, 0.03), (0, 0.84, z), 0.01)
    for i in range(4): box_(mat("paper_note" + str(i % 3), ["#ffe04a", "#ff9f9a", "#9fe0d2"][i % 3], 0.8), (0.16, 0.16, 0.006), (-0.7 + i * 0.24, 1.15 - 0.1 * (i % 2), 0.05), 0.001, (0, 0, i * 6 - 9))


def envelope():
    box_(W(), (0.42, 0.28, 0.035), (0, 0, 0), 0.008)
    flap = mat("paper_grey", "#e6ecf1", 0.85)
    mesh([(-0.205, 0.135, 0.02), (0.205, 0.135, 0.02), (0, -0.03, 0.03)], [(0, 1, 2)], flap, False, 0.008)
    Blob((0, -0.02, 0.032), (0.035, 0.035, 0.014)).mesh(mat("gloss_red", "#ef3038", 0.18, coat=1.0), 20, 12)


def noti():
    ball(0.19, (0, 0, 0), mat("gloss_red", "#ef3038", 0.18, coat=1.0)); text("1", 0.26, (0, 0, 0.19), mat("gloss_text", "#ffffff", 0.3), 0.015, "assets/fonts/BlackHanSans.ttf")


def folder():
    box_(mat("paper_yellow", "#f4b93a", 0.6), (0.5, 0.36, 0.02), (0, 0, -0.02), 0.006); box_(W(), (0.46, 0.33, 0.03), (0, 0.005, 0), 0.003)
    box_(mat("paper_yellow", "#f4b93a", 0.6), (0.5, 0.33, 0.02), (0, -0.015, 0.025), 0.006); box_(mat("paper_yellow", "#f4b93a", 0.6), (0.17, 0.05, 0.02), (-0.15, 0.195, -0.02), 0.006)


def sheets():
    rnd = random.Random(1)
    for i in range(5): box_(W(), (0.4, 0.01, 0.3), (rnd.uniform(-0.05, 0.05), i * 0.018, rnd.uniform(-0.05, 0.05)), 0.001, (rnd.uniform(-9, 9), rnd.uniform(-30, 30), rnd.uniform(-9, 9)))


def puff():
    m = mat("cloth_puff", "#eef6fb", 0.9)
    for x, y, z, r_ in ((0, 0, 0, 0.2), (0.17, 0.03, 0.02, 0.15), (-0.17, -0.02, 0.03, 0.16), (0.05, 0.14, 0, 0.14), (-0.06, -0.12, 0.04, 0.13)): ball(r_, (x, y, z), m)


if __name__ == "__main__":
    for f in (shelf, vending, whiteboard, sofa, partition, envelope, noti, folder, sheets, puff):
        reset(); f()
        bpy.ops.object.select_all(action="SELECT"); bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
        bpy.ops.object.convert(target="MESH"); bpy.ops.object.join(); o = bpy.context.object; o.name = f.__name__
        bpy.context.scene.cursor.location = (0, 0, 0); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        export(f"assets/models/{f.__name__}.glb")
