extends Control

## 먹물에도 수분이 든다는 안내 (2026-12-02: 먹물을 쏘면 한 턴이 지나 수분이 1 준다는 걸 플레이어가 모름. 명세 4-2·8).
##   tooltip  먹물 버튼을 길게 누르거나(모바일) 마우스를 올리면(데스크톱) 버튼 위에 말풍선
##   nudge    저장마다 처음 먹물을 쐈을 때 문어 머리 위에 같은 말풍선 + 발밑 수분 방울 "-1"이 톡 (수분 표시는 문어 몸·발밑 물방울)
##   aim      먹물 조준 중엔 문어 옆에 작은 "수분 -1"
## 화면 맨 위 겹(입력은 받지 않음). 위치는 main이 화면 좌표로 넘긴다.

const LINE := "먹물을 쏘면 한 턴이 지나요.\n수분도 1 줄어요."
const NUDGE_SEC := 2.6

var pal: Dictionary = {}
var font: Font
var font_bold: Font
var top_limit := 0.0     # 말풍선이 이 y 위로 올라가지 않게 (HUD 아래)

var _tip: PanelContainer
var _tip_label: Label
var _aim: Label
var _drop: Label
var _tip_tw: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip = PanelContainer.new()
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.visible = false
	add_child(_tip)
	_tip_label = Label.new()
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.add_child(_tip_label)
	_aim = Label.new()
	_aim.visible = false
	_aim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_aim)
	_drop = Label.new()
	_drop.visible = false
	_drop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_drop)


func restyle() -> void:
	if pal.is_empty():
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#0f1c20")
	sb.border_color = pal.get("water", Color("#7fd3e0"))
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(3, 3)
	_tip.add_theme_stylebox_override("panel", sb)
	for l in [_tip_label]:
		l.add_theme_font_override("font", font_bold)
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", Color("#eaf6ff"))
		l.add_theme_constant_override("line_spacing", 2)
	for l in [_aim, _drop]:
		l.add_theme_font_override("font", font_bold)
		l.add_theme_color_override("font_color", pal.get("water", Color("#7fd3e0")))
		l.add_theme_color_override("font_outline_color", Color("#0b1416"))
		l.add_theme_constant_override("outline_size", 6)
	_aim.add_theme_font_size_override("font_size", 15)
	_drop.add_theme_font_size_override("font_size", 20)


## 말풍선을 point 위(above) 또는 아래에, 화면 안으로 맞춰 놓는다
func _place(point: Vector2, above: bool) -> void:
	_tip_label.text = LINE
	_tip.reset_size()
	var sz := _tip.get_combined_minimum_size()
	_tip.size = sz
	var x := clampf(point.x - sz.x / 2.0, 8.0, size.x - sz.x - 8.0)
	var y := point.y - sz.y - 6.0 if above else point.y + 6.0
	y = clampf(y, top_limit + 4.0, size.y - sz.y - 8.0)
	_tip.position = Vector2(x, y).round()


func _show_tip(hold: float) -> void:
	if _tip_tw:
		_tip_tw.kill()
	_tip.visible = true
	_tip.modulate.a = 0.0
	_tip_tw = create_tween()
	_tip_tw.tween_property(_tip, "modulate:a", 1.0, 0.12)
	if hold > 0.0:
		_tip_tw.tween_interval(hold)
		_tip_tw.tween_property(_tip, "modulate:a", 0.0, 0.3)
		_tip_tw.tween_callback(func(): _tip.visible = false)


## 먹물 버튼 위 말풍선 (button_rect: 화면 좌표)
func show_tooltip(button_rect: Rect2) -> void:
	_place(Vector2(button_rect.get_center().x, button_rect.position.y), true)
	_show_tip(0.0)


func hide_tooltip() -> void:
	if _tip_tw:
		_tip_tw.kill()
	_tip.visible = false


## 처음 먹물: 문어 머리 위 말풍선 + 발밑 "-1" 방울이 톡 튀어 오르며 사라진다
func nudge(head: Vector2, foot: Vector2) -> void:
	_place(head, true)
	_show_tip(NUDGE_SEC)
	pulse_drop(foot)


func pulse_drop(foot: Vector2) -> void:
	_drop.text = "수분 -1"
	_drop.reset_size()
	_drop.visible = true
	_drop.pivot_offset = _drop.size / 2.0
	var p0 := (foot - Vector2(_drop.size.x / 2.0, 0)).round()
	_drop.position = p0
	_drop.scale = Vector2(0.6, 0.6)
	_drop.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_drop, "scale", Vector2(1.25, 1.25), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_drop, "scale", Vector2.ONE, 0.12)
	tw.tween_property(_drop, "scale", Vector2(1.15, 1.15), 0.14)
	tw.tween_property(_drop, "scale", Vector2.ONE, 0.14)
	tw.parallel().tween_property(_drop, "position:y", p0.y - 18.0, 0.9).set_delay(0.2)
	tw.parallel().tween_property(_drop, "modulate:a", 0.0, 0.5).set_delay(0.6)
	tw.tween_callback(func(): _drop.visible = false)


## 조준 중 "수분 -1" (point: 문어 머리 위 가운데, 화면 좌표. 조준 칸들과 안 겹치게 머리 위). on=false 면 숨김
func set_aim(on: bool, point := Vector2.ZERO) -> void:
	_aim.visible = on
	if not on:
		return
	_aim.text = "수분 -1"
	_aim.reset_size()
	var x := clampf(point.x - _aim.size.x / 2.0, 8.0, size.x - _aim.size.x - 8.0)
	var y := clampf(point.y - _aim.size.y, top_limit + 4.0, size.y - _aim.size.y - 8.0)
	_aim.position = Vector2(x, y).round()
