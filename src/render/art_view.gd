# 클리어 작품: 지나온 경로를 순서대로 다시 찍어 한 장의 그림으로 (prototype ui.js drawArt)
# 깨끗한 신발로 걸은 길은 연필 선, 물감 발자국은 색 붓 자국.
# 문어 버전(style "octo"): 실험실 바닥 위에 지나온 길은 가는 선, 물자국은 물방울, 먹물은 먹물 자국.
extends Control

const Palette = preload("res://src/render/palette.gd")
const PixelArt = preload("res://src/render/pixel_art.gd")

var L
var art: Array = []
var count := 0
var style := "sketch"
var pal: Dictionary = Palette.make(false)
var px: PixelArt


func setup(level, art_: Array, style_: String, pal_: Dictionary, px_: PixelArt) -> void:
	L = level
	art = art_
	style = style_
	pal = pal_
	px = px_
	count = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if style == "pixel" else CanvasItem.TEXTURE_FILTER_LINEAR
	queue_redraw()


func set_count(n: int) -> void:
	count = clampi(n, 0, art.size())
	queue_redraw()


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _draw() -> void:
	if L == null:
		return
	if style == "octo":
		_draw_octo()
		return
	var s := floorf(minf(size.x / L.w, size.y / L.h))
	var o := ((size - Vector2(L.w, L.h) * s) / 2.0).floor()
	draw_set_transform(o)
	draw_rect(Rect2(Vector2.ZERO, Vector2(L.w, L.h) * s), Color("#f5efe1") if style == "riso" else Color("#fbf8f1"))
	for y in L.h:
		for x in L.w:
			if L.rows[y][x] == "#":
				draw_rect(Rect2(Vector2(x, y) * s, Vector2(s, s)), Color(40 / 255.0, 40 / 255.0, 40 / 255.0, 0.06))
	var shown := art.slice(0, count)
	var pts: Array = shown.filter(func(a): return not a.get("splat", false))
	for i in range(1, pts.size()):
		var a: Dictionary = pts[i - 1]
		var b: Dictionary = pts[i]
		if absi(a["x"] - b["x"]) + absi(a["y"] - b["y"]) != 1:
			continue
		var p0 := Vector2(a["x"] * s + s / 2, a["y"] * s + s / 2)
		var p1 := Vector2(b["x"] * s + s / 2, b["y"] * s + s / 2)
		if b["c"] != "":
			var col := Color(Palette.paint(pal, b["c"]), 0.55)
			draw_line(p0, p1, col, s * 0.42, true)
			draw_circle(p0, s * 0.21, col)
			draw_circle(p1, s * 0.21, col)
		else:
			draw_line(p0, p1, Color(58 / 255.0, 54 / 255.0, 49 / 255.0, 0.6), maxf(2.0, s * 0.07), true)
	for a in shown:
		if a["c"] == "":
			continue
		var c := Vector2(a["x"] * s + s / 2, a["y"] * s + s / 2)
		var sc := 0.65 if a.get("small", false) else 1.0
		var col := Color(Palette.paint(pal, a["c"]), 0.95)
		if style == "pixel" and px:
			var sz := s * sc
			var tex: Texture2D = px.splat_tex() if a.get("splat", false) else px.foot_tex(a["d"])
			draw_texture_rect(tex, Rect2((c - Vector2(sz, sz) / 2).round(), Vector2(sz, sz)), false, col)
		elif a.get("splat", false):
			draw_circle(c, s * 0.24 * sc, col)
			for i in 7:
				var ang := i * 0.9 + 0.4
				draw_circle(c + Vector2(cos(ang), sin(ang)) * s * (0.28 + (i % 3) * 0.05) * sc, s * (0.05 + (i % 2) * 0.03) * sc, col)
		else:
			var ang: float = [0.0, PI / 2, PI, -PI / 2][clampi(a["d"], 0, 3)]
			draw_set_transform(o + c, ang)
			for side in [-1, 1]:
				var oo := Vector2(side * s * 0.13, side * s * 0.07)
				_ellipse(oo, s * 0.11, s * 0.2, col)
				_ellipse(oo + Vector2(0, s * 0.24), s * 0.08, s * 0.066, col)
			draw_set_transform(o)
	draw_set_transform(Vector2.ZERO)


var _tex := {}


func _octo_tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load("res://assets/sprites/octo_px/%s.png" % name)
	return _tex[name]


## 문어 탈출 기록: 판과 같은 바닥·벽 색 위에 경로를 다시 찍는다
func _draw_octo() -> void:
	var s := floorf(minf(size.x / L.w, size.y / L.h))
	var o := ((size - Vector2(L.w, L.h) * s) / 2.0).floor()
	draw_set_transform(o)
	for y in L.h:
		for x in L.w:
			var r := Rect2(Vector2(x, y) * s, Vector2(s, s))
			var t: String = L.rows[y][x]
			if t == "#":
				draw_rect(r, pal["wall_dark"])
				continue
			draw_rect(r, pal["floor_a"] if (x + y) % 2 == 0 else pal["floor_b"])
			draw_rect(r, Color(pal["grout"], 0.6), false, 1.0)
			if t == "~":
				draw_rect(r.grow(-s * 0.18), Color(pal["water"], 0.35))
			elif t == "E":
				draw_texture_rect(_octo_tex("drain"), r.grow(-s * 0.08), false, Color(1, 1, 1, 0.8))
	var shown := art.slice(0, count)
	var pts: Array = shown.filter(func(a): return not a.get("splat", false))
	var line_col := Color(pal["wall_dark"], 0.55)
	for i in range(1, pts.size()):
		var a: Dictionary = pts[i - 1]
		var b: Dictionary = pts[i]
		if absi(a["x"] - b["x"]) + absi(a["y"] - b["y"]) != 1:
			continue
		var p0 := Vector2(a["x"] * s + s / 2, a["y"] * s + s / 2)
		var p1 := Vector2(b["x"] * s + s / 2, b["y"] * s + s / 2)
		draw_line(p0, p1, line_col, maxf(2.0, s * 0.08))
	for a in shown:
		if a["c"] == "":
			continue
		var c := Vector2(a["x"] * s + s / 2, a["y"] * s + s / 2)
		var sc := 0.65 if a.get("small", false) else 1.0
		var sz := s * 0.8 * sc
		var tex := _octo_tex("ink") if a.get("splat", false) or a["c"] == "K" else _octo_tex("trail_big")
		if tex:
			draw_texture_rect(tex, Rect2((c - Vector2(sz, sz) / 2).round(), Vector2(sz, sz)), false)
		else:
			draw_circle(c, s * 0.25 * sc, Palette.paint(pal, a["c"]))
	# 지금까지 찍힌 마지막 칸에 문어
	if not pts.is_empty():
		var last: Dictionary = pts[pts.size() - 1]
		var c2 := Vector2(last["x"] * s + s / 2, last["y"] * s + s / 2)
		var otex := _octo_tex("octo_front")
		if otex:
			draw_texture_rect(otex, Rect2((c2 - Vector2(s, s) * 0.45).round(), Vector2(s, s) * 0.9), false)
	draw_set_transform(Vector2.ZERO)
