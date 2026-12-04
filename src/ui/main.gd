# 화면 구성과 입력. 규칙은 src/core, 연출은 src/render 에 맡긴다.
# UI 방향 (docs/05-ART-AUDIO.md 4절): 판이 주인공. 글자 버튼 대신 큰 원형 버튼,
# 상태는 칩 세 개, 첫 화면은 키 아트 한 장 위에 로고.
# 문어 버전(실험체 08): 판은 F 픽셀 저녁 스타일(octo), UI는 Palette.make_ui 팔레트
# (타일 베이지 + 청록 벽 + 문어 빨강, 버튼 아래 딱딱한 그림자).


# 기능별로 나눈 스크립트를 아래로 이어 받는다 (class_name 없이 경로 상속, CLAUDE.md 규칙 7):
#   main_base → main_title → main_rooms → main_game → main_result → main_hints → main_story → main_dev → main.gd
# 이 파일은 시작·화면 전환·방 불러오기·배치·테마·키보드만 맡는다.


extends "res://src/ui/main/main_dev.gd"


func _ready() -> void:
	sound_on = store.get_setting("sound", true)
	show_pad = store.get_setting("pad", false)
	vibrate_on = store.get_setting("vibrate", true)
	sfx = Sfx.new()
	sfx.enabled = sound_on
	add_child(sfx)
	_make_fonts()
	pal = Palette.make_ui(_is_dark())
	_build()
	_build_story()
	_apply_theme()
	resized.connect(_layout)
	_layout()
	_show_title()
	_handle_cmdline.call_deferred()


## 판은 항상 문어 픽셀 스타일(octo). UI는 그 위에 맞춘 make_ui 팔레트
## 판 그림은 라이트·다크와 상관없이 늘 어두운(밤) 팔레트로 고정 (2026-12-01 사용자 결정)
func _apply_board_style() -> void:
	board.pal = Palette.make(true, "octo")
	board.font = f_bold
	board.set_style("octo")
	if ov_art:
		ov_art.pal = board.pal
	_apply_skin()


## 고른 스킨을 판에 적용
func _apply_skin() -> void:
	if board:
		board.skin = SkinScreen.current(store)
		board.queue_redraw()
	# 대화창 얼굴, 구역 끝 컷, 탈출 기록 그림의 08도 같은 스킨
	for n in [talk_box, area_cut, ov_art]:
		if n:
			n.skin = SkinScreen.current(store)
			n.queue_redraw()


func _apply_theme() -> void:
	pal = Palette.make_ui(_is_dark())
	var th := Theme.new()
	th.default_font = f_regular
	th.default_font_size = 15
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	th.set_color("font_color", "Label", pal["ink"])
	th.set_stylebox("panel", "PanelContainer", _card_box(pal["paper"], pal["blue"], pal["shade"]))
	var sb_v := StyleBoxFlat.new()
	sb_v.bg_color = Color(pal["blue"], 0.35)
	th.set_stylebox("grabber", "VScrollBar", sb_v)
	th.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	theme = th
	bg.color = pal["bg"] if pal["dark"] else pal["paper"]
	grain.modulate = Color(pal["ink"], 0.05)
	RenderingServer.set_default_clear_color(bg.color)
	_apply_board_style()
	hud.pal = pal
	hud.font = f_regular
	hud.font_bold = f_black
	ov_art.pal = board.pal
	for b in _all_ink_buttons(self):
		_paint_button(b)
	toast.add_theme_stylebox_override("normal", _pill(pal["shade"] if not pal["dark"] else pal["blue"]))
	toast.add_theme_color_override("font_color", pal["on_fill"])
	_style_ink_tip()
	_style_title()
	_style_tip()
	_update_hud()
	_refresh_settings()
	_style_story()
	queue_redraw()


