"""바닥 나무와 옷감 질감을 계산으로 만든다."""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures")
rng = np.random.default_rng(5)
def save(a, n): Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(os.path.join(OUT, n))
def normal(h, k):
    dy, dx = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k, (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k
    n = np.dstack([-dx, dy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True); return (n * .5 + .5) * 255
# 헤링본 없이 길게 까는 원목 마루
N, rows = 1024, 8; H = N // rows
alb, hei, rough = np.zeros((N, N, 3)), np.zeros((N, N)), np.zeros((N, N))
for r in range(rows):
    cut = int(rng.integers(0, N))
    for seg in range(2):
        tone = rng.uniform(.86, 1.1); base = np.array([196, 150, 103.]) * tone + rng.uniform(-6, 6, 3)
        g = gaussian_filter(rng.standard_normal((H, N)), (1.1, 60), mode="wrap"); g /= g.std()
        y = np.arange(H)[:, None]; w = gaussian_filter(rng.standard_normal((H, N)), (14, 90), mode="wrap"); w /= w.std()
        rings = np.sin(y / 5.5 + w * 3.2)
        c = base + (g * 7 + rings * 6)[..., None] * [1, .9, .7]
        xs = (np.arange(N // 2) + cut + seg * N // 2) % N
        alb[r * H:(r + 1) * H, xs] = c[:, xs]; hei[r * H:(r + 1) * H, xs] = (g * .12 + rings * .1)[:, xs]; rough[r * H:(r + 1) * H, xs] = 95 + g[:, xs] * 9 + rings[:, xs] * 6
        for d in range(-2, 2): x = (cut + seg * N // 2 + d) % N; alb[r * H:(r + 1) * H, x] *= .5; hei[r * H:(r + 1) * H, x] -= 2
    for d in range(3): alb[(r * H + d) % N] *= .5; hei[(r * H + d) % N] -= 2
save(alb, "wood.png"); save(normal(gaussian_filter(hei, .7, mode="wrap"), .8), "wood_n.png"); save(rough, "wood_r.png")
M = 256; x, y = np.meshgrid(np.arange(M), np.arange(M)); p = 8
over = ((x // p + y // p) % 2 == 0)
h = np.where(over, np.abs(np.sin(np.pi * y / p)) * (1 + .25 * np.abs(np.sin(np.pi * x / p))), np.abs(np.sin(np.pi * x / p)) * (1 + .25 * np.abs(np.sin(np.pi * y / p))))
save(normal(gaussian_filter(h + rng.standard_normal((M, M)) * .15, .8, mode="wrap"), 1.1), "weave_n.png")
k = gaussian_filter(rng.standard_normal((512, 512)), 2, mode="wrap"); save(normal(k / k.std(), .22), "plaster_n.png")
