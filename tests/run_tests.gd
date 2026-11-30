# 규칙 단위 테스트 + 솔버 회귀 테스트
# 실행: godot --headless --path . -s res://tests/run_tests.gd
extends SceneTree

const Rules = preload("res://src/core/rules.gd")
const Levels = preload("res://src/levels/index.gd")
const Events = preload("res://src/game/events.gd")
const PARS := [22, 11, 5, 22, 13, 16]

var _fails := 0
var _count := 0


func check(cond: bool, name: String) -> void:
	_count += 1
	if cond:
		return
	_fails += 1
	print("FAIL  ", name)


func play(L, actions: Array):
	var s = Rules.create_state(L)
	for a in actions:
		var n = Rules.step(L, s, a, true)
		if n == null:
			return null
		s = n
	return s


func _init() -> void:
	test_rules()
	test_octopus()
	test_events()
	test_levels()
	print("")
	print("%d개 검사, %d개 실패" % [_count, _fails])
	quit(1 if _fails else 0)


func test_rules() -> void:
	# 발자국과 마름: 노랑 4턴
	var L = Rules.parse_level({"map": ["#####", "#S..#", "#..E#", "#####"], "guards": []})
	var s = Rules.create_state(L)
	s = Rules.step(L, s, 1, true)
	check(Rules.is_wet(s, Vector2i(2, 1)), "발자국이 찍힘")
	for i in 2:
		s = Rules.step(L, s, Rules.WAIT, true)
	check(Rules.is_wet(s, Vector2i(2, 1)), "찍힌 지 3턴째엔 젖어 있음")
	s = Rules.step(L, s, Rules.WAIT, true)
	check(not Rules.is_wet(s, Vector2i(2, 1)), "4턴째에 마름")
	check(s.moves == 4 and s.turn == 4, "moves/turn 증가")
	check(Rules.step(L, s, 0, true) == null, "벽 이동 불가")
	var before: String = Rules.state_key_text(s)
	Rules.step(L, s, 2, true)
	check(Rules.state_key_text(s) == before, "step 은 이전 상태를 바꾸지 않음")
	# 석고상 밀기: 너머가 바닥일 때만
	L = Rules.parse_level({"map": ["######", "#SO..#", "#...E#", "######"], "guards": [], "startColor": null})
	s = Rules.create_state(L)
	var n = Rules.step(L, s, 1, true)
	check(n != null and n.statues[0] == Vector2i(3, 1) and n.px == 2, "석고상 밀기")
	n = Rules.step(L, n, 1, true)
	check(n != null and n.statues[0] == Vector2i(4, 1), "석고상 한 번 더")
	check(Rules.step(L, n, 1, true) == null, "벽 앞 석고상은 못 밈")
	# 웅덩이·세면대
	L = Rules.parse_level({"map": ["#######", "#SRW.E#", "#######"], "guards": []})
	s = Rules.create_state(L)
	s = Rules.step(L, s, 1, true)
	check(s.color == "R" and not s.paint.has(Vector2i(2, 1)), "웅덩이는 색만 바꿈")
	s = Rules.step(L, s, 1, true)
	check(s.color == "" and not s.paint.has(Vector2i(3, 1)), "세면대는 신발을 씻음")
	s = Rules.step(L, s, 1, true)
	check(s.paint.is_empty(), "깨끗한 신발은 발자국 없음")
	# 경비 회전과 시야
	L = Rules.parse_level({"map": ["#######", "#S...E#", "#######"], "guards": [{"type": "guard", "x": 4, "y": 1, "facing": 0}], "startColor": null})
	s = Rules.create_state(L)
	check(Rules.vision_tiles(L, s, s.guards[0]).is_empty(), "위쪽은 벽이라 시야 없음")
	s = Rules.step(L, s, Rules.WAIT, true)
	check(s.guards[0].facing == 1, "경비 시계방향 회전")
	s = Rules.step(L, s, Rules.WAIT, true)
	s = Rules.step(L, s, Rules.WAIT, true)
	check(s.status == "caught", "왼쪽을 보면 들킴")
	# 튜브: 3칸 날아가고 퍼짐, 조교 실명
	L = Rules.parse_level({"map": ["#########", "#S.....E#", "#.......#", "#########"], "tubes": 1, "startColor": null,
		"guards": [{"type": "aide", "path": [[4, 1]], "facing": 2}]})
	s = Rules.create_state(L)
	n = Rules.step(L, s, Rules.THROW + 1, true)
	check(n != null and n.last_throw["to"] == Vector2i(4, 1), "튜브가 조교 칸에서 멈춤 (3칸)")
	check(n.guards[0].blind == 1 and n.tubes == 0, "명중한 조교 실명, 튜브 감소")
	check(n.paint.has(Vector2i(4, 2)) and n.paint.has(Vector2i(5, 1)) and n.paint.has(Vector2i(3, 1)), "상하좌우로 퍼짐")
	check(Rules.step(L, n, Rules.THROW + 1, true) == null, "튜브 없으면 못 던짐")
	# 경로 문자열
	check(Rules.path_to_string(Rules.parse_path("↑T→·")) == "↑T→·", "경로 문자열 왕복")


