# 게임 화면 상태 줄: 별 목표 + 수, 수분·물자국, 먹물. 칩 세 개로 그린다.
extends Control

const Icons = preload("res://src/ui/icons.gd")
const Palette = preload("res://src/render/palette.gd")

var pal: Dictionary
var font: Font
var font_bold: Font
var moves := 0
var par := 0
var color := ""
var dry := 0
var tubes := 0
var has_tubes := false
var water := -1  # 문어 규칙의 수분. -1 이면 미대 규칙 (신발 칩)
var max_water := 0
var next_trail := 0
var compact := false  # 문어 버전: 수 칩 하나만 (별 대신 목표 수만)
var _bump := 0.0      # 수가 바뀌면 1 → 0 으로 줄며 숫자가 통통 튄다
var _bump_dir := 1.0  # 수가 줄면(처음부터 다시) 아래로 살짝 꺼진다


func _ready() -> void:
	custom_minimum_size = Vector2(0, 40)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _process(delta: float) -> void:
	_bump = maxf(0.0, _bump - delta * 3.2)
	if _bump <= 0.0:
		set_process(false)
	queue_redraw()


func set_data(m: int, p: int, c: String, d: int, t: int, ht: bool) -> void:
	if m != moves:
		_bump = 1.0
		_bump_dir = 1.0 if m > moves else -1.0
		set_process(true)
	moves = m
	par = p
	color = c
	dry = d
	tubes = t
	has_tubes = ht
	queue_redraw()


## 문어 규칙: 수분과 다음 이동이 남길 물자국 턴 (0 = 자국 없음). w < 0 이면 끔
func set_water(w: int, mw: int, nt: int) -> void:
	water = w
	max_water = mw
	next_trail = nt
	queue_redraw()


const PixelFrame = preload("res://src/ui/pixel_frame.gd")


func _chip(r: Rect2) -> void:
	if pal.has("shade"):
		draw_style_box(PixelFrame.box(pal["paper"], pal["shade"], 1, 1, true, 0), r)
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal["paper"]
	sb.border_color = pal["blue"]
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(r.size.y / 2))
	sb.anti_aliasing = true
	var sh := sb.duplicate()
	sh.bg_color = pal.get("shade", Color(pal["red"], 0.85))
	sh.border_color = Color(0, 0, 0, 0)
	draw_style_box(sh, Rect2(r.position + Vector2(2, 3), r.size))
	draw_style_box(sb, r)


func _str(t: String, x: float, cy: float, sz: int, col: Color, f: Font = null) -> float:
	var ff := f if f else font
	draw_string(ff, Vector2(x, cy + (ff.get_ascent(sz) - ff.get_descent(sz)) / 2.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
	return ff.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x


func _draw() -> void:
	if font == null or pal.is_empty():
		return
	var h := size.y - 4
	var cy := h / 2.0
	var ink: Color = pal["ink"]
	var blue: Color = pal["blue"]
	var gap := 8.0
	if compact:
		# 칩 하나: "이동  7" (대기·먹물도 한 수로 센다. 히트맨 GO의 MOVES, 캔디크러시 한국어판 "이동"과 같은 말). 최소 수(par)는 플레이 중에 보여 주지 않는다 (결과 창 별로만)
		var t1 := "이동"
		var t2 := str(moves)
		var wc := font_bold.get_string_size(t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + font_bold.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 44
		_chip(Rect2(0, 0, wc, h))
		var xx := 16.0
		xx += _str(t1, xx, cy - 1, 15, Color(ink, 0.65), font_bold) + 10
		# 숫자 통통: 커졌다가 탄성 있게 돌아온다 (늘면 위로, 줄면 아래로)
		var k := _bump
		var sc := 1.0 + 0.45 * k * k * _bump_dir
		var lift := -6.0 * sin(k * PI) * _bump_dir
		var nw := font_bold.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var pivot := Vector2(xx + nw / 2, cy - 2 + lift)
		draw_set_transform(pivot, 0.0, Vector2(sc, sc))
		_str(t2, -nw / 2, 0, 20, ink.lerp(pal.get("blue", ink), k) if _bump_dir > 0 else ink, font_bold)
		draw_set_transform(Vector2.ZERO)
		return
	# 칩 1: 별 목표 + 수
	var stars := 3 if moves <= par else (2 if moves <= ceili(par * 1.5) else 1)
	var w1 := 150.0
	_chip(Rect2(0, 0, w1, h))
	for i in 3:
		Icons.draw_star(self, Vector2(18 + i * 17, cy), 8.0, pal["yellow"] if i < stars else Color(blue, 0.22))
	var x := 70.0
	x += _str(str(moves), x, cy, 20, ink, font_bold)
	_str(" / %d수" % par, x, cy + 1, 13, Color(ink, 0.7))
	# 칩 2: 신발 (문어 규칙이면 수분)
	var x2 := w1 + gap
	var label := "깨끗함" if color == "" else "%s · %d턴" % [{"Y": "노랑", "R": "빨강", "B": "파랑"}[color], dry]
	if water >= 0:
		label = "%d/%d · %s" % [water, max_water, ("자국 %d턴" % next_trail) if next_trail > 0 else "자국 없음"]
	var w2 := 40.0 + font_bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	_chip(Rect2(x2, 0, w2, h))
	if water >= 0:
		# 물방울 게이지: 수분 비율만큼 아래부터 채움
		var c := Vector2(x2 + 18, cy)
		var frac := clampf(float(water) / float(maxi(1, max_water)), 0.0, 1.0)
		var low := water <= 2
		draw_circle(c, 8, Color(blue, 0.15))
		blue = pal.get("water", blue)
		var top := c.y + 8 - 16 * frac
		var pts := PackedVector2Array()
		for i in 25:
			var ang := TAU * i / 24.0
			var p := c + Vector2(cos(ang), sin(ang)) * 8
			p.y = maxf(p.y, top)
			pts.append(p)
		if frac > 0.0:
			draw_colored_polygon(pts, pal["red"] if low else blue)
		draw_arc(c, 8, 0, TAU, 24, pal["red"] if low else blue, 2.0, true)
	elif color == "":
		draw_arc(Vector2(x2 + 18, cy), 7, 0, TAU, 24, blue, 2.0, true)
	else:
		draw_circle(Vector2(x2 + 18 + 1.5, cy + 1.5), 8, Color(blue, 0.5))
		draw_circle(Vector2(x2 + 18, cy), 8, Palette.paint(pal, color))
	_str(label, x2 + 32, cy, 14, ink, font_bold)
	# 칩 3: 튜브
	if has_tubes:
		var x3 := x2 + w2 + gap
		var w3 := 64.0
		_chip(Rect2(x3, 0, w3, h))
		Icons.draw(self, "ink", Vector2(x3 + 20, cy), 22, ink if tubes > 0 else Color(blue, 0.3))
		_str("×%d" % tubes, x3 + 36, cy, 15, ink, font_bold)
