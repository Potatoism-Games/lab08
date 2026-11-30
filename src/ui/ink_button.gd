# 리소 판화 느낌의 버튼: 잉크 면 + 다른 잉크로 살짝 어긋난 그림자(판 어긋남).
# 누르면 면이 그림자 위로 내려앉는다. 아이콘은 코드로 그린다 (icons.gd).
extends BaseButton

const Icons = preload("res://src/ui/icons.gd")
const PixelFrame = preload("res://src/ui/pixel_frame.gd")

@export var text := ""
@export var icon_name := ""
@export var is_round := false  # 원형 버튼
@export var fill := Color("#2b55c8")
@export var shade := Color("#f2425f")  # 어긋난 그림자 잉크
@export var fg := Color("#f5efe1")
@export var outline := Color(0, 0, 0, 0)
@export var font_size := 18
@export var icon_size := 26.0
@export var label_below := false  # 원형 버튼 아래에 글자
@export var pixel := true  # 문어 버전: 계단 모서리 픽셀 상자 (원형 버튼도 깎인 네모)
@export var edge := Color("#24403f")  # 픽셀 상자 테두리

var font: Font
var shadow := Vector2(3, 4)


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button_down.connect(func():
		queue_redraw()
		_squash(Vector2(1.08, 0.88), 0.06))
	button_up.connect(func():
		queue_redraw()
		_spring())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


# 눌림·튕김: 누르면 납작하게, 떼면 살짝 커졌다가 제자리로 (Juice it or lose it의 squash & stretch)
var _tw: Tween


func _squash(to: Vector2, dur: float) -> void:
	if _tw:
		_tw.kill()
	pivot_offset = size / 2
	_tw = create_tween()
	_tw.tween_property(self, "scale", to, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _spring() -> void:
	if _tw:
		_tw.kill()
	pivot_offset = size / 2
	_tw = create_tween()
	_tw.tween_property(self, "scale", Vector2(0.94, 1.1), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw.tween_property(self, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func set_text(t: String) -> void:
	text = t
	update_minimum_size()
	queue_redraw()


func _get_minimum_size() -> Vector2:
	if is_round:
		var d := icon_size * 2.0
		return Vector2(d + shadow.x, d + shadow.y + (font_size + 6 if label_below and text != "" else 0))
	var w := 44.0
	if font and text != "":
		w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 36 + (icon_size + 8 if icon_name != "" else 0)
	return Vector2(w, maxf(48.0, font_size + 26))


func _draw() -> void:
	if pixel:
		_draw_pixel()
		return
	var down := is_pressed() or (button_pressed and toggle_mode)
	var off := shadow if down else Vector2.ZERO
	var a := 0.4 if disabled else 1.0
	var hover := is_hovered() and not disabled and not down
	var f := fill.lightened(0.08) if hover else fill
	if is_round:
		var d := icon_size * 2.0
		var c := Vector2(d / 2.0, d / 2.0)
		draw_circle(c + shadow, d / 2.0, _m(shade, a))
		draw_circle(c + off, d / 2.0, _m(f, a))
		if outline.a > 0:
			draw_arc(c + off, d / 2.0 - 1, 0, TAU, 40, _m(outline, a), 2.0, true)
		if icon_name != "":
			Icons.draw(self, icon_name, c + off, icon_size * 1.05, _m(fg, a))
		elif text != "" and font and not label_below:
			var ts2 := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			draw_string(font, c + off + Vector2(-ts2.x / 2.0, (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _m(fg, a))
			return
		if label_below and text != "" and font:
			var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			draw_string(font, Vector2((d - ts.x) / 2.0 + shadow.x / 2, d + shadow.y + font_size + 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(outline if outline.a > 0 else fill, a))
		return
	var r := Rect2(Vector2.ZERO, size - shadow)
	_rounded(Rect2(r.position + shadow, r.size), _m(shade, a))
	_rounded(Rect2(r.position + off, r.size), _m(f, a))
	if outline.a > 0:
		draw_rect(Rect2(r.position + off + Vector2(1, 1), r.size - Vector2(2, 2)), _m(outline, a), false, 2.0)
	var cx := r.size.x / 2.0 + off.x
	var cy := r.size.y / 2.0 + off.y
	if font == null:
		return
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if text != "" else 0.0
	var total := tw + (icon_size + 8 if icon_name != "" and text != "" else (icon_size if icon_name != "" else 0.0))
	var x := cx - total / 2.0
	if icon_name != "":
		Icons.draw(self, icon_name, Vector2(x + icon_size / 2.0, cy), icon_size, _m(fg, a))
		x += icon_size + (8 if text != "" else 0)
	if text != "":
		var base := cy + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
		draw_string(font, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _m(fg, a))


func _rounded(r: Rect2, col: Color) -> void:
	var rad := minf(14.0, r.size.y / 2.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(rad))
	sb.anti_aliasing = true
	draw_style_box(sb, r)


static func _m(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * a)


## 픽셀 버튼: 아래 그림자 한 칸 위에 앞면. 누르면 앞면이 그림자 자리로 내려앉는다
func _draw_pixel() -> void:
	var U := PixelFrame.U
	var down := is_pressed() or (button_pressed and toggle_mode)
	var a := 0.4 if disabled else 1.0
	var hover := is_hovered() and not disabled and not down
	var f := fill.lightened(0.08) if hover else fill
	var ghost := f.a == 0.0
	var off := Vector2(0, U) if down else Vector2.ZERO
	var r: Rect2
	if is_round:
		var d := icon_size * 2.0
		r = Rect2(Vector2.ZERO, Vector2(d, d))
	else:
		r = Rect2(Vector2.ZERO, size - Vector2(0, shadow.y))
	if not ghost:
		var sb: StyleBoxTexture = PixelFrame.box(_m(f, a), _m(edge, a), 3 if is_round else 1, 0 if down else 1, true, 0)
		draw_style_box(sb, Rect2(r.position + off, r.size + Vector2(0, 0 if down else U)))
	var c := r.get_center() + off
	if font == null:
		if icon_name != "":
			Icons.draw(self, icon_name, c, icon_size * (1.0 if is_round else 0.9), _m(fg, a))
		return
	if is_round:
		if icon_name != "":
			Icons.draw(self, icon_name, c, icon_size * 1.0, _m(fg, a))
		elif text != "" and not label_below:
			var ts2 := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			draw_string(font, (c + Vector2(-ts2.x / 2.0, (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _m(fg, a))
		if label_below and text != "":
			var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			draw_string(font, Vector2((r.size.x - ts.x) / 2.0, r.size.y + shadow.y + font_size + 2).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(outline if outline.a > 0 else (fill if fill.a > 0 else fg), a))
		return
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if text != "" else 0.0
	var total := tw + (icon_size + 8 if icon_name != "" and text != "" else (icon_size if icon_name != "" else 0.0))
	var x := c.x - total / 2.0
	if icon_name != "":
		Icons.draw(self, icon_name, Vector2(x + icon_size / 2.0, c.y), icon_size * 0.9, _m(fg, a))
		x += icon_size + (8 if text != "" else 0)
	if text != "":
		var base := c.y + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
		draw_string(font, Vector2(x, base).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _m(fg, a))
