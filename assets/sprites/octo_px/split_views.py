# GPT 3면도(앞·옆·뒤가 한 장에 나란히, 초록 바탕) -> 스킨 스프라이트 세 장.
# 1) 초록 바탕 지우기  2) 큰 덩어리 세 개를 왼쪽부터 앞·옆·뒤로 (작은 반짝이 조각은 가까운 덩어리에 붙임)
# 3) 그림 전체에서 도트 칸 크기를 한 번 찾고(gpt_to_px.find_grid), 문어 높이가 원래 스프라이트(26도트)와
#    많이 다르면 높이를 26도트에 맞춘 칸 크기로 바꾼다  4) 칸 가운데 색 → 16색 → 정리
# 사용: python split_views.py <gpt.png> <skin id>   (결과: assets/sprites/octo_px/skins/<id>_<front|side|back>.png)
import os
import sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gpt_to_px as G  # noqa: E402
import pixelize as PZ  # noqa: E402

TARGET_H = 26


def blobs(im):
    w, h = im.size
    a = im.split()[3].load()
    seen = bytearray(w * h)
    out = []
    for y in range(h):
        for x in range(w):
            if a[x, y] == 0 or seen[y * w + x]:
                continue
            stack = [(x, y)]
            seen[y * w + x] = 1
            x0 = x1 = x
            y0 = y1 = y
            n = 0
            while stack:
                cx, cy = stack.pop()
                n += 1
                x0, x1, y0, y1 = min(x0, cx), max(x1, cx), min(y0, cy), max(y1, cy)
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < w and 0 <= ny < h and a[nx, ny] and not seen[ny * w + nx]:
                        seen[ny * w + nx] = 1
                        stack.append((nx, ny))
            out.append([n, x0, y0, x1 + 1, y1 + 1])
    return out


def key_any(path, dark=95):
    """바탕 지우기: 초록 바탕이면 초록을, 아니면(검은 바탕 + 은은한 빛번짐) 가장자리에서 어두운 픽셀을 따라 번져 지운다.
    어두운 외곽선도 같이 지워질 수 있어서, 줄인 뒤 add_outline 으로 한 도트 외곽선을 다시 두른다"""
    im = Image.open(path).convert('RGBA')
    w, h = im.size
    px = im.load()
    c = px[2, 2]
    if c[1] > 150 and c[1] > c[0] * 1.4:
        return G.load_keyed_full(path), False
    seen = bytearray(w * h)
    stack = [(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)]
    while stack:
        x, y = stack.pop()
        if seen[y * w + x]:
            continue
        r, g, b, a = px[x, y]
        if max(r, g, b) >= dark:
            continue
        seen[y * w + x] = 1
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx]:
                stack.append((nx, ny))
    return im, True


def add_outline(im, col=(27, 22, 38, 255)):
    w, h = im.size
    src = im.copy().load()
    px = im.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 0:
                continue
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0:
                    px[x, y] = col
                    break
    return im


def trim_dark_rim(im, dark=55):
    """검은 바탕 + 빛번짐 그림에서 남은 어두운 테두리 얼룩을 깎는다: 바깥 투명에서 시작해 어두운 도트를 따라 지움.
    눈·복면처럼 몸 안쪽에 둘러싸인 어두운 도트는 바깥과 닿지 않으니 남는다"""
    w, h = im.size
    px = im.load()
    seen = set()
    stack = [(x, y) for x in range(w) for y in range(h) if px[x, y][3] == 0]
    while stack:
        x, y = stack.pop()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if not (0 <= nx < w and 0 <= ny < h) or (nx, ny) in seen:
                continue
            c = px[nx, ny]
            if c[3] > 0 and max(c[0], c[1], c[2]) < dark:
                seen.add((nx, ny))
                px[nx, ny] = (0, 0, 0, 0)
                stack.append((nx, ny))
    return im


def pad1(im):
    out = Image.new('RGBA', (im.width + 2, im.height + 2))
    out.paste(im, (1, 1))
    return out


def main(src, sid, by_width=False):
    im, dark_bg = key_any(src)
    bs = sorted(blobs(im), key=lambda b: -b[0])
    big = sorted(bs[:3], key=lambda b: b[1])
    if len(big) < 3:
        raise SystemExit('3 views not found: %d' % len(big))
    for b in bs[3:]:  # 작은 조각은 가로로 가장 가까운 큰 덩어리에
        cx = (b[1] + b[3]) / 2
        j = min(range(3), key=lambda i: abs((big[i][1] + big[i][3]) / 2 - cx))
        if b[0] > 4:
            big[j][1], big[j][2] = min(big[j][1], b[1]), min(big[j][2], b[2])
            big[j][3], big[j][4] = max(big[j][3], b[3]), max(big[j][4], b[4])
    gx, _ = G.find_grid(G.edge_profile(im, 0))
    gy, _ = G.find_grid(G.edge_profile(im, 1))
    g = (gx + gy) / 2.0
    # 앞모습 높이를 26 도트에 맞추는 칸 크기와 비교해서 많이 다르면 그쪽으로
    # 칸 크기를 잘못 찾았을 때만(앞모습이 20~40 도트 밖) 26 도트 높이에 맞춘 칸으로 바꾼다.
    # 모자·헬멧이 있으면 원래 더 크니 강제로 26 에 맞추지 않는다 (게임은 도트 크기를 기본 문어와 같게 그린다)
    fh = big[0][4] - big[0][2]
    if not (20 <= fh / g <= 40):
        g = fh / TARGET_H
    if by_width:  # 그림의 도트가 기본 문어보다 굵게 나왔을 때: 앞모습 몸 너비를 기본 문어(28 도트)에 맞춘다
        g = (big[0][3] - big[0][1]) / 28.0
    dst = os.path.join(HERE, 'skins')
    os.makedirs(dst, exist_ok=True)
    for view, b in zip(('front', 'side', 'back'), big):
        crop = im.crop((b[1], b[2], b[3], b[4]))
        gx2, ox = G.find_grid(G.edge_profile(crop, 0), g * 0.85, g * 1.15)
        gy2, oy = G.find_grid(G.edge_profile(crop, 1), g * 0.85, g * 1.15)
        out = G.tidy(G.sample(crop, g, ox, g, oy), PZ.NCOL)
        if dark_bg:
            out = add_outline(trim_dark_rim(pad1(out)))
            out = pad1(out.crop(out.getbbox()))
        p = os.path.join(dst, '%s_%s.png' % (sid, view))
        out.save(p)
        print(p, out.size, 'grid %.2f' % g)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], '--by-width' in sys.argv)
