# 닌자 08 스킨 그림 (skins/ninja_<front|side|back>.png)을 기본 문어 그림에서 다시 만든다.
# 2026-12-02 사용자: "너무 뭉개져 있는 느낌, 좀만 더 또렷하게". 예전 그림은 GPT 이미지를 줄인 것이라
# 몸이 거의 같은 보라 다섯 가지로 칠해져 흐릿했고 눈이 어두운 데 묻혔다.
# 여기서는: 테두리는 검정 그대로, 몸은 밝기 따라 네 단계 남색 옷(단계 차이가 뚜렷하게),
# 눈 줄(눈이 있는 줄)은 원래 문어 빨강을 남겨 얼굴이 드러나게, 그 위에 빨간 띠 + 뒤로 날리는 끈 두 가닥.
# 사용: python ninja_skin.py   (이 폴더에서)
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SUIT = [(20, 18, 32), (40, 37, 62), (68, 64, 100), (108, 104, 150)]
OUTLINE = (10, 8, 16)
BAND = [(150, 20, 30), (214, 38, 46), (246, 96, 92)]
# 보기마다: 눈 줄(이 줄들의 머리 안쪽은 원래 색), 띠 줄(두 줄), 머리 가로 범위, 끈이 나가는 쪽
VIEWS = {
    'front': {'slit': (9, 11), 'band': 4, 'head': (5, 23), 'tail': 'right'},
    'side': {'slit': (10, 12), 'band': 5, 'head': (5, 25), 'tail': 'left'},
    'back': {'slit': None, 'band': 5, 'head': (5, 23), 'tail': 'right'},
}


def lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def is_body(c):
    r, g, b = c[:3]
    return r > g + 35 and r > b + 25


def make(view):
    v = VIEWS[view]
    im = Image.open(os.path.join(HERE, 'octo_%s.png' % view)).convert('RGBA')
    w, h = im.size
    src = im.load()
    out = im.copy()
    px = out.load()
    x0, x1 = v['head']
    for y in range(h):
        for x in range(w):
            c = src[x, y]
            if c[3] == 0:
                continue
            in_slit = v['slit'] and v['slit'][0] <= y <= v['slit'][1] and x0 < x < x1
            if is_body(c):
                if in_slit:
                    continue  # 눈 줄: 문어 얼굴 그대로
                L = lum(c)
                if L < 60:
                    px[x, y] = OUTLINE + (255,)
                else:
                    i = 0 if L < 95 else (1 if L < 125 else (2 if L < 160 else 3))
                    px[x, y] = SUIT[i] + (255,)
            elif lum(c) < 40:
                px[x, y] = OUTLINE + (255,)
    # 이마 띠 두 줄 (머리 안 불투명 칸만), 윗줄은 밝게
    b = v['band']
    for y in (b, b + 1):
        for x in range(x0, x1 + 1):
            if px[x, y][3] > 0 and px[x, y][:3] != OUTLINE:
                px[x, y] = (BAND[2] if y == b else BAND[1]) + (255,)
    # 눈 줄 위아래 경계: 옷과 얼굴 사이를 짙게 한 줄 (또렷하게)
    if v['slit']:
        for y in (v['slit'][0] - 1, v['slit'][1] + 1):
            for x in range(x0 + 1, x1):
                if px[x, y][3] > 0 and px[x, y][:3] in SUIT:
                    px[x, y] = SUIT[0] + (255,)
    # 뒤로 날리는 끈 두 가닥 (머리 오른쪽/왼쪽 바깥)
    right = v['tail'] == 'right'
    edge = max(x for x in range(w) if px[x, b][3] > 0) if right else min(x for x in range(w) if px[x, b][3] > 0)
    d = 1 if right else -1
    tails = [(1, 0), (2, 0), (3, -1), (4, -1), (1, 1), (2, 2), (3, 2), (4, 3)]
    pts = []
    for dx, dy in tails:
        x, y = edge + d * dx, b + dy
        if 0 <= x < w and 0 <= y < h:
            pts.append((x, y))
    # 끈이 그림 밖으로 나가면 캔버스를 넓힌다
    need = max(0, max((edge + d * 5) - (w - 1), 0)) if right else max(0, -(edge - 5))
    if need:
        big = Image.new('RGBA', (w + need, h), (0, 0, 0, 0))
        big.alpha_composite(out, (0 if right else need, 0))
        out, px = big, big.load()
        if not right:
            edge += need
        w += need
        pts = [(edge + d * dx, b + dy) for dx, dy in tails]
    for (x, y) in pts:
        if px[x, y][3] == 0:
            px[x, y] = BAND[1] + (255,)
    for (x, y) in pts:  # 끈 둘레 테두리
        for ax, ay in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + ax, y + ay
            if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] == 0:
                px[nx, ny] = OUTLINE + (255,)
    return out


for view in ('front', 'side', 'back'):
    im = make(view)
    im.save(os.path.join(HERE, 'skins', 'ninja_%s.png' % view))
    print(view, im.size)
