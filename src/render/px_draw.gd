# 도트 격자 위에 그리는 공용 도구 (판·판 밖 UI 모두 같은 도트 크기로 그리려고).
# 규칙: 한 칸 = q 픽셀, 격자는 지금 변환의 원점 기준, 안티에일리어싱 없음,
# 반투명은 4×4 바이어 디더(그려지는 칸은 불투명).
# 쓰는 곳: board.gd 의 _pdisc/_pline… (판 밖 한 칸 넘게는 잘라 내는 clip 을 넘김),
# skins.gd 소품, guide_arrows.gd, talk_box.gd, 결과 카드 마스코트.
#
# 속도 (웹 빌드 끊김, 2026-12-01): 칸마다 draw_rect 하던 것을 한 줄(가로로 이어진 칸)마다
# draw_rect 한 번으로 바꿨다. 불투명 색이면 같은 칸 집합을 그대로 덮으므로 결과 그림은 같다.
# 반투명(디더) 색만 칸마다 그린다.
extends RefCounted

const BAYER4 := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
## clip 을 안 줄 때 (판 밖 UI): 사실상 무한
const NO_CLIP := Rect2i(-1000000, -1000000, 2000000, 2000000)


static func cell(ci: CanvasItem, q: float, ix: int, iy: int, col: Color) -> void:
	if col.a <= 0.0:
		return
	if col.a < 1.0 and col.a * 16.0 <= float(BAYER4[(iy & 3) * 4 + (ix & 3)]) + 0.5:
		return
	ci.draw_rect(Rect2(Vector2(ix, iy) * q, Vector2(q, q)), Color(col, 1.0))


## 한 줄의 칸 x0..x1 (양 끝 포함). 불투명이면 사각형 하나로
static func span(ci: CanvasItem, q: float, iy: int, x0: int, x1: int, col: Color, clip := NO_CLIP) -> void:
	if col.a <= 0.0 or iy < clip.position.y or iy >= clip.end.y:
		return
	x0 = maxi(x0, clip.position.x)
	x1 = mini(x1, clip.end.x - 1)
	if x1 < x0:
		return
	if col.a >= 1.0:
		ci.draw_rect(Rect2(x0 * q, iy * q, (x1 - x0 + 1) * q, q), col)
		return
	var row := (iy & 3) * 4
	var thr := col.a * 16.0
	var solid := Color(col, 1.0)
	for ix in range(x0, x1 + 1):
		if thr > float(BAYER4[row + (ix & 3)]) + 0.5:
			ci.draw_rect(Rect2(ix * q, iy * q, q, q), solid)


## n×n 칸 덩어리 (왼쪽 위 칸 = ix, iy)
static func block(ci: CanvasItem, q: float, ix: int, iy: int, n: int, col: Color, clip := NO_CLIP) -> void:
	if col.a >= 1.0 and ix >= clip.position.x and iy >= clip.position.y and ix + n <= clip.end.x and iy + n <= clip.end.y:
		ci.draw_rect(Rect2(ix * q, iy * q, n * q, n * q), col)
		return
	for oy in n:
		span(ci, q, iy + oy, ix, ix + n - 1, col, clip)


static func _w(q: float, w: float) -> int:
	return maxi(1, roundi(w / q)) if w > 0.0 else 1


## 꽉 찬 원: 칸 가운데가 원 안이면 칠한다
static func disc(ci: CanvasItem, q: float, c: Vector2, r: float, col: Color, clip := NO_CLIP) -> void:
	r = maxf(r, q * 0.5)
	var r2 := r * r
	for iy in range(floori((c.y - r) / q), floori((c.y + r) / q) + 1):
		var dy := (iy + 0.5) * q - c.y
		var rem := r2 - dy * dy
		if rem < 0.0:
			continue
		var hx := sqrt(rem)
		span(ci, q, iy, ceili((c.x - hx) / q - 0.5), floori((c.x + hx) / q - 0.5), col, clip)


## 고리·호. 두께 w 는 칸 수로 반올림. neg_full: 각도 폭이 음수일 때 원 전체로 그릴지 (board 의 예전 동작)
static func arc(ci: CanvasItem, q: float, c: Vector2, r: float, a0: float, a1: float, col: Color, w := -1.0, clip := NO_CLIP, neg_full := false) -> void:
	var cw := _w(q, w) * q
	var ro := r + cw / 2.0
	var ri := maxf(0.0, r - cw / 2.0)
	var span_a := a1 - a0
	var full := absf(span_a) >= TAU - 0.001 or (neg_full and span_a < 0.0)
	var ro2 := ro * ro
	var ri2 := ri * ri
	for iy in range(floori((c.y - ro) / q), floori((c.y + ro) / q) + 1):
		var dy := (iy + 0.5) * q - c.y
		var oo := ro2 - dy * dy
		if oo < 0.0:
			continue
		var ho := sqrt(oo)
		var x0 := ceili((c.x - ho) / q - 0.5)
		var x1 := floori((c.x + ho) / q - 0.5)
		# 안쪽 구멍: 칸 가운데까지 거리 < ri 인 칸은 뺀다 → 한 줄에 왼쪽·오른쪽 두 토막
		var segs := [Vector2i(x0, x1)]
		var ii := ri2 - dy * dy
		if ii > 0.0:
			var hi := sqrt(ii)
			var e0 := floori((c.x - hi) / q - 0.5) + 1
			var e1 := ceili((c.x + hi) / q - 0.5) - 1
			segs = [Vector2i(x0, mini(x1, e0 - 1)), Vector2i(maxi(x0, e1 + 1), x1)]
		for sg in segs:
			if full:
				span(ci, q, iy, sg.x, sg.y, col, clip)
				continue
			# 부분 호: 토막 안 칸마다 각도를 보고, 이어진 칸끼리 한 번에 그린다
			var run0 := 0
			var in_run := false
			for ix in range(sg.x, sg.y + 2):
				var ok := false
				if ix <= sg.y:
					var d := Vector2((ix + 0.5) * q - c.x, dy)
					ok = fposmod(d.angle() - a0, TAU) <= span_a
				if ok and not in_run:
					run0 = ix
					in_run = true
				elif not ok and in_run:
					span(ci, q, iy, run0, ix - 1, col, clip)
					in_run = false


