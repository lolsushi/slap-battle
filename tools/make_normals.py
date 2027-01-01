"""평면 캐릭터 그림에서 볼록한 정도를 계산해 법선 맵을 만든다.
윤곽선으로 나뉜 칸마다 가운데가 볼록하다고 보고, 몸 전체도 살짝 볼록하게 한다. 그래서 조명을 받으면 입체로 보인다."""
import glob, os
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")

def dome(d, r):
    return r * np.sqrt(np.clip(1 - (1 - np.minimum(d, r) / r) ** 2, 0, 1))

for path in glob.glob(os.path.join(ROOT, "actors", "*.png")):
    if path.endswith("_n.png"): continue
    im = np.asarray(Image.open(path).convert("RGBA")).astype(float)
    solid = im[..., 3] > 128
    ink = np.abs(im[..., :3] - [31, 45, 58]).sum(-1) < 60
    part = dome(edt(np.pad(solid & ~ink, 1))[1:-1, 1:-1], 46)
    body = dome(edt(np.pad(solid, 1))[1:-1, 1:-1], 130)
    h = gaussian_filter(part * 0.55 + body * 0.75, 4)
    dy, dx = np.gradient(h)
    n = np.dstack([-dx, dy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).round().astype(np.uint8)).save(path[:-4] + "_n.png")

# 바닥 카펫 타일: 칸마다 결 방향이 번갈아 바뀐다
rng = np.random.default_rng(5); N = 512
def fuzz(sx, sy):
    f = gaussian_filter(rng.standard_normal((N // 2, N // 2)), (sy, sx), mode="wrap"); return f / f.std()
tile = np.block([[fuzz(4, .7), fuzz(.7, 4)], [fuzz(.7, 4), fuzz(4, .7)]])
base = np.array([126, 146, 160.]) + np.where(np.add.outer(np.arange(N) // (N // 2), np.arange(N) // (N // 2)) % 2, 5, -5)[..., None]
c = base + tile[..., None] * 7
e = np.minimum(np.arange(N) % (N // 2), N // 2 - 1 - np.arange(N) % (N // 2)); seam = np.minimum.outer(e, e) < 2
c[seam] *= .82
Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(os.path.join(ROOT, "textures", "carpet.png"))
