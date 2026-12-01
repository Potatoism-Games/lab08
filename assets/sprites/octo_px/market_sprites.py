# 어시장 챕터(docs/octopus/02-RULES-SPEC.md 15절) 스프라이트를 만든다 -> assets/sprites/octo_px/market/
# 사용: python market_sprites.py   (이 폴더에서)
#
# - 상인(merchant_*): 연구원 스프라이트를 다시 칠한다. 흰 가운 -> 노란 고무 앞치마, 바지 아래 -> 초록 장화,
#   손전등 -> 생선, 머리에 흰 수건. 같은 도트 그림이라 1부와 크기·느낌이 맞는다.
# - 좌판 주인(stall_*): 연구원 윗몸을 다시 칠해(뽀글머리 이모, 빨간 조끼) 나무 좌판 뒤에 앉힌다.
#   카메라처럼 제자리에서 도는 적이라 앞·옆·뒤 세 장.
# - 고양이(cat_*): 손으로 찍은 도트 (왼쪽 절반을 그려 좌우 대칭으로 펼친다. 옆모습은 통째로).
# - 스티로폼 상자(styro, 카트 O 자리), 활어 수조(fish_tank, ~ 자리): 사각형 조합으로 그린다.
# 색은 1부 스프라이트처럼 검은 테두리 + 3~4단 명암.
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'market')
os.makedirs(OUT, exist_ok=True)


def load(name):
    return Image.open(os.path.join(HERE, name + '.png')).convert('RGBA')


def lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def ramp(c, cols, lo, hi):
    """밝기 lo..hi 를 cols(어두운 -> 밝은) 단계로 나눠 고른다"""
    t = (lum(c) - lo) / max(1.0, hi - lo)
    i = min(len(cols) - 1, max(0, int(t * len(cols))))
    return cols[i] + (255,)


# 연구원 그림의 색 묶음 (researcher_*.png 에서 뽑은 값)
COAT = {(251, 248, 241), (209, 203, 199), (159, 162, 173), (126, 134, 145), (217, 212, 203), (174, 176, 182),
        (142, 145, 159), (253, 251, 245), (146, 149, 160), (171, 174, 181), (202, 199, 194), (233, 224, 207),
        (253, 250, 233)}
PANTS = {(40, 59, 80), (33, 44, 58), (53, 63, 74), (82, 105, 122), (82, 86, 92)}
HAIR = {(42, 25, 21), (89, 50, 31), (66, 37, 29), (82, 45, 34), (57, 32, 26), (110, 62, 42), (29, 19, 18),
        (113, 105, 85)}
LIGHT = {(129, 89, 5), (194, 139, 6), (132, 89, 2), (171, 123, 12), (247, 208, 78), (205, 161, 60),
         (251, 234, 154), (162, 107, 4), (112, 77, 19)}

APRON = [(150, 70, 18), (214, 128, 30), (244, 176, 52), (255, 222, 120)]
BOOT = [(28, 64, 44), (46, 104, 64), (84, 150, 92)]
WORK_PANTS = [(46, 40, 38), (70, 60, 54)]
FISH = [(52, 70, 96), (104, 136, 170), (182, 204, 222), (236, 244, 248)]
TOWEL = [(196, 200, 204), (244, 244, 238)]
PERM = [(74, 62, 84), (116, 100, 128), (160, 146, 172)]
VEST = [(112, 26, 40), (176, 48, 60), (222, 90, 96), (246, 150, 140)]

# 보기마다: 머리끈 줄, 장화가 시작하는 줄 (연구원 그림 기준)
VIEWS = {'front': (5, 27), 'side': (5, 27), 'back': (5, 26)}


def recolor(im, fn):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            c = px[x, y]
            if c[3] == 0:
                continue
            n = fn(x, y, c[:3])
            if n:
                px[x, y] = n
    return im


def merchant(view):
    band, boot = VIEWS[view]
    im = load('researcher_' + view)
    hair_rows = {band, band + 1}

    def fn(x, y, c):
        if c in COAT:
            return ramp(c, APRON, 120, 255)
        if c in LIGHT:
            return ramp(c, FISH, 60, 240)
        if y >= boot and (c in PANTS or c in HAIR):
            return ramp(c, BOOT, 20, 110) if c != (0, 0, 0) else None
        if c in PANTS:
            return ramp(c, WORK_PANTS, 30, 110)
        if y in hair_rows and c in HAIR and y < 12:
            return ramp(c, TOWEL, 20, 100)
        return None
    return recolor(im, fn)


