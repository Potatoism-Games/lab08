# 문어 스킨 (나중에 과금 요소). 데이터 + 그리기.
# 스프라이트를 새로 그리지 않고 기존 octo_*.png 를 색 변환(이미지 처리)한 뒤
# 소품(모자·안경·헬멧 등)을 코드로 얹는다. 수분이 마르는 표현, 늘어남·찌그러짐은
# board.gd 가 이 텍스처와 소품을 같은 변환 안에서 그리므로 스킨에서도 그대로 동작한다.
#
# UI 세션과의 약속:
#   LIST, get_skin(id), draw_preview(ci, id, center, size)
#   board.gd 의 `skin` 변수 = 판 위 문어 스킨 id
extends RefCounted

const PX = preload("res://src/render/px_draw.gd")
const SkinIdle = preload("res://src/game/skin_idle.gd")

## unlock: "free" | "gems" (price = 다이아 수, 임시값) | "ad" (광고 보기) | "clear" (room 방을 깨면)
const LIST := [
	{"id": "classic", "name": "기본 08", "price": 0, "unlock": "free"},
	{"id": "blue_ring", "name": "파란고리", "price": 120, "unlock": "gems"},
	{"id": "glass", "name": "유리문어", "price": 200, "unlock": "gems"},
	{"id": "takoyaki", "name": "타코야끼", "price": 0, "unlock": "ad"},
	{"id": "lab", "name": "연구원 08", "price": 0, "unlock": "clear", "room": "o2-observe"},
	{"id": "astronaut", "name": "우주 문어", "price": 250, "unlock": "gems"},
	{"id": "pirate", "name": "해적 문어", "price": 180, "unlock": "gems"},
	{"id": "golden", "name": "황금 문어", "price": 500, "unlock": "gems", "rare": true},
	# 2026-12-01 추가 (실제 문어 종 + 실험실 탈출 소품). 판의 도트 격자에 맞춘 도트 그림 소품
	{"id": "dumbo", "name": "덤보문어", "price": 0, "unlock": "clear", "room": "o1-tank"},
	{"id": "mimic", "name": "흉내문어", "price": 150, "unlock": "gems"},
	{"id": "glow", "name": "심해 발광", "price": 220, "unlock": "gems"},
	{"id": "painter", "name": "화가 08", "price": 0, "unlock": "clear", "room": "o4b-push"},
	{"id": "chef", "name": "요리사 08", "price": 0, "unlock": "ad"},
	{"id": "cat", "name": "냥문어", "price": 0, "unlock": "clear", "room": "o6c-ink"},
	{"id": "party", "name": "파티 08", "price": 0, "unlock": "ad"},
	{"id": "ninja", "name": "닌자 08", "price": 300, "unlock": "gems"},
	{"id": "king", "name": "왕 문어", "price": 400, "unlock": "gems"},
	{"id": "patched", "name": "실패작 08", "price": 0, "unlock": "clear", "room": "o7b-boss", "rare": true},
]

# 몸 색 바꾸기: 빨간 몸 픽셀(채도 높은 빨강)만 골라 색상·채도·명도를 바꾼다. 외곽선·눈·돌은 그대로.
# hue = 새 색상(0..1), sat/val = 원래 값에 곱할 배수, alpha = 몸 픽셀 불투명도
const RECOLOR := {
	"blue_ring": {"hue": 0.11, "sat": 0.62, "val": 0.98},
	"glass": {"hue": 0.52, "sat": 0.5, "val": 1.12, "alpha": 0.6},
	"takoyaki": {"hue": 0.075, "sat": 1.1, "val": 0.68},
	"golden": {"hue": 0.125, "sat": 1.25, "val": 1.0, "contrast": 1.9},
	"dumbo": {"hue": 0.96, "sat": 0.42, "val": 1.1},
	"mimic": {"hue": 0.09, "sat": 0.32, "val": 1.08},
	"glow": {"hue": 0.64, "sat": 0.85, "val": 0.48},
	"cat": {"hue": 0.07, "sat": 0.45, "val": 1.02},
	"ninja": {"hue": 0.72, "sat": 0.28, "val": 0.4},
	"king": {"hue": 0.79, "sat": 0.75, "val": 0.85},
	"patched": {"hue": 0.3, "sat": 0.45, "val": 0.78},
}

