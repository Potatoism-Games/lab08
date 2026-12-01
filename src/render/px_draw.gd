# 도트 격자 위에 그리는 공용 도구 (판 밖에서도 판과 같은 도트 크기로 그리려고).
# board.gd 의 _pdisc/_pline… 과 같은 규칙: 한 칸 = q 픽셀, 격자는 지금 변환의 원점 기준,
# 반투명은 4×4 바이어 디더(그려지면 불투명), 안티에일리어싱 없음.
# 쓰는 곳: skins.gd 소품, guide_arrows.gd, talk_box.gd, 결과 카드 마스코트.
# q 는 판 한 칸의 도트 크기 (board._q() = S / 32). 판 밖 그림도 같은 q 또는 정수 배를 쓴다.
extends RefCounted

const BAYER4 := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]


static func cell(ci: CanvasItem, q: float, ix: int, iy: int, col: Color) -> void:
	if col.a <= 0.0:
		return
	if col.a < 1.0 and col.a * 16.0 <= float(BAYER4[(iy & 3) * 4 + (ix & 3)]) + 0.5:
		return
	ci.draw_rect(Rect2(Vector2(ix, iy) * q, Vector2(q, q)), Color(col, 1.0))


static func _w(q: float, w: float) -> int:
	return maxi(1, roundi(w / q)) if w > 0.0 else 1


static func disc(ci: CanvasItem, q: float, c: Vector2, r: float, col: Color) -> void:
	r = maxf(r, q * 0.5)
	for iy in range(floori((c.y - r) / q), floori((c.y + r) / q) + 1):
		for ix in range(floori((c.x - r) / q), floori((c.x + r) / q) + 1):
			if ((Vector2(ix, iy) + Vector2(0.5, 0.5)) * q).distance_squared_to(c) <= r * r:
				cell(ci, q, ix, iy, col)


static func arc(ci: CanvasItem, q: float, c: Vector2, r: float, a0: float, a1: float, col: Color, w := -1.0) -> void:
	var cw := _w(q, w) * q
	var ro := r + cw / 2.0
	var ri := maxf(0.0, r - cw / 2.0)
	var full := absf(a1 - a0) >= TAU - 0.001
	var span := a1 - a0
	for iy in range(floori((c.y - ro) / q), floori((c.y + ro) / q) + 1):
		for ix in range(floori((c.x - ro) / q), floori((c.x + ro) / q) + 1):
			var d := (Vector2(ix, iy) + Vector2(0.5, 0.5)) * q - c
			var l2 := d.length_squared()
			if l2 > ro * ro or l2 < ri * ri:
				continue
			if not full and fposmod(d.angle() - a0, TAU) > span:
				continue
			cell(ci, q, ix, iy, col)


static func line(ci: CanvasItem, q: float, a: Vector2, b: Vector2, col: Color, w := -1.0) -> void:
	var n := _w(q, w)
	var seen := {}
	var steps := maxi(1, ceili(a.distance_to(b) / (q * 0.5)))
	for k in steps + 1:
		var p := a.lerp(b, float(k) / steps)
		var base := Vector2i(floori(p.x / q), floori(p.y / q))
		for oy in n:
			for ox in n:
				var cc := base + Vector2i(ox - n / 2, oy - n / 2)
				if not seen.has(cc):
					seen[cc] = true
					cell(ci, q, cc.x, cc.y, col)


static func polyline(ci: CanvasItem, q: float, pts: PackedVector2Array, col: Color, w := -1.0) -> void:
	for i in range(1, pts.size()):
		line(ci, q, pts[i - 1], pts[i], col, w)


static func fill(ci: CanvasItem, q: float, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3:
		return
	var bb := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		bb = bb.expand(p)
	for iy in range(floori(bb.position.y / q), floori(bb.end.y / q) + 1):
		for ix in range(floori(bb.position.x / q), floori(bb.end.x / q) + 1):
			if Geometry2D.is_point_in_polygon((Vector2(ix, iy) + Vector2(0.5, 0.5)) * q, pts):
				cell(ci, q, ix, iy, col)


static func ellipse(ci: CanvasItem, q: float, c: Vector2, rx: float, ry: float, col: Color) -> void:
	rx = maxf(rx, q * 0.5)
	ry = maxf(ry, q * 0.5)
	for iy in range(floori((c.y - ry) / q), floori((c.y + ry) / q) + 1):
		for ix in range(floori((c.x - rx) / q), floori((c.x + rx) / q) + 1):
			var d := (Vector2(ix, iy) + Vector2(0.5, 0.5)) * q - c
			if (d.x * d.x) / (rx * rx) + (d.y * d.y) / (ry * ry) <= 1.0:
				cell(ci, q, ix, iy, col)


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
