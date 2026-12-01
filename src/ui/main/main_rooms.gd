# main.gd 의 일부: 방 고르기 화면: 구역별 카드 격자 (평면도 미리보기 · 이름 · 별).
# 같은 노드의 상속 단계라 변수·함수를 그대로 함께 쓴다 (main_base.gd 에 상태가 모여 있다).


extends "res://src/ui/main/main_title.gd"


func _build_rooms() -> void:
	rooms_screen = Control.new()
	_full(rooms_screen)
	add_child(rooms_screen)
	var v := VBoxContainer.new()
	v.name = "RoomsColumn"
	v.add_theme_constant_override("separation", 14)
	rooms_screen.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	head.add_child(_round("left", "", "paper", _show_title, 20.0))
	var t := _label("지하 지도", 28, f_black)
	head.add_child(t)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	rooms_list = VBoxContainer.new()
	rooms_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_list.add_theme_constant_override("separation", 10)
	scroll.add_child(rooms_list)


func _fill_rooms() -> void:
	for c in rooms_list.get_children():
		c.queue_free()
	var by_floor := {}
	var order: Array = []
	for i in levels.size():
		var fl: String = levels[i]["floor"]
		if not by_floor.has(fl):
			by_floor[fl] = []
			order.append(fl)
		by_floor[fl].append(i)
	for fl in order:
		var fh := HBoxContainer.new()
		fh.add_theme_constant_override("separation", 10)
		rooms_list.add_child(fh)
		var badge := _round("", "", "badge", func(): pass, 17.0)
		badge.text = String(fl)
		badge.font_size = 15
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fh.add_child(badge)
		_paint_button(badge)
		var fl_label := _label("%s 구역" % fl, 17, f_black)
		fl_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fh.add_child(fl_label)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		rooms_list.add_child(grid)
		for i in by_floor[fl]:
			var card := _room_card(i)
			grid.add_child(card)
			# 카드 등장: 차례로 톡톡 튀어나온다
			card.modulate.a = 0.0
			card.scale = Vector2(0.8, 0.8)
			var delay: float = 0.05 + i * 0.035
			card.resized.connect(func(): card.pivot_offset = card.size / 2)
			var tw := create_tween().set_parallel()
			tw.tween_property(card, "modulate:a", 1.0, 0.15).set_delay(delay)
			tw.tween_property(card, "scale", Vector2.ONE, 0.32).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if i < 8:
				tw.tween_callback(func(): sfx.play("card")).set_delay(delay)
		rooms_list.add_child(_gap(6))


func _room_card(i: int) -> Control:
	var d: Dictionary = levels[i]
	var st := store.best(d["id"])
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cur_i := _last_room()
	var box := _card_box(pal["paper"], pal["red"] if i == cur_i else pal["blue"], pal["shade"], 14)
	box.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", box)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var thumb := LevelThumb.new()
	thumb.custom_minimum_size = Vector2(0, 84)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb.setup(Rules.parse_level(d), Palette.make(pal["dark"], "octo"))
	v.add_child(thumb)
	var t := _label("%d. %s" % [i + 1, d["title"]], 15, f_black)
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var stars := Control.new()
	stars.custom_minimum_size = Vector2(0, 16)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars.draw.connect(func():
		for k in 3:
			Icons.draw_star(stars, Vector2(10 + k * 24, 8), 9.0, pal["yellow"] if k < st else Color(pal["blue"], 0.2)))
	v.add_child(stars)
	card.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			sfx.play("tap")
			_start(i))
	return card