def counter(w):
    """나무 좌판 + 얼음 위 생선 (w×12)"""
    im = Image.new('RGBA', (w, 12), (0, 0, 0, 0))
    px = im.load()
    wood = [(96, 56, 30), (140, 86, 44), (180, 120, 64)]
    for y in range(12):
        for x in range(w):
            edge = x == 0 or x == w - 1 or y == 11
            if edge:
                px[x, y] = (0, 0, 0, 255)
            elif y <= 3:
                px[x, y] = (214, 236, 244, 255) if (x * 7 + y * 3) % 5 else (250, 254, 255, 255)  # 얼음 판
            elif y == 4:
                px[x, y] = (0, 0, 0, 255)
            else:
                k = 1 if (y - 5) % 3 else 0
                if x % 7 == 3:
                    k = 0
                px[x, y] = wood[k + (1 if y == 5 else 0)] + (255,)
    # 얼음 위 생선 두 마리 (몸 + 꼬리)
    for fx in (3, w // 2 + 2):
        for i in range(7):
            px[fx + i, 1] = (0, 0, 0, 255)
            px[fx + i, 2] = FISH[2 if i < 5 else 1] + (255,)
            px[fx + i, 3] = (0, 0, 0, 255)
        px[fx + 1, 2] = (0, 0, 0, 255)  # 눈
        px[fx + 7, 1] = FISH[1] + (255,)
        px[fx + 7, 3] = FISH[1] + (255,)
    return im


def stall(view):
    src = load('researcher_' + view)
    top = 22 if view != 'back' else 21
    body = src.crop((0, 0, src.width, top))

    def fn(x, y, c):
        if c in HAIR:
            return ramp(c, PERM, 15, 110)
        if c in COAT:
            return ramp(c, VEST, 120, 255)
        if c in LIGHT:
            return ramp(c, FISH, 60, 240)
        return None
    body = recolor(body, fn)
    cw = 26
    w = max(cw, body.width)
    out = Image.new('RGBA', (w, top + 10), (0, 0, 0, 0))
    out.alpha_composite(body, ((w - body.width) // 2, 0))
    out.alpha_composite(counter(cw), ((w - cw) // 2, top - 2))
    return out


def mirror_rows(left):
    return [r + r[-2::-1] for r in left]


CAT_PAL = {'a': (0, 0, 0), 'o': (232, 146, 62), 'p': (244, 150, 150), 's': (160, 76, 30), 'g': (120, 200, 90),
           'w': (250, 242, 226), 'd': (196, 110, 44), 'n': (226, 120, 130)}

CAT_FRONT = mirror_rows([
    '.a.......',
    'aoa......',
    'apoa.....',
    'apooaaaaa',
    'aoosoosoo',
    'aoooooooo',
    'aogaooooo',
    'aoaaooooo',
    'aooowwwwn',
    'aooowwwwa',
    '.aoowwwww',
    '..aaoooww',
    '.aoosoooo',
    'aoooowwww',
    'aosoowwww',
    'aoooowwww',
    'adooowwww',
    'adoaawwaw',
    '.aaaaaaaa',
])

CAT_BACK = mirror_rows([
    '.a.......',
    'aoa......',
    'aooa.....',
    'aoooaaaaa',
    'aoosoosoo',
    'aoooooooo',
    'aoosoosoo',
    'aoooooooo',
    '.aoososoo',
    '..aaooooo',
    '.aoooosos',
    'aoosooooo',
    'aooooosos',
    'aoosooooo',
    'aooooosos',
    'aoooooooo',
    'adooooooo',
    'adooooaaa',
    '.aaaaaaso',
])

CAT_SIDE = [
    '..........a...a.....',
    '.........aoa.aoa....',
    '.........aoooooa....',
    '........aoosooosa...',
    '........aooooogaa...',
    '........aoooowwna...',
    '.........aoowwwa....',
    '.aa.......aaaaa.....',
    'aoa.....aoooooa.....',
    'aoa...aaoososoaa....',
    '.aoaaaoosoooooowa...',
    '..aoooooooosoooowa..',
    '...aoosooosooooowa..',
    '...adoooooooooowwa..',
    '...adoooooooooowwa..',
    '...adaoaaaaaoaowa...',
    '...awaw.....awawa...',
    '...aaaa.....aaaa....',
]


def from_rows(rows, pal):
    w = max(len(r) for r in rows)
    im = Image.new('RGBA', (w, len(rows)), (0, 0, 0, 0))
    px = im.load()
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != '.':
                px[x, y] = pal[ch] + (255,)
    return im


def styro():
    """스티로폼 생선 상자 (카트 O 자리): 위 뚜껑이 살짝 열려 꼬리가 삐죽, 파란 띠·붉은 글씨 줄"""
    w, h = 26, 26
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    px = im.load()
    top = [(236, 242, 246), (250, 252, 253)]
    face = [(170, 182, 194), (204, 214, 222), (226, 232, 238)]
    for y in range(h):
        for x in range(w):
            if y < 9:  # 윗면 (비스듬히 본 뚜껑)
                if y == 0 or x == 0 or x == w - 1:
                    px[x, y] = (0, 0, 0, 255)
                else:
                    px[x, y] = top[1 if (x + y) % 6 else 0] + (255,)
            elif y == 9:
                px[x, y] = (0, 0, 0, 255)
            else:
                if x == 0 or x == w - 1 or y == h - 1:
                    px[x, y] = (0, 0, 0, 255)
                elif y == h - 2:
                    px[x, y] = face[0] + (255,)
                else:
                    px[x, y] = face[2 if x < 3 else 1] + (255,)
    for x in range(1, w - 1):
        px[x, 13] = (52, 104, 186, 255)  # 파란 테이프
        px[x, 14] = (36, 74, 140, 255)
    for x in (6, 7, 9, 10, 11, 14, 15, 17, 18, 19):  # 붉은 글씨 흉내 (도트 덩어리)
        px[x, 18] = (190, 44, 44, 255)
        px[x, 19] = (190, 44, 44, 255) if x % 2 else (150, 30, 34, 255)
    # 뚜껑 틈의 생선 꼬리
    for (x, y) in [(18, 1), (19, 1), (17, 2), (18, 2), (19, 2), (20, 2), (18, 3), (19, 3)]:
        px[x, y] = FISH[1] + (255,)
    for (x, y) in [(17, 1), (20, 1), (16, 2), (21, 2), (17, 3), (20, 3), (18, 4), (19, 4)]:
        px[x, y] = (0, 0, 0, 255)
    # 뚜껑 경계선 (살짝 들림)
    for x in range(1, w - 1):
        px[x, 4] = top[0] + (255,) if px[x, 4][:3] != (0, 0, 0) else px[x, 4]
    return im


def fish_tank():
    """활어 수조 (위에서 비스듬히): 회색 틀 + 파란 물 + 물고기 두 마리 + 기포"""
    w, h = 30, 24
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    px = im.load()
    frame = [(70, 84, 92), (120, 136, 146), (170, 186, 194)]
    water = [(18, 84, 140), (30, 124, 186), (64, 170, 220), (150, 220, 244)]
    for y in range(h):
        for x in range(w):
            if x == 0 or x == w - 1 or y == 0 or y == h - 1:
                px[x, y] = (0, 0, 0, 255)
            elif x == 1 or y == 1:
                px[x, y] = frame[2] + (255,)
            elif x == w - 2 or y == h - 2:
                px[x, y] = frame[0] + (255,)
            elif y >= h - 7:  # 앞면 유리 (진한 물)
                px[x, y] = water[0 if y == h - 3 else 1] + (255,)
            elif y == h - 8:
                px[x, y] = frame[1] + (255,)
            else:
                px[x, y] = water[2 if (x + y * 2) % 9 else 3] + (255,)
    # 물고기 (등 짙은 파랑, 배 은색)
    for fx, fy, flip in ((5, 5, False), (15, 10, True)):
        body = [(0, 0), (1, -1), (2, -1), (3, -1), (4, -1), (1, 0), (2, 0), (3, 0), (4, 0), (5, 0),
                (1, 1), (2, 1), (3, 1), (4, 1), (6, -1), (6, 1), (7, -1), (7, 1), (6, 0)]
        for dx, dy in body:
            xx = fx + (7 - dx if flip else dx)
            if 1 < xx < w - 2:
                c = FISH[1] if dy < 0 else (FISH[3] if dy > 0 else FISH[2])
                if dx >= 6:
                    c = FISH[0]
                px[xx, fy + dy] = c + (255,)
        ex = fx + (6 if flip else 1)
        px[ex, fy - 1] = (0, 0, 0, 255)
    for bx, by in ((22, 4), (23, 7), (21, 9), (8, 12)):
        px[bx, by] = (230, 248, 255, 255)
    return im


def save(im, name):
    im.save(os.path.join(OUT, name + '.png'))
    print(name, im.size)


for v in ('front', 'side', 'back'):
    save(merchant(v), 'merchant_' + v)
    save(stall(v), 'stall_' + v)
save(from_rows(CAT_FRONT, CAT_PAL), 'cat_front')
save(from_rows(CAT_BACK, CAT_PAL), 'cat_back')
save(from_rows(CAT_SIDE, CAT_PAL), 'cat_side')
save(styro(), 'styro')
save(fish_tank(), 'fish_tank')