# 도트 소품 그림 (한 글자 = 스프라이트 도트 하나, "." 은 비움). 색은 PROP_COL
const PROP_COL := {
	"k": Color("#1b1626"), "w": Color("#f7f5ef"), "g": Color("#b9c2c8"), "y": Color("#ffd23f"), "o": Color("#e0952c"),
	"r": Color("#e0453b"), "b": Color("#2b55c8"), "n": Color("#16234a"), "p": Color("#f4a7b9"), "c": Color("#5ad6f2"),
	"m": Color("#7a4a2a"), "e": Color("#3f8f4a"), "s": Color("#c9c0b4"), "d": Color("#2a7fa0"), "h": Color("#f0c4a4"),
}
const CROWN := [
	"k..k...k..k",
	"ky.kyk.ky.k",
	"kyykyykyyk.",
	"kyyyyyyyyyk",
	"kyrywyrywyk",
	"kkkkkkkkkkk",
]
const BERET := [
	"......kk.....",
	"...kkkbbkkk..",
	".kkbbbbbbbbbk",
	"kbbbbbbbbbbbk",
	"kkkkkkkkkkkk.",
]
const TOQUE := [
	"..kkk.kkk...",
	".kwwwkwwwk..",
	"kwwwwwwwwwk.",
	"kwwwwwwwwwk.",
	".kwwwwwwwk..",
	"..kwswswk...",
	"..kwwwwwk...",
	"..kkkkkkk...",
]
const CONE := [
	"...w...",
	"..www..",
	"..kyk..",
	".kryk..",
	".kyyrk.",
	"kryyrk.",
	"kyrryyk",
	"kkkkkkk",
]
# 고양이 귀 (왼쪽). 바깥 변이 세로로 선 삼각형, 몸색 테 + 분홍 속. 아래 줄은 머리 윤곽에 겹친다
const EAR_L := ["k.....", "kk....", "khk...", "khpk..", "khppk.", "khhhhk"]
const FIN_UP := ["...kk", "..kpk", ".kppk", "kpppk", "kppk.", "kkk.."]
const FIN_DN := ["kkk..", "kppk.", "kpppk", ".kppk", "..kpk", "...kk"]

const INK := Color("#1b1626")

# 스프라이트 위 기준점 (u, v = 가로·세로 0..1, 위가 0). 소품과 무늬 위치에 쓴다
const HEAD := {"front": Vector2(0.5, 0.27), "side": Vector2(0.5, 0.28), "back": Vector2(0.5, 0.27)}
const EYES := {"front": [Vector2(0.335, 0.42), Vector2(0.675, 0.42)], "side": [Vector2(0.67, 0.41)], "back": []}

static var _cache := {}
static var _q := 1.0  # 소품 도트 한 칸 (= 문어 스프라이트 도트 한 칸, draw_props 가 정한다)


static func get_skin(id: String) -> Dictionary:
	for s in LIST:
		if s["id"] == id:
			return s
	return LIST[0]


static func _view(name: String) -> String:
	if name.ends_with("_side"):
		return "side"
	if name.ends_with("_back"):
		return "back"
	return "front"


## 스킨을 입힌 문어 텍스처 (name 예: "octo/octo_front"). 처음 한 번 만들고 기억한다
static func tex(name: String, id: String) -> Texture2D:
	var key := name + "|" + id
	if _cache.has(key):
		return _cache[key]
	# 따로 그린 스킨 그림이 있으면 그걸 쓴다 (octo_px/skins/<id>_<front|side|back>.png, 색 바꾸기·소품 없음)
	var own := _own_art(name, id)
	if own != "":
		_cache[key] = load(own)
		return _cache[key]
	# 판과 같은 도트 격자: 문어 스프라이트는 octo_px(원래 도트 크기로 줄인 것)를 쓴다
	var path := "res://assets/sprites/%s.png" % name
	if name.begins_with("octo/") and ResourceLoader.exists("res://assets/sprites/octo_px/%s.png" % name.trim_prefix("octo/")):
		path = "res://assets/sprites/octo_px/%s.png" % name.trim_prefix("octo/")
	var base: Texture2D = load(path)
	if base == null or (not RECOLOR.has(id) and not id in ["blue_ring", "takoyaki", "lab", "mimic"]):
		_cache[key] = base
		return base
	var img := base.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var body := _body_mask(img)
	if RECOLOR.has(id):
		_recolor(img, body, RECOLOR[id])
	match id:
		"blue_ring":
			_stamp_rings(img, body)
		"takoyaki":
			_stamp_takoyaki(img, body, _view(name))
		"lab":
			if img.get_width() < 64:
				_stamp_lab(img, body, _view(name))
		"mimic":
			_stamp_stripes(img, body)
	var out := ImageTexture.create_from_image(img)
	_cache[key] = out
	return out


