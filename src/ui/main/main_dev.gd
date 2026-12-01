# main.gd 의 일부: 개발용 실행 인수 (--level --play --shot --frames --skin --skins --rooms --menu --hint --talk --story …).
# 같은 노드의 상속 단계라 변수·함수를 그대로 함께 쓴다 (main_base.gd 에 상태가 모여 있다).


extends "res://src/ui/main/main_story.gd"


# --market (어시장 자리 방 복제) --frozen (얼음 입력 확인) --story=market:2|market_end|ch3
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
	if args.has("market") and _chapter_of(levels.size() - 1) == 1:
		# 개발용: 어시장 방(37~46)이 들어오기 전에 지도 모양을 보려고 1부 방 10개를 어시장 구역으로 복제
		var names := ["활어 골목 1", "활어 골목 2", "활어 골목 3", "얼음 진열대", "얼어붙은 턴", "호스 물줄기", "물줄기 지우개", "경매장 입구", "경매장 뒤", "경매장"]
		var base := levels.size() - 10
		for k in 10:
			var md: Dictionary = levels[base + k].duplicate(true)
			md["id"] = "dev_market_%d" % k
			md["floor"] = "M1" if k < 3 else ("M2" if k < 7 else "M3")
			md["theme"] = "market"
			md["title"] = names[k]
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
