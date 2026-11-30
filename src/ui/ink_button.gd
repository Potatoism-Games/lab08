# 리소 판화 느낌의 버튼: 잉크 면 + 다른 잉크로 살짝 어긋난 그림자(판 어긋남).
# 누르면 면이 그림자 위로 내려앉는다. 아이콘은 코드로 그린다 (icons.gd).
extends BaseButton

const Icons = preload("res://src/ui/icons.gd")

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

var font: Font
var shadow := Vector2(3, 4)


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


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
