# main.gd 의 일부: 개발용 실행 인수 (--level --play --shot --frames --skin --skins --rooms --menu --hint --talk --story …).
# 같은 노드의 상속 단계라 변수·함수를 그대로 함께 쓴다 (main_base.gd 에 상태가 모여 있다).


extends "res://src/ui/main/main_story.gd"


# --fail=caught|caught:0.5|dried --market[=N] (가짜 어시장 N방, M1~M5) --frozen (얼음 입력 확인) --story=market:2|market_end|ch3
# godot --path . -- --best=3:9,4:6 --level=4 --theme=dark --play=solution --guide=→→· --aim --story=intro:2 --talk=줄1|연구원: 줄2 --rooms --skins --skin=id --menu --tip --pad --shot=out.png
func _handle_cmdline() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.is_empty():
		return
	if args.has("shot"):
		store.readonly = true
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
			store.set_setting("last", int(bv[0]) - 1)
	if args.has("skin"):
		store.set_setting("skin", args["skin"])  # 개발용: 이 스킨으로 시작 (스크린샷 땐 저장 안 됨). 방을 열기 전에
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
		# 개발용: --fail=caught (잡은 적 = 첫 번째 적) | caught:0.5 (잡힘 컷을 그 진행 비율에서 멈춤) | dried
		var fv: PackedStringArray = String(args["fail"]).split(":")
		var fs = session.cur
		if fv[0] == "dried":
			fs.status = "dried"
			_show_dried()
		else:
			fs.status = "caught"
			fs.caught_by = 0
			if fv.size() > 1:
				caught_cut.font = f_black
				caught_cut.show_at(_caught_look(), _is_market(), float(fv[1]))
			else:
				_no_caught_cut = true
				_show_caught()
	if args.has("aim") and game_screen.visible:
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
	if args.has("rooms"):
		_show_rooms()
	if args.has("skins"):
		_show_skins()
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
