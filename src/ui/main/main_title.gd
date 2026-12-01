# main.gd 의 일부: 첫 화면: 키 아트 + 로고, 시작·방 고르기·스킨 버튼, 설정 토글(소리·테마·진동·방향 버튼), 제목 7번 톡 개발자 모드.
# 같은 노드의 상속 단계라 변수·함수를 그대로 함께 쓴다 (main_base.gd 에 상태가 모여 있다).


extends "res://src/ui/main/main_base.gd"


func _build_title() -> void:
	title_screen = Control.new()
	_full(title_screen)
	add_child(title_screen)
	var art := TextureRect.new()
	art.texture = load(KEYART)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_full(art)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_screen.add_child(art)
	# 아래쪽을 바탕색으로 덮어 버튼이 읽히게 (색은 _style_title 에서 테마마다)
	var fade := TextureRect.new()
	title_fade = Gradient.new()
	var gt := GradientTexture2D.new()
	gt.gradient = title_fade
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	fade.texture = gt
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.anchor_left = 0
	fade.anchor_right = 1
	fade.anchor_top = 0.55
	fade.anchor_bottom = 1
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_screen.add_child(fade)

	var v := VBoxContainer.new()
	v.name = "TitleColumn"
	v.add_theme_constant_override("separation", 2)
	title_screen.add_child(v)
	title_logo = _label("실험체 08", 70, f_black)
	title_logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_logo.add_theme_constant_override("shadow_offset_y", 5)
	title_logo.add_theme_constant_override("shadow_offset_x", 5)
	title_logo.add_theme_constant_override("shadow_outline_size", 0)
	v.add_child(title_logo)
	# 제목을 7번 연달아 톡 = 개발자 모드 켜기/끄기 (스킨 전부 열림)
	title_logo.mouse_filter = Control.MOUSE_FILTER_STOP
	title_logo.gui_input.connect(_on_title_tap)

	var bottom := VBoxContainer.new()
	bottom.name = "TitleBottom"
	bottom.add_theme_constant_override("separation", 12)
	title_screen.add_child(bottom)
	continue_btn = _ink("시작하기", "play", "primary", _show_rooms, 20, 20)  # 시작하기 = 지하 지도 (다음 방이 빛나고 거기로 스크롤)
	continue_btn.custom_minimum_size = Vector2(0, 62)
	bottom.add_child(continue_btn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bottom.add_child(row)
	var rooms_btn := _ink("방 고르기", "grid", "paper", _show_rooms, 17, 18)
	rooms_btn.custom_minimum_size = Vector2(0, 54)
	rooms_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rooms_btn)
	var skins_btn := _ink("스킨", "", "paper", _show_skins, 17, 18)
	skins_btn.custom_minimum_size = Vector2(110, 54)
	row.add_child(skins_btn)
	title_settings = HBoxContainer.new()
	title_settings.alignment = BoxContainer.ALIGNMENT_CENTER
	title_settings.add_theme_constant_override("separation", 8)
	bottom.add_child(title_settings)


func _style_title() -> void:
	if title_fade == null:
		return
	# 키 아트가 저녁 실험실이라 라이트 테마에서도 어두운 바닥색으로 덮는다
	var b: Color = Palette.OCTO_UI_DARK["bg"]
	title_fade.set_color(0, Color(b, 0.0))
	title_fade.set_color(1, Color(b, 0.97))
	title_logo.add_theme_color_override("font_color", pal["on_fill"])
	title_logo.add_theme_color_override("font_shadow_color", pal["red"])


func _refresh_settings() -> void:
	if title_settings == null:
		return
	for c in title_settings.get_children():
		c.queue_free()
	for item in _setting_items():
		var b := _ink(item[0], "", "paper", item[1], 13)
		b.custom_minimum_size = Vector2(0, 42)
		title_settings.add_child(b)
		_paint_button(b)
	if menu_box and menu.visible:
		_fill_menu()


func _setting_items() -> Array:
	return [
		["소리 " + ("켬" if sound_on else "끔"), _toggle_sound],
	]


func _on_title_tap(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	var now := Time.get_ticks_msec()
	_title_taps = _title_taps + 1 if now - _title_tap_t < 600 else 1
	_title_tap_t = now
	if _title_taps >= 7:
		_title_taps = 0
		var on := not bool(store.get_setting("dev_all", DEV_ALL_DEFAULT))
		store.set_setting("dev_all", on)
		_toast("개발자 모드 켬: 스킨 전부 열림" if on else "개발자 모드 끔")


func _toggle_sound() -> void:
	sound_on = not sound_on
	sfx.enabled = sound_on
	store.set_setting("sound", sound_on)
	if sound_on:
		sfx.play("star", 0)
	_refresh_settings()


func _toggle_vibrate() -> void:
	vibrate_on = not vibrate_on
	store.set_setting("vibrate", vibrate_on)
	_vibrate(40)
	_fill_menu()


func _toggle_pad() -> void:
	show_pad = not show_pad
	store.set_setting("pad", show_pad)
	_update_hud()
	_fill_menu()
