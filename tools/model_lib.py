"""블렌더로 모델을 만들 때 함께 쓰는 도구. 좌표는 (좌우 x, 높이 y, 앞 z), 단위는 미터."""
import math, os, random
import bpy, bmesh
from mathutils import Vector

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
_mats = {}


def B(p):  # (x, y위, z앞) -> 블렌더 좌표
    return Vector((p[0], -p[2], p[1]))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()


def lin(hex_):
    rgb = [int(hex_[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb] + [1]


def mat(name, color, rough=0.6, metal=0.0, glow=0.0, coat=0.0, alpha=1.0):
    """이름 앞부분(skin, cloth, hair, gloss...)을 보고 Godot에서 질감을 더한다."""
    if name not in _mats:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = lin(color)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Metallic"].default_value = metal
        b.inputs["Coat Weight"].default_value = coat
        b.inputs["Coat Roughness"].default_value = 0.08
        b.inputs["Alpha"].default_value = alpha
        if name.startswith("skin"):
            b.inputs["Subsurface Weight"].default_value = 0.25
            b.inputs["Subsurface Radius"].default_value = (0.06, 0.02, 0.01)
        if glow:
            b.inputs["Emission Color"].default_value = lin(color)
            b.inputs["Emission Strength"].default_value = glow
        _mats[name] = m
    return _mats[name]


def mesh(verts, faces, m, smooth=True, thick=0.0, bevel=0.0, sub=0):
    me = bpy.data.meshes.new("part")
    me.from_pydata([B(v) for v in verts], [], faces)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("part", me)
    bpy.context.collection.objects.link(o)
    me.materials.append(m)
    for p in me.polygons: p.use_smooth = smooth
    if thick:
        s = o.modifiers.new("s", "SOLIDIFY"); s.thickness = thick; s.offset = 0
    if bevel:
        b = o.modifiers.new("b", "BEVEL"); b.width = bevel; b.segments = 3; b.limit_method = "ANGLE"
        n = o.modifiers.new("n", "WEIGHTED_NORMAL")
    if sub:
        s = o.modifiers.new("u", "SUBSURF"); s.levels = sub; s.render_levels = sub
    return o


def _pw(v, e): return math.copysign(abs(v) ** e, v)


class Blob:
    """둥근 덩어리. e가 1이면 타원, 작을수록 네모에 가깝다. shape(t)는 높이 t(-1~1)에서의 (폭, 두께, 앞으로 밀기)."""

    def __init__(self, at, r, e=(1, 1), shape=None):
        self.at, self.r, self.e = at, r, e
        self.shape = shape or (lambda t: (1, 1, 0))

    def mesh(self, m, seg=48, rings=32, grow=0.0, keep=None):
        v, f = [], []
        rx, ry, rz = [a + grow for a in self.r]
        for i in range(rings + 1):
            p = -math.pi / 2 + math.pi * i / rings
            y, c = _pw(math.sin(p), self.e[0]), _pw(math.cos(p), self.e[0])
            sx, sz, dz = self.shape(y)
            for j in range(seg):
                a = math.tau * j / seg
                v.append((self.at[0] + rx * sx * c * _pw(math.sin(a), self.e[1]), self.at[1] + ry * y, self.at[2] + rz * sz * c * _pw(math.cos(a), self.e[1]) + dz))
        for i in range(rings):
            for j in range(seg):
                q = (i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j)
                if keep is None or keep(*[sum(v[k][n] for k in q) / 4 for n in range(3)]):
                    f.append(q)
        return mesh(v, f, m)

    def front(self, x, y, off=0.0):
        """정면에서 (x, y)에 닿는 표면의 점."""
        t = max(-0.999, min(0.999, (y - self.at[1]) / self.r[1]))
        sx, sz, dz = self.shape(t)
        k = (1 - abs(t) ** (2 / self.e[0])) ** (self.e[0] / self.e[1])
        q = max(0.0, k - min(1, abs((x - self.at[0]) / (self.r[0] * sx))) ** (2 / self.e[1]))
        return (x, y, self.at[2] + self.r[2] * sz * q ** (self.e[1] / 2) + dz + off)

    def patch(self, left, right, y0, y1, m, off=0.006, thick=0.012, nx=14, ny=18, bevel=0.0):
        """표면에 달라붙는 조각(옷깃, 입, 주머니 등)."""
        v, f = [], []
        for i in range(ny + 1):
            y = y0 + (y1 - y0) * i / ny
            for j in range(nx + 1):
                v.append(self.front(left(y) + (right(y) - left(y)) * j / nx, y, off))
        for i in range(ny):
            for j in range(nx):
                a = i * (nx + 1) + j
                f.append((a, a + 1, a + nx + 2, a + nx + 1))
        return mesh(v, f, m, thick=thick)


def ball(r, at, m, seg=32):
    return Blob(at, r if isinstance(r, tuple) else (r, r, r)).mesh(m, seg, max(12, seg * 2 // 3))


def catmull(pts, n):
    out = []
    P = [pts[0]] + list(pts) + [pts[-1]]
    for i in range(1, len(P) - 2):
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(P[i - 1], P[i], P[i + 1], P[i + 2])))
    return out + [tuple(pts[-1])]


def tube(pts, radii, m, seg=20, steps=6, flat=1.0, closed=False, cap=True):
    """점들을 부드럽게 잇는 관. radii는 점마다의 굵기. flat은 납작한 정도."""
    if not isinstance(radii, (list, tuple)): radii = [radii] * len(pts)
    path = catmull([tuple(p) + (r,) for p, r in zip(pts, radii)], steps)
    v, f, up = [], [], None
    n = len(path)
    if cap and not closed:  # 끝을 둥글게 마무리
        def dome(end, inner):
            p, q = Vector(path[end][:3]), Vector(path[inner][:3]); d = (p - q).normalized(); r = path[end][3]
            return [tuple(p + d * r * s) + (max(r * c, 1e-4),) for s, c in ((0.38, 0.92), (0.71, 0.71), (0.92, 0.38), (1, 0.01))]
        path = dome(0, 1)[::-1] + path + dome(-1, -2); n = len(path)
    for i, p in enumerate(path):
        a, b = Vector(path[max(0, i - 1)][:3]), Vector(path[min(n - 1, i + 1)][:3])
        d = (b - a).normalized() if (b - a).length > 1e-7 else Vector((0, 1, 0))
        if up is None: up = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
        side = d.cross(up).normalized(); up = side.cross(d).normalized()
        for j in range(seg):
            t = math.tau * j / seg
            v.append(tuple(Vector(p[:3]) + (side * math.cos(t) + up * math.sin(t) * flat) * p[3]))
    for i in range(n if closed else n - 1):
        k = (i + 1) % n
        for j in range(seg):
            f.append((i * seg + j, i * seg + (j + 1) % seg, k * seg + (j + 1) % seg, k * seg + j))
    return mesh(v, f, m)


def ring(at, r, thick, m, axis="z", squash=1.0, e=1.0, seg=40):
    pts = []
    for i in range(seg):
        a = math.tau * i / seg
        u, w = r * _pw(math.cos(a), e), r * squash * _pw(math.sin(a), e)
        pts.append({"z": (at[0] + u, at[1] + w, at[2]), "y": (at[0] + u, at[1], at[2] + w), "x": (at[0], at[1] + w, at[2] + u)}[axis])
    return tube(pts, thick, m, seg=12, steps=1, closed=True, cap=False)


def box(size, at, m, bevel=0.01, rot=(0, 0, 0)):
    x, y, z = [s / 2 for s in size]
    v = [(a * x, b * y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    o = mesh(v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m, bevel=min(bevel, min(size) * 0.45))
    o.location = B(at)
    o.rotation_euler = (math.radians(rot[0]), math.radians(rot[2]), math.radians(rot[1]))
    return o


def text(s, size, at, m, depth=0.01, font=None, rot=(0, 0, 0)):
    c = bpy.data.curves.new("t", "FONT"); c.body = s; c.size = size; c.extrude = depth; c.bevel_depth = depth * 0.3
    c.align_x = c.align_y = "CENTER"
    if font: c.font = bpy.data.fonts.load(os.path.join(ROOT, font))
    o = bpy.data.objects.new("t", c); bpy.context.collection.objects.link(o)
    o.location = B(at); o.rotation_euler = (math.pi / 2 + math.radians(rot[0]), math.radians(rot[2]), math.radians(rot[1]))
    o.data.materials.append(m)
    return o


class Rig:
    """관절 모음. part(관절, 물체들)로 붙이면 관절마다 하나의 물체로 합쳐지고, 중심점이 관절 위치가 된다."""

    def __init__(self): self.j, self.parts, self.scale = {}, {}, {}

    def joint(self, name, at, parent=None): self.j[name] = (at, parent); self.parts[name] = []; return name

    def part(self, name, *objs): self.parts[name] += objs

    def build(self):
        made = {}
        for name, (at, parent) in self.j.items():
            bpy.ops.object.select_all(action="DESELECT")
            objs = self.parts[name]
            if objs:
                for o in objs: o.select_set(True)
                bpy.context.view_layer.objects.active = objs[0]
                bpy.ops.object.convert(target="MESH")
                objs = list(bpy.context.selected_objects); bpy.context.view_layer.objects.active = objs[0]
                if len(objs) > 1: bpy.ops.object.join()
                o = bpy.context.object
                bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
                bpy.context.scene.cursor.location = B(at)
                bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
            else:
                o = bpy.data.objects.new(name, None); bpy.context.collection.objects.link(o); o.location = B(at)
            o.name = name
            made[name] = o
        bpy.context.view_layer.update()
        for name, (at, parent) in self.j.items():
            if parent:
                made[name].parent = made[parent]
                made[name].location = B(at) - B(self.j[parent][0])
        for name, k in self.scale.items(): made[name].scale = (k, k, k)
        bpy.context.view_layer.update()
        return made


def export(path):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, path), export_format="GLB", export_yup=True, export_apply=True, export_animations=False)


def studio(cam, look, size, path, lens=50, samples=48, bg=None, key=60.0, film=False):
    """확인용 또는 카드 그림용 촬영."""
    s = bpy.context.scene
    s.render.engine = "CYCLES"; s.cycles.samples = samples; s.cycles.use_denoising = True
    s.render.resolution_x, s.render.resolution_y = size; s.render.film_transparent = film
    s.view_settings.view_transform = "AgX"; s.view_settings.look = "AgX - Medium High Contrast"
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True
    n = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    n.inputs[0].default_value = lin(bg or "#c8d8e8"); n.inputs[1].default_value = 0.7
    def area(at, power, sz, col):
        d = bpy.data.lights.new("a", "AREA"); d.energy = power; d.size = sz; d.color = lin(col)[:3]
        o = bpy.data.objects.new("a", d); bpy.context.collection.objects.link(o); o.location = B(at)
        o.rotation_euler = (B(look) - B(at)).to_track_quat("-Z", "Y").to_euler()
    L = Vector(look)
    k = (Vector(cam) - L).length
    area(tuple(L + Vector((-0.8, 0.9, 0.8)) * k), key * k * k, k * 0.5, "#fff1dc")
    area(tuple(L + Vector((0.9, 0.5, -0.8)) * k), key * 1.3 * k * k, k * 0.4, "#a9d4ff")
    c = bpy.data.cameras.new("c"); c.lens = lens
    o = bpy.data.objects.new("c", c); bpy.context.collection.objects.link(o); s.camera = o
    o.location = B(cam); o.rotation_euler = (B(look) - B(cam)).to_track_quat("-Z", "Y").to_euler()
    s.render.filepath = path; bpy.ops.render.render(write_still=True)
