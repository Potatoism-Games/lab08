# main.gd 의 일부: 개발용 실행 인수 (--level --play --shot --frames --skin --skins --rooms --menu --hint --talk --story …).
# 같은 노드의 상속 단계라 변수·함수를 그대로 함께 쓴다 (main_base.gd 에 상태가 모여 있다).


extends "res://src/ui/main/main_story.gd"


# --fail=caught|dried --areacut=B1[:초] (구역 끝 컷을 그 시각에서 멈춤) --market[=N] (가짜 어시장 N방, M1~M5) --frozen (얼음 입력 확인) --story=market:2|market_end|ch3
# godot --path . -- --best=3:9,4:6 --level=4 --theme=dark --play=solution --guide=→→· --aim --story=intro:2 --talk=줄1|연구원: 줄2 --rooms --skins --skin=id --menu --tip --pad --shot=out.png
func _handle_cmdline() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.is_empty():
		return
	if args.has("shot") or args.has("touchtest"):
		store.readonly = true
	if args.has("cleared"):
		# 개발용: --cleared=방수[:별] 빈 저장에서 앞에서부터 그만큼 깬 것처럼 (실제 저장은 건드리지 않음)
		store.readonly = true
		store.cfg = ConfigFile.new()
		var cv: PackedStringArray = args["cleared"].split(":")
		for k in int(cv[0]):
			store.set_best(levels[k]["id"], int(cv[1]) if cv.size() > 1 else 3)
			store.set_setting("last_id", levels[k]["id"])
		store.totals = {}
	_no_story = true
	if args.has("talk"):
		_talk_override = Array(args["talk"].split("|"))
	if args.has("pad"):
		show_pad = true
	_apply_theme()
	if args.has("guide"):
		_guide_override = args["guide"]
	if args.has("market"):
		# 개발용: --market=N 어시장 챕터를 N방(기본 40)짜리 가짜로 바꿔 지도·스크롤을 본다 (저장 안 됨).
		# 구역 M1~M5에 고루 나누고, M4·M5는 "area" 키로 이름을 달아 레벨 데이터에서 이름을 읽는지 확인한다
		var count := int(args["market"]) if int(args["market"]) > 1 else 40
		var lab: Array = levels.filter(func(d): return String(d.get("theme", "")) != "market")
		var src: Array = levels.duplicate()
		levels = lab
		var areas := {"M4": "냉동 창고", "M5": "위판장"}
		for k in count:
			var md: Dictionary = src[k % src.size()].duplicate(true)
			var fl := "M%d" % (1 + k * 5 / count)
			md["id"] = "dev_market_%d" % k
			md["floor"] = fl
			md["theme"] = "market"
			md["title"] = "어시장 %d" % (k + 1)
			if areas.has(fl):
				md["area"] = areas[fl]
			levels.append(md)
	if args.has("frozen"):
		_dev_frozen = true
	if args.has("best"):
		# 개발용: --best=방번호:수,방번호:수 … 그 방을 그 수로 깬 것처럼 (스크린샷 땐 저장 안 됨)
		for item in String(args["best"]).split(","):
			var bv := item.split(":")
			var bd: Dictionary = levels[int(bv[0]) - 1]
			var bmv := int(bv[1])
			store.set_best(bd["id"], Session.stars_for(bmv, int(bd.get("par", 0))))
			store.set_best_moves(bd["id"], bmv)
			store.set_setting("last_id", bd["id"])
	if args.has("skin"):
		store.forced_skin = args["skin"]  # 개발용: 잠겨 있어도 이 스킨으로 시작 (저장 안 됨). 방을 열기 전에
		_apply_skin()
	if args.has("level"):
		_start(int(args["level"]) - 1)
		if not args.has("tip"):
			tip_card.visible = false
	if args.has("play") and game_screen.visible:
		_input_lock_until = 0  # 개발용 자동 재생은 입력 잠금을 건너뛴다
		var path: Array = Rules.parse_path(session.def["solution"]) if args["play"] == "solution" else Rules.parse_path(args["play"])
		for a in path:
			_act(a)
			await get_tree().create_timer(0.05).timeout
	if args.has("fail") and game_screen.visible:
		# 개발용: --fail=caught (잡은 적 = 첫 번째 적) | dried
		var fs = session.cur
		if args["fail"] == "dried":
			fs.status = "dried"
			_show_dried()
		else:
			fs.status = "caught"
			fs.caught_by = 0
			_show_caught()
	if args.has("inktest") and game_screen.visible:
		store.readonly = true
		_ink_test()
	if args.has("inktip") and game_screen.visible:
		# 개발용: --inktip (먹물 버튼 툴팁) | --inktip=nudge (처음 먹물 안내, 머리 위 말풍선 + 수분 -1)
		await get_tree().create_timer(0.5).timeout  # 배치가 끝난 뒤
		if args["inktip"] == "nudge":
			var pts := _octo_points()
			ink_tip.top_limit = hud.get_global_rect().end.y
			ink_tip.nudge(pts[0], pts[1])
		else:
			_ink_tooltip(true)
	if args.has("aim") and game_screen.visible:
		await get_tree().create_timer(0.4).timeout  # 배치가 끝난 뒤 ("수분 -1" 자리)
		_set_aim(true)
	if args.has("hint") and game_screen.visible:
		# 개발용: --hint=panel 은 힌트 창, --hint=1|2 는 그 힌트를 바로 적용 (토큰을 먼저 채워 줌)
		if args["hint"] == "panel":
			_show_hint()
		else:
			wallet.grant(2, "dev")
			_use_hint(int(args["hint"]), Hints.plan(session.level, session.cur)["path"])
	if args.has("story"):
		# --story=intro | intro:3 | ending | next  (컷 하나를 자막까지 다 보인 상태로)
		var kv: PackedStringArray = args["story"].split(":")
		# market | market:2 (2부 인트로) | market_end | ch3 (3부 예고 카드)
		var cuts: Array = Story.INTRO
		if kv[0] == "ending" or kv[0] == "next":
			cuts = Story.ENDING.duplicate()
			cuts.append(Story.NEXT_CHAPTER)
		elif kv[0] == "market":
			cuts = Story.MARKET_INTRO
		elif kv[0] == "market_end" or kv[0] == "ch3":
			cuts = Story.MARKET_ENDING.duplicate()
			cuts.append(Story.CHAPTER_3)
		var idx := int(kv[1]) - 1 if kv.size() > 1 else 0
		if kv[0] == "next" or kv[0] == "ch3":
			idx = cuts.size() - 1
		cutscene.show_cut(cuts, idx)
	if args.has("areacut"):
		# 개발용: 레벨 구역이 아직 안 나뉘었어도 볼 수 있게 데이터만으로 띄운다
		var av: PackedStringArray = String(args["areacut"]).split(":")
		var ac: Dictionary = Story.AREA_CUTS[av[0]].duplicate()
		var to := av[0][0] + str(int(av[0].substr(1)) + 1)
		ac.merge({"from": av[0], "to": to, "from_name": AREA_FALLBACK.get(av[0], av[0]), "to_name": AREA_FALLBACK.get(to, to)})
		area_cut.show_at(ac, float(av[1]) if av.size() > 1 else 3.2)
	if args.has("rooms"):
		_show_rooms(args["rooms"] == "hard")
		if args.has("touchtest"):
			_touch_test()
	if args.has("skins"):
		_show_skins()
		if args.has("touchtest"):
			_touch_test_skins()
	if args.has("menu"):
		_show_menu()
	if args.has("shot"):
		await get_tree().create_timer(float(args.get("wait", "1.0"))).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(args["shot"])
		print("screenshot: ", args["shot"])
		# 개발용: --frames=N --every=ms 로 N 장 더 (애니메이션 프레임 띠 만들기). 파일 이름 뒤에 _1, _2 …
		for fi in int(args.get("frames", "0")):
			await get_tree().create_timer(float(args.get("every", "83")) / 1000.0).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(String(args["shot"]).get_basename() + "_%d.png" % (fi + 1))
		get_tree().quit()


