# 닌자 스킨 눈 그리기: GPT 원본은 검은 바탕이라 바탕을 지울 때 검은 눈·복면 틈까지 같이 지워졌다.
# split_views.py 로 다시 뽑은 뒤 이걸 돌리면 머리띠 바로 아래에 복면 틈(조금 밝은 띠)과 눈을 도트로 다시 그린다.
# 사용: python assets/sprites/octo_px/ninja_eyes.py
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
INK = (27, 22, 38, 255)
SLIT = (112, 100, 130, 255)   # 복면 틈으로 보이는 피부 (몸보다 밝게)
EYE = (20, 16, 28, 255)
SHINE = (244, 240, 250, 255)


def band_rows(im):
    w, h = im.size
    px = im.load()
    ys = [y for y in range(h) if sum(1 for x in range(w) if px[x, y][3] > 0 and px[x, y][0] > 150 and px[x, y][1] < 90) >= 4]
    return min(ys), max(ys)


def span(im, y):
    px = im.load()
    xs = [x for x in range(im.width) if px[x, y][3] > 0]
    return xs[0], xs[-1]


def put(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height and im.getpixel((x, y))[3] > 0:
        im.putpixel((x, y), c)


def eye(im, cx, cy):
    for dy in range(3):
        for dx in range(3):
            put(im, cx + dx - 1, cy + dy - 1, EYE)
    put(im, cx - 1, cy - 1, SHINE)


def front(path):
    im = Image.open(path).convert('RGBA')
    b0, b1 = band_rows(im)
    y = b1 + 3
    x0, x1 = span(im, y)
    cx = (x0 + x1) // 2
    for yy in (y - 1, y, y + 1):  # 복면 틈
        for xx in range(cx - 8, cx + 9):
            put(im, xx, yy, SLIT)
    for xx in range(cx - 8, cx + 9):
        put(im, xx, y - 2, INK)
        put(im, xx, y + 2, INK)
    eye(im, cx - 4, y)
    eye(im, cx + 4, y)
    im.save(path)


def side(path):
    im = Image.open(path).convert('RGBA')
    b0, b1 = band_rows(im)
    y = b1 + 2
    x0, x1 = span(im, y)
    ex = x1 - 5
    for yy in (y - 1, y, y + 1):
        for xx in range(ex - 4, x1):
            put(im, xx, yy, SLIT)
    for xx in range(ex - 4, x1):
        put(im, xx, y - 2, INK)
        put(im, xx, y + 2, INK)
    eye(im, ex, y)
    im.save(path)


if __name__ == '__main__':
    front(os.path.join(HERE, 'skins', 'ninja_front.png'))
    side(os.path.join(HERE, 'skins', 'ninja_side.png'))
    print('ok')
