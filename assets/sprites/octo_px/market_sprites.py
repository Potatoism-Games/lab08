# 어시장 챕터(docs/octopus/02-RULES-SPEC.md 15절) 스프라이트를 만든다 -> assets/sprites/octo_px/market/
# 사용: python market_sprites.py   (이 폴더에서)
#
# - 상인(merchant_*): 연구원 스프라이트를 다시 칠한다. 흰 가운 -> 노란 고무 앞치마, 바지 아래 -> 초록 장화,
#   손전등 -> 생선, 머리에 흰 수건. 같은 도트 그림이라 1부와 크기·느낌이 맞는다.
# - 좌판 주인(stall_*): 연구원 윗몸을 다시 칠해(뽀글머리 이모, 빨간 조끼) 나무 좌판 뒤에 앉힌다.
#   카메라처럼 제자리에서 도는 적이라 앞·옆·뒤 세 장.
# - 고양이(cat_*): 타원·삼각형으로 칠하고 테두리를 자동으로 두른 앉은 고양이. 보기마다 애니메이션 시트
#   (cat_<view>_sheet: 줄 = 표정 open·blink·twitch·alert(+ 앞모습 lick·yawn), 칸 = 꼬리 흔들림 4장).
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


# ---------- 고양이 (2026-12-02 다시 그림: "옆으로 너무 넓다" -> 앉은 자세로 세로가 더 길게) ----------
# 도형(타원·삼각형·꼬리 점)으로 칠한 뒤 바깥에 검은 테두리를 자동으로 두른다. 머리·몸 사이는 짙은 줄로 나눈다.
# 각 보기마다 기본 + idle 한 장(꼬리 끝 휙, 귀 쫑긋). 판이 가끔 idle 장을 잠깐 보여 준다 (board_market._cat_idle).
CAT = {'o': (238, 150, 64), 'd': (196, 108, 40), 's': (164, 80, 30), 'w': (252, 244, 230), 'W': (214, 200, 186),
       'p': (244, 150, 160), 'n': (226, 110, 128), 'k': (24, 20, 22), 'h': (255, 255, 255), 'g': (132, 206, 96),
       'a': (0, 0, 0)}


