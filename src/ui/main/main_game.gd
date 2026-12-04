# main.gd 의 일부: 게임 화면: 머리(층 도장·방 이름·버튼), 상태 칩, 판, 팁 카드, 아래 버튼 줄과 행동 처리(이동·대기·먹물 조준), 안내 화살표, 손맛(진동·카드 흔들기).
# 같은 노드의 상속 단계라 변수·함수를 그대로 함께 쓴다 (main_base.gd 에 상태가 모여 있다).


extends "res://src/ui/main/main_rooms.gd"


func _build_game() -> void:
	game_screen = Control.new()
	_full(game_screen)
	add_child(game_screen)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	game_screen.add_child(column)

	# 머리: 층 도장 + 방 이름 + 아이콘
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	column.add_child(head)
	floor_badge = _round("", "", "badge", func(): pass, 24.0)
	floor_badge.font_size = 15
	floor_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(floor_badge)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -4)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(names)
	room_label = _label("", 26, f_black)
	room_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	room_label.resized.connect(_fit_room_label)
	names.add_child(room_label)
	room_sub = _label("", 13, f_bold)
	room_sub.modulate.a = 0.6
	room_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # 글 길이로 화면 열이 넓어지지 않게
	names.add_child(room_sub)
	hint_btn = _round("hint", "", "paper", func(): _show_hint(), 20.0)
	head.add_child(hint_btn)
	head.add_child(_round("help", "", "paper", func(): _show_tip(), 20.0))
	head.add_child(_round("menu", "", "paper", _show_menu, 20.0))

	hud = HudBar.new()
	column.add_child(hud)

	# 판 + 팁 카드
	var stage := Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(0, 260)
	column.add_child(stage)
	board = Board.new()
	board.sfx = sfx
	_full(board)
	board.swiped.connect(_act)
	board.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_press_pos = ev.position)
	board.tapped.connect(_on_board_tap)
	stage.add_child(board)
	guide_ov = GuideArrows.new()
	guide_ov.visible = false
	_full(guide_ov)
	stage.add_child(guide_ov)
	_build_tip(stage)

	swipe_hint = _label("밀어서 이동 · 톡 치면 대기", 12, f_bold)
	swipe_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	swipe_hint.modulate.a = 0.5
	column.add_child(swipe_hint)

	# 아래: 원형 버튼 줄 (+ 선택: 방향 버튼)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 16)
	column.add_child(bar)
	pad_box = GridContainer.new()
	pad_box.columns = 3
	pad_box.add_theme_constant_override("h_separation", 2)
	pad_box.add_theme_constant_override("v_separation", 2)
	for item in [["", -1], ["up", 0], ["", -1], ["left", 3], ["", -1], ["right", 1], ["", -1], ["down", 2], ["", -1]]:
		if item[1] < 0:
			pad_box.add_child(_gap(34, 34))
		else:
			var a: int = item[1]
			pad_box.add_child(_round(item[0], "", "paper", func(): _act(a), 16.0))
	bar.add_child(pad_box)
	# 대기는 판을 톡 치면 된다. 버튼은 작게 남겨 둔다 (마우스·찾는 사람용)
	wait_btn = _round("wait", "대기", "paper", func(): _act(Rules.WAIT), 22.0)
	throw_btn = _round("ink", "먹물", "primary", _on_ink_pressed, 27.0)
	_wire_ink_tooltip()
	var restart_btn := _round("restart", "다시", "paper", _restart, 27.0)
	bar.add_child(wait_btn)
	bar.add_child(throw_btn)
	bar.add_child(restart_btn)


