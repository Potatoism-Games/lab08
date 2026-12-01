# 칸 그림. 문어 버전 바닥·벽은 octo_tiles.gd 가 static_layer 에 한 번만 그리고,
# 여기서는 상태에 따라 바뀌는 칸(물웅덩이·수조·배수구)과 미대 버전 스타일 타일을 그린다.
extends "res://src/render/board_skin_fx.gd"


var _tint_cache := {}
var _mask_cache := {}


func _tex_image(t: Texture2D) -> Image:
	var key := t.get_rid()
	if _mask_cache.has(key):
		return _mask_cache[key]
	var img := t.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	_mask_cache[key] = img
	return img


## 물웅덩이 무늬 (스킨 표의 puddle). 물웅덩이 그림의 물 도트 위에만, 12fps 계단으로 깜빡인다.
## 물 모양·외곽선·밝은 테는 그대로라 한눈에 물로 읽힌다 (물자국·바닥과 다름)
func _puddle_fx(c: Vector2, tx: int, ty: int, ts_ms: float) -> void:
	var style = _fx("puddle", null)
	if style == null:
		return
	var t := _tinted("octo/puddle")
	if t == null:
		return
	var img := _tex_image(t)
	var w := img.get_width()
	var h := img.get_height()
	var k := t.get_size()
	var kk := S * 0.96 / maxf(k.x, k.y)
	var psz := _px_size(k, kk)
	var r := _px_snap_rect(k, kk, c - psz / 2.0)
	var cell := psz / k
	var beat := int(ts_ms / FX_STEP) if not reduce_motion else 0
	draw_puddle_fx(self, img, r.position, cell, String(style), _fx("water", Color.WHITE), beat, tx * 7 + ty * 13)


## 물자국 그림을 스킨 물 색으로 (밝기는 그대로, 색상·채도만 바꿈)
func _tinted(name: String) -> Texture2D:
	var col = _fx("water", null)
	var base := _sprite(name)
	if col == null or base == null:
		return base
	var key := name + "|" + skin
	if _tint_cache.has(key):
		return _tint_cache[key]
	var out := tint_texture(base, col)
	_tint_cache[key] = out
	return out


func _hatch(x: float, y: float, s: float, col: Color) -> void:
	var i := -s
	while i < s:
		var u0 := maxf(0.0, -i)
		var u1 := minf(s, s - i)
		if u1 > u0:
			draw_line(Vector2(x + i + u0, y + s - u0), Vector2(x + i + u1, y + s - u1), col, 1.0, true)
		i += 6.0


func _bezier(p0: Vector2, c: Vector2, p1: Vector2, out: PackedVector2Array, steps := 8) -> void:
	for k in range(1, steps + 1):
		var t := float(k) / steps
		out.append(p0.lerp(c, t).lerp(c.lerp(p1, t), t))


# 스케치 발자국 (두 발)
func _foot(c: Vector2, dir: int, col: Color, alpha: float, sc: float) -> void:
	var ang: float = [0.0, PI / 2, PI, -PI / 2][clampi(dir, 0, 3)]
	_xf(c, ang, Vector2(sc, sc))
	var cc := Color(col, col.a * alpha)
	var w := S * 0.11
	var h := S * 0.2
	for side in [-1, 1]:
		var o := Vector2(side * S * 0.13, side * S * 0.07)
		_ellipse(o, w, h, cc)
		_ellipse(o + Vector2(0, h * 1.2), w * 0.75, w * 0.6, cc)
	_reset_xf()


func _splat(c: Vector2, col: Color, alpha: float, sc: float) -> void:
	_xf(c, 0.0, Vector2(sc, sc))
	var cc := Color(col, col.a * alpha)
	draw_circle(Vector2.ZERO, S * 0.24, cc)
	for i in 7:
		var ang := i * 0.9 + 0.4
		var d := S * (0.28 + (i % 3) * 0.05)
		draw_circle(Vector2(cos(ang), sin(ang)) * d, S * (0.05 + (i % 2) * 0.03), cc)
	_reset_xf()


var _checker: ImageTexture


## 시야 칸 무늬: 8×8 체커 (흰 칸·빈 칸). 색은 그릴 때 modulate 로
func _checker_tex() -> ImageTexture:
	if _checker == null:
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		for yy in 8:
			for xx in 8:
				img.set_pixel(xx, yy, Color.WHITE if (xx + yy) % 2 == 0 else Color(1, 1, 1, 0))
		_checker = ImageTexture.create_from_image(img)
	return _checker