## 선: 점을 반 칸 간격으로 찍어 n×n 칸 덩어리를 밟는다 (n = 두께 칸 수)
static func line(ci: CanvasItem, q: float, a: Vector2, b: Vector2, col: Color, w := -1.0, clip := NO_CLIP) -> void:
	var n := _w(q, w)
	var half := n / 2
	var steps := maxi(1, ceili(a.distance_to(b) / (q * 0.5)))
	var last := Vector2i(-2147483647, 0)
	for k in steps + 1:
		var p := a.lerp(b, float(k) / steps)
		var base := Vector2i(floori(p.x / q), floori(p.y / q))
		if base == last:
			continue
		last = base
		block(ci, q, base.x - half, base.y - half, n, col, clip)


static func polyline(ci: CanvasItem, q: float, pts: PackedVector2Array, col: Color, w := -1.0, clip := NO_CLIP) -> void:
	for i in range(1, pts.size()):
		line(ci, q, pts[i - 1], pts[i], col, w, clip)


## 다각형 채우기 (칸 가운데가 안에 있으면). 줄마다 변과 만나는 점을 찾아 그 사이를 칠한다
static func fill(ci: CanvasItem, q: float, pts: PackedVector2Array, col: Color, clip := NO_CLIP) -> void:
	var n := pts.size()
	if n < 3:
		return
	var ymin := pts[0].y
	var ymax := pts[0].y
	for p in pts:
		ymin = minf(ymin, p.y)
		ymax = maxf(ymax, p.y)
	var xs: Array[float] = []
	for iy in range(floori(ymin / q), floori(ymax / q) + 1):
		var y := (iy + 0.5) * q
		xs.clear()
		var j := n - 1
		for i in n:
			var pi := pts[i]
			var pj := pts[j]
			if (pi.y > y) != (pj.y > y):
				xs.append(pi.x + (y - pi.y) * (pj.x - pi.x) / (pj.y - pi.y))
			j = i
		xs.sort()
		var k := 0
		while k + 1 < xs.size():
			span(ci, q, iy, ceili(xs[k] / q - 0.5), floori(xs[k + 1] / q - 0.5), col, clip)
			k += 2


static func ellipse(ci: CanvasItem, q: float, c: Vector2, rx: float, ry: float, col: Color, clip := NO_CLIP) -> void:
	rx = maxf(rx, q * 0.5)
	ry = maxf(ry, q * 0.5)
	for iy in range(floori((c.y - ry) / q), floori((c.y + ry) / q) + 1):
		var dy := (iy + 0.5) * q - c.y
		var t := 1.0 - (dy * dy) / (ry * ry)
		if t < 0.0:
			continue
		var hx := rx * sqrt(t)
		span(ci, q, iy, ceili((c.x - hx) / q - 0.5), floori((c.x + hx) / q - 0.5), col, clip)


## 격자에 맞춘 사각형 (채움 또는 1칸 테두리)
static func rect(ci: CanvasItem, q: float, r: Rect2, col: Color, filled := true) -> void:
	var p := (r.position / q).round() * q
	var e := (r.end / q).round() * q
	var rr := Rect2(p, (e - p).max(Vector2(q, q)))
	if filled:
		ci.draw_rect(rr, col)
	else:
		ci.draw_rect(Rect2(rr.position, Vector2(rr.size.x, q)), col)
		ci.draw_rect(Rect2(rr.position + Vector2(0, rr.size.y - q), Vector2(rr.size.x, q)), col)
		ci.draw_rect(Rect2(rr.position, Vector2(q, rr.size.y)), col)
		ci.draw_rect(Rect2(rr.position + Vector2(rr.size.x - q, 0), Vector2(q, rr.size.y)), col)


## 작은 도트 그림을 도트 하나 = q × k 로 (k 는 정수). 위치도 격자에
static func texture(ci: CanvasItem, q: float, tex: Texture2D, center: Vector2, max_side: float, mod := Color.WHITE) -> void:
	if tex == null:
		return
	var ts := tex.get_size()
	var k := maxf(1.0, roundf(max_side / maxf(ts.x, ts.y) / q))
	var sz := ts * q * k
	var pos := ((center - sz / 2.0) / q).round() * q
	ci.draw_texture_rect(tex, Rect2(pos, sz), false, mod)


## 픽셀 글꼴(갈무리9) 크기: 글자 도트 하나 = q × k 가 되도록 (글꼴 크기 10 = 도트 1px)
static func font_size(q: float, want: float) -> int:
	var k := maxf(1.0, roundf(want / (q * 10.0)))
	return roundi(q * 10.0 * k)