func _build() -> void:
	bg = ColorRect.new()
	bg.z_index = -2  # 판이 그리는 화면 배경(어시장, z -1)이 이 위·UI 아래에 오게
	_full(bg)
	add_child(bg)
	grain = TextureRect.new()
	grain.texture = _ri.grain()
	grain.stretch_mode = TextureRect.STRETCH_TILE
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grain.z_index = -2
	_full(grain)
	add_child(grain)

	_build_title()
	_build_game()
	_build_rooms()
	skin_screen = SkinScreen.new()
	_full(skin_screen)
	add_child(skin_screen)
	skin_screen.setup(self)
	skin_screen.visible = false
	_build_overlay()
	_build_menu()
	wallet = HintWallet.new(store)
	if not store.readonly and wallet.claim_daily():
		_after(1500, func(): _toast("오늘의 공짜 힌트 +1"))
	_build_hint_panel()

	toast = Label.new()
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_override("font", f_bold)
	toast.add_theme_font_size_override("font_size", 15)
	toast.modulate.a = 0.0
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast)


func _layout() -> void:
	var margin := 16.0
	var top := margin
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x > 0 and safe.position.y > 0 and DisplayServer.window_get_size().y > 0:
		top += safe.position.y * size.y / DisplayServer.window_get_size().y
	var w := minf(size.x - margin * 2, COL_MAX)
	var x := floorf((size.x - w) / 2)
	_want_h = size.y - top - margin
	_want_w = w
	column.position = Vector2(x, top)
	column.size = Vector2(w, _want_h)
	var tc: Control = title_screen.get_node("TitleColumn")
	tc.position = Vector2(x, size.y * 0.07)  # 부제가 빠진 만큼 로고를 조금 내려 키 아트 윗부분 빈 곳 가운데에
	tc.size = Vector2(w, 0)
	var tb: Control = title_screen.get_node("TitleBottom")
	tb.size = Vector2(minf(w, 360), 0)
	tb.position = Vector2(floorf((size.x - tb.size.x) / 2), size.y - 196 - margin)
	var rc: Control = rooms_screen.get_node("RoomsColumn")
	rc.position = Vector2(x, top)
	rc.size = Vector2(w, _want_h)
	if skin_screen:
		skin_screen.layout(Vector2(x, top), Vector2(w, _want_h))


var _ov_beat := -1


func _process(delta: float) -> void:
	if overlay and overlay.visible and ov_stars.visible:
		# 별 쾅·고리·마스코트 점프(0.7초) 동안만 매 프레임, 그 밖엔 마스코트 통통(도트 계단)이라 12fps 박자로
		var now := Time.get_ticks_msec() / 1000.0
		var busy := now - _perfect_t < 0.8
		for t in _star_t:
			busy = busy or now - t < 0.55
		var beat := int(now * 12.0)
		if busy or beat != _ov_beat:
			_ov_beat = beat
			ov_stars.queue_redraw()
	if game_screen and game_screen.visible and guide_ov:
		_update_guide()
		_hint_nudge(delta)
		_hint_tick()
		if throw_btn.get_meta("pulse", false):
			_pulse_t += delta
			var p := absf(sin(_pulse_t * 4.0))
			throw_btn.pivot_offset = throw_btn.size / 2
			throw_btn.scale = Vector2.ONE * (1.0 + 0.12 * p)
			throw_btn.modulate = Color(1.0 + 0.35 * p, 1.0 + 0.35 * p, 1.0 + 0.35 * p)
	# 자동 줄바꿈 라벨 때문에 열이 커지면 다시 맞춘다
	var want := Vector2(_want_w, _want_h)
	if column and _want_h > 0 and not column.size.is_equal_approx(want):
		column.size = want
		var rc: Control = rooms_screen.get_node("RoomsColumn")
		rc.size = want