func _riso_tile(x: int, y: int, t: String, p0: Vector2, ts: float) -> void:
	var paper: Color = pal["paper"]
	var blue: Color = pal["blue"]
	if t == "#":
		_riso_wall(x, y, p0)
		return
	# 바닥: 키 아트처럼 따뜻한 종이 타일 + 가는 파랑 줄눈, 한 칸 걸러 노랑 망점
	draw_rect(Rect2(p0, Vector2(S, S)), RISO_FLOOR)
	if (x + y) % 2 == 0:
		_tex(_ri.halftone(10, 0.3), p0, S, Color(pal["yellow"], 0.16))
	_tex(_ri.grain(), p0, S, Color(blue, 0.1))
	# 벽이 바닥에 드리운 망점 그림자 (위·왼쪽 벽)
	if _is_wall(x, y - 1):
		_tex_rect(_ri.halftone(12, 0.42), Rect2(p0, Vector2(S, S * 0.2)), Color(blue, 0.34))
	if _is_wall(x - 1, y):
		_tex_rect(_ri.halftone(12, 0.42), Rect2(p0, Vector2(S * 0.1, S)), Color(blue, 0.22))
	var gl := Color(blue, 0.38)
	draw_line(p0 + Vector2(0, S - 0.5), p0 + Vector2(S, S - 0.5), gl, 1.0)
	draw_line(p0 + Vector2(S - 0.5, 0), p0 + Vector2(S - 0.5, S), gl, 1.0)
	var c := p0 + Vector2(S / 2, S / 2)
	var mis := _mis()
	if t == Rules.WATER:
		_water_tile(p0, x, y, ts)
	elif Rules.POOLS.contains(t):
		var wob := 1.0 + sin(ts / 500.0 + x + y) * 0.03
		_tex_c(_sprite("pool_" + t.to_lower()), c + Vector2(0, S * 0.04), S * 0.98 * wob, Color.WHITE)
	elif t == "W":
		_tex_bottom(_sprite("sink"), c + Vector2(0, S * 0.46), S * 0.98, Color.WHITE)
	elif t == "E":
		draw_rect(Rect2(p0 + Vector2(S * 0.12, S * 0.55), Vector2(S * 0.76, S * 0.45)), Color(pal["yellow"], 0.35))
		_tex_bottom(_sprite("door"), c + Vector2(0, S * 0.5), S * 1.2, Color.WHITE)


# 바닥·벽은 픽셀 단위로 직접 그리고, 인물·소품은 assets/sprites/octo/ 스프라이트를 쓴다.
## 문어 판에서 상태에 따라 바뀌는 칸 그림: 물웅덩이(깨진 수조 물 포함), 수조, 배수구(잠김 X).
## 바닥·벽은 octo_tiles.gd 가 static_layer 에 한 번 그려 둔다
func _octo_tile_dynamic(x: int, y: int, t: String, p0: Vector2, ts: float) -> void:
	var c := p0 + Vector2(S / 2, S / 2)
	if t == Rules.WATER or (cur != null and Rules.is_water(L, cur, x, y)):
		_tex_c(_tinted("octo/puddle"), c, S * 0.96, Color.WHITE)
		_puddle_fx(c, x, y, ts)
	elif t == Rules.TANK:
		# 안 깨진 유리 수조 (보스 방). 깨지면 위에서 물 칸으로 그린다
		_tex_bottom(_sprite("octo/tank"), c + Vector2(0, S * 0.48), S * 1.05, Color.WHITE)
	elif t == "E":
		_tex_c(_sprite("octo/drain"), c, S * 0.92, Color.WHITE)
		if cur != null and cur.has_boss and cur.bhp > 0:
			# 잠긴 배수구: 빨간 X (픽셀 선 두 줄)
			var lc: Color = pal["red"]
			_pline(p0 + Vector2(S * 0.2, S * 0.2), p0 + Vector2(S * 0.8, S * 0.8), lc, S * 0.09)
			_pline(p0 + Vector2(S * 0.8, S * 0.2), p0 + Vector2(S * 0.2, S * 0.8), lc, S * 0.09)


func _water_tile(p0: Vector2, x: int, y: int, ts: float) -> void:
	var blue: Color = pal["blue"]
	var wob := sin(ts / 600.0 + x * 1.3 + y) * S * 0.03
	draw_rect(Rect2(p0 + Vector2(S * 0.06, S * 0.06), Vector2(S * 0.88, S * 0.88)), Color(blue, 0.55))
	draw_rect(Rect2(p0 + Vector2(S * 0.06, S * 0.06), Vector2(S * 0.88, S * 0.88)), blue, false, maxf(1.5, S * 0.04))
	for i in 2:
		var yy := p0.y + S * (0.38 + 0.26 * i) + wob * (1 - 2 * i)
		var pts := PackedVector2Array()
		for k in 9:
			var xx := p0.x + S * (0.18 + 0.64 * k / 8.0)
			pts.append(Vector2(xx, yy + sin(k * 1.2 + ts / 300.0) * S * 0.035))
		draw_polyline(pts, pal["paper"], maxf(1.2, S * 0.035), true)