## 몸 픽셀: 불투명하고, 빨강 계열이고, 채도·명도가 충분한 픽셀
## 스킨 전용 그림 경로 (없으면 ""). 2026-12-01 냥문어부터: 바르코 GPT 이미지로 뽑아 도트 크기로 줄인 그림
static func _own_art(name: String, id: String) -> String:
	var p := "res://assets/sprites/octo_px/skins/%s_%s.png" % [id, _view(name)]
	return p if ResourceLoader.exists(p) else ""


static func _body_mask(img: Image) -> PackedByteArray:
	var w := img.get_width()
	var h := img.get_height()
	var m := PackedByteArray()
	m.resize(w * h)
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.s > 0.3 and c.v > 0.42 and (c.h < 0.07 or c.h > 0.93):
				m[y * w + x] = 1
	return m


static func _recolor(img: Image, body: PackedByteArray, rc: Dictionary) -> void:
	var w := img.get_width()
	for y in img.get_height():
		for x in w:
			if body[y * w + x] == 0:
				continue
			var c := img.get_pixel(x, y)
			var v: float = c.v * float(rc["val"])
			if rc.has("contrast"):  # 금속 느낌: 밝은 곳은 더 밝게, 어두운 곳은 더 어둡게
				v = 0.8 + (v - 0.85) * rc["contrast"]
			var n := Color.from_hsv(rc["hue"], clampf(c.s * rc["sat"], 0.0, 1.0), clampf(v, 0.0, 1.0), c.a * rc.get("alpha", 1.0))
			img.set_pixel(x, y, n)


## 파란고리문어: 몸 위에 파란 고리 무늬 (안쪽은 짙은 점)
static func _stamp_rings(img: Image, body: PackedByteArray) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var ring := Color("#1f8bff")
	var core := Color("#16234a")
	if w < 64:
		# 작은 도트 스프라이트(octo_px): 고리 하나 = 3×3 도트 (가운데 짙은 점 + 둘레 파랑), 엇갈려 배치
		var st := 7
		var rw := 0
		var yy := 3
		while yy < h - 3:
			var xx := 3 + (3 if rw % 2 == 1 else 0)
			while xx < w - 3:
				if _all_body(body, w, h, xx, yy, 2):
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							img.set_pixel(xx + dx, yy + dy, core if dx == 0 and dy == 0 else ring)
				xx += st
			yy += st - 2
			rw += 1
		return
	var step := int(w / 6.0)
	var rr := maxf(4.0, w / 24.0)
	var row := 0
	var y := step / 2
	while y < h:
		var x := step / 2 + (step / 2 if row % 2 == 1 else 0)
		while x < w:
			if _all_body(body, w, h, x, y, int(rr) + 2):
				for dy in range(-int(rr) - 2, int(rr) + 3):
					for dx in range(-int(rr) - 2, int(rr) + 3):
						var d := sqrt(float(dx * dx + dy * dy))
						if d <= rr + 1.3 and d > rr + 0.4:
							img.set_pixel(x + dx, y + dy, core)  # 고리 바깥 짙은 테두리
						elif d <= rr + 0.4 and d >= rr - 1.8:
							img.set_pixel(x + dx, y + dy, ring)
						elif d < rr - 1.6:
							img.set_pixel(x + dx, y + dy, core.lerp(img.get_pixel(x + dx, y + dy), 0.35))
			x += step
		y += step
		row += 1


static func _all_body(body: PackedByteArray, w: int, h: int, cx: int, cy: int, r: int) -> bool:
	for dy in [-r, 0, r]:
		for dx in [-r, 0, r]:
			var x: int = cx + dx
			var y: int = cy + dy
			if x < 0 or y < 0 or x >= w or y >= h or body[y * w + x] == 0:
				return false
	return true


