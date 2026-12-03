# main.gd 의 일부: 결과 창(탈출·들킴·마름, 별·마스코트·꽃가루)과 일시정지 메뉴.
# 같은 노드의 상속 단계라 변수·함수를 그대로 함께 쓴다 (main_base.gd 에 상태가 모여 있다).


extends "res://src/ui/main/main_game.gd"


func _dim() -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.1, 0.11, 0.62)
	_full(dim)
	return dim


func _build_overlay() -> void:
	overlay = Control.new()
	_full(overlay)
	overlay.visible = false
	add_child(overlay)
	overlay.add_child(_dim())
	var center := CenterContainer.new()
	_full(center)
	overlay.add_child(center)
	ov_card = PanelContainer.new()
	ov_card.custom_minimum_size = Vector2(330, 0)
	center.add_child(ov_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	ov_card.add_child(v)
	ov_stamp = _label("", 44, f_black)
	ov_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov_stamp.add_theme_constant_override("shadow_offset_x", 4)
	ov_stamp.add_theme_constant_override("shadow_offset_y", 4)
	ov_stamp.add_theme_constant_override("shadow_outline_size", 0)
	v.add_child(ov_stamp)
	ov_title = _label("", 17, f_black)
	ov_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ov_title)
	ov_line = _label("", 14, f_regular)
	ov_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ov_line.modulate.a = 0.75
	v.add_child(ov_line)
	ov_art = ArtView.new()
	ov_art.custom_minimum_size = Vector2(280, 230)
	v.add_child(ov_art)
	ov_stars = Control.new()
	ov_stars.custom_minimum_size = Vector2(0, 54)
	ov_stars.draw.connect(_draw_ov_stars)
	v.add_child(ov_stars)
	ov_unlock = UnlockBanner.new()
	ov_unlock.setup(self)
	v.add_child(ov_unlock)
	ov_main = _ink("", "", "primary", func(): pass, 18)
	ov_main.custom_minimum_size = Vector2(0, 58)
	ov_alt = _ink("", "", "paper", func(): pass, 16)
	ov_alt.custom_minimum_size = Vector2(0, 50)
	v.add_child(ov_main)
	v.add_child(ov_alt)
	ov_menu = _ink("메뉴로 돌아가기", "", "paper", _show_rooms, 16)
	ov_menu.custom_minimum_size = Vector2(0, 50)
	ov_menu.visible = false
	v.add_child(ov_menu)
	confetti = Confetti.new()
	overlay.add_child(confetti)


func _draw_ov_stars() -> void:
	var w := ov_stars.size.x
	var now := Time.get_ticks_msec() / 1000.0
	for k in 3:
		var c := Vector2(w / 2 + (k - 1) * 60, 27)
		Icons.draw_star(ov_stars, c + Vector2(3, 4), 23.0, Color(pal["shade"], 0.35))
		if k >= _stars_shown:
			continue
		var got := k < _stars_got
		if not got:
			Icons.draw_star(ov_stars, c, 23.0, Color(pal["blue"], 0.3))
			continue
		# 마지막(세 번째) 별은 더 크게 찍힌다
		var big := 1.25 if k == 2 else 1.0
		# 쾅: 크게 떠 있다가 0.14초 만에 내려 찍히고, 찍힌 자리에서 고리가 퍼진다
		var u := clampf((now - _star_t[k]) / 0.14, 0.0, 1.0)
		var ring := clampf((now - _star_t[k] - 0.14) / 0.35, 0.0, 1.0)
		if ring > 0.0 and ring < 1.0:
			ov_stars.draw_arc(c, 23.0 + ring * 26.0, 0, TAU, 32, Color(pal["yellow"], 1.0 - ring), 4.0 * (1.0 - ring) + 1.0, true)
		var col: Color = pal["yellow"]
		col.a = minf(1.0, u * 3.0)
		Icons.draw_star(ov_stars, c, 23.0 * big * lerpf(2.6, 1.0, u * u), col)
	# 마스코트: 별 옆에서 통통 튄다. 별 3개면 높이 뛰며 빙글
	if _stars_got > 0 and _stars_shown > 0:
		# 판과 같은 도트 크기(판 도트의 정수 배), 통통·회전도 도트·90도 계단으로
		var dot: float = board._q() if board else 1.5
		var hop := roundf(absf(sin(now * 7.0)) * 3.0) * dot
		var spin := 0.0
		var pt := now - _perfect_t
		if pt >= 0.0 and pt < 0.7:
			hop = roundf(sin(pt / 0.7 * PI) * 20.0 / dot) * dot
			spin = snappedf(pt / 0.7 * TAU, PI / 2.0)
		var mc := (Vector2(w / 2 + 128, 30 - hop) / dot).round() * dot
		var ms := 40.0
		ov_stars.draw_set_transform(mc, spin, Vector2.ONE)
		SkinScreen.Skins.draw_preview(ov_stars, SkinScreen.current(store), Vector2.ZERO, ms, dot)  # 고른 스킨으로
		ov_stars.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 결과 창 등장. win: 위에서 떨어져 통 튀고 도장이 찍힘. fail: 화면이 붉게 번쩍, 카드가 쾅 박히고 좌우로 흔들림