## 방 이름이 길면 잘리지 않게 글자를 한 단계씩 줄인다
func _fit_room_label() -> void:
	for sz in [25, 20, 15]:
		if sz == 15 or f_black.get_string_size(room_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= room_label.size.x:
			if room_label.get_theme_font_size("font_size") != sz:
				room_label.add_theme_font_size_override("font_size", sz)
			return


# ---------- 먹물 = 수분 -1 안내 (ink_tip.gd) ----------
const INK_LONG_PRESS := 0.45  # 모바일: 이만큼 누르고 있으면 툴팁 (놓아도 조준은 안 켬)
const INK_HOVER := 0.35       # 데스크톱: 마우스를 이만큼 올려 두면 툴팁
var _ink_gen := 0             # 누르기·올리기 타이머 세대 (취소용)
var _ink_long := false        # 길게 눌러 툴팁을 봤다: 이번 놓기는 버튼 동작 없음


func _build_ink_tip() -> void:
	ink_tip = InkTip.new()
	_full(ink_tip)
	add_child(ink_tip)


func _style_ink_tip() -> void:
	if ink_tip == null:
		return
	ink_tip.pal = board.pal if board else pal
	ink_tip.font = f_regular
	ink_tip.font_bold = f_black
	ink_tip.restyle()


func _wire_ink_tooltip() -> void:
	throw_btn.button_down.connect(func():
		_ink_gen += 1
		var g := _ink_gen
		get_tree().create_timer(INK_LONG_PRESS).timeout.connect(func():
			if g == _ink_gen and throw_btn.is_pressed():
				_ink_long = true
				_ink_tooltip(true)))
	throw_btn.button_up.connect(func():
		# BaseButton 은 놓을 때 pressed 를 먼저, button_up 을 나중에 보낸다: 길게 누름 표시는 여기서 지운다
		_ink_gen += 1
		if _ink_long:
			_ink_long = false
			_ink_tooltip(false))
	throw_btn.mouse_entered.connect(func():
		_ink_gen += 1
		var g := _ink_gen
		get_tree().create_timer(INK_HOVER).timeout.connect(func():
			# 터치는 누르는 순간 button_down 이 세대를 바꿔서 여기 안 옴
			if g == _ink_gen and not throw_btn.is_pressed() and throw_btn.is_visible_in_tree():
				_ink_tooltip(true)))
	throw_btn.mouse_exited.connect(func():
		_ink_gen += 1
		_ink_tooltip(false))


func _on_ink_pressed() -> void:
	if _ink_long:
		return  # 길게 눌러 툴팁만 본 것 (button_up 에서 정리)
	_ink_tooltip(false)
	_set_aim(not aiming)


func _ink_tooltip(on: bool) -> void:
	if ink_tip == null:
		return
	if on and game_screen.visible and not overlay.visible:
		ink_tip.top_limit = hud.get_global_rect().end.y
		ink_tip.show_tooltip(throw_btn.get_global_rect())
	else:
		ink_tip.hide_tooltip()


## 문어 칸의 화면 좌표: [머리 위, 발밑] (수분은 문어 몸·발밑 물방울로 보인다)
func _octo_points() -> Array:
	var c = session.cur
	if c == null or board == null:
		return [Vector2.ZERO, Vector2.ZERO]
	var xf := board.get_global_transform()
	var cell: Vector2 = board.board_rect().position + Vector2(c.px + 0.5, c.py + 0.5) * board.S
	return [xf * (cell - Vector2(0, board.S * 0.75)), xf * (cell + Vector2(0, board.S * 0.42))]


## 저장마다 처음 먹물을 쐈을 때 한 번
func _maybe_ink_nudge() -> void:
	if ink_tip == null or store.get_setting("ink_tip_seen", false):
		return
	store.set_setting("ink_tip_seen", true)
	_after(380, func():
		if session.cur == null or session.cur.status != "play":
			return
		var pts := _octo_points()
		ink_tip.top_limit = hud.get_global_rect().end.y
		ink_tip.nudge(pts[0], pts[1]))


func _build_tip(stage: Control) -> void:
	tip_card = PanelContainer.new()
	tip_card.anchor_left = 0
	tip_card.anchor_right = 1
	tip_card.anchor_top = 1
	tip_card.anchor_bottom = 1
	tip_card.offset_left = 6
	tip_card.offset_right = -10
	tip_card.offset_top = 0
	tip_card.offset_bottom = -8
	tip_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tip_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	stage.add_child(tip_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_card.add_child(v)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	var tag := _label("TIP", 13, f_black)
	tag.set_meta("tag", true)
	h.add_child(tag)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sp)
	var ok := _label("탭해서 닫기", 12, f_bold)
	ok.modulate.a = 0.5
	h.add_child(ok)
	tip_text = _label("", 15, f_regular)
	tip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tip_text)
	tip_card.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			tip_card.visible = false
			_lock_input())


