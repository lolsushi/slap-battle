"""사무실 소품을 블렌더로 만들어 assets/models에 glb로 저장한다. 실행: pip install bpy 후 python3 tools/make_models.py
외부 모델을 쓰지 않고 전부 여기서 만든 것이라 출처 표기가 필요 없다."""
import math, os
import bpy

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models")
_mats = {}


def mat(hex_, rough=0.65, metal=0.0, glow=0.0):
    key = (hex_, rough, metal, glow)
    if key not in _mats:
        m = bpy.data.materials.new(f"m{len(_mats)}")
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        rgb = [int(hex_[i:i + 2], 16) / 255 for i in (1, 3, 5)]
        lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb] + [1]
        b.inputs["Base Color"].default_value = lin
        b.inputs["Roughness"].default_value = rough
        b.inputs["Metallic"].default_value = metal
        if glow:
            b.inputs["Emission Color"].default_value = lin
            b.inputs["Emission Strength"].default_value = glow
        _mats[key] = m
    return _mats[key]


def finish(o, material, bevel, rot):
    o.rotation_euler = [math.radians(a) for a in rot]
    o.data.materials.append(material)
    if bevel:
        b = o.modifiers.new("b", "BEVEL")
        b.width, b.segments, b.limit_method = bevel, 3, "ANGLE"
    for p in o.data.polygons:
        p.use_smooth = True
    n = o.modifiers.new("n", "WEIGHTED_NORMAL")
    n.keep_sharp = False
    return o


# 좌표는 (좌우, 높이, 앞뒤)로 적는다. 앞쪽이 +. 위치는 물체의 가운데.
def box(size, at, m, bevel=0.015, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(at[0], -at[2], at[1]))
    o = bpy.context.object
    o.scale = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, m, min(bevel, min(size) * 0.45), rot)


def cyl(r, h, at, m, r2=None, bevel=0.01, rot=(0, 0, 0), seg=32):
    bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=r, radius2=r if r2 is None else r2, depth=h, location=(at[0], -at[2], at[1]))
    return finish(bpy.context.object, m, bevel, rot)


def ball(r, at, m, squash=1.0):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, segments=24, ring_count=16, location=(at[0], -at[2], at[1]))
    o = bpy.context.object
    o.scale = (1, 1, squash)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, m, 0, (0, 0, 0))


def leaf(length, width, bend, yaw, at, m):
    n = 8
    verts, faces = [], []
    for i in range(n + 1):
        t = i / n
        w = width * math.sin(math.pi * min(1, t * 0.9 + 0.08)) ** 0.8
        out, up = length * math.sin(bend * t) / max(bend, 0.01), length * (1 - math.cos(bend * t)) / max(bend, 0.01)
        x, z = out * math.sin(0.35) + up * 0, length * t * math.cos(bend * t * 0.7)
        r = length * t * math.sin(bend * t * 0.7)
        for s, dz in ((-1, 0.02), (0, 0), (1, 0.02)):
            verts.append((r, s * w, z + dz))
    for i in range(n):
        for k in (0, 1):
            a = i * 3 + k
            faces.append((a, a + 1, a + 4, a + 3))
    me = bpy.data.meshes.new("leaf")
    me.from_pydata(verts, [], faces)
    o = bpy.data.objects.new("leaf", me)
    bpy.context.collection.objects.link(o)
    o.location = (at[0], -at[2], at[1])
    s = o.modifiers.new("s", "SOLIDIFY")
    s.thickness = 0.012
    return finish(o, m, 0, (0, 0, yaw))


def save(name, build):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    build()
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = name
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.object.transform_apply(rotation=True, scale=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True, export_apply=True)


WOOD, WOOD2 = mat("#d2a06c", 0.5), mat("#a87848", 0.6)
WHITE, GREY, DARK, STEEL = mat("#f2f4f5", 0.5), mat("#a9b4bc", 0.55), mat("#2e3a46", 0.45), mat("#8e9aa4", 0.35, 0.6)
MINT, CORAL, YELLOW, BLUE, GREEN = mat("#3fb8a5", 0.55), mat("#ec7355", 0.6), mat("#ffcf3f", 0.6), mat("#4a82c8", 0.6), mat("#3f9a5c", 0.7)
SCREEN = mat("#8fd8f0", 0.2, 0, 0.9)