# ---------- 개발용 --touchtest: 지도 목록에 진짜 터치 이벤트를 넣어 끌기·튕기기·탭을 확인 (touch_scroll.gd) ----------
# godot --path . --resolution 390x844 -- --rooms --touchtest   → TOUCHTEST 줄을 출력하고 끝낸다

var _tt_index := 0  # 손가락 번호. 아이폰 사파리는 손을 댈 때마다 번호가 바뀐다


func _tt_touch(pressed: bool, p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = _tt_index
	e.pressed = pressed
	e.position = p
	Input.parse_input_event(e)


func _tt_drag(p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = _tt_index
	e.position = p
	e.relative = rel
	Input.parse_input_event(e)


func _tt_wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _tt_report(name: String, ok: bool, info: String) -> void:
	print("TOUCHTEST %s %s  %s" % ["PASS" if ok else "FAIL", name, info])


func _touch_test() -> void:
	await _tt_wait(1.2)
	var sc := rooms_list.get_parent() as ScrollContainer
	sc.scroll_vertical = 0
	await _tt_wait(0.1)
	# 1) 천천히 끌기: 200px 위로, 멈췄다 놓기 → 200 만큼 스크롤, 관성 없음, 방 안 열림
	var s0 := sc.scroll_vertical
	var p := Vector2(200, 600)
	_tt_touch(true, p)
	for k in 20:
		await _tt_wait(0.03)
		p.y -= 10
		_tt_drag(p, Vector2(0, -10))
	await _tt_wait(0.2)
	_tt_touch(false, p)
	await _tt_wait(0.3)
	_tt_report("slow_drag", sc.scroll_vertical - s0 == 200 and not rooms_touch.is_flinging() and rooms_screen.visible,
		"scroll %d -> %d, room_open=%s" % [s0, sc.scroll_vertical, not rooms_screen.visible])
	# 2) 빠르게 튕기기: 80ms 에 160px → 놓은 뒤에도 계속 내려감
	s0 = sc.scroll_vertical
	p = Vector2(200, 600)
	_tt_touch(true, p)
	for k in 4:
		await get_tree().process_frame
		p.y -= 40
		_tt_drag(p, Vector2(0, -40))
	_tt_touch(false, p)
	var s_rel := sc.scroll_vertical
	await _tt_wait(0.15)
	var s_after := sc.scroll_vertical
	_tt_report("flick", s_after > s_rel + 20 and rooms_touch.is_flinging() and rooms_screen.visible,
		"at release +%d, 150ms later +%d, flinging=%s" % [s_rel - s0, s_after - s0, rooms_touch.is_flinging()])
	# 3) 미끄러지는 중 탭 → 멈추기만, 방 안 열림
	var tp := Vector2(120, 420)
	_tt_touch(true, tp)
	await get_tree().process_frame
	_tt_touch(false, tp)
	var s_stop := sc.scroll_vertical
	await _tt_wait(0.3)
	_tt_report("tap_during_fling", not rooms_touch.is_flinging() and absi(sc.scroll_vertical - s_stop) <= 1 and rooms_screen.visible,
		"flinging=%s moved_after=%d room_open=%s" % [rooms_touch.is_flinging(), sc.scroll_vertical - s_stop, not rooms_screen.visible])
	# 4) 끌다가 손가락 아래 카드 위에서 놓기 → 방 안 열림 (카드가 손가락을 따라 움직여도)
	p = Vector2(120, 500)
	_tt_touch(true, p)
	for k in 3:
		await _tt_wait(0.03)
		p.y -= 8
		_tt_drag(p, Vector2(0, -8))
	await _tt_wait(0.2)
	_tt_touch(false, p)
	await _tt_wait(0.2)
	_tt_report("short_drag_no_open", rooms_screen.visible, "moved 24px, room_open=%s" % [not rooms_screen.visible])
	# 5) 그냥 탭 (조금 떨려도 SLOP 안) → 방 열림
	tp = Vector2(110, 430)
	_tt_touch(true, tp)
	await _tt_wait(0.08)
	_tt_drag(tp + Vector2(3, 4), Vector2(3, 4))
	await _tt_wait(0.05)
	_tt_touch(false, tp + Vector2(3, 4))
	await _tt_wait(0.4)
	_tt_report("tap_opens", game_screen.visible or cutscene.visible, "room_open=%s" % [game_screen.visible or cutscene.visible])
	# 6) 방에서 지도로 돌아와 바로 끌기 (같은 손가락 번호, 바뀐 번호) → 손가락만큼만 스크롤, 방 안 열림
	for idx in [0, 7]:
		cutscene.visible = false
		_start(2)
		await _tt_wait(0.3)
		_show_rooms()
		await _tt_wait(0.8)
		_tt_index = 0
		tp = Vector2(110, 430)
		_tt_touch(true, tp)
		await _tt_wait(0.08)
		_tt_touch(false, tp)  # 카드 탭으로 방에 들어갔다가
		await _tt_wait(0.4)
		var entered: bool = game_screen.visible
		_show_rooms()         # 멈추고 방 고르기
		await _tt_wait(0.8)
		sc.scroll_vertical = 300
		await _tt_wait(0.1)
		_tt_index = idx
		p = Vector2(110, 700)
		_tt_touch(true, p)
		for k in 10:
			await _tt_wait(0.03)
			p.y -= 10
			_tt_drag(p, Vector2(0, -10))
		await _tt_wait(0.2)
		_tt_touch(false, p)
		await _tt_wait(0.3)
		_tt_report("drag_after_game_finger%d" % idx, entered and sc.scroll_vertical == 400 and rooms_screen.visible,
			"entered=%s scroll 300 -> %d, room_open=%s" % [entered, sc.scroll_vertical, not rooms_screen.visible])
	_tt_index = 0
	get_tree().quit()


## --skins --touchtest: 스킨 목록의 버튼에서 시작해 끌면 버튼이 안 눌리고, 그냥 탭하면 눌린다
func _touch_test_skins() -> void:
	await _tt_wait(1.2)
	var btn: BaseButton = null
	for n in skin_screen.grid.find_children("*", "BaseButton", true, false):
		if n.is_visible_in_tree() and not n.disabled:
			btn = n
			break
	if btn == null:
		print("TOUCHTEST FAIL skins no button")
		get_tree().quit()
		return
	var hits := [0]
	btn.pressed.connect(func(): hits[0] += 1)
	var p := btn.get_global_rect().get_center()
	var sc := skin_screen.grid.get_parent() as ScrollContainer
	var s0 := sc.scroll_vertical
	_tt_touch(true, p)
	for k in 6:
		await _tt_wait(0.03)
		p.y -= 4
		_tt_drag(p, Vector2(0, -4))
	await _tt_wait(0.2)
	_tt_touch(false, p)
	await _tt_wait(0.2)
	_tt_report("skins_drag_from_button", hits[0] == 0 and sc.scroll_vertical != s0, "pressed=%d scroll %d -> %d" % [hits[0], s0, sc.scroll_vertical])
	p = btn.get_global_rect().get_center()
	_tt_touch(true, p)
	await _tt_wait(0.08)
	_tt_touch(false, p)
	await _tt_wait(0.2)
	_tt_report("skins_tap_button", hits[0] == 1, "pressed=%d" % hits[0])
	# 크게 보기 창 위에서 끌면 뒤의 목록은 그대로
	skin_screen.open_detail(skin_screen.entries()[0])
	await _tt_wait(0.2)
	s0 = sc.scroll_vertical
	p = Vector2(195, 420)
	_tt_touch(true, p)
	for k in 6:
		await _tt_wait(0.03)
		p.y -= 15
		_tt_drag(p, Vector2(0, -15))
	await _tt_wait(0.2)
	_tt_touch(false, p)
	await _tt_wait(0.2)
	_tt_report("skins_detail_blocks_list", sc.scroll_vertical == s0, "scroll %d -> %d" % [s0, sc.scroll_vertical])
	get_tree().quit()


## --level=25 --inktest: 먹물 버튼 길게 누르기 = 툴팁만 (조준 안 켜짐), 짧게 탭 = 조준
func _ink_test() -> void:
	await _tt_wait(1.0)
	var p := throw_btn.get_global_rect().get_center()
	_tt_touch(true, p)
	await _tt_wait(0.7)
	var shown := ink_tip._tip.visible
	_tt_touch(false, p)
	await _tt_wait(0.2)
	_tt_report("ink_long_press", shown and not aiming and not ink_tip._tip.visible, "tooltip=%s aiming=%s" % [shown, aiming])
	_tt_touch(true, p)
	await _tt_wait(0.08)
	_tt_touch(false, p)
	await _tt_wait(0.6)
	_tt_report("ink_tap_aims", aiming and not ink_tip._tip.visible and ink_tip._aim.visible, "aiming=%s tooltip=%s aim_hint=%s" % [aiming, ink_tip._tip.visible, ink_tip._aim.visible])
	get_tree().quit()
