# GPT 도트 그림(1024px, 초록 #00FF00 바탕) -> 게임용 도트 스프라이트.
# 그냥 줄이면 GPT 그림의 도트 칸과 줄이는 칸이 어긋나 뭉개진다. 그래서
#  1) 초록 바탕을 지우고
#  2) 그림 속 도트 칸 크기(주기)와 시작 위치(위상)를 가로·세로 따로 찾고 (색이 바뀌는 경계가 가장 잘 겹치는 격자)
#  3) 칸마다 가운데 영역에서 가장 많은 색 하나를 고르고
#  4) 색을 몇 개로 묶어(팔레트) 안티에일리어싱 잡색을 없애고, 외톨이 점을 정리한다.
# 사용: python gpt_to_px.py <gpt.png> <ref_sprite.png> <out.png> [색 수=20]
#   ref_sprite 는 높이 비교용 (결과 높이가 크게 다르면 경고만 한다)
import sys
from collections import Counter
from PIL import Image


def load_keyed_full(path):
    im = Image.open(path).convert('RGBA')
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if g > 150 and g > r * 1.4 and g > b * 1.4:
                px[x, y] = (0, 0, 0, 0)
    return im


def load_keyed(path):
    im = load_keyed_full(path)
    return im.crop(im.getbbox())


def edge_profile(im, axis):
    w, h = im.size
    px = im.load()
    prof = [0.0] * (w if axis == 0 else h)
    if axis == 0:
        for x in range(1, w):
            s = 0
            for y in range(0, h, 2):
                a, b = px[x, y], px[x - 1, y]
                s += abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2]) + abs(a[3] - b[3])
            prof[x] = s
    else:
        for y in range(1, h):
            s = 0
            for x in range(0, w, 2):
                a, b = px[x, y], px[x, y - 1]
                s += abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2]) + abs(a[3] - b[3])
            prof[y] = s
    return prof


def find_grid(prof, lo=14.0, hi=60.0):
    # 경계 세기가 격자선(주기 p, 위상 o) 근처에 얼마나 몰리는지로 점수
    n = len(prof)
    total = sum(prof) or 1.0
    best = (0.0, 20.0, 0.0)
    p = lo
    while p <= hi:
        for o10 in range(0, int(p * 10), 5):
            o = o10 / 10.0
            s = 0.0
            k = o
            while k < n:
                i = int(round(k))
                for d in (-1, 0, 1):
                    if 0 <= i + d < n:
                        s += prof[i + d] * (1.0 if d == 0 else 0.5)
                k += p
            score = s / total - 1.6 / p  # 작은 주기일수록 우연히 많이 맞으니 벌점
            if score > best[0]:
                best = (score, p, o)
        p += 0.25
    return best[1], best[2]


def sample(im, px_, ox, py_, oy):
    w, h = im.size
    src = im.load()
    cols = []
    x = ox
    while x < w:
        cols.append(x)
        x += px_
    rows = []
    y = oy
    while y < h:
        rows.append(y)
        y += py_
    # 격자선 사이가 칸. 첫 칸이 격자선 앞에 있으면 앞에 하나 더
    if ox > px_ * 0.3:
        cols.insert(0, ox - px_)
    if oy > py_ * 0.3:
        rows.insert(0, oy - py_)
    out = Image.new('RGBA', (len(cols), len(rows)))
    op = out.load()
    for j, y0 in enumerate(rows):
        for i, x0 in enumerate(cols):
            cnt = Counter()
            for yy in range(int(y0 + py_ * 0.3), int(y0 + py_ * 0.7) + 1):
                for xx in range(int(x0 + px_ * 0.3), int(x0 + px_ * 0.7) + 1):
                    if 0 <= xx < w and 0 <= yy < h:
                        c = src[xx, yy]
                        cnt[(0, 0, 0, 0) if c[3] < 128 else (c[0] // 8 * 8, c[1] // 8 * 8, c[2] // 8 * 8, 255)] += 1
            op[i, j] = cnt.most_common(1)[0][0] if cnt else (0, 0, 0, 0)
    return out.crop(out.getbbox())


def tidy(im, ncol):
    w, h = im.size
    rgb = Image.new('RGB', im.size, (0, 0, 0))
    rgb.paste(im.convert('RGB'), mask=im.split()[3])
    q = rgb.quantize(ncol, method=Image.Quantize.MEDIANCUT).convert('RGB')
    out = Image.new('RGBA', im.size)
    a = im.split()[3].load()
    qp, op = q.load(), out.load()
    for y in range(h):
        for x in range(w):
            op[x, y] = qp[x, y] + (255,) if a[x, y] > 128 else (0, 0, 0, 0)
    # 외톨이 투명 구멍 / 삐져나온 점 정리
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            n = [op[x - 1, y], op[x + 1, y], op[x, y - 1], op[x, y + 1]]
            if op[x, y][3] == 0 and all(c[3] > 0 for c in n):
                op[x, y] = Counter(n).most_common(1)[0][0]
            elif op[x, y][3] > 0 and sum(c[3] > 0 for c in n) <= 1:
                op[x, y] = (0, 0, 0, 0)
    return out


if __name__ == '__main__':
    src, ref, dst = sys.argv[1], sys.argv[2], sys.argv[3]
    ncol = int(sys.argv[4]) if len(sys.argv) > 4 else 20
    im = load_keyed(src)
    gx, ox = find_grid(edge_profile(im, 0))
    gy, oy = find_grid(edge_profile(im, 1))
    g = (gx + gy) / 2.0  # 도트는 정사각형
    out = tidy(sample(im, g, ox, g, oy), ncol)
    out.save(dst)
    rh = Image.open(ref).height
    print(dst, out.size, 'grid %.2f' % g, '(ref h %d)' % rh)