## 타코야끼: 머리 위에 마요네즈 지그재그 + 파래 가루
static func _stamp_takoyaki(img: Image, body: PackedByteArray, view: String) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var mayo := Color("#fff6dc")
	var nori := Color("#3f7a2a")
	# 마요네즈: 머리 윗부분을 가로지르는 지그재그 두 줄 (뒷모습·옆모습도 같은 자리)
	var small := w < 64  # 작은 도트 스프라이트: 줄 굵기 1도트, 지그재그 마디도 도트 단위로
	var thick := 1 if small else 3
	var period := 3.0 if small else w / 12.0
	var amp := 1.0 if small else h * 0.06
	for line in 2:
		var y0 := int(h * (0.14 + 0.1 * line))
		for x in w:
			var yy := y0 + int(roundf(abs(fmod(float(x) / period, 2.0) - 1.0) * amp))
			for t in thick:
				var py := yy + t
				if py >= 0 and py < h and body[py * w + x] == 1:
					img.set_pixel(x, py, mayo)
	# 파래 가루: 머리 위쪽 몸 픽셀에 드문드문
	for y in int(h * 0.5):
		for x in w:
			if body[y * w + x] == 1 and (x * 37 + y * 91 + x * y) % (17 if small else 53) == 0:
				img.set_pixel(x, y, nori)
				if x + 1 < w and body[y * w + x + 1] == 1:
					img.set_pixel(x + 1, y, nori)


## 흉내문어: 크림색 몸에 갈색 가로 줄무늬 (다리는 줄이 촘촘). 도트 한 줄 굵기
static func _stamp_stripes(img: Image, body: PackedByteArray) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var band := Color("#5a3a22")
	for y in h:
		for x in w:
			if body[y * w + x] == 0:
				continue
			var legs := y > h * 0.62
			if (y + (x / 7 if legs else 0)) % (2 if legs else 3) == 0:
				img.set_pixel(x, y, band)


## 연구원 08: 도트 위에 직접 그린 흰 가운(앞은 V자 옷깃, 주머니 펜, 노란 이름표) + 동그란 안경.
## 예전 코드 소품(흰 띠 + 선 안경)은 이빨 난 입처럼 보여서 바꿈 (2026-12-01). 작은 도트 스프라이트(octo_px) 기준 좌표
static func _stamp_lab(img: Image, body: PackedByteArray, view: String) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var coat := Color8(244, 241, 232)
	var shade := Color8(196, 203, 210)
	var frame := Color8(40, 48, 70)
	var lens := Color8(170, 225, 240)
	var isb := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < w and y < h and body[y * w + x] == 1
	var top: int = {"front": 13, "side": 15, "back": 13}[view]
	var bot := top + 5
	var cx: float = 15.5 if view == "side" else 13.5
	for y in range(top, mini(bot + 1, h)):
		for x in w:
			if not isb.call(x, y):
				continue
			if view == "front":
				var half := 3 - (y - top)  # V자 옷깃 (가운 사이로 몸이 보임)
				if half >= 0 and absf(x - cx) <= half + 0.5:
					continue
			var dark := img.get_pixel(x, y).r < 0.78
			var edge: bool = y == bot or not isb.call(x - 1, y) or not isb.call(x + 1, y) or not isb.call(x, y + 1)
			img.set_pixel(x, y, shade if (dark or edge) else coat)
	var ring := [Vector2i(-2, -1), Vector2i(-2, 0), Vector2i(-2, 1), Vector2i(2, -1), Vector2i(2, 0), Vector2i(2, 1),
		Vector2i(-1, -2), Vector2i(0, -2), Vector2i(1, -2), Vector2i(-1, 2), Vector2i(0, 2), Vector2i(1, 2)]
	var put := func(x: int, y: int, c: Color) -> void:
		if x >= 0 and y >= 0 and x < w and y < h:
			img.set_pixel(x, y, c)
	match view:
		"front":
			for y in range(top, top + 4):  # 옷깃 선
				var half := 3 - (y - top)
				for x in [int(cx - half - 1), int(cx + half + 1)]:
					if isb.call(x, y):
						put.call(x, y, shade)
			put.call(19, top + 2, Color("#2fa8c9"))  # 주머니 펜
			put.call(19, top + 3, Color("#2fa8c9"))
			put.call(8, top + 3, Color("#ffd23f"))   # 이름표
			for ex in [9, 19]:
				for d in ring:
					put.call(ex + d.x, 10 + d.y, frame)
				put.call(ex - 1, 9, lens)  # 렌즈 반짝
			for x in range(12, 17):
				put.call(x, 9, frame)
		"side":
			for d in ring:
				put.call(21 + d.x, 11 + d.y, frame)
			put.call(20, 10, lens)
			for x in range(15, 19):  # 안경다리
				put.call(x, 10, frame)
		"back":
			for x in w:  # 안경 끈
				if isb.call(x, 10):
					put.call(x, 10, frame)
			for y in range(top, bot):  # 가운 등솔기
				if isb.call(13, y):
					put.call(13, y, shade)