# 문어 규칙: docs/octopus/02-RULES-SPEC.md 14절 시나리오
func test_octopus() -> void:
	# 1~4: 바닥만 이동하며 수분·물자국 단계
	var def := {"rules": "octopus", "guards": [], "map": ["##########", "#~S.....E#", "##########"]}
	var L = Rules.parse_level(def)
	var s = Rules.create_state(L)
	check(s.water == 6, "문어: 시작 수분 = maxWater 기본 6")
	var durs: Array = []
	for i in 5:
		s = Rules.step(L, s, 1, true)
		var p = s.paint.get(Vector2i(s.px, s.py))
		durs.append(0 if p == null else p.d - p.t)
	check(s.water == 1, "문어: 바닥 5번 이동 후 수분 1 (got %d)" % s.water)
	check(durs == [4, 4, 2, 2, 0], "문어: 물자국 지속 4,4,2,2,없음 (got %s)" % str(durs))
	check(s.status == "play", "문어: 수분 1이면 아직 진행")
	var d6 = Rules.step(L, s, Rules.WAIT, true)
	check(d6.status == "dried", "문어: 수분 0이 되면 dried")
	var w6 = Rules.step(L, s, 1, true)
	check(w6.status == "win", "문어: 수분 0이 되는 행동으로 배수구 도착 → win")
	# 3: 6번째 행동이 물 칸
	L = Rules.parse_level({"rules": "octopus", "guards": [], "map": ["#########", "#S....~E#", "#########"]})
	s = Rules.create_state(L)
	for i in 4:
		s = Rules.step(L, s, 1, true)
	check(s.water == 2, "문어: 4번 이동 후 수분 2")
	s = Rules.step(L, s, Rules.WAIT, true)
	s = Rules.step(L, s, 1, true)
	check(s.status == "play" and s.water == 6, "문어: 수분 1에서 물 칸 → 회복 (got %s %d)" % [s.status, s.water])
	check(not s.paint.has(Vector2i(6, 1)), "문어: 물 칸에는 자국 없음")
	# 5: 물 칸에서 대기
	for i in 3:
		s = Rules.step(L, s, Rules.WAIT, true)
	check(s.water == 6 and s.status == "play", "문어: 물 칸 대기는 수분 유지")
	# 6: 마른 몸은 기존 자국을 덮어쓰지 않음
	L = Rules.parse_level({"rules": "octopus", "guards": [], "startWater": 6, "map": ["########", "#S....E#", "########"]})
	s = Rules.create_state(L)
	s = Rules.step(L, s, 1, true)  # (2,1)에 4턴 자국, 수분 5
	var first = s.paint[Vector2i(2, 1)]
	s = Rules.step(L, s, 3, true)  # S로 돌아감, 수분 4
	s = Rules.step(L, s, Rules.WAIT, true)
	s = Rules.step(L, s, Rules.WAIT, true)  # 수분 2
	s = Rules.step(L, s, 1, true)  # 수분 2로 (2,1) 재방문
	check(is_same(s.paint[Vector2i(2, 1)], first), "문어: 수분 2 이동은 기존 자국을 덮지 않음")
	# 7: 불가능한 행동은 수분도 그대로
	check(Rules.step(L, Rules.create_state(L), 0, true) == null, "문어: 벽 이동 불가")
	# 8: 수분 1에서 시야로 들어가면 caught
	L = Rules.parse_level({"rules": "octopus", "startWater": 1, "map": ["#######", "#S...E#", "#######"],
		"guards": [{"type": "guard", "x": 4, "y": 1, "facing": 3}]})
	s = Rules.step(L, Rules.create_state(L), 1, true)
	check(s.status == "caught", "문어: 들킴이 마름보다 먼저")
	# 미대 규칙 레벨은 수분 0 그대로
	var art = Rules.create_state(Rules.parse_level({"map": ["####", "#SE#", "####"], "guards": []}))
	check(art.water == 0, "미대 규칙은 수분 없음")
	# 솔버: 수분이 모자라면 물 칸을 들러야 함
	L = Rules.parse_level({"rules": "octopus", "guards": [], "map": [
		"##########",
		"#S......E#",
		"#~########",
		"##########"]})
	var r: Dictionary = Rules.solve(L, 30, 200000)
	check(not r["ok"], "문어 솔버: 7칸 거리는 물 없이 못 감 (물 칸에서 다시 출발해도 6칸 초과)")
	L = Rules.parse_level({"rules": "octopus", "guards": [], "map": [
		"#########",
		"#S..~..E#",
		"#########"]})
	r = Rules.solve(L, 30, 200000)
	check(r["ok"] and r["path"].size() == 6, "문어 솔버: 중간 물 칸을 지나 6수")
	# 이벤트
	L = Rules.parse_level({"rules": "octopus", "guards": [], "startWater": 3, "map": ["#######", "#S.~.E#", "#######"]})
	s = Rules.create_state(L)
	var n = Rules.step(L, s, 1, true)
	var ev := Events.diff(L, s, n)
	check(Events.has(ev, "stamp") and Events.has(ev, "water_low"), "문어 이벤트: 자국 + 수분 경고")
	var m = Rules.step(L, n, 1, true)
	check(Events.has(Events.diff(L, n, m), "refill"), "문어 이벤트: 수분 회복")