func _show_only(c: Control) -> void:
	var was := c.visible
	for s in [title_screen, game_screen, rooms_screen, skin_screen]:
		s.visible = s == c
	if not was:
		# 화면 전환: 살짝 아래에서 올라오며 나타남
		c.modulate.a = 0.0
		c.position.y = 14
		var tw := create_tween().set_parallel()
		tw.tween_property(c, "modulate:a", 1.0, 0.18)
		tw.tween_property(c, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	overlay.visible = false
	menu.visible = false


func _show_title() -> void:
	_set_aim(false)
	_overlay_gen += 1
	_show_only(title_screen)
	var nxt := _next_room()
	continue_btn.set_text("이어하기 · %d. %s" % [nxt + 1, levels[nxt]["title"]] if nxt > 0 else "시작하기")
	_refresh_settings()


func _show_skins() -> void:
	_overlay_gen += 1
	skin_screen.refresh()
	_show_only(skin_screen)


func _show_rooms(to_hard := false) -> void:
	_overlay_gen += 1
	_fill_rooms()
	_show_only(rooms_screen)
	if to_hard:
		_scroll_to_room(_hard_card)


func _start(i: int) -> void:
	# 새 게임(첫 방, 인트로를 아직 안 봄)이면 이야기 컷부터
	if i == 0 and not _no_story and not store.get_setting("intro_seen", false):
		cutscene.play(Story.INTRO, func():
			store.set_setting("intro_seen", true)
			_start(0))
		return
	if _maybe_chapter_intro(i):
		return
	_show_only(game_screen)
	_load(clampi(i, 0, levels.size() + Progress.hard_rooms().size() - 1))


func _load(i: int) -> void:
	if _maybe_area_cut(i):
		return
	_set_aim(false)
	_idle_t = 0.0
	if i != _fails_room:  # 다른 방으로 가면 실패 횟수를 새로 센다 (다시 하기는 이어서 셈)
		_room_fails = 0
		_fails_room = i
	if board:
		board.hint = {}
	if hint_panel:
		hint_panel.visible = false
	_overlay_gen += 1
	_replay_gen += 1
	overlay.visible = false
	var d := _room_def(i)
	session.load_level(i, d)
	_apply_board_style()
	if not _is_hard(i):  # 도전 방은 이어하기에 남기지 않는다
		store.set_setting("last_id", d["id"])
	floor_badge.set_text("★" if _is_hard(i) else String(d["floor"]))
	room_label.text = d["title"]
	_fit_room_label()
	room_sub.text = "도전 방 %d / %d" % [i - levels.size() + 1, Progress.hard_rooms().size()] if _is_hard(i) \
		else "%s · %d/%d" % [_area_name_of(i), i + 1, levels.size()]
	tip_text.text = d["tip"]
	_guide = Rules.parse_path(String(_guide_override if _guide_override != null else d.get("guide", "")))
	_acts.clear()
	_guide_k = -1
	board.set_level(session.level, session.cur)
	_show_tip()
	_update_hud()
	_room_intro()
	_maybe_talk(d)
	_lock_input()  # 방에 들어온 직후 눌린 탭·스페이스가 대기로 새지 않게


## 방 시작: 판이 살짝 작게 떴다가 탁 자리 잡고, 방 이름이 옆에서 미끄러져 들어온다
func _room_intro() -> void:
	var stage: Control = board.get_parent()
	stage.pivot_offset = stage.size / 2
	stage.scale = Vector2(0.92, 0.92)
	stage.modulate.a = 0.0
	room_label.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(stage, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(stage, "modulate:a", 1.0, 0.2)
	tw.tween_property(room_label, "modulate:a", 1.0, 0.3).set_delay(0.08)
	sfx.play("sting_in")


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.keycode
	if cutscene.visible or area_cut.visible:
		return  # 컷씬이 직접 받는다
	if hint_panel and hint_panel.visible:
		if k == KEY_ESCAPE:
			hint_panel.visible = false
		get_viewport().set_input_as_handled()
		return
	if menu.visible:
		if k == KEY_ESCAPE:
			menu.visible = false
		get_viewport().set_input_as_handled()
		return
	if rooms_screen.visible or skin_screen.visible:
		if k == KEY_ESCAPE:
			_show_title()
		return
	if title_screen.visible:
		if k == KEY_ENTER or k == KEY_SPACE:
			continue_btn.pressed.emit()
		return
	if overlay.visible:
		if k == KEY_ENTER or k == KEY_SPACE:
			ov_main.pressed.emit()
		elif k == KEY_R:
			_restart()
		get_viewport().set_input_as_handled()
		return
	var map := {KEY_UP: 0, KEY_W: 0, KEY_RIGHT: 1, KEY_D: 1, KEY_DOWN: 2, KEY_S: 2, KEY_LEFT: 3, KEY_A: 3, KEY_SPACE: 4, KEY_PERIOD: 4}
	if map.has(k):
		_act(map[k])
	elif k == KEY_R:
		_restart()
	elif k == KEY_T or k == KEY_F:
		_set_aim(not aiming)
	elif k == KEY_ESCAPE:
		if aiming:
			_set_aim(false)
		else:
			_show_menu()
	else:
		return
	get_viewport().set_input_as_handled()