# ---------- 소품 (코드로 그림) ----------

## 판 위 문어 소품. 발(아래 가운데)이 (0,0)인 지역 좌표에서 그린다 (board 가 _xf 로 늘이기·회전을 이미 걸었음).
## name = 스프라이트 이름, h = 그린 높이, w = 그린 너비, flip = 좌우 뒤집힘.
## still = 멈춘 뒤 지난 ms (가만히 있을 때 스킨 연기, skin_idle.gd). -2 = 미리보기 (시계 값으로 계속 되풀이), 음수 = 연기 없음
static func draw_props(ci: CanvasItem, id: String, name: String, h: float, w: float, flip: bool, ts: float, alpha := 1.0, origin := Vector2.ZERO, still := -2.0) -> void:
	# 소품도 문어 스프라이트와 같은 도트 격자: 도트 한 칸 = 그린 높이 / 스프라이트 도트 수
	var bt := tex(name, id)
	_q = h / float(bt.get_height()) if bt != null else maxf(1.0, h / 26.0)
	if _own_art(name, id) == "":
		_props(ci, id, name, h, w, flip, ts, alpha, origin, bt)  # 전용 그림이면 소품까지 그림에 다 있다
	if alpha >= 1.0:
		SkinIdle.draw(ci, id, _view(name), bt, h, flip, origin, ts if still == -2.0 else still)


## 몸을 숨긴 박자(닌자 연기·흉내문어 변신)에 연기 그림만
static func draw_idle(ci: CanvasItem, id: String, name: String, h: float, flip: bool, origin: Vector2, still: float) -> void:
	var bt := tex(name, id)
	if bt != null:
		SkinIdle.draw(ci, id, _view(name), bt, h, flip, origin, still)


static func _props(ci: CanvasItem, id: String, name: String, h: float, w: float, flip: bool, ts: float, alpha: float, origin: Vector2, bt: Texture2D) -> void:
	var view := _view(name)
	var fx := -1.0 if flip else 1.0
	var P := func(u: float, v: float) -> Vector2:
		return origin + Vector2((u - 0.5) * w * fx, -(1.0 - v) * h)
	var s := h  # 소품 크기 기준
	match id:
		"glass":
			# 비치는 몸 속 작은 장기 + 유리 반짝임
			var hc: Vector2 = P.call(HEAD[view].x, HEAD[view].y + 0.05)
			_ellipse(ci, hc, s * 0.09, s * 0.07, Color(1.0, 0.55, 0.65, 0.55 * alpha))
			_line(ci, P.call(0.36, 0.1), P.call(0.3, 0.3), Color(1, 1, 1, 0.8 * alpha), maxf(1.5, s * 0.035))
		"takoyaki":
			# 가쓰오부시 조각: 머리 위에서 하늘하늘
			for i in 4:
				var base: Vector2 = P.call(0.32 + 0.12 * i, 0.06 + 0.03 * (i % 2))
				var sway := sin(ts / 260.0 + i * 1.7) * s * 0.03
				var pts := PackedVector2Array([base + Vector2(-s * 0.05, 0), base + Vector2(sway, -s * 0.09), base + Vector2(s * 0.05, -s * 0.01)])
				_fill(ci, pts, Color("#e7b7a0", alpha))
				_poly(ci, PackedVector2Array([pts[0], pts[1], pts[2]]), Color("#8a4a30", alpha), maxf(1.0, s * 0.015))
		"astronaut":
			_helmet(ci, view, P, s, ts, alpha)
		"pirate":
			_pirate(ci, view, P, s, fx, alpha)
		"dumbo", "glow", "painter", "chef", "cat", "party", "ninja", "king", "patched":
			_bitmap_props(ci, id, view, bt, origin, flip, ts, alpha)
		"golden":
			# 반짝임 세 개가 번갈아 빛난다
			var spots := [Vector2(0.32, 0.12), Vector2(0.7, 0.3), Vector2(0.42, 0.62)]
			for i in spots.size():
				var k := 0.5 + 0.5 * sin(ts / 180.0 + i * 2.1)
				if k > 0.35:
					_sparkle(ci, P.call(spots[i].x, spots[i].y), s * 0.09 * k, Color(1, 1, 0.85, alpha))