func _style_tip() -> void:
	if tip_card == null:
		return
	tip_card.add_theme_stylebox_override("panel", _card_box(pal["paper"], pal["blue"], pal["shade"], 14))
	for c in tip_card.get_child(0).get_child(0).get_children():
		if c is Label and c.has_meta("tag"):
			c.add_theme_color_override("font_color", pal["red"])


func _show_tip() -> void:
	tip_card.visible = true
	tip_card.modulate.a = 0.0
	create_tween().tween_property(tip_card, "modulate:a", 1.0, 0.2)


func _update_hud() -> void:
	if session.cur == null or hud == null:
		return
	var s = session.cur
	# 1단계 힌트 표시: 목표에 닿았거나 정해진 수를 넘기면 지운다
	if not board.hint.is_empty():
		var reached: bool = Vector2i(s.px, s.py) == board.hint["target"] and board.hint["key"] in ["move", "water", "exit"]
		if s.moves >= _hint_until or reached or s.status != "play":
			board.hint = {}
	var has_tubes := int(session.def.get("tubes", 0)) > 0
	# 화면 위에는 수만 둔다. 수분은 판 위 문어 몸(board._octo_player), 먹물 개수는 먹물 버튼에
	hud.set_data(s.moves, session.par(), "", 0, 0, false)
	hud.set_water(-1, 0, 0)
	hud.compact = true
	throw_btn.visible = has_tubes
	if not aiming:
		throw_btn.set_text(_ink_label())
	throw_btn.disabled = s.tubes <= 0 or s.status != "play"
	pad_box.visible = show_pad
	# 조작 안내는 첫 방, 첫 수 전까지만
	# 글 안내는 첫 방, 첫 수 전까지만 (나머지는 화살표가 보여 준다)
	swipe_hint.visible = not show_pad and session.index == 0 and not _guide.is_empty() and _acts.is_empty()
	_update_guide()
	throw_btn.queue_redraw()
	if s.tubes <= 0 and aiming:
		_set_aim(false)


## 판을 톡: 대기. 판 밖 빈 곳(판 둘레 여백)을 누르면 아무 일도 없다 (먹물 조준 중이면 조준만 취소)
func _on_board_tap() -> void:
	if not board.board_rect().has_point(_press_pos) and not aiming:
		return
	_act(Rules.WAIT)


func _act(a: int) -> void:
	if not game_screen.visible or overlay.visible or menu.visible or cutscene.visible or area_cut.visible:
		return
	if hint_panel and hint_panel.visible:
		return
	if session.cur == null or session.cur.status != "play":
		return
	# 글(대화창·팁)이 떠 있으면 스페이스·탭은 글만 넘기거나 닫는다. 대기로 새지 않게
	if talk_box.is_open():
		talk_box.advance()
		return
	if _input_locked():
		return
	if a == Rules.WAIT and tip_card.visible:
		tip_card.visible = false
		_lock_input()
		return
	tip_card.visible = false
	# 얼음 진열대 위(frozen)면 다음 행동은 대기뿐 (명세 15-2). 어떤 방향·탭이든 대기로 바꿔 보낸다.
	# 위의 실수 대기 막기(글 상자·입력 잠금·판 밖 탭)는 그대로 먼저 거친다
	if _is_frozen():
		if aiming:
			_set_aim(false)
		if a != Rules.WAIT:
			_frozen_hint()
		a = Rules.WAIT
	if aiming and a < 4:
		a += 5
		_set_aim(false)
	elif aiming and a == 4:
		_set_aim(false)
		return
	var r := session.act(a)
	if r.is_empty():
		board.nudge()
		if a >= 5:
			_toast("그쪽은 막혀 있어요")
		elif a < 4 and session.cur != null:
			var c = session.cur
			var tx: int = c.px + Rules.DX[a]
			var ty: int = c.py + Rules.DY[a]
			if Rules.tank_intact(session.level, c, tx, ty):
				_toast("집게가 옆에 있어야 깨져요")
			elif Rules.tile_at(session.level, tx, ty) == "E" and c.has_boss and c.bhp > 0:
				_toast("집게부터 멈춰야 해요")
		return
	sfx.set_turn(r, session.level.max_water)
	board.play(r)
	_acts.append(a)
	_idle_t = 0.0
	_feel_turn(r)
	var n = r["next"]
	if a >= 5 and not n.last_throw.is_empty():
		_maybe_ink_nudge()
	if n.get("frozen") == true and n.status == "play":
		_toast("꽁꽁! 다음 턴은 꼼짝 못 해요")
	var g_delay := 320 if not n.last_throw.is_empty() else 0
	if n.status == "caught" or n.status == "dried":
		_room_fails += 1
	if n.status == "caught":
		_after(650 + g_delay, _show_caught)
	elif n.status == "dried":
		_after(700, _show_dried)
	elif n.status == "win":
		_after(1050, _show_win)  # 판 위 물기둥·"탈출!"을 볼 틈
	_update_hud()