class Canvas:
    OY = 3  # 둘레에 한 칸씩 비워 그린 뒤 잘라 낸다 (가장자리에 닿은 귀·꼬리에도 테두리가 들어가게)
    OX = 1

    def __init__(self, w, h):
        w, h = w + 2, h + 5
        self.w, self.h = w, h
        self.c = [[None] * w for _ in range(h)]
        self.part = [[None] * w for _ in range(h)]

    def put(self, x, y, ch, part=None):
        x, y = int(x) + self.OX, int(y) + self.OY
        if 0 <= x < self.w and 0 <= y < self.h:
            self.c[y][x] = ch
            if part:
                self.part[y][x] = part

    def ellipse(self, cx, cy, rx, ry, ch, part=None):
        for y in range(self.h):
            for x in range(self.w):
                if ((x + 0.5 - self.OX - cx) / rx) ** 2 + ((y + 0.5 - self.OY - cy) / ry) ** 2 <= 1.0:
                    self.put(x - self.OX, y - self.OY, ch, part)

    def tri(self, pts, ch, part=None):
        (x1, y1), (x2, y2), (x3, y3) = pts

        def side(ax, ay, bx, by, px, py):
            return (bx - ax) * (py - ay) - (by - ay) * (px - ax)
        for y in range(self.h):
            for x in range(self.w):
                px, py = x + 0.5 - self.OX, y + 0.5 - self.OY
                d1 = side(x1, y1, x2, y2, px, py)
                d2 = side(x2, y2, x3, y3, px, py)
                d3 = side(x3, y3, x1, y1, px, py)
                neg = d1 < 0 or d2 < 0 or d3 < 0
                pos = d1 > 0 or d2 > 0 or d3 > 0
                if not (neg and pos):
                    self.put(x - self.OX, y - self.OY, ch, part)

    def blob(self, pts, r, ch, part=None):
        for (cx, cy) in pts:
            self.ellipse(cx, cy, r, r, ch, part)

    def image(self):
        im = Image.new('RGBA', (self.w, self.h), (0, 0, 0, 0))
        px = im.load()

        def filled(x, y):
            return 0 <= x < self.w and 0 <= y < self.h and self.c[y][x] is not None
        out = [row[:] for row in self.c]
        for y in range(self.h):
            for x in range(self.w):
                if self.c[y][x] is None and any(filled(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    out[y][x] = 'a'
        # 꼬리가 몸에 닿는 칸은 검은 테두리 (꼬리 모양이 몸에 묻히지 않게)
        for y in range(self.h):
            for x in range(self.w):
                if self.part[y][x] == 'tail' and any(0 <= x + dx < self.w and 0 <= y + dy < self.h and self.part[y + dy][x + dx] == 'body'
                                                      for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    out[y][x] = 'a'
        # 머리 바로 아래 몸 칸: 짙은 줄로 턱선 (머리와 몸이 갈라져 보이게)
        for y in range(1, self.h):
            for x in range(self.w):
                if self.part[y][x] == 'body' and self.part[y - 1][x] == 'head' and out[y][x] not in ('a', 'k'):
                    out[y][x] = 's'
        for y in range(self.h):
            for x in range(self.w):
                if out[y][x]:
                    px[x, y] = CAT[out[y][x]] + (255,)
        return im


def _shade(cv, cx, part, ch='o', to='d'):
    """오른쪽 가장자리 두 칸을 한 단계 어둡게 (빛은 왼쪽 위)"""
    for y in range(cv.h):
        xs = [x for x in range(cv.w) if cv.part[y][x] == part and cv.c[y][x] == ch]
        for x in xs[-2:]:
            if x > cx:
                cv.c[y][x] = to


TAIL_SWAY = [-0.6, 0.3, 1.2, 2.1]  # 꼬리 흔들림 4장 (위쪽 마디가 좌우로)
FACES = {
    'front': ['open', 'blink', 'twitch', 'alert', 'lick', 'yawn'],
    'side': ['open', 'blink', 'twitch', 'alert'],
    'back': ['open', 'open', 'twitch', 'alert'],
}


def _tail(cv, sway, puff=False, mirror_x=None, base=(14.0, 22.5)):
    """몸 옆에서 바깥으로 나갔다가 위로 말려 올라가는 꼬리. sway: 위쪽 마디를 좌우로 (도트), puff: 털 부풂"""
    bx, by = base
    pts = [(bx, by), (bx + 1.6, by - 1.2), (bx + 2.6, by - 3.0), (bx + 2.8, by - 5.0), (bx + 2.4, by - 7.0)]
    tip = (bx + 1.2, by - 8.4)
    if puff:
        pts = [(x, y - (1.0 if i > 1 else 0.0)) for i, (x, y) in enumerate(pts)]
        tip = (bx + 2.6, by - 9.6)
    pts = [(x + sway * (i / 4.0) ** 1.5, y) for i, (x, y) in enumerate(pts)]
    tip = (tip[0] + sway * 1.1, tip[1])
    if mirror_x is not None:
        pts = [(mirror_x - x, y) for x, y in pts]
        tip = (mirror_x - tip[0], tip[1])
    r = 2.0 if puff else 1.5
    cv.blob(pts, r, 'o', 'tail')
    cv.blob([tip], r - 0.1, 's', 'tail')
    for i, (x, y) in enumerate(pts):
        if i % 2 == 1:
            cv.put(x, y, 's', 'tail')


def _ears(cv, face, inner=True):
    tall = -1.4 if face == 'alert' else 0.0
    fold = face == 'twitch'
    cv.tri([(3.0, 0.5 + tall), (2.2, 7.0), (7.5, 4.0)], 'o', 'head')
    cv.tri([(16.0, (2.4 if fold else 0.5) + tall), (16.8, 7.0), (11.5, 4.0)], 'o', 'head')
    if inner:
        cv.tri([(3.6, 2.6 + tall), (3.4, 6.0), (6.2, 4.6)], 'p', 'head')
        cv.tri([(15.4, (3.9 if fold else 2.6) + tall), (15.6, 6.0), (12.8, 4.6)], 'p', 'head')


def _eyes_front(cv, face):
    closed = face in ('blink', 'lick', 'yawn')
    for ex in (5, 12):
        if closed:
            # 감은 눈: 아래로 휜 짧은 줄
            cv.put(ex, 8, 'k', 'head')
            cv.put(ex + 1, 8, 'k', 'head')
            cv.put(ex - 1 if ex == 5 else ex + 2, 7, 'k', 'head')
            continue
        for dx in (0, 1):
            cv.put(ex + dx, 7, 'k', 'head')
            cv.put(ex + dx, 8, 'k', 'head')
            cv.put(ex + dx, 9, 'g', 'head')
        cv.put(ex, 7, 'h', 'head')
        if face == 'alert':
            cv.put(ex + 1, 6, 'k', 'head')  # 눈을 크게
            cv.put(ex, 6, 'k', 'head')


def cat_front(sway=0.0, face='open'):
    cv = Canvas(19, 25)
    _tail(cv, sway, face == 'alert')
    cv.ellipse(9.5, 18.0, 5.2, 6.0, 'o', 'body')
    cv.ellipse(9.5, 18.0, 2.6, 4.6, 'w', 'body')
    _shade(cv, 9.5, 'body')
    for y in (15, 18):
        cv.put(5, y, 's', 'body')
        cv.put(13, y, 's', 'body')
    cv.ellipse(11.8, 23.4, 1.6, 1.2, 'w', 'body')
    if face != 'lick':
        cv.ellipse(7.2, 23.4, 1.6, 1.2, 'w', 'body')
    _ears(cv, face)
    cv.ellipse(9.5, 8.0, 6.6, 5.4, 'o', 'head')
    _shade(cv, 9.5, 'head')
    for x in (8, 10):
        cv.put(x, 3, 's', 'head')
        cv.put(x, 4, 's', 'head')
    cv.put(9, 3, 's', 'head')
    cv.ellipse(9.5, 10.6, 3.2, 2.0, 'w', 'head')
    _eyes_front(cv, face)
    cv.put(9, 10, 'n', 'head')
    if face == 'yawn':
        # 하품: 크게 벌린 입 (분홍 + 테두리)
        for y in (11, 12, 13):
            for x in (8, 9, 10):
                cv.put(x, y, 'a', 'head')
        cv.put(9, 12, 'p', 'head')
        cv.put(9, 11, 'n', 'head')
    else:
        cv.put(9, 11, 'a', 'head')
        cv.put(8, 12, 'a', 'head')
        cv.put(10, 12, 'a', 'head')
    cv.put(3, 10, 'W', 'head')
    cv.put(15, 10, 'W', 'head')
    if face == 'lick':
        # 앞발을 입가로 들어 핥기: 흰 발 + 분홍 혀 한 점
        cv.ellipse(7.0, 13.4, 1.8, 1.5, 'w', 'paw')
        cv.put(8, 12, 'p', 'head')
    return cv.image()


def cat_back(sway=0.0, face='open'):
    cv = Canvas(19, 25)
    cv.ellipse(9.5, 18.0, 5.2, 6.0, 'o', 'body')
    _shade(cv, 9.5, 'body')
    for y in (14, 17, 20):
        for x in range(6, 13):
            if (x + y) % 3 == 0:
                cv.put(x, y, 's', 'body')
    _ears(cv, face, inner=False)
    cv.ellipse(9.5, 8.0, 6.6, 5.4, 'o', 'head')
    _shade(cv, 9.5, 'head')
    for x in (7, 9, 11):
        for y in (4, 5, 6):
            cv.put(x, y, 's', 'head')
    # 꼬리: 엉덩이에서 등 쪽으로 말려 올라감 (몸 앞에 그린다)
    puff = face == 'alert'
    pts = [(9.5, 23.0), (11.5, 22.6), (13.6, 21.4), (15.2, 19.6), (16.0, 17.4), (15.8, 15.4)]
    tip = (14.8, 13.8) if not puff else (15.8, 12.4)
    pts = [(x + sway * (i / 5.0) ** 1.5, y) for i, (x, y) in enumerate(pts)]
    tip = (tip[0] + sway * 1.1, tip[1])
    r = 2.0 if puff else 1.5
    cv.blob(pts, r, 'd', 'tail')
    cv.blob([tip], r - 0.1, 's', 'tail')
    cv.put(pts[3][0], pts[3][1], 's', 'tail')
    return cv.image()


def cat_side(sway=0.0, face='open'):
    cv = Canvas(19, 25)
    _tail(cv, sway, face == 'alert', mirror_x=17.5, base=(13.0, 22.5))
    cv.ellipse(8.6, 18.0, 5.2, 5.8, 'o', 'body')
    cv.ellipse(10.8, 18.6, 2.0, 4.0, 'w', 'body')
    _shade(cv, 8.0, 'body')
    for y in (15, 18):
        cv.put(5, y, 's', 'body')
        cv.put(6, y + 1, 's', 'body')
    cv.ellipse(11.5, 23.4, 1.8, 1.2, 'w', 'body')
    cv.ellipse(7.0, 23.6, 2.2, 1.1, 'o', 'body')
    # 머리 (오른쪽을 봄)
    tall = -1.4 if face == 'alert' else 0.0
    cv.tri([(8.0, (2.4 if face == 'twitch' else 1.0) + tall), (7.4, 6.5), (11.0, 4.0)], 'o', 'head')
    cv.tri([(13.2, 0.8 + tall), (11.6, 5.0), (15.0, 5.6)], 'o', 'head')
    cv.tri([(13.1, 2.6 + tall), (12.4, 5.0), (14.2, 5.2)], 'p', 'head')
    cv.ellipse(11.0, 8.2, 5.4, 5.0, 'o', 'head')
    cv.ellipse(15.0, 10.0, 2.0, 1.6, 'w', 'head')
    for x in (8, 10):
        cv.put(x, 4, 's', 'head')
        cv.put(x, 5, 's', 'head')
    if face == 'blink':
        cv.put(13, 8, 'k', 'head')
        cv.put(14, 8, 'k', 'head')
    else:
        for dy in (0, 1):
            cv.put(13, 7 + dy, 'k', 'head')
            cv.put(14, 7 + dy, 'k', 'head')
        cv.put(13, 7, 'h', 'head')
        cv.put(13, 9, 'g', 'head')
        cv.put(14, 9, 'g', 'head')
        if face == 'alert':
            cv.put(13, 6, 'k', 'head')
            cv.put(14, 6, 'k', 'head')
    cv.put(16, 9, 'n', 'head')
    cv.put(15, 11, 'a', 'head')
    return cv.image()


def cat_sheet(fn, faces):
    """한 보기의 모든 장: 줄 = 표정(FACES 순서), 칸 = 꼬리 4장. 모든 장을 같은 상자로 잘라 붙인다"""
    frames = [[fn(sw, f) for sw in TAIL_SWAY] for f in faces]
    boxes = [im.getbbox() for row in frames for im in row]
    box = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    fw, fh = box[2] - box[0], box[3] - box[1]
    sheet = Image.new('RGBA', (fw * len(TAIL_SWAY), fh * len(faces)), (0, 0, 0, 0))
    for r, row in enumerate(frames):
        for c, im in enumerate(row):
            sheet.alpha_composite(im.crop(box), (c * fw, r * fh))
    return sheet, frames[0][1].crop(box)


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
# 고양이: 보기마다 한 장짜리 시트(줄 = 표정, 칸 = 꼬리 4장, 칸 크기는 board_market.CAT_FRAME 과 맞춤)
# + 기본 한 장(실명 등 시트를 안 쓰는 곳)
for view, fn in (('front', cat_front), ('back', cat_back), ('side', cat_side)):
    sheet, still = cat_sheet(fn, FACES[view])
    save(sheet, 'cat_' + view + '_sheet')
    save(still, 'cat_' + view)
save(styro(), 'styro')
save(fish_tank(), 'fish_tank')