static func _helmet(ci: CanvasItem, view: String, P: Callable, s: float, ts: float, alpha: float) -> void:
	var hc: Vector2 = P.call(HEAD[view].x, HEAD[view].y + 0.08)
	var r := s * 0.44
	_ellipse(ci, hc, r, r * 0.95, Color(0.7, 0.92, 1.0, 0.18 * alpha))
	_arc(ci, hc, r, 0, TAU, 36, Color(INK, 0.8 * alpha), maxf(2.0, s * 0.05))
	_arc(ci, hc, r, 0, TAU, 36, Color("#e8f6ff", 0.95 * alpha), maxf(1.2, s * 0.025))
	_arc(ci, hc, r * 0.78, PI * 1.08, PI * 1.42, 10, Color(1, 1, 1, 0.9 * alpha), maxf(1.5, s * 0.04))
	# 목 고리
	var a: Vector2 = P.call(0.24, 0.66)
	var b: Vector2 = P.call(0.76, 0.66)
	_line(ci, a, b, Color(INK, alpha), maxf(4.0, s * 0.1))
	_line(ci, a, b, Color("#c9d3d8", alpha), maxf(2.5, s * 0.07))
	# 안테나 + 깜빡이는 빨간 불
	var top := hc + Vector2(r * 0.45, -r * 0.88)
	var tip := top + Vector2(s * 0.05, -s * 0.12)
	_line(ci, top, tip, Color(INK, alpha), maxf(1.5, s * 0.03))
	var on := int(ts / 400.0) % 2 == 0
	_disc(ci, tip, s * 0.035, Color("#ff5a54", alpha) if on else Color("#7a2a28", alpha))


static func _pirate(ci: CanvasItem, view: String, P: Callable, s: float, fx: float, alpha: float) -> void:
	var black := Color("#23202a", alpha)
	var gold := Color("#f2c14e", alpha)
	# 삼각 모자: 머리 꼭대기에 납작한 사다리꼴 + 가운데 솟은 부분
	var l: Vector2 = P.call(0.14, 0.12)
	var r: Vector2 = P.call(0.86, 0.12)
	var poly := PackedVector2Array([l, P.call(0.3, -0.12), P.call(0.5, -0.04), P.call(0.7, -0.12), r, P.call(0.5, 0.17)])
	_fill(ci, poly, black)
	var ring := poly.duplicate()
	ring.append(poly[0])
	_poly(ci, ring, gold, maxf(1.2, s * 0.022))
	if view != "back":
		# 해골 표시
		var sk: Vector2 = P.call(0.5 + (0.0 if view == "front" else 0.08), 0.04)
		_disc(ci, sk, s * 0.035, Color("#f7f5ef", alpha))
		_disc(ci, sk + Vector2(-s * 0.012, 0), s * 0.008, black)
		_disc(ci, sk + Vector2(s * 0.012, 0), s * 0.008, black)
	# 안대: 앞모습은 오른쪽 눈, 옆모습은 보이는 눈
	var eyes: Array = EYES[view]
	if not eyes.is_empty():
		var e: Vector2 = eyes[eyes.size() - 1]
		var ec: Vector2 = P.call(e.x, e.y)
		_line(ci, P.call(0.18, 0.3), P.call(0.86, 0.5) if view == "front" else P.call(0.9, 0.44), black, maxf(1.5, s * 0.025))
		_ellipse(ci, ec, s * 0.075, s * 0.065, black)
	elif view == "back":
		_line(ci, P.call(0.18, 0.3), P.call(0.82, 0.32), black, maxf(1.5, s * 0.025))