def desk():
    box((1.9, 0.06, 0.85), (0, 0.76, 0), WOOD, 0.02)
    for x in (-0.88, 0.88):
        box((0.05, 0.74, 0.78), (x, 0.37, 0), WHITE, 0.012)
    box((1.7, 0.45, 0.03), (0, 0.5, -0.36), WHITE, 0.008)
    box((0.42, 0.56, 0.6), (0.6, 0.3, 0.05), GREY, 0.02)
    for y in (0.16, 0.34, 0.5):
        box((0.36, 0.13, 0.02), (0.6, y, 0.36), WHITE, 0.006)
        box((0.12, 0.015, 0.02), (0.6, y + 0.02, 0.38), STEEL, 0.004)
    # 모니터는 창가를 등지고 앉은 사람 쪽(앞)을 본다
    box((0.86, 0.52, 0.045), (-0.15, 1.2, -0.15), DARK, 0.02)
    box((0.79, 0.45, 0.01), (-0.15, 1.2, -0.122), SCREEN, 0.003)
    for i, (w, c) in enumerate(((0.3, WHITE), (0.5, BLUE), (0.4, WHITE), (0.22, CORAL))):
        box((w, 0.035, 0.006), (-0.5 + w / 2, 1.34 - i * 0.085, -0.115), c, 0.002)
    box((0.06, 0.2, 0.04), (-0.15, 0.88, -0.18), DARK, 0.008)
    box((0.3, 0.02, 0.2), (-0.15, 0.8, -0.16), DARK, 0.008)
    box((0.56, 0.025, 0.18), (-0.15, 0.803, 0.16), WHITE, 0.008)
    for r in range(3):
        box((0.52, 0.012, 0.04), (-0.15, 0.819, 0.11 + r * 0.05), GREY, 0.004)
    box((0.07, 0.03, 0.11), (0.24, 0.805, 0.17), WHITE, 0.014)


def papers_on_desk():
    for i in range(7):
        box((0.3, 0.022, 0.22), (math.sin(i * 2.1) * 0.02, 0.012 + i * 0.024, math.cos(i * 1.7) * 0.015), (WHITE, mat("#e4ecf1", 0.7), YELLOW)[i % 3 if i == 4 else i % 2], 0.004, (0, 0, math.sin(i * 3.3) * 7))


def mug():
    cyl(0.05, 0.11, (0, 0.055, 0), MINT, bevel=0.008)
    cyl(0.042, 0.005, (0, 0.11, 0), mat("#5a3826", 0.3), bevel=0)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.03, minor_radius=0.009, location=(0.055, 0, 0.055), rotation=(math.pi / 2, 0, 0))
    finish(bpy.context.object, MINT, 0, (90, 0, 0))


def chair():
    for a in range(5):
        t = a * math.tau / 5
        box((0.34, 0.035, 0.05), (math.cos(t) * 0.16, 0.09, math.sin(t) * 0.16), DARK, 0.01, (0, 0, -math.degrees(t)))
        ball(0.035, (math.cos(t) * 0.31, 0.036, math.sin(t) * 0.31), DARK)
    cyl(0.03, 0.36, (0, 0.27, 0), STEEL)
    box((0.52, 0.09, 0.5), (0, 0.49, 0), CORAL, 0.04)
    box((0.48, 0.6, 0.08), (0, 0.92, 0.25), CORAL, 0.04, (-8, 0, 0))
    box((0.06, 0.34, 0.03), (0, 0.66, 0.29), DARK, 0.01)
    for x in (-0.29, 0.29):
        box((0.05, 0.03, 0.3), (x, 0.72, 0.02), DARK, 0.012)
        box((0.035, 0.24, 0.05), (x, 0.6, 0.08), DARK, 0.01)


def plant():
    cyl(0.2, 0.42, (0, 0.21, 0), WHITE, 0.26, 0.02)
    cyl(0.235, 0.02, (0, 0.41, 0), mat("#4d3526", 0.95), bevel=0)
    greens = (GREEN, mat("#56b06a", 0.7), mat("#2f7f4c", 0.7))
    for i in range(15):
        leaf(0.75 + 0.35 * math.sin(i * 2.4) ** 2, 0.085, 0.5 + 0.9 * (i % 3) / 2, i * 137.5, (0, 0.4, 0), greens[i % 3])


def cooler():
    box((0.36, 0.95, 0.36), (0, 0.475, 0), WHITE, 0.03)
    box((0.26, 0.24, 0.05), (0, 0.66, 0.17), GREY, 0.01)
    box((0.05, 0.05, 0.06), (-0.06, 0.74, 0.2), BLUE, 0.01)
    box((0.05, 0.05, 0.06), (0.06, 0.74, 0.2), CORAL, 0.01)
    cyl(0.07, 0.08, (0, 0.98, 0), mat("#6fb8e0", 0.15))
    cyl(0.16, 0.36, (0, 1.2, 0), mat("#8fd0ef", 0.12), bevel=0.04)


def cabinet():
    box((0.95, 1.5, 0.5), (0, 0.75, 0), mat("#c9d3da", 0.5), 0.02)
    for y in (0.3, 0.75, 1.2):
        box((0.86, 0.4, 0.02), (0, y, 0.255), mat("#dbe3e8", 0.5), 0.01)
        box((0.24, 0.03, 0.03), (0, y + 0.1, 0.28), STEEL, 0.01)
    for i, c in enumerate((BLUE, CORAL, MINT, YELLOW, BLUE, WHITE)):
        box((0.075, 0.33, 0.25), (-0.36 + i * 0.085, 1.665, 0.02), c, 0.006, (0, 0 if i < 5 else -9, 0))
    box((0.3, 0.2, 0.3), (0.28, 1.6, 0), mat("#c99b6b", 0.85), 0.006)