func test_events() -> void:
	var L = Rules.parse_level({"map": ["#######", "#SR...#", "#....E#", "#######"], "guards": []})
	var s = Rules.create_state(L)
	var n = Rules.step(L, s, 1, true)
	var ev := Events.diff(L, s, n)
	check(Events.has(ev, "move") and Events.has(ev, "pool"), "웅덩이 이벤트")
	var m = Rules.step(L, n, 1, true)
	check(Events.has(Events.diff(L, n, m), "stamp"), "발자국 이벤트")


func test_levels() -> void:
	# 문어 방: 문서 par = 해답 길이 = 솔버 최소 수
	var all := Levels.all() + Levels.hard()
	check(all.size() >= 2, "문어 방 2개 이상")
	for i in all.size():
		var def: Dictionary = all[i]
		var L = Rules.parse_level(def)
		var par := int(def["par"])
		var path := Rules.parse_path(def["solution"])
		check(path.size() == par, "문어 %d번 방 해답 길이 %d = par %d" % [i + 1, path.size(), par])
		var s = play(L, path)
		check(s != null and s.status == "win", "문어 %d번 방 문서 해답 재생 → win" % (i + 1))
		var r: Dictionary = Rules.solve(L, 70, 4000000)
		check(r["ok"] and r["path"].size() == par, "문어 %d번 방 솔버 최소 수 = %d (got %s)" % [i + 1, par, str(r.get("path", []).size())])
	# 미대 방: 미대 규칙 회귀 (main 브랜치 게임과 같은 결과여야 함)
	var art := Levels.art()
	for i in art.size():
		var def: Dictionary = art[i]
		var L = Rules.parse_level(def)
		check(int(def["par"]) == PARS[i], "미대 %d번 방 par 회귀값" % (i + 1))
		var path := Rules.parse_path(def["solution"])
		check(path.size() == PARS[i], "미대 %d번 방 해답 길이 %d" % [i + 1, path.size()])
		var s = play(L, path)
		check(s != null and s.status == "win", "미대 %d번 방 문서 해답 재생 → win" % (i + 1))
		var r: Dictionary = Rules.solve(L, 70, 4000000)
		check(r["ok"] and r["path"].size() == PARS[i], "미대 %d번 방 솔버 최소 수 = %d (got %s)" % [i + 1, PARS[i], str(r.get("path", []).size())])
	var L2 = Rules.parse_level(art[3])
	var p2 := Rules.parse_path(art[3]["solution"])
	var a = play(L2, p2)
	var b = play(L2, p2)
	check(Rules.state_key(a) == Rules.state_key(b), "결정적")