## 도트 그림 소품 (2026-12-01 추가 스킨들). 좌표는 스프라이트 도트 (x, y), 위 왼쪽이 0.
## 머리 가운데: 앞 13.5 / 옆 14.5 / 뒤 14, 머리 꼭대기 y = 0, 이마 y = 6 (octo_px 28×26 · 30×26 기준)
static func _bitmap_props(ci: CanvasItem, id: String, view: String, bt: Texture2D, origin: Vector2, flip: bool, ts: float, alpha: float) -> void:
	if bt == null:
		return
	var W := bt.get_width()
	var H := bt.get_height()
	var cx: float = {"front": 13.5, "side": 14.5, "back": 14.0}[view]
	var beat := int(ts / 300.0) % 2 == 0  # 소품 깜빡임·흔들림 박자
	var B := func(rows: Array, x: int, y: int) -> void:
		_bmp(ci, origin, W, H, x, y, rows, flip, alpha)
	match id:
		"king":
			B.call(CROWN, int(cx - 5), -4)
		"painter":
			B.call(BERET, int(cx - 5), -2)
			if view == "front":
				_dots(ci, origin, W, H, [Vector2i(20, 14), Vector2i(21, 14), Vector2i(21, 15)], "y", flip, alpha)  # 볼에 묻은 물감
				_dots(ci, origin, W, H, [Vector2i(6, 16), Vector2i(6, 17)], "b", flip, alpha)
		"chef":
			B.call(TOQUE, int(cx - 5), -6)
		"party":
			B.call(CONE, int(cx - 3) + 2, -6)
			# 꽃가루 점이 박자마다 자리를 바꾼다
			var conf := [Vector2i(4, 2), Vector2i(23, 4), Vector2i(2, 8)] if beat else [Vector2i(6, 0), Vector2i(24, 1), Vector2i(25, 9)]
			for i in conf.size():
				_dots(ci, origin, W, H, [conf[i]], ["r", "c", "y"][i], flip, alpha)
		"cat":
			# 머리 위 비탈에 붙여서 (떠 보이지 않게): 앞·뒤 x 6~11 / 16~21, 옆은 조금 오른쪽
			var ex := 6 if view != "side" else 7
			B.call(EAR_L, ex, -1)
			B.call(_mirror(EAR_L), ex + 10 if view != "side" else ex + 11, -1)
			if view == "front":
				for side in [[2, 5], [22, 25]]:  # 수염 (양 볼)
					for k in 2:
						_dots(ci, origin, W, H, [Vector2i(side[0], 13 + k * 2), Vector2i(side[1], 13 + k * 2)], "k", flip, alpha)
						_dots(ci, origin, W, H, [Vector2i((side[0] + side[1]) / 2, 13 + k * 2)], "k", flip, alpha)
				_dots(ci, origin, W, H, [Vector2i(13, 12), Vector2i(14, 12)], "p", flip, alpha)  # 코
		"dumbo":
			var fin: Array = FIN_UP if beat else FIN_DN  # 귀 지느러미 팔랑
			B.call(_mirror(fin), 0, 2)
			B.call(fin, W - 5, 2)
		"ninja":
			# 이마 띠: 머리 너비만큼 빨강 두 줄 + 뒤로 날리는 끈 두 가닥
			var x0 := int(cx - 8)
			var band := []
			for x in range(x0, x0 + 17):
				band.append(Vector2i(x, 6))
				band.append(Vector2i(x, 7))
			_dots(ci, origin, W, H, band, "r", flip, alpha)
			var tail := [Vector2i(x0 + 17, 6), Vector2i(x0 + 18, 5), Vector2i(x0 + 19, 5), Vector2i(x0 + 20, 4)] if beat \
				else [Vector2i(x0 + 17, 7), Vector2i(x0 + 18, 7), Vector2i(x0 + 19, 8), Vector2i(x0 + 20, 8)]
			_dots(ci, origin, W, H, tail, "r", flip, alpha)
			if view != "back":
				_dots(ci, origin, W, H, [Vector2i(int(cx) - 1, 6), Vector2i(int(cx), 6), Vector2i(int(cx) + 1, 6)], "g", flip, alpha)  # 이마 쇠판
		"glow":
			# 심해 발광점: 두 무리가 번갈아 밝아진다
			var a := [Vector2i(9, 4), Vector2i(17, 7), Vector2i(7, 17), Vector2i(20, 18), Vector2i(13, 22)]
			var b := [Vector2i(15, 3), Vector2i(10, 8), Vector2i(21, 14), Vector2i(4, 18), Vector2i(17, 22)]
			_dots(ci, origin, W, H, a, "c" if beat else "d", flip, alpha)
			_dots(ci, origin, W, H, b, "d" if beat else "c", flip, alpha)
			if beat:
				_dots(ci, origin, W, H, [Vector2i(9, 3), Vector2i(17, 6)], "w", flip, alpha)
		"patched":
			# 꿰맨 자국 (머리를 가로지르는 줄 + 엇갈린 땀) + 반창고
			var st := []
			for x in range(int(cx - 6), int(cx + 6)):
				st.append(Vector2i(x, 4))
				if x % 2 == 0:
					st.append(Vector2i(x, 3))
					st.append(Vector2i(x, 5))
			_dots(ci, origin, W, H, st, "k", flip, alpha)
			if view != "back":
				_dots(ci, origin, W, H, [Vector2i(18, 15), Vector2i(19, 15), Vector2i(20, 15), Vector2i(18, 16), Vector2i(19, 16), Vector2i(20, 16)], "s", flip, alpha)
				_dots(ci, origin, W, H, [Vector2i(19, 15), Vector2i(19, 16)], "w", flip, alpha)