def printer():
    box((0.8, 0.75, 0.62), (0, 0.375, 0), GREY, 0.03)
    for y in (0.2, 0.45):
        box((0.7, 0.19, 0.02), (0, y, 0.315), WHITE, 0.01)
    box((0.86, 0.34, 0.66), (0, 0.94, 0), WHITE, 0.04)
    box((0.6, 0.06, 0.1), (0, 0.9, 0.31), DARK, 0.01)
    box((0.42, 0.012, 0.3), (0, 0.9, 0.42), WHITE, 0.002, (8, 0, 0))
    box((0.24, 0.12, 0.03), (0.24, 1.14, 0.24), DARK, 0.01, (-35, 0, 0))
    box((0.19, 0.08, 0.01), (0.24, 1.15, 0.258), SCREEN, 0.003, (-35, 0, 0))


def bin_():
    cyl(0.13, 0.32, (0, 0.16, 0), DARK, 0.17, 0.008)
    for i in range(4):
        ball(0.06, (math.cos(i * 2) * 0.07, 0.33 + 0.02 * i, math.sin(i * 2) * 0.07), WHITE, 0.85)


def door():
    frame = mat("#8d99a3", 0.5)
    for x in (-0.66, 0.66):
        box((0.1, 2.5, 0.2), (x, 1.25, 0), frame, 0.015)
    box((1.42, 0.1, 0.2), (0, 2.47, 0), frame, 0.015)
    box((1.22, 2.4, 0.08), (0, 1.2, 0), mat("#4f86b8", 0.5), 0.01)
    box((0.5, 0.9, 0.02), (0, 1.65, 0.05), mat("#fff3c9", 0.2, 0, 1.2), 0.005)
    box((0.9, 0.05, 0.05), (0, 1.0, 0.09), STEEL, 0.02)
    box((0.92, 0.34, 0.12), (0, 2.78, 0.06), mat("#1f9d5c", 0.5), 0.02)
    sign = mat("#dfffe9", 0.4, 0, 2.2)
    box((0.84, 0.26, 0.02), (0, 2.78, 0.125), mat("#22b268", 0.4, 0, 0.8), 0.004)
    # 달려 나가는 사람과 화살표
    ball(0.035, (-0.2, 2.86, 0.14), sign)
    for at, size, r in (((-0.22, 2.78), (0.04, 0.11), 20), ((-0.27, 2.71), (0.035, 0.1), 60), ((-0.18, 2.71), (0.035, 0.1), -35), ((-0.16, 2.8), (0.03, 0.09), -65), ((-0.28, 2.8), (0.03, 0.08), 70)):
        box((size[0], size[1], 0.012), (at[0], at[1], 0.14), sign, 0.004, (0, r, 0))
    box((0.22, 0.04, 0.012), (0.12, 2.78, 0.14), sign, 0.004)
    box((0.13, 0.04, 0.012), (0.2, 2.815, 0.14), sign, 0.004, (0, 45, 0))
    box((0.13, 0.04, 0.012), (0.2, 2.745, 0.14), sign, 0.004, (0, -45, 0))


def clock():
    cyl(0.42, 0.08, (0, 0, 0), MINT, bevel=0.025, rot=(90, 0, 0), seg=48)
    cyl(0.36, 0.02, (0, 0, 0.04), WHITE, bevel=0.004, rot=(90, 0, 0), seg=48)
    for i in range(12):
        a = i * math.tau / 12
        box((0.022, 0.07 if i % 3 == 0 else 0.04, 0.008), (math.sin(a) * 0.3, math.cos(a) * 0.3, 0.054), DARK, 0.002, (0, math.degrees(a), 0))


def board():
    box((1.5, 1.05, 0.05), (0, 0, 0), WOOD2, 0.015)
    box((1.38, 0.93, 0.02), (0, 0, 0.025), mat("#d9b384", 0.95), 0.004)
    notes = [(-0.45, 0.2, YELLOW), (-0.15, 0.24, mat("#ff9f9a", 0.8)), (0.17, 0.17, mat("#9fe0d2", 0.8)), (-0.4, -0.16, WHITE), (-0.05, -0.17, YELLOW), (0.44, 0.02, WHITE), (0.25, -0.25, mat("#a9d4fb", 0.8))]
    for i, (x, y, c) in enumerate(notes):
        h = 0.36 if c is WHITE else 0.22
        box((0.24, h, 0.006), (x, y, 0.04), c, 0.002, (0, math.sin(i * 5) * 8, 0))
        ball(0.018, (x, y + h / 2 - 0.03, 0.05), CORAL)


def lamp():  # 천장 사무실 조명판
    box((1.5, 0.06, 0.5), (0, 0, 0), WHITE, 0.01)
    box((1.4, 0.02, 0.4), (0, -0.03, 0), mat("#ffffff", 0.3, 0, 1.6), 0.004)


for name, build in dict(desk=desk, stack=papers_on_desk, mug=mug, chair=chair, plant=plant, cooler=cooler, cabinet=cabinet, printer=printer, bin=bin_, door=door, clock=clock, board=board, ceiling_panel=lamp).items():
    save(name, build)
