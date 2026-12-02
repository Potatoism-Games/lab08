# 문어가 가만히 있을 때 스킨마다 하는 짧은 연기 ("bit"). 판(board)과 스킨 미리보기(skin_screen)가 같이 쓴다.
#
# - 바탕: 모든 스킨이 1.6초마다 한 도트 숨쉬듯 들썩 (body().off)
# - 연기: 멈춘 지 START ms 가 지나면 시작해 스킨마다 PERIOD 간격으로 되풀이 (회차마다 시작이 조금씩 어긋남).
#   몸 이동·숨김(닌자 연기, 흉내문어 물고기 변신)은 body(), 그림(소품·입자)은 draw() 가 맡는다.
# - still = 멈춘 뒤 지난 ms. 판은 한 수 둘 때마다 0 으로 되돌려 연기를 바로 끊는다. 음수면 연기 없음
#   (reduce_motion 등). 미리보기는 시계 값을 그대로 넘겨 계속 되풀이한다.
# 좌표는 기본 문어 그림(28×26 도트) 기준 "몸 도트": x 0..27 (가운데 14), y 0..25 (머리 꼭대기 0, 발 25).
# 모자 달린 스킨 그림(더 크다)도 발 가운데를 맞춰 같은 자리에 그린다.
extends RefCounted

const PX = preload("res://src/render/px_draw.gd")

const START := 7000.0  # 2026-12-02 사용자: "너무 빈번하게 하니까 한 7초 쉬면"
const STEP := 1000.0 / 12.0  # 도트 연출 박자 (12fps)
const BASE_W := 28
const BASE_H := 26
## id -> [되풀이 간격 ms, 연기 길이 ms]. 간격은 7~8.6초 (회차마다 최대 0.9초 늦게)
const BIT := {
	"classic": [8000.0, 1500.0], "blue_ring": [7600.0, 1000.0], "glass": [7400.0, 1000.0], "takoyaki": [8000.0, 1700.0],
	"lab": [8200.0, 1300.0], "astronaut": [8600.0, 2000.0], "pirate": [8400.0, 1800.0], "golden": [7200.0, 1200.0],
	"dumbo": [7800.0, 1500.0], "mimic": [8600.0, 1600.0], "glow": [7000.0, 1300.0], "painter": [8200.0, 1600.0],
	"chef": [7800.0, 1400.0], "cat": [8400.0, 600.0], "party": [8000.0, 1500.0], "ninja": [8200.0, 1300.0],
	"king": [8200.0, 1600.0], "patched": [8400.0, 1900.0],
}
const INK := Color("#1b1626")
const WHITE := Color("#f7f5ef")

static var _img_cache := {}


## 지금 연기 중이면 0..1 진행도, 아니면 -1
static func bit_k(id: String, still: float) -> float:
	if still < START:
		return -1.0
	var b: Array = BIT.get(id, BIT["classic"])
	var period: float = b[0]
	var dur: float = b[1]
	var s := still - START
	var n := int(s / period)
	var jitter := 0.0 if n == 0 else float(absi(hash(id) ^ (n * 7919)) % 900)
	var t := fmod(s, period) - jitter
	if t < 0.0 or t >= dur:
		return -1.0
	return floorf(t / STEP) * STEP / dur  # 12fps 계단


## 몸 움직임: off = 도트 이동, hide = 이 박자엔 몸을 안 그림
static func body(id: String, ms: float, still: float) -> Dictionary:
	var off := Vector2i.ZERO
	var hide := false
	if fmod(ms, 1600.0) >= 800.0:
		off.y = -1  # 숨쉬기
	var k := bit_k(id, still)
	if k >= 0.0:
		match id:
			"classic":
				off.x = -1 if k < 0.35 else (1 if k < 0.7 else 0)  # 두리번
			"astronaut", "dumbo":
				off.y = -1 if k < 0.2 or k > 0.8 else -2  # 둥실
			"ninja":
				hide = k >= 0.3 and k < 0.7
			"mimic":
				hide = k >= 0.22 and k < 0.8
			"patched", "king":
				if k < 0.12:
					off.x = 1 if int(k * 100) % 2 == 0 else -1  # 부르르
	return {"off": off, "hide": hide, "beat": int(ms / STEP)}