## 다음 행동 안내. 지금까지 한 행동이 guide의 앞부분과 같을 때만 다음 칸을 보여 준다.
## 다르게 움직이면 멈추고, 처음부터 다시 하면 다시 보인다. 끝까지 따라가면 사라진다.
func _guide_next() -> int:
	var k := _acts.size()
	if _guide.is_empty() or k >= _guide.size() or session.cur == null or session.cur.status != "play":
		return -1
	for i in k:
		if _acts[i] != _guide[i]:
			return -1
	return _guide[k]


func _update_guide() -> void:
	if guide_ov == null:
		return
	var g := _guide_next()
	if g < 0 or overlay.visible:
		guide_ov.clear()
		_guide_k = -1
		_set_ink_pulse(false)
		return
	var s = session.cur
	var r := board.board_rect()
	var pos := r.position + (Vector2(s.px, s.py) + Vector2(0.5, 0.5)) * board.S
	var k := _acts.size()
	guide_ov.show_action(g, pos, board.S, aiming, k != _guide_k)
	_guide_k = k
	# 먹물 차례인데 아직 조준 전이면 먹물 버튼을 깜빡여 누르게 한다
	_set_ink_pulse(g >= 5 and not aiming)


func _set_ink_pulse(on: bool) -> void:
	if throw_btn == null:
		return
	throw_btn.set_meta("pulse", on)
	if not on:
		throw_btn.scale = Vector2.ONE
		throw_btn.modulate = Color.WHITE


func _restart() -> void:
	if game_screen.visible:
		_load(session.index)
		tip_card.visible = false


## 문어가 얼음 진열대에 얼어 있나 (state.frozen, 명세 15-2. 규칙이 아직 없으면 false)
func _is_frozen() -> bool:
	if _dev_frozen:
		return true
	return session.cur != null and session.cur.get("frozen") == true and session.cur.status == "play"


func _frozen_hint() -> void:
	_toast("꽁꽁… 얼어서 한 턴 쉬어요")


func _set_aim(on: bool) -> void:
	if on and _is_frozen():
		_frozen_hint()
		on = false
	aiming = on and session.cur != null and session.cur.tubes > 0 and session.cur.status == "play"
	if board:
		board.aiming = aiming
		board.queue_redraw()
	if throw_btn:
		throw_btn.set_meta("role", "blue" if aiming else "primary")
		_paint_button(throw_btn)
		throw_btn.set_text("방향은?" if aiming else _ink_label())
	_update_guide()
	if ink_tip:
		if aiming:
			var pts := _octo_points()
			ink_tip.top_limit = hud.get_global_rect().end.y
			ink_tip.set_aim(true, pts[0] + Vector2(0, board.S * 0.1))
		else:
			ink_tip.set_aim(false)
	if aiming:
		_toast("쏠 방향으로 밀어요")


func _ink_label() -> String:
	var n: int = session.cur.tubes if session.cur else 0
	return "먹물 %d" % n


## 행동 결과에 맞춘 진동 (안드로이드·모바일 웹). 판 흔들림·파티클은 board.gd 담당
func _feel_turn(r: Dictionary) -> void:
	var n = r["next"]
	var g_ms := 320 if not n.last_throw.is_empty() else 0
	for e in r["events"]:
		match e["type"]:
			"caught":
				_after(150 + g_ms, func(): _vibrate(140))
			"dried":
				_after(150, func(): _vibrate(120))
			"shock", "boss_hit":
				_after(160 + g_ms, func(): _vibrate(70))
			"tank_break":
				_after(100, func(): _vibrate(40))
			"boss_slam":
				_after(180 + g_ms, func(): _vibrate(35))
			"win":
				_after(150, func(): _vibrate(60))


func _vibrate(ms: int) -> void:
	if vibrate_on:
		Input.vibrate_handheld(ms)
