# 문어 스프라이트를 원래 도트 크기로 되돌린다 (assets/sprites/octo -> assets/sprites/octo_px).
# 원본은 도트 한 칸이 약 6px 인 큰 그림이라, 게임에서 그대로 줄이면(최근접) 도트가 뭉개진다.
# 칸마다 가운데 60% 영역에서 가장 많은 색을 골라 한 픽셀로 만든다. 사용: python pixelize.py assets/sprites/octo assets/sprites/octo_px
# 판은 한 칸 = 32 도트 격자(board.gd GRID)라, 스프라이트도 게임에서 그리는 크기 x 32 도트로 맞춘다.
# TARGET: 이름 -> ('h' 높이 기준 | 'max' 긴 변 기준, 도트 수). 목록에 없으면 원본 도트(약 6px) 크기 그대로
import sys, os, glob, collections
from PIL import Image
BLK = 6.0
TARGET = {
    'octo_front': ('h', 26), 'octo_back': ('h', 26), 'octo_side': ('h', 26),
    'researcher_front': ('h', 35), 'researcher_back': ('h', 35), 'researcher_side': ('h', 35),
    'cart': ('h', 30), 'tank': ('h', 34),
    'camera_up': ('max', 25), 'camera_right': ('max', 25), 'camera_down': ('max', 25),
    'drain': ('max', 29), 'puddle': ('max', 30),
    'trail_big': ('max', 26), 'trail_small': ('max', 26), 'ink': ('max', 26),
}
def pixelize(src, blk=BLK):
    im = Image.open(src).convert('RGBA')
    bb = im.getbbox()  # 투명 여백을 잘라 내야 도트 수가 그리는 크기와 맞는다
    if bb:
        im = im.crop(bb)
    w, h = im.size; px = im.load()
    name = os.path.splitext(os.path.basename(src))[0]
    if name in TARGET:
        kind, n = TARGET[name]
        blk = (h if kind == 'h' else max(w, h)) / n
    W, H = max(1, round(w / blk)), max(1, round(h / blk))
    out = Image.new('RGBA', (W, H)); op = out.load()
    for ty in range(H):
        for tx in range(W):
            x0, x1 = tx * w / W, (tx + 1) * w / W
            y0, y1 = ty * h / H, (ty + 1) * h / H
            # center 60% of the block
            cx0, cx1 = int(x0 + (x1 - x0) * 0.2), max(int(x0 + (x1 - x0) * 0.8), int(x0 + (x1 - x0) * 0.2) + 1)
            cy0, cy1 = int(y0 + (y1 - y0) * 0.2), max(int(y0 + (y1 - y0) * 0.8), int(y0 + (y1 - y0) * 0.2) + 1)
            cnt = collections.Counter(); acc = {}
            for y in range(cy0, min(cy1, h)):
                for x in range(cx0, min(cx1, w)):
                    c = px[x, y]
                    if c[3] < 128:
                        key = None
                    else:
                        key = (c[0] // 24, c[1] // 24, c[2] // 24)
                    cnt[key] += 1
                    if key is not None:
                        a = acc.setdefault(key, [0, 0, 0, 0]); a[0] += c[0]; a[1] += c[1]; a[2] += c[2]; a[3] += 1
            key = cnt.most_common(1)[0][0]
            if key is None:
                op[tx, ty] = (0, 0, 0, 0)
            else:
                a = acc[key]; op[tx, ty] = (a[0] // a[3], a[1] // a[3], a[2] // a[3], 255)
    return out
NCOL = 16  # 스프라이트 하나당 색 수. AI 원본은 칸마다 미세하게 다른 색이 수백 개라 (400+) 도트가 지저분해 보인다


def reduce_colors(im, n=NCOL):
    a = im.split()[3]
    rgb = Image.new('RGB', im.size, (0, 0, 0))
    rgb.paste(im.convert('RGB'), mask=a)
    q = rgb.quantize(n, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert('RGB')
    out = Image.new('RGBA', im.size)
    op, qp, ap = out.load(), q.load(), a.load()
    for y in range(im.height):
        for x in range(im.width):
            op[x, y] = qp[x, y] + (255,) if ap[x, y] > 128 else (0, 0, 0, 0)
    return out


if __name__ == '__main__':
    src_dir, dst_dir = sys.argv[1], sys.argv[2]
    os.makedirs(dst_dir, exist_ok=True)
    for f in sorted(glob.glob(os.path.join(src_dir, '*.png'))):
        o = reduce_colors(pixelize(f)); o.save(os.path.join(dst_dir, os.path.basename(f))); print(os.path.basename(f), o.size)
