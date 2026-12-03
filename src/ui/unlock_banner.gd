# 탈출 창의 해금 알림: 새로 열린 스킨(바로 입기)과 도전 방. 새로 열린 게 없으면 가장 가까운 다음 해금 한 줄.
# 무엇이 열렸는지는 progress.gd 가 정한다.
extends VBoxContainer

const Progress = preload("res://src/game/progress.gd")
const Skins = preload("res://src/game/skins.gd")
const PixelFrame = preload("res://src/ui/pixel_frame.gd")
const ROW_H := 64.0

var m  # main.gd
var fresh := false  # 새로 열린 게 있나


func setup(main_) -> void:
	m = main_
	add_theme_constant_override("separation", 6)


## 채운 뒤 새 줄들이 차지하는 높이를 돌려준다 (그만큼 탈출 그림을 줄인다)
func fill(news: Dictionary) -> float:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for e in news["skins"]:
		add_child(_skin_row(e))
	for k in news["hard"]:
		add_child(_row([_text("도전 방 '%s' 열림!" % Progress.hard_rooms()[k]["title"], 15, m.pal["yellow"])], 40.0))
	fresh = get_child_count() > 0
	if fresh:
		return news["skins"].size() * (ROW_H + 6) + news["hard"].size() * 46.0
	var line := Progress.nearest(m.store)
	if line != "":
		var l := _text(line, 13, m.pal["ink"])
		l.modulate.a = 0.7
		add_child(l)
	return 0.0


## 별을 다 찍은 뒤: 새 줄이 톡 튄다
func pop() -> void:
	if not fresh:
		return
	m.sfx.play("perfect")
	for row in get_children():
		row.pivot_offset = row.size / 2.0
		var tw: Tween = row.create_tween()
		tw.tween_property(row, "scale", Vector2(1.07, 1.07), 0.1)
		tw.tween_property(row, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		m.confetti.burst(row.global_position + row.size / 2.0 - m.overlay.global_position, 30, 520.0, TAU)


func _text(s: String, sz: int, col: Color) -> Label:
	var l: Label = m._label(s, sz, m.f_black)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _row(parts: Array, h: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size.y = h
	p.add_theme_stylebox_override("panel", PixelFrame.box(Color("#40311a"), m.pal["yellow"], 1, 0, true, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	p.add_child(row)
	for c in parts:
		row.add_child(c)
	return p


func _skin_row(e: Dictionary) -> PanelContainer:
	var id: String = e["id"]
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(56, 48)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.draw.connect(func():
		var t := Skins.tex("octo/octo_front", id)
		var sz := t.get_size() * (2.0 if t.get_height() <= 29 else 1.5)
		var foot := Vector2(pic.size.x / 2.0, pic.size.y / 2.0 + sz.y / 2.0).round()
		pic.draw_texture_rect(t, Rect2(foot - Vector2(sz.x / 2.0, sz.y), sz), false)
		Skins.draw_props(pic, id, "octo/octo_front", sz.y, sz.x, false, 0.0, 1.0, foot, -1.0))
	var name_l := _text("새 스킨!\n%s" % e["name"], 15, m.pal["yellow"])
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var b: Control = m._ink("입기", "", "blue", func(): pass, 15)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m._paint_button(b)
	b.pressed.connect(func():
		m.store.forced_skin = ""
		m.store.set_setting("skin", id)
		m._apply_skin()
		b.set_text("입었어요")
		b.disabled = true)
	return _row([pic, name_l, b], ROW_H)