static func _mirror(rows: Array) -> Array:
	var out := []
	for r in rows:
		var t := ""
		for i in range(String(r).length() - 1, -1, -1):
			t += String(r)[i]
		out.append(t)
	return out


## 도트 그림 한 장: 스프라이트 도트 (x, y) 가 그림의 왼쪽 위. 좌우 뒤집힘이면 스프라이트와 함께 뒤집는다
static func _bmp(ci: CanvasItem, origin: Vector2, W: int, H: int, x: int, y: int, rows: Array, flip: bool, alpha: float) -> void:
	for ry in rows.size():
		var row: String = rows[ry]
		for rx in row.length():
			var ch := row[rx]
			if ch == ".":
				continue
			_dot(ci, origin, W, H, x + rx, y + ry, PROP_COL[ch], flip, alpha)


static func _dots(ci: CanvasItem, origin: Vector2, W: int, H: int, pts: Array, col_key: String, flip: bool, alpha: float) -> void:
	for p in pts:
		_dot(ci, origin, W, H, p.x, p.y, PROP_COL[col_key], flip, alpha)


static func _dot(ci: CanvasItem, origin: Vector2, W: int, H: int, x: int, y: int, col: Color, flip: bool, alpha: float) -> void:
	var sx := W - 1 - x if flip else x
	var pos := origin + Vector2((sx - W / 2.0) * _q, (y - H) * _q)
	if alpha < 1.0:
		PX.cell(ci, _q, roundi(pos.x / _q), roundi(pos.y / _q), Color(col, alpha))
	else:
		ci.draw_rect(Rect2(pos, Vector2(_q, _q)), col)


static func _ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	PX.ellipse(ci, _q, c, rx, ry, col)


# 격자 도구 (px_draw.gd). draw_* 와 같은 인자 순서, 도트 한 칸 = _q
static func _line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w := -1.0) -> void:
	PX.line(ci, _q, a, b, col, w)


static func _poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, w := -1.0) -> void:
	PX.polyline(ci, _q, pts, col, w)


static func _fill(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	PX.fill(ci, _q, pts, col)


static func _arc(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, _segs: int, col: Color, w := -1.0) -> void:
	PX.arc(ci, _q, c, r, a0, a1, col, w)


static func _disc(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	PX.disc(ci, _q, c, r, col)


static func _sparkle(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for j in 8:
		var rr := r if j % 2 == 0 else r * 0.25
		var a := j * TAU / 8.0 - PI / 2.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	_fill(ci, pts, col)


## 스킨 고르기 카드·결과 마스코트용 미리보기: 문어 앞모습을 center 에 size 크기로.
## dot > 0 이면 도트 한 칸을 dot 의 정수 배로 맞춘다 (판과 같은 도트 크기로 보이게)
static func draw_preview(ci: CanvasItem, id: String, center: Vector2, size: float, dot := 0.0) -> void:
	var name := "octo/octo_front"
	var t := tex(name, id)
	if t == null:
		return
	var ts := t.get_size()
	# 크기는 기본 문어 그림 기준으로 정한다 (모자·헬멧 때문에 높은 스킨 그림도 몸은 같은 크기로)
	var base := tex(name, "classic")
	var bs: Vector2 = base.get_size() if base != null else ts
	var hb := size * minf(1.0, bs.y / bs.x)
	var h := hb * ts.y / bs.y
	if dot > 0.0:
		h = ts.y * dot * maxf(1.0, roundf(hb / bs.y / dot))
	var w := h * ts.x / ts.y
	var foot := center + Vector2(0, h / 2.0)
	if dot > 0.0:
		var px := h / ts.y
		foot = ((foot - Vector2(w / 2.0, 0)) / px).round() * px + Vector2(w / 2.0, 0)
	ci.draw_texture_rect(t, Rect2(foot - Vector2(w / 2.0, h), Vector2(w, h)), false)
	# 소품은 지금 변환을 건드리지 않고 발 위치를 원점으로 넘겨 그린다 (결과 카드 마스코트는 회전 변환 안에서 부름)
	draw_props(ci, id, name, h, w, false, Time.get_ticks_msec(), 1.0, foot)
