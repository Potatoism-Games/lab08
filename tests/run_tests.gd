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
	var before: String = Rules.state_key(s)
	Rules.step(L, s, 2, true)
	check(Rules.state_key(s) == before, "step 은 이전 상태를 바꾸지 않음")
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


func test_events() -> void:
	var L = Rules.parse_level({"map": ["#######", "#SR...#", "#....E#", "#######"], "guards": []})
	var s = Rules.create_state(L)
	var n = Rules.step(L, s, 1, true)
	var ev := Events.diff(L, s, n)
	check(Events.has(ev, "move") and Events.has(ev, "pool"), "웅덩이 이벤트")
	var m = Rules.step(L, n, 1, true)
	check(Events.has(Events.diff(L, n, m), "stamp"), "발자국 이벤트")


func test_levels() -> void:
	var all := Levels.all()
	check(all.size() >= 6, "레벨 6개 이상")
	for i in 6:
		var def: Dictionary = all[i]
		var L = Rules.parse_level(def)
		check(int(def["par"]) == PARS[i], "%d번 방 par 회귀값" % (i + 1))
		var path := Rules.parse_path(def["solution"])
		check(path.size() == PARS[i], "%d번 방 해답 길이 %d" % [i + 1, path.size()])
		var s = play(L, path)
		check(s != null and s.status == "win", "%d번 방 문서 해답 재생 → win" % (i + 1))
		var r: Dictionary = Rules.solve(L, 70, 4000000)
		check(r["ok"] and r["path"].size() == PARS[i], "%d번 방 솔버 최소 수 = %d (got %s)" % [i + 1, PARS[i], str(r.get("path", []).size())])
	var L2 = Rules.parse_level(all[3])
	var p2 := Rules.parse_path(all[3]["solution"])
	var a = play(L2, p2)
	var b = play(L2, p2)
	check(Rules.state_key(a) == Rules.state_key(b), "결정적")
