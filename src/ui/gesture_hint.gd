extends Control

## 판 위에 겹쳐 그리는 조작 안내. 글 대신 손가락 그림으로 보여 준다.
## mode "swipe": 손가락이 판을 쓱 미는 동작을 반복 (오른쪽 → 아래 번갈아)
## mode "tap":   손가락이 톡 치고 물결이 퍼지는 동작 + "톡 = 기다리기" 짧은 표시
## 입력은 받지 않는다 (mouse_filter IGNORE). 상태도 읽지 않는다: main이 켜고 끈다.

const SWIPE_LEN := 64.0   # 중심에서 양쪽으로 미는 거리
const SWIPE_T := 1.7      # 한 번 미는 데 걸리는 주기 (초)
const TAP_T := 1.3
const HAND_FILL := Color("#fbf8f1")
const HAND_LINE := Color("#22201c")

var mode := ""
var pal: Dictionary = {}
var font: Font
var label_text := "톡 = 기다리기"
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func show_hint(m: String) -> void:
	if m == mode and visible:
		return
	mode = m
	_t = 0.0
	visible = m != ""
	set_process(visible)
	queue_redraw()


func hide_hint() -> void:
	if not visible:
		return
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _draw() -> void:
	if pal.is_empty() or mode == "":
		return
	var c := size * Vector2(0.5, 0.5)
	if mode == "swipe":
		_draw_swipe(c)
	elif mode == "tap":
		_draw_tap(c)


# ---------- 스와이프 ----------

func _draw_swipe(c: Vector2) -> void:
	var cycle := int(floor(_t / SWIPE_T))
	var u := fmod(_t, SWIPE_T) / SWIPE_T
	var dir := Vector2.RIGHT if cycle % 2 == 0 else Vector2.DOWN
	var a := Vector2(c - dir * SWIPE_LEN)
	var b := Vector2(c + dir * SWIPE_LEN)
	# 0~.15 나타남 · .15~.25 누름 · .25~.7 밀기 · .7~.85 뗌 · 나머지 쉼
	var alpha := _ease(u / 0.15) * (1.0 - _ease((u - 0.72) / 0.14))
	var press := _ease((u - 0.15) / 0.1) * (1.0 - _ease((u - 0.7) / 0.08))
	var move := _ease((u - 0.25) / 0.45)
	var tip := a.lerp(b, move)
	if alpha <= 0.0:
		return
	var blue: Color = pal.get("blue", Color.CORNFLOWER_BLUE)
	# 지나간 자리: 굵은 줄 + 끝 화살표
	if move > 0.02:
		var tc := blue
		tc.a = 0.55 * alpha
		draw_line(a, tip, tc, 10.0, true)
		draw_circle(a, 5.0, tc)
		var head := tip + dir * 18.0
		var side := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([head, tip - dir * 2 + side * 13, tip - dir * 2 - side * 13]), tc)
	_draw_touch(tip, press, alpha)
	_draw_hand(tip, press, alpha)


# ---------- 톡 ----------

func _draw_tap(c: Vector2) -> void:
	var u := fmod(_t, TAP_T) / TAP_T
	var tip := c + Vector2(0, -10)
	# 0~.25 내려옴 · .25~.4 눌림 · .4~.6 올라감 · 물결은 .28~.9
	var press := _ease((u - 0.12) / 0.13) * (1.0 - _ease((u - 0.4) / 0.15))
	var blue: Color = pal.get("blue", Color.CORNFLOWER_BLUE)
	var w := (u - 0.28) / 0.62
	if w > 0.0 and w < 1.0:
		for k in 2:
			var ww := w - k * 0.25
			if ww <= 0.0:
				continue
			var rc := blue
			rc.a = 0.7 * (1.0 - ww)
			draw_arc(tip, 12.0 + ww * 46.0, 0, TAU, 40, rc, 4.0 - ww * 2.0, true)
	_draw_touch(tip, press, 1.0)
	_draw_hand(tip + Vector2(0, -14) * (1.0 - press), press, 1.0)
	_draw_label(c + Vector2(0, 112))


func _draw_label(at: Vector2) -> void:
	if font == null:
		return
	var fs := 20
	var sz := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var box := Rect2(at - Vector2(sz.x / 2 + 16, sz.y / 2 + 7), sz + Vector2(32, 14))
	var sb := StyleBoxFlat.new()
	sb.bg_color = pal.get("paper", Color.WHITE)
	sb.border_color = pal.get("blue", Color.BLUE)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(int(box.size.y / 2))
	draw_style_box(sb, box)
	var asc := font.get_ascent(fs)
	draw_string(font, Vector2(box.position.x + 16, at.y - sz.y / 2 + asc), label_text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, pal.get("ink", Color.BLACK))


# ---------- 손 그리기 ----------

## 손끝이 닿는 자리에 생기는 작은 점 (누를수록 진해짐)
func _draw_touch(tip: Vector2, press: float, alpha: float) -> void:
	if press <= 0.01:
		return
	var col: Color = pal.get("blue", Color.BLUE)
	col.a = 0.35 * press * alpha
	draw_circle(tip, 9.0 + 6.0 * press, col)


static func _rrect(r: Rect2, rad: float) -> PackedVector2Array:
	rad = minf(rad, minf(r.size.x, r.size.y) / 2)
	var pts := PackedVector2Array()
	var cs := [
		[r.position + Vector2(r.size.x - rad, rad), -PI / 2],
		[r.position + Vector2(r.size.x - rad, r.size.y - rad), 0.0],
		[r.position + Vector2(rad, r.size.y - rad), PI / 2],
		[r.position + Vector2(rad, rad), PI],
	]
	for cc in cs:
		for i in 7:
			var ang: float = cc[1] + PI / 2 * i / 6.0
			pts.append(cc[0] + Vector2(cos(ang), sin(ang)) * rad)
	return pts


func _shape(pts: PackedVector2Array, fill: Color, line: Color) -> void:
	draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, line, 3.0, true)


## 손끝(tip)이 화면을 가리키는 손. 검지를 펴고 나머지는 쥔 모양.
func _draw_hand(tip: Vector2, press: float, alpha: float) -> void:
	# 손은 테마와 상관없이 밝은 살색 + 진한 선 (다크 모드에서도 손으로 읽히게)
	var fill := HAND_FILL
	var line := HAND_LINE
	fill.a *= alpha
	line.a *= alpha
	var sc := 1.0 - 0.08 * press
	draw_set_transform(tip, -0.22, Vector2(sc, sc))
	# 손바닥 → 엄지 → 쥔 손가락 마디 → 검지 순서로 겹쳐 그린다
	_shape(_rrect(Rect2(-13, 40, 48, 44), 15), fill, line)
	_shape(_rrect(Rect2(-24, 50, 16, 28), 8), fill, line)
	_shape(_rrect(Rect2(8, 32, 14, 24), 7), fill, line)
	_shape(_rrect(Rect2(20, 36, 13, 22), 6.5), fill, line)
	_shape(_rrect(Rect2(31, 41, 12, 20), 6), fill, line)
	_shape(_rrect(Rect2(-9, 0, 19, 56), 9.5), fill, line)
	var nail := line
	nail.a *= 0.18
	draw_colored_polygon(_rrect(Rect2(-5, 3, 11, 10), 4.5), nail)
	# 소매
	_shape(_rrect(Rect2(-16, 80, 54, 18), 5), pal.get("blue", Color.BLUE) * Color(1, 1, 1, alpha), line)
	draw_set_transform(Vector2.ZERO)