# ---------- 그리기 ----------

class Ctx:
	var ci: CanvasItem
	var q := 1.0
	var origin := Vector2.ZERO  # 발 가운데 (지역 좌표)
	var flip := false
	var view := "front"
	var img: Image
	var W := 28
	var H := 26
	var body_col := Color("#e0453b")

	## 몸 도트 (x, y) 의 왼쪽 위
	func at(x: float, y: float) -> Vector2:
		var sx := (BASE_W - 1 - x) if flip else x
		return origin + Vector2((sx - BASE_W / 2.0) * q, (y - BASE_H) * q)

	func dot(x: float, y: float, col: Color) -> void:
		ci.draw_rect(Rect2(at(x, y), Vector2(q, q)), col)

	func block(x: float, y: float, w: int, h: int, col: Color) -> void:
		for yy in h:
			for xx in w:
				dot(x + xx, y + yy, col)

	func line(x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
		var n := maxi(1, int(maxf(absf(x1 - x0), absf(y1 - y0))))
		for i in n + 1:
			var t := float(i) / n
			dot(roundf(lerpf(x0, x1, t)), roundf(lerpf(y0, y1, t)), col)

	## 몸에서 뻗은 촉수 (2026-12-02: 곧은 막대처럼 보인다는 피드백으로 바꿈).
	## base(몸 가장자리) → 굽은 길(ctrl, 2차 베지어) → tip, 굵기 2 → 1 로 가늘어지고 끝은 안쪽으로 살짝 말린다.
	## 몸에 붙은 쪽엔 테두리를 안 그려 몸에서 자라난 것처럼 보이게
	func tentacle(bx: float, by: float, cx: float, cy: float, tx: float, ty: float, curl := 1.0) -> void:
		var pts: Array[Vector2] = []
		var n := 16
		var a := Vector2(bx, by)
		var m := Vector2(cx, cy)
		var b := Vector2(tx, ty)
		for i in n + 1:
			var t := float(i) / n
			pts.append((a * (1.0 - t) * (1.0 - t) + m * 2.0 * (1.0 - t) * t + b * t * t).round())
		var d := (pts[n] - pts[n - 3]).normalized()
		var side := Vector2(-d.y, d.x) * curl
		pts.append((pts[n] + d * 0.8 + side).round())
		pts.append((pts[n] + side * 1.7).round())
		var cells := {}
		for i in pts.size():
			var t := float(i) / float(pts.size() - 1)
			var wd := 2 if t < 0.6 else 1
			for ox in wd:
				for oy in wd:
					var q2 := pts[i] + Vector2(ox, oy)
					if not cells.has(q2) or cells[q2] > t:
						cells[q2] = t
		for p in cells:
			if cells[p] < 0.15:
				continue
			for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				if not cells.has(p + o):
					dot(p.x + o.x, p.y + o.y, INK)
		for p in cells:
			var t: float = cells[p]
			# 몸보다 한 단계 밝게 (몸 위를 지나가도 구분되게), 끝은 더 밝게
			var col := body_col.lightened(0.38) if t > 0.85 else (body_col.lightened(0.22) if int(p.x + p.y) % 2 == 0 else body_col.lightened(0.14))
			dot(p.x, p.y, col)
		# 빨판 두어 개 (밝은 분홍 점)
		for i in [6, 10]:
			dot(pts[i].x + 1, pts[i].y + 1, Color("#f8c0b0"))


	## 그림의 불투명 도트인지 (스킨 그림 좌표로 바꿔 확인)
	func solid(x: int, y: int) -> bool:
		if img == null:
			return false
		var ix := x - BASE_W / 2 + W / 2
		var iy := y - BASE_H + H
		if flip:
			ix = W - 1 - ix
		if ix < 0 or iy < 0 or ix >= W or iy >= H:
			return false
		return img.get_pixel(ix, iy).a > 0.5

	func pix(x: int, y: int) -> Color:
		var ix := x - BASE_W / 2 + W / 2
		var iy := y - BASE_H + H
		if flip:
			ix = W - 1 - ix
		if ix < 0 or iy < 0 or ix >= W or iy >= H:
			return Color(0, 0, 0, 0)
		return img.get_pixel(ix, iy)


## 촉수 색 = 그림에서 가장 많은 "몸 색" (채도 있는 중간 밝기 색). 옷·안경·모자 색을 피한다
## (예전엔 한 점을 찍어 연구원 08 은 흰 가운 색 촉수가 가운 위에서 안 보였다). 없으면 머리 꼭대기 색
static var _body_cache := {}


static func _body_color(t: Texture2D, img: Image) -> Color:
	var key := t.get_rid()
	if _body_cache.has(key):
		return _body_cache[key]
	var count := {}
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a < 0.9 or p.s < 0.3 or p.v < 0.35 or p.v > 0.97:
				continue
			var k := Color(snappedf(p.r, 0.05), snappedf(p.g, 0.05), snappedf(p.b, 0.05))
			count[k] = int(count.get(k, 0)) + 1
	var best := Color("#e0453b")
	var bn := 0
	for k in count:
		if count[k] > bn:
			bn = count[k]
			best = k
	if bn == 0:
		var top := img.get_pixel(img.get_width() / 2, int(img.get_height() * 0.25))
		if top.a > 0.5:
			best = Color(top, 1.0)
	_body_cache[key] = best
	return best


static func _image(t: Texture2D) -> Image:
	if t == null:
		return null
	var key := t.get_rid()
	if not _img_cache.has(key):
		var im := t.get_image()
		if im != null and im.is_compressed():
			im.decompress()
		_img_cache[key] = im
	return _img_cache[key]


## 연기 그림. tex = 지금 그린 문어 그림, h = 그린 높이 (도트 크기 = h / 그림 높이), origin = 발 가운데
static func draw(ci: CanvasItem, id: String, view: String, tex: Texture2D, h: float, flip: bool, origin: Vector2, still: float) -> void:
	var k := bit_k(id, still)
	if k < 0.0 or tex == null:
		return
	var c := Ctx.new()
	c.ci = ci
	c.q = h / float(tex.get_height())
	c.origin = origin
	c.flip = flip
	c.view = view
	c.img = _image(tex)
	c.W = tex.get_width()
	c.H = tex.get_height()
	if c.img != null:
		c.body_col = _body_color(tex, c.img)
	var tick := int(k * BIT.get(id, BIT["classic"])[1] / STEP)
	var fr := view == "front"
	var sd := view == "side"
	var ex := 20.0 if sd else 19.0  # 오른쪽(옆모습은 보이는) 눈
	match id:
		"classic":
			# 두리번 + 이마의 식은땀 한 방울이 주르륵
			var dy := floorf(k * 6.0)
			var x := 21.0 if not sd else 9.0
			c.dot(x + 1, 2 + dy, INK)
			c.dot(x, 3 + dy, INK)
			c.dot(x + 1, 3 + dy, Color("#d8f4ff"))
			c.block(x, 4 + dy, 2, 2, Color("#7ec8ec"))
			c.dot(x, 4 + dy, Color("#d8f4ff"))
			c.block(x, 6 + dy, 2, 1, INK)
		"takoyaki":
			# 김 세 줄기가 머리 위로 몽글몽글 피어오름
			for i in 3:
				var kk := k * 1.5 - i * 0.22
				if kk < 0.0 or kk > 1.0:
					continue
				if kk > 0.75 and tick % 2 == 0:
					continue
				var r := 2 + int(kk * 3.0)
				var y := -1.0 - kk * 11.0
				var x := 8.0 + i * 6.0 + roundf(sin(kk * 6.0 + i) * 1.5)
				for dy in r:
					for dx in r:
						if Vector2(dx - (r - 1) / 2.0, dy - (r - 1) / 2.0).length() <= r / 2.0 + 0.1 and ((dx + dy) % 2 == 0 or kk < 0.4):
							c.dot(x + dx - r / 2, y + dy - r / 2, Color(1, 1, 1))
		"chef":
			# 프라이팬을 휙: 타코야끼 한 알이 높이 뛰어올랐다가 팬에 쏙
			var lift := 1.0 if (k > 0.12 and k < 0.28) or k > 0.92 else 0.0
			var px := 25.0
			var py := 17.0 - lift
			c.block(px, py, 7, 3, INK)
			c.block(px + 1, py + 1, 5, 1, Color("#6b7076"))
			c.dot(px + 1, py, Color("#9aa0a6"))
			c.line(px + 7, py + 1, px + 10, py - 1, INK)
			c.line(px + 7, py, px + 10, py - 2, Color("#7a4a2a"))
			c.tentacle(22, 19, 25, 22, px - 1, py + 1)
			var bk := clampf((k - 0.18) / 0.72, 0.0, 1.0)
			var by := py - 3.0 - roundf(sin(PI * bk) * 11.0)
			c.block(px + 2, by, 3, 3, INK)
			c.block(px + 2, by, 2, 2, Color("#c9803a"))
			c.dot(px + 2, by, Color("#f0c4a4"))
			c.dot(px + 3, by + 1, Color("#5a2e14"))
			if bk > 0.0 and bk < 1.0 and tick % 2 == 0:
				c.dot(px + 6, by + 1, WHITE)  # 휙 소리 선
		"pirate":
			# 망원경을 쭉 빼서 멀리 본다
			var ln := int(minf(1.0, k / 0.25) * 8.0)
			var y0 := 10.0
			for i in ln:
				var x := ex + 1 + i
				var thick := 1 if i < 3 else 2
				c.dot(x, y0 - 1, INK)
				c.dot(x, y0 + thick, INK)
				for t in thick:
					c.dot(x, y0 + t, Color("#c99a2e") if i % 3 != 2 else Color("#7a5512"))
			if ln >= 8 and tick % 4 < 2:
				c.dot(ex + 9, y0, WHITE)
			if ln >= 4:
				c.tentacle(21, 19, 27, 18, ex + 4, y0 + 3, -1.0)  # 망원경을 받친 촉수
		"astronaut":
			# 헬멧에 김이 서렸다가 촉수로 쓱 닦음
			var fog := clampf(k / 0.45, 0.0, 1.0)
			# 닦기: 촉수 끝이 헬멧 앞 위를 작은 호로 왼쪽에서 오른쪽으로 쓸고, 지나간 쪽은 맑아진다
			var wk := clampf((k - 0.5) / 0.42, 0.0, 1.0)
			var wa := lerpf(PI * 1.1, PI * 1.9, wk)
			var tip := Vector2(14.0 + cos(wa) * 6.0, 9.0 + sin(wa) * 4.5)
			var wipe := -1.0 if k < 0.5 else tip.x
			var r := 2.0 + fog * 6.0
			for y in range(2, 16):
				for x in range(5, 24):
					if Vector2(x - 14, (y - 9) * 1.2).length() > r or (x + y) % 2 == 1:
						continue
					if wipe >= 0.0 and x < wipe:
						continue
					c.dot(x, y, Color(1, 1, 1, 0.85))
			if k >= 0.42 and k < 0.97:
				var tp := tip if k >= 0.5 else Vector2(4, 14).lerp(tip, (k - 0.42) / 0.08)
				c.tentacle(4, 19, -5, 9, tp.x, tp.y)
		"ninja":
			# 펑: 연기 뭉치 속으로 사라졌다가 다시
			for pk in [0.3, 0.7]:
				var d: float = (k - pk) / 0.18
				if d < -0.3 or d > 1.0:
					continue
				var rr := 3.0 + maxf(0.0, d) * 8.0
				for i in 10:
					var a: float = i * TAU / 10.0 + pk
					var x := 14.0 + cos(a) * rr
					var y := 14.0 + sin(a) * rr * 0.8
					c.block(roundf(x), roundf(y), 2, 2, Color("#c9c0d4") if i % 2 == 0 else Color("#8a8299"))
			if k >= 0.3 and k < 0.7 and tick % 2 == 0:
				c.dot(13, 12, Color("#e0453b"))  # 사라진 자리에 띠 끝만 팔랑
				c.dot(14, 13, Color("#e0453b"))
		"king":
			# 촉수로 왕관을 고쳐 쓰고 "반짝"
			var reach := clampf(k / 0.35, 0.0, 1.0)
			if k < 0.75:
				var wig := 1.0 if tick % 4 < 2 and reach >= 1.0 else 0.0
				c.tentacle(5, 17, 0, 8, lerpf(3.0, 8.0, reach), lerpf(14.0, -1.0, reach) + wig)
			if k > 0.55 and k < 0.95:
				_sparkle(c, 20, -5, 3 if tick % 2 == 0 else 2, Color("#fff4c2"))
				_sparkle(c, 7, -2, 1, Color("#ffd166"))
		"painter":
			# 붓으로 톡톡: 발 앞에 물감 점이 하나씩
			var bx := 25.0 + (1.0 if tick % 3 == 0 else 0.0)
			var by2 := 15.0 + (1.0 if tick % 3 == 0 else 0.0)
			c.tentacle(21, 19, 25, 22, bx - 1, by2 + 2, -1.0)
			c.line(bx, by2 + 1, bx + 3, by2 - 4, INK)
			c.line(bx + 1, by2 + 1, bx + 4, by2 - 4, Color("#a0683a"))
			var cols := [Color("#e0453b"), Color("#ffd23f"), Color("#2b55c8")]
			var cc: Color = cols[mini(2, int(k * 3.0))]
			c.block(bx + 3, by2 - 7, 3, 3, INK)
			c.block(bx + 3, by2 - 7, 2, 2, cc)
			var spots := [Vector2(26, 25), Vector2(29, 23), Vector2(23, 26)]
			for i in 3:
				if k > 0.2 + i * 0.22:
					c.block(spots[i].x, spots[i].y, 3, 2, cols[i])
					c.dot(spots[i].x, spots[i].y, cols[i].lightened(0.4))
		"cat":
			pass  # 귀 쫑긋은 그림 자체를 바꿔 그린다 (swap_tex). 얼굴 위엔 아무것도 안 그림
		"glow":
			# 몸에서 빛 고리가 두 번 퍼진다
			for pk in [0.0, 0.4]:
				var d: float = (k - pk) / 0.6
				if d < 0.0 or d > 1.0:
					continue
				var rr := 5.0 + d * 13.0
				var n := int(rr * 4.0)
				for i in n:
					if (i + tick) % 2 == 1 and d > 0.6:
						continue
					var a := i * TAU / n
					c.dot(roundf(14.0 + cos(a) * rr), roundf(14.0 + sin(a) * rr * 0.8), Color("#5af0ff") if d < 0.5 else Color("#2a7fa0"))
		"glass":
			# 유리 몸에 빛줄기가 비스듬히 쓸고 지나감 + 끝에 반짝
			var bx2 := lerpf(-12.0, 34.0, k)
			for y in BASE_H:
				for w in 4:
					var x := int(bx2 + w - y * 0.5)
					if c.solid(x, y):
						c.dot(x, y, Color("#7fdcff") if w == 0 or w == 3 else Color("#c8f4ff"))
			if k > 0.7:
				_sparkle(c, 22, 4, 2 if tick % 2 == 0 else 1, Color("#bff6ff"))
		"golden":
			# 황금빛 반짝임이 사방으로 터짐 (희귀: 화려하게)
			var rr := 3.0 + k * 13.0
			for i in 8:
				var a := i * TAU / 8.0 + 0.3
				var x := roundf(14.0 + cos(a) * rr)
				var y := roundf(11.0 + sin(a) * rr * 0.85)
				if k > 0.7 and (i + tick) % 2 == 0:
					continue
				_sparkle(c, x, y, 1 if i % 2 == 0 else 2, Color("#fff4c2") if i % 2 == 0 else Color("#ffd166"))
			if k < 0.3:
				_sparkle(c, 14, 6, 3, Color.WHITE)
		"mimic":
			# 흉내: 잠깐 물고기로 변신 (몸은 body() 가 숨긴다), 변할 때 모래 연기
			for pk in [0.22, 0.8]:
				var d := absf(k - pk)
				if d < 0.08:
					for i in 8:
						var a := i * TAU / 8.0
						c.block(roundf(14.0 + cos(a) * 6.0), roundf(16.0 + sin(a) * 4.0), 2, 1, Color("#d9b98a"))
			if k >= 0.22 and k < 0.8:
				var fy := 15.0 + (1.0 if tick % 4 < 2 else 0.0)
				_fish(c, 7, fy, tick)
		"dumbo":
			# 귀 지느러미를 빠르게 퍼덕 + 거품 하나
			var up := tick % 2 == 0
			for side in [0, 1]:
				var x0 := 0.0 if side == 0 else 23.0
				var rows: Array = ["...kk", "..kpk", ".kppk", "kpppk", "kppk.", "kkk.."] if up else ["kkk..", "kppk.", "kpppk", ".kppk", "..kpk", "...kk"]
				for ry in rows.size():
					var row: String = rows[ry]
					for rx in row.length():
						var ch := row[4 - rx] if side == 0 else row[rx]
						if ch != ".":
							c.dot(x0 + rx, 2 + ry, INK if ch == "k" else Color("#f4a7b9"))
			var by := 1.0 - k * 8.0
			c.dot(22, by, Color("#d8f4ff"))
			c.dot(23, by - 1, Color("#d8f4ff"))
		"lab":
			# 안경을 촉수로 치켜올림 + 렌즈 반짝
			var reach := clampf(k / 0.4, 0.0, 1.0)
			if k < 0.8:
				c.tentacle(23, 18, 28, 13, lerpf(25.0, ex + 1.0, reach), lerpf(17.0, 11.0, reach), -1.0)
			if k > 0.42 and (fr or sd):
				var lenses := [9.0, 19.0] if fr else [20.0]
				for e in lenses:
					_sparkle(c, e - 1, 9, 2 if tick % 2 == 0 else 1, WHITE)
		"party":
			# 파티 나팔 뿌우 + 꽃가루 펑
			var mx := 15.0 if fr else 22.0
			var my := 14.0 if fr else 13.0
			var ln := int(minf(1.0, k / 0.3) * 9.0)
			for i in ln:
				var yy := my + i / 3
				c.dot(mx + i, yy - 1, INK)
				c.dot(mx + i, yy + 2, INK)
				c.dot(mx + i, yy, Color("#e0453b") if (i / 2) % 2 == 0 else Color("#ffd23f"))
				c.dot(mx + i, yy + 1, Color("#5ad6f2") if (i / 2) % 2 == 0 else Color("#ffd23f"))
			if ln >= 9:
				var ex2 := mx + 9
				var ey := my + 3
				c.block(ex2, ey - 2, 3, 6, INK)
				c.block(ex2, ey - 1, 2, 4, Color("#ffd23f"))
				var ck := (k - 0.3) / 0.7
				var cols := [Color("#ff5a54"), Color("#ffd166"), Color("#5ad6f2"), Color("#b06cff")]
				for i in 10:
					var a := -PI * 0.95 + i * PI * 0.21
					var x := ex2 + 2 + cos(a) * ck * 12.0
					var y := ey + sin(a) * ck * 9.0 + ck * ck * 9.0
					c.block(roundf(x), roundf(y), 2 if i % 2 == 0 else 1, 1 if i % 3 else 2, cols[i % 4])
		"patched":
			# 실밥이 톡 터져 날아갔다가, 바늘이 와서 다시 꿰맴 (희귀: 초록 불꽃)
			if k < 0.35:
				var tk := k / 0.35
				c.dot(roundf(14.0 + tk * 6.0), roundf(3.0 - sin(PI * tk) * 6.0), INK)
				if tk < 0.3:
					_sparkle(c, 14, 3, 1, Color("#b8f08f"))
			elif k < 0.9:
				var nk := (k - 0.35) / 0.55
				var nx := roundf(lerpf(8.0, 20.0, nk))
				c.tentacle(23, 13, 28, 3, nx + 2, -3, 1.0)  # 바늘을 쥔 촉수
				c.line(nx, 0, nx + 2, -4, Color("#b9c2c8"))
				c.dot(nx + 2, -4, WHITE)
				c.dot(nx + 1, -5, Color("#8fd06a"))
				if tick % 2 == 0:
					c.dot(nx - 1, 2, Color("#b8f08f"))
			else:
				_sparkle(c, 14, 4, 2, Color("#b8f08f"))
		"blue_ring":
			# 파란 고리가 세 번 번쩍 (경고색) + 몸 둘레에 파란 빛
			if tick % 4 < 2 and c.img != null:
				for y in BASE_H:
					for x in BASE_W:
						var p := c.pix(x, y)
						if p.a > 0.5 and p.b > p.r + 0.15 and p.b > 0.45:
							c.dot(x, y, Color.WHITE)
				var n := 44
				for i in n:
					if i % 2 == 0:
						var a := i * TAU / n
						c.dot(roundf(14.0 + cos(a) * 15.0), roundf(14.0 + sin(a) * 12.0), Color("#1f8bff"))


## 냥문어 귀 쫑긋 (2026-12-02 사용자: 핥기가 이상하다 → "그냥 귀쫑긋"). 스킨 그림의 귀 픽셀을 그대로 옮긴
## 그림을 잠깐 대신 쓴다: 오른쪽 귀가 바깥 아래로 휙 (두 번), 마지막에 두 귀가 바깥으로 쫑긋.
## EAR: 보기마다 오른쪽 귀 영역 [x 시작, 위에서 몇 줄]. 옆모습은 뒤쪽 귀 하나만
const EAR := {"front": [17, 2], "back": [18, 2], "side": [16, 2]}  # 귀 끝 두 줄만 꺾는다 (밑동은 그대로)
const EAR_POSE := [1, 1, 0, 1, 1, 2, 2]  # 0.6초 = 7박자. 0 그대로, 1 오른쪽 귀 휙, 2 두 귀 바깥으로
static var _ear_cache := {}


static func swap_tex(id: String, view: String, tex: Texture2D, still: float) -> Texture2D:
	if id != "cat" or tex == null:
		return tex
	var k := bit_k(id, still)
	if k < 0.0:
		return tex
	var pose: int = EAR_POSE[mini(EAR_POSE.size() - 1, int(k * EAR_POSE.size()))]
	if pose == 0:
		return tex
	var key := [tex.get_rid(), view, pose]
	if _ear_cache.has(key):
		return _ear_cache[key]
	var src := _image(tex)
	if src == null:
		return tex
	var img: Image = src.duplicate()
	var e: Array = EAR.get(view, EAR["front"])
	var w: int = img.get_width()
	_move_ear(src, img, int(e[0]), w - 1, int(e[1]), 2, 1)  # 오른쪽 귀 끝: 바깥 아래로 휙
	if pose == 2 and view != "side":
		_move_ear(src, img, 0, w - 1 - int(e[0]), int(e[1]), -2, 1)  # 왼쪽 귀도
	var out := ImageTexture.create_from_image(img)
	_ear_cache[key] = out
	return out


## src 의 귀 영역(x0..x1, 위 rows 줄)을 지우고 (dx, dy) 만큼 옮겨 dst 에 다시 찍는다
static func _move_ear(src: Image, dst: Image, x0: int, x1: int, rows: int, dx: int, dy: int) -> void:
	for y in rows:
		for x in range(x0, x1 + 1):
			dst.set_pixel(x, y, Color(0, 0, 0, 0))
	for y in rows:
		for x in range(x0, x1 + 1):
			var p := src.get_pixel(x, y)
			var nx := x + dx
			var ny := y + dy
			if p.a > 0.5 and nx >= 0 and nx < dst.get_width() and ny < dst.get_height():
				dst.set_pixel(nx, ny, p)


static func _sparkle(c: Ctx, x: float, y: float, r: int, col: Color) -> void:
	c.dot(x, y, Color.WHITE if r > 1 else col)
	for i in range(1, r + 1):
		c.dot(x - i, y, col)
		c.dot(x + i, y, col)
		c.dot(x, y - i, col)
		c.dot(x, y + i, col)


## 흉내문어가 변한 물고기 (모래색 줄무늬, 14×7)
static func _fish(c: Ctx, x: float, y: float, tick: int) -> void:
	var rows := [
		"....kkkkk.....",
		"..kkssbssk..kk",
		".kwkbssbsskkbk",
		"kssssbssbsssbk",
		".kssbssbsskkbk",
		"..kkssbssk..kk",
		"....kkkkk.....",
	]
	var cols := {"k": INK, "s": Color("#d9b98a"), "b": Color("#5a3a22"), "w": WHITE}
	var wag := 1 if tick % 4 < 2 else 0
	for ry in rows.size():
		var row: String = rows[ry]
		for rx in row.length():
			var ch := row[rx]
			if ch == ".":
				continue
			c.dot(x + rx + (wag if rx > 10 else 0), y + ry, cols[ch])