func _open_overlay(kind := "win") -> void:
	overlay.visible = true
	ov_card.modulate.a = 0.0
	ov_stamp.modulate.a = 0.0
	var dim: ColorRect = overlay.get_child(0)
	var dim_col := Color(0.07, 0.1, 0.11, 0.62)
	await get_tree().process_frame
	ov_card.pivot_offset = ov_card.size / 2
	ov_stamp.pivot_offset = ov_stamp.size / 2
	var base_y := ov_card.position.y
	var tw := create_tween().set_parallel()
	if kind == "fail":
		dim.color = Color(pal["red"], 0.55)
		tw.tween_property(dim, "color", dim_col, 0.35)
		ov_card.scale = Vector2(1.25, 1.25)
		ov_card.rotation = 0.06
		tw.tween_property(ov_card, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(ov_card, "rotation", 0.0, 0.16)
		tw.tween_property(ov_card, "modulate:a", 1.0, 0.08)
		var x0 := ov_card.position.x
		var sh := create_tween()
		sh.tween_interval(0.16)
		for k in [14.0, -11.0, 7.0, -4.0, 0.0]:
			sh.tween_property(ov_card, "position:x", x0 + k, 0.045)
	else:
		dim.color = Color(dim_col, 0.0)
		tw.tween_property(dim, "color", dim_col, 0.25)
		ov_card.scale = Vector2(0.9, 0.9)
		ov_card.position.y = base_y - 60
		tw.tween_property(ov_card, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(ov_card, "position:y", base_y, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(ov_card, "modulate:a", 1.0, 0.15)
	sfx.play("sting_in")
	# 도장: 크게 기울어져 있다가 쾅 찍힌다
	ov_stamp.scale = Vector2(2.4, 2.4)
	ov_stamp.rotation = -0.25
	var st := create_tween().set_parallel()
	st.tween_property(ov_stamp, "modulate:a", 1.0, 0.06).set_delay(0.18)
	st.tween_property(ov_stamp, "scale", Vector2.ONE, 0.16).set_delay(0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	st.tween_property(ov_stamp, "rotation", -0.06, 0.16).set_delay(0.18)
	st.chain().tween_callback(func():
		if kind == "win":
			sfx.play("star", 0)
		else:
			sfx.play("bump")
		_nudge_card(5.0))


## 결과 카드를 아래로 툭 (도장·별이 찍힐 때)
func _nudge_card(px: float) -> void:
	var y0 := ov_card.position.y
	var tw := create_tween()
	tw.tween_property(ov_card, "position:y", y0 + px, 0.04)
	tw.tween_property(ov_card, "position:y", y0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _is_market() -> bool:
	return String(session.def.get("theme", "")) == "market"


## 잡은 적의 모습: 어시장이면 레벨 guard 정의의 "look"(merchant·cat·stall), 1부면 "aide"·"guard". 집게·감전은 ""
func _caught_look() -> String:
	var s = session.cur
	if s == null or s.caught_by < 0 or s.caught_by >= s.guards.size():
		return ""
	var kind: String = s.guards[s.caught_by].type
	if not _is_market():
		return kind
	var defs: Array = session.def.get("guards", [])
	var look := ""
	if s.caught_by < defs.size():
		look = String(defs[s.caught_by].get("look", ""))
	if not MARKET_CAUGHT.has(look):
		look = "stall" if kind == "guard" else "merchant"
	return look


## 잡히면: 처음 보는 (방, 적 모습)이면 짧은 픽셀 컷 → 실패 화면. 같은 방에서 또 잡히면 바로 실패 화면 (다시 하기가 늘어지지 않게)
func _show_caught() -> void:
	var s = session.cur
	if s == null or s.status != "caught":
		return
	var look := _caught_look()
	var key := "%s|%s" % [session.def.get("id", ""), look]
	if look != "" and caught_cut and not _caught_cut_seen.has(key) and not _no_caught_cut:
		_caught_cut_seen[key] = true
		caught_cut.reduce_motion = board.reduce_motion if board else false
		var g := _overlay_gen
		caught_cut.play(look, _is_market(), func():
			if g == _overlay_gen:
				_caught_overlay())
		return
	_caught_overlay()


func _caught_overlay() -> void:
	var s = session.cur
	if s == null or s.status != "caught":
		return
	var g = s.guards[s.caught_by] if s.caught_by >= 0 else null
	var kind: String = g.type if g else "aide"
	ov_stamp.text = "들켰다!"
	ov_stamp.add_theme_color_override("font_color", pal["red"])
	ov_stamp.add_theme_color_override("font_shadow_color", pal["shade"])
	if _is_market() and g:
		var mc: Dictionary = MARKET_CAUGHT[_caught_look()]
		ov_title.text = mc["title"]
		var ml: Array = mc["lines"]
		ov_line.text = ml[(s.moves + session.index) % ml.size()]
	else:
		ov_title.text = "감시 카메라에 찍혔다" if kind == "guard" else "연구원에게 들켰다"
		var arr: Array = LINES.get(kind, LINES["aide"])
		ov_line.text = arr[(s.moves + session.index) % arr.size()]
	if s.caught_by == Rules.CAUGHT_BY_BOSS:
		ov_stamp.text = "잡혔다!"
		ov_title.text = "집게에 잡혔다"
		ov_line.text = "빨간 X 칸이 다음에 내리칠 곳."
	elif s.caught_by == Rules.CAUGHT_BY_SHOCK:
		ov_stamp.text = "찌릿!"
		ov_title.text = "감전됐다"
		ov_line.text = "노랗게 깜빡이는 물엔 곧 전기가 흘러요."
	ov_art.visible = false
	ov_stars.visible = false
	_set_ov_buttons("처음부터", "restart", _restart, "방 목록", _show_rooms)
	_open_overlay("fail")


## 문어 규칙: 수분 0
func _show_dried() -> void:
	var s = session.cur
	if s.status != "dried":
		return
	ov_stamp.text = "말라 버렸다"
	ov_stamp.add_theme_color_override("font_color", pal["red"])
	ov_stamp.add_theme_color_override("font_shadow_color", pal["shade"])
	ov_title.text = "바싹 말라 버렸다"
	ov_line.text = "물에서 나오면 다섯 걸음이 한계. 여섯 걸음째엔 물이나 배수구에 닿아야 해요."
	if _is_market():
		ov_title.text = "바닥 물기로는 부족했다"
		ov_line.text = "물은 호스 물줄기나 얼음 위에서 채워요."
	ov_art.visible = false
	ov_stars.visible = false
	_set_ov_buttons("처음부터", "restart", _restart, "방 목록", _show_rooms)
	_open_overlay("fail")


func _show_win() -> void:
	var s = session.cur
	if s.status != "win":
		return
	var st := Session.stars_for(s.moves, session.par())
	var before := Progress.snapshot(store)
	store.set_best(session.def["id"], st)
	ov_art.custom_minimum_size.y = maxf(110.0, 230.0 - ov_unlock.fill(Progress.news(store, before)))
	var prev_best := store.best_moves(session.def["id"])
	var new_best := store.set_best_moves(session.def["id"], s.moves) and prev_best > 0
	ov_stamp.text = "탈출!"
	ov_stamp.add_theme_color_override("font_color", pal["blue"])
	ov_stamp.add_theme_color_override("font_shadow_color", pal["shade"])
	ov_title.text = session.def["title"]
	# 별을 다 못 받았으면 목표 수를 알려 주고 다시 도전하게 한다 (2026-12-02 사용자 승인: 방 고르기 + 목표 표시)
	ov_line.text = "%d걸음 만에 탈출" % s.moves
	if new_best:
		ov_line.text += " · 최고 기록!"
	if st < 3:
		ov_line.text += "\n목표는 %d걸음" % session.par()
	ov_art.visible = true
	ov_art.setup(session.level, s.art, "octo", board.pal, _px)
	ov_stars.visible = true
	_stars_shown = 0
	_stars_got = st
	_perfect_t = -100.0
	confetti.clear_all()
	# 비싼 스킨이면 꽃가루도 그 스킨 색으로 (board.SKIN_FX)
	var cc: Array = board.confetti_colors()
	confetti.colors.assign(cc if not cc.is_empty() else Confetti.DEFAULT_COLORS)
	var full_line := ov_line.text
	ov_line.text = "이동 0"
	ov_stars.queue_redraw()
	# 챕터 마지막 방(1부 보스, 2부 경매장)이면 이야기로 넘어간다
	var here := session.index
	var hard := _is_hard(here)
	var last := not hard and _chapter_end(here)
	var next_i := mini(here + 1, levels.size() - 1)
	var go_text := "이야기 계속" if last else "다음 방"
	var go_cb: Callable = (func(): _play_ending(here)) if last else func(): _load(next_i)
	# 늘 같은 순서 (2026-12-03 사용자 결정): 다음 방 → N수에 도전(별 3개면 이 방 다시) → 메뉴로 돌아가기
	var again_text := "%d수에 도전" % session.par() if st < 3 else "이 방 다시"
	if hard:  # 도전 방은 다음 방이 없다: 지도의 도전 방 칸으로
		go_text = "지도로"
		go_cb = func(): _show_rooms(true)
	_set_ov_buttons(go_text, "next", go_cb, again_text, _restart, not hard)
	ov_unlock.visible = true
	_open_overlay()
	# 리플레이: 발자국을 순서대로 다시 찍고 별을 하나씩
	_replay_gen += 1
	var gen := _replay_gen
	var total: int = s.art.size()
	var step_ms := clampf(1500.0 / total, 45.0, 110.0)
	for k in range(1, total + 1):
		var kk := k
		get_tree().create_timer(step_ms * k / 1000.0).timeout.connect(func():
			if gen != _replay_gen:
				return
			ov_art.set_count(kk)
			var a: Dictionary = s.art[kk - 1]
			if a["c"] != "":
				sfx.play("paint")
			# 이동 수를 한 칸씩 세어 올린다 (숫자가 그냥 뜨지 않고 째깍째깍)
			ov_line.text = "이동 %d" % mini(kk - 1, s.moves)
			if kk > 1:
				sfx.play("tick", mini(kk - 2, 7))
			if kk == total:
				ov_line.text = full_line
				for i in 3:
					var idx := i
					get_tree().create_timer((180 + i * 260) / 1000.0).timeout.connect(func():
						if gen != _replay_gen:
							return
						_stars_shown = idx + 1
						_star_t[idx] = Time.get_ticks_msec() / 1000.0
						if idx < st:
							sfx.play("star", idx)
							_nudge_card(3.0 + idx * 2.0)
							_vibrate(20 + idx * 10)
							var sp := ov_stars.global_position + Vector2(ov_stars.size.x / 2 + (idx - 1) * 60, 27) - overlay.global_position
							confetti.burst(sp, 10 + idx * 6, 380.0 + idx * 60.0, TAU)
						if idx == 2:
							_after_stars(st)))


## 별을 다 찍은 뒤: 별 3개면 큰 꽃가루·"완벽!"·마스코트 점프, 그리고 "다음 방" 버튼이 숨쉰다
func _after_stars(st: int) -> void:
	ov_unlock.pop()
	if st == 3:
		_perfect_t = Time.get_ticks_msec() / 1000.0 + 0.15
		var sz := overlay.size
		confetti.burst(Vector2(sz.x * 0.08, sz.y * 0.95), 75, 1050.0, 0.8, -PI / 2 + 0.45)
		confetti.burst(Vector2(sz.x * 0.92, sz.y * 0.95), 75, 1050.0, 0.8, -PI / 2 - 0.45)
		sfx.play("perfect")
		_vibrate(70)
		_nudge_card(10.0)
		ov_stamp.text = "완벽!"
		ov_stamp.add_theme_color_override("font_color", pal["yellow"])
		ov_stamp.scale = Vector2(1.8, 1.8)
		var tw := create_tween()
		tw.tween_property(ov_stamp, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _pulse_tw:
		_pulse_tw.kill()
	ov_main.pivot_offset = ov_main.size / 2
	_pulse_tw = create_tween().set_loops()
	_pulse_tw.tween_property(ov_main, "scale", Vector2(1.05, 1.05), 0.45).set_trans(Tween.TRANS_SINE)
	_pulse_tw.tween_property(ov_main, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)


func _set_ov_buttons(main_text: String, main_icon: String, main_cb: Callable, alt_text: String, alt_cb: Callable, with_menu := false) -> void:
	ov_menu.visible = with_menu
	ov_unlock.visible = false  # 탈출 화면만 켠다
	if _pulse_tw:
		_pulse_tw.kill()
		_pulse_tw = null
	ov_main.scale = Vector2.ONE
	for b in [ov_main, ov_alt]:
		for c in b.pressed.get_connections():
			b.pressed.disconnect(c["callable"])
	ov_main.icon_name = main_icon
	ov_main.set_text(main_text)
	ov_alt.set_text(alt_text)
	ov_main.pressed.connect(main_cb)
	ov_alt.pressed.connect(alt_cb)
	_paint_button(ov_main)
	_paint_button(ov_alt)


func _build_menu() -> void:
	menu = Control.new()
	_full(menu)
	menu.visible = false
	add_child(menu)
	var dim := _dim()
	dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			menu.visible = false)
	menu.add_child(dim)
	menu.visibility_changed.connect(func():
		if not menu.visible:
			_lock_input())
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(300, 0)
	center.add_child(card)
	menu_box = VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 10)
	card.add_child(menu_box)


func _fill_menu() -> void:
	for c in menu_box.get_children():
		c.queue_free()
	var t := _label("잠깐 멈춤", 24, f_black)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_box.add_child(t)
	var items: Array = [
		_ink("계속하기", "play", "primary", func(): menu.visible = false, 17, 18),
		_ink("방 고르기", "grid", "paper", func():
			menu.visible = false
			_show_rooms(), 16, 18),
		_ink("첫 화면", "", "paper", func():
			menu.visible = false
			_show_title(), 16),
		_ink("처음 이야기 다시 보기", "", "paper", func():
			menu.visible = false
			cutscene.play(Story.INTRO), 16),
	]
	if store.get_setting("market_intro_seen", false):
		items.append(_ink("2부 이야기 다시 보기", "", "paper", func():
			menu.visible = false
			cutscene.play(Story.MARKET_INTRO), 16))
	for b in items:
		b.custom_minimum_size = Vector2(0, 52)
		menu_box.add_child(b)
	menu_box.add_child(_gap(4))
	var settings: Array = _setting_items()
	settings.append(["방향 버튼 " + ("보임" if show_pad else "숨김"), _toggle_pad])
	settings.append(["진동 " + ("켬" if vibrate_on else "끔"), _toggle_vibrate])
	for item in settings:
		var b2 := _ink(item[0], "", "ghost", item[1], 15)
		b2.custom_minimum_size = Vector2(0, 38)
		menu_box.add_child(b2)
	for b in _all_ink_buttons(menu_box):
		_paint_button(b)


func _show_menu() -> void:
	_fill_menu()
	menu.visible = true