const RISO_FLOOR := Color("#f4e2c6")
const RISO_WALL_TOP := Color("#1f3a8f")
const RISO_WALL_FACE := Color("#2b55c8")


func _is_wall(x: int, y: int) -> bool:
	return Rules.tile_at(L, x, y) == "#"


## 벽 덩어리: 윗면은 짙은 남색 + 거친 종이 결. 아래가 바닥이면 앞면(세로 벽)을 보여 줘 2.5D로 읽히게.
func _riso_wall(x: int, y: int, p0: Vector2) -> void:
	var paper: Color = pal["paper"]
	draw_rect(Rect2(p0, Vector2(S, S)), RISO_WALL_TOP)
	_tex(_ri.halftone(9, 0.2), p0 + Vector2(S * 0.03, S * 0.02), S, Color(pal["blue"], 0.55))
	_tex(_ri.grain(), p0, S, Color(paper, 0.3))
	if not _is_wall(x, y + 1) and y + 1 < L.h:
		var fh := S * 0.42
		var fr := Rect2(p0 + Vector2(0, S - fh), Vector2(S, fh))
		draw_rect(fr, RISO_WALL_FACE)
		# 아래로 갈수록 짙어지는 망점 + 위 모서리 밝은 선 + 걸레받이
		_tex_rect(_ri.halftone(10, 0.34), Rect2(fr.position + Vector2(0, fh * 0.45), Vector2(S, fh * 0.55)), Color(RISO_WALL_TOP, 0.6))
		_tex_rect(_ri.grain(), fr, Color(paper, 0.25))
		draw_line(fr.position + Vector2(0, 1), fr.position + Vector2(S, 1), Color(paper, 0.55), 1.5)
		draw_rect(Rect2(fr.end - Vector2(S, S * 0.07), Vector2(S, S * 0.07)), Color(pal["red"], 0.75))
	# 옆이 바닥이면 윗면 가장자리에 얇은 밝은 선 (벽 두께가 보이게)
	if not _is_wall(x - 1, y) and x > 0:
		draw_line(p0 + Vector2(1, 0), p0 + Vector2(1, S), Color(paper, 0.35), 1.5)
	if not _is_wall(x + 1, y) and x + 1 < L.w:
		draw_line(p0 + Vector2(S - 1, 0), p0 + Vector2(S - 1, S), Color(paper, 0.35), 1.5)


func _tex_rect(tex: Texture2D, r: Rect2, mod: Color) -> void:
	# 망점 크기가 칸마다 같도록 타일 반복
	draw_texture_rect_region(tex, r, Rect2(Vector2.ZERO, r.size / S * tex.get_size().x), mod)


## 판 가장자리에서 시작해, 바닥과 닿지 않는 벽만 따라 퍼진 칸 = 방 바깥 빈 공간
static func _find_void(level) -> Dictionary:
	var out := {}
	var is_edge := func(x: int, y: int) -> bool:
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if Rules.tile_at(level, x + dx, y + dy) != "#":
					return true
		return false
	var q: Array[Vector2i] = []
	for y in level.h:
		for x in level.w:
			if (x == 0 or y == 0 or x == level.w - 1 or y == level.h - 1) and Rules.tile_at(level, x, y) == "#" and not is_edge.call(x, y):
				out[Vector2i(x, y)] = true
				q.append(Vector2i(x, y))
	while not q.is_empty():
		var p: Vector2i = q.pop_back()
		for d in 4:
			var n := Vector2i(p.x + Rules.DX[d], p.y + Rules.DY[d])
			if out.has(n) or n.x < 0 or n.y < 0 or n.x >= level.w or n.y >= level.h:
				continue
			if Rules.tile_at(level, n.x, n.y) == "#" and not is_edge.call(n.x, n.y):
				out[n] = true
				q.append(n)
	return out


func _riso_sheet() -> void:
	var m := 12.0
	var r := Rect2(Vector2(-m, -m), Vector2(L.w * S + m * 2, L.h * S + m * 2))
	draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(pal["red"], 0.55))
	draw_rect(r, pal["paper"].lightened(0.35))
	# 인쇄 맞춤표 (네 귀퉁이)
	var blue: Color = Color(pal["blue"], 0.8)
	for corner in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var cc: Vector2 = corner + (r.get_center() - corner).sign() * -4.0
		draw_line(cc - Vector2(7, 0), cc + Vector2(7, 0), blue, 1.0, true)
		draw_line(cc - Vector2(0, 7), cc + Vector2(0, 7), blue, 1.0, true)
		draw_arc(cc, 3.5, 0, TAU, 16, blue, 1.0, true)
