# 규칙 단위 테스트 + 솔버 회귀 테스트
# 실행: godot --headless --path . -s res://tests/run_tests.gd
extends SceneTree

const Rules = preload("res://src/core/rules.gd")
const Levels = preload("res://src/levels/index.gd")
const Events = preload("res://src/game/events.gd")
const Hints = preload("res://src/game/hints.gd")
const OldOrder = preload("res://src/ui/old_order.gd")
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


func level_by_id(id: String) -> Dictionary:
	for d in Levels.all():
		if d["id"] == id:
			return d
	return {}


func _init() -> void:
	test_rules()
	test_octopus()
	test_market()
	test_boss()
	test_hints()
	test_events()
	test_levels()
	test_old_saves()
	test_hard_rooms()
	test_progress()
	test_area_cuts()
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
	# 8: 수분 1에서 연구원 칸으로 들어가도 4단계에선 안 잡힌다 (2026-12-02: 부딪힘도 적이 움직인 뒤 9단계).
	#    마름(6단계)이 적 행동보다 먼저라 dried
	L = Rules.parse_level({"rules": "octopus", "startWater": 1, "map": ["#######", "#S...E#", "#######"],
		"guards": [{"type": "aide", "path": [[2, 1], [3, 1]]}]})
	s = Rules.step(L, Rules.create_state(L), 1, true)
	check(s.status == "dried", "문어: 연구원 칸에 들어가도 4단계에선 안 잡히고 마름이 먼저 (got %s)" % s.status)
	# 연구원 칸으로 들어가도 연구원이 그 턴에 비켜 가며 등을 보이면 안전
	L = Rules.parse_level({"rules": "octopus", "startWater": 2, "map": ["########", "#S.....#", "#.....E#", "########"],
		"guards": [{"type": "aide", "path": [[2, 1], [3, 1], [4, 1]]}]})
	s = Rules.step(L, Rules.create_state(L), 1, true)
	check(s != null and s.status == "play", "연구원: 연구원 칸으로 들어가도 비켜 가면 안전 (got %s)" % (s.status if s else "null"))
	# 수분이 넉넉해 연구원 발밑에 물자국을 남겨도, 그 자국 때문에 멈춰 서지 않고 비켜 간다 (2026-12-07)
	L = Rules.parse_level({"rules": "octopus", "map": ["########", "#S.....#", "#.....E#", "########"],
		"guards": [{"type": "aide", "path": [[2, 1], [3, 1], [4, 1]]}]})
	s = Rules.step(L, Rules.create_state(L), 1, true)
	check(s != null and s.paint.has(Vector2i(2, 1)), "연구원: 문어가 연구원 칸에 물자국을 남김")
	check(s != null and s.status == "play" and s.guards[0].x == 3 and s.guards[0].mode == "patrol",
		"연구원: 발밑의 방금 생긴 문어 자국은 무시하고 순찰을 이어 감 (got %s)" % (s.status if s else "null"))
	# 8-1: 수분 1에서 연구원 시야 칸(같은 칸 아님)으로 들어가면 4단계에선 안 잡히고 마른다
	L = Rules.parse_level({"rules": "octopus", "startWater": 1, "map": ["#######", "#S...E#", "#######"],
		"guards": [{"type": "aide", "path": [[4, 1], [4, 1]], "facing": 3}]})
	s = Rules.step(L, Rules.create_state(L), 1, true)
	check(s.status == "dried", "문어: 연구원 시야만으로는 4단계에서 안 잡힘 (got %s)" % s.status)
	# 연구원도 카메라처럼 움직인 뒤에만 본다 (명세 5절, 2026-12-02)
	# 지금 시야 칸에 들어가도, 연구원이 움직인 뒤 시야 밖이면 안전
	L = Rules.parse_level({"rules": "octopus", "map": ["########", "#S....E#", "###.####", "########"],
		"guards": [{"type": "aide", "path": [[3, 1], [3, 2]]}]})
	s = Rules.create_state(L)
	check(s.guards[0].facing == 2, "연구원: 처음엔 아래를 봄")
	L = Rules.parse_level({"rules": "octopus", "startWater": 2, "map": ["#######", "#S..E.#", "#.....#", "#######"],
		"guards": [{"type": "aide", "path": [[3, 2], [3, 1]], "facing": 0}]})
	s = Rules.create_state(L)
	s.guards[0].facing = 3  # 지금은 왼쪽 (2,2),(1,2) 를 본다
	var cone = Rules.step(L, s, 2, true)  # (1,2): 지금 시야 칸
	check(cone != null and cone.status == "play", "연구원: 지금 시야 칸에 들어가도 움직인 뒤 안 보이면 안전 (got %s)" % (cone.status if cone else "null"))
	# 같은 칸으로 걸어 들어갔는데 연구원이 그대로 서 있으면 9단계에서 같은 칸이라 잡힌다
	L = Rules.parse_level({"rules": "octopus", "map": ["#######", "#S.E..#", "#######"],
		"guards": [{"type": "aide", "path": [[2, 1], [2, 1]], "facing": 1}]})
	s = Rules.step(L, Rules.create_state(L), 1, true)
	check(s.status == "caught" and s.caught_by == 0, "연구원: 같은 칸으로 들어가면 잡힘")
	# 엇갈림: 서로 자리를 바꾸면 마주 지나간 것이라 잡힌다
	L = Rules.parse_level({"rules": "octopus", "map": ["########", "#.S...E#", "########"],
		"guards": [{"type": "aide", "path": [[3, 1], [2, 1]], "facing": 3}]})
	s = Rules.create_state(L)
	s.guards[0].blind = 0
	var sw = Rules.step(L, s, 1, true)
	check(sw != null and sw.status == "caught", "연구원: 엇갈려 자리를 바꾸면 잡힘 (got %s)" % (sw.status if sw else "null"))
	# 8-1: 카메라는 돌아갈 쪽만 잡는다 (명세 5절). 지금 보는 칸은 괜찮고, 돌아서 볼 칸에서 멈추면 들킴
	L = Rules.parse_level({"rules": "octopus", "map": ["#######", "#S...E#", "#######"],
		"guards": [{"type": "guard", "x": 4, "y": 1, "facing": 3}]})
	s = Rules.step(L, Rules.create_state(L), 1, true)
	check(s.status == "play", "문어 카메라: 지금 보는 칸은 안 들킴 (got %s)" % s.status)
	L = Rules.parse_level({"rules": "octopus", "map": ["#######", "#S...E#", "#######"],
		"guards": [{"type": "guard", "x": 4, "y": 1, "facing": 2}]})
	check(Rules.vision_tiles(L, Rules.create_state(L), Rules.create_state(L).guards[0]).is_empty(), "문어 카메라: 그리는 시야는 지금 방향")
	s = Rules.step(L, Rules.create_state(L), 1, true)
	check(s.status == "caught", "문어 카메라: 돌아서 볼 칸에서 멈추면 들킴 (got %s)" % s.status)
	check(Rules.vision_tiles(L, s, s.guards[0]).has(Vector2i(2, 1)), "문어 카메라: 들킨 판에선 그려진 시야 안에 있음")
	# 9-5: 짧은 순찰로가 카트에 막히면 제자리에서 두리번 (시계방향 회전), 카트가 비키면 다시 순찰
	L = Rules.parse_level({"rules": "octopus", "map": ["#######", "#S...E#", "###O###", "##...##", "#######"],
		"guards": [{"type": "aide", "path": [[3, 3], [3, 2]]}]})
	s = Rules.create_state(L)
	var faces: Array = []
	for i in 4:
		s = Rules.step(L, s, Rules.WAIT, true)
		faces.append(s.guards[0].facing)
	check(faces == [1, 2, 3, 0], "문어: 앞뒤가 막힌 순찰 연구원은 두리번 (got %s)" % str(faces))
	check(s.guards[0].x == 3 and s.guards[0].y == 3 and s.guards[0].mode == "patrol", "문어: 두리번 중에도 순찰 모드, 제자리")
	# 길이 3 경로 중간이 막히면 예전처럼 뒤로 돌아서 다음 턴에 되돌아간다
	L = Rules.parse_level({"rules": "octopus", "map": ["########", "#S....E#", "########", "#..O...#", "########"],
		"guards": [{"type": "aide", "path": [[1, 3], [2, 3], [3, 3]]}]})
	s = Rules.create_state(L)
	s = Rules.step(L, s, Rules.WAIT, true)  # (2,3)으로 이동
	s = Rules.step(L, s, Rules.WAIT, true)  # (3,3) 카트에 막힘 → 뒤돌기
	check(s.guards[0].x == 2 and s.guards[0].facing == 3, "문어: 한쪽만 막히면 뒤돌기 (got x=%d f=%d)" % [s.guards[0].x, s.guards[0].facing])
	s = Rules.step(L, s, Rules.WAIT, true)
	check(s.guards[0].x == 1, "문어: 뒤돈 다음 턴에 되돌아감")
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


# 어시장: 호스와 얼음 (docs/octopus/02-RULES-SPEC.md 15-4)
func test_market() -> void:
	var map := ["#########", "#.......#", "#.......#", "#......E#", "#########"]
	var hose := {"x": 3, "y": 0, "dir": 2, "period": 3, "phase": 1}
	var base := {"rules": "octopus", "guards": [], "hoses": [hose], "map": map,
		"theme": "market"}
	# 1: 물줄기 칸 위에서 대기. turn 1(발사)에만 회복
	var L = Rules.parse_level(base.merged({"map": ["#########", "#..S....#", "#.......#", "#......E#", "#########"]}, true))
	var h: Dictionary = L.hoses[0]
	check(Rules.hose_cells(L, Rules.create_state(L), h) == [Vector2i(3, 1), Vector2i(3, 2), Vector2i(3, 3)], "호스: 물줄기 칸은 벽 앞까지")
	check(not Rules.hose_fires(h, 0) and Rules.hose_fires(h, 1) and not Rules.hose_fires(h, 2) and Rules.hose_fires(h, 4), "호스: period 3 phase 1 발사 턴")
	var s = Rules.create_state(L)
	var ws: Array = []
	for i in 4:
		s = Rules.step(L, s, Rules.WAIT, true)
		ws.append(s.water)
	check(ws == [5, 6, 5, 4], "호스: turn 1 행동에만 물줄기로 회복 (got %s)" % str(ws))
	# 2: 물줄기 칸 위 자국은 발사 턴에 지워지고 (이번 행동으로 찍힌 것도), 줄 밖 자국은 남는다
	L = Rules.parse_level(base.merged({"map": ["#########", "#.......#", "#S......#", "#......E#", "#########"]}, true))
	s = Rules.create_state(L)
	s = Rules.step(L, s, 1, true)  # turn 0: (2,2)
	var n = Rules.step(L, s, 1, true)  # turn 1: (3,2), 발사
	check(n.status == "play" and not n.paint.has(Vector2i(3, 2)), "호스: 물줄기 칸 자국은 지워짐")
	check(Rules.is_wet(n, Vector2i(2, 2)), "호스: 줄 밖 자국은 그대로")
	check(n.water == 6, "호스: 발사 턴에 물줄기 칸 위면 수분 최대")
	var ev := Events.diff(L, s, n)
	check(Events.has(ev, "hose_spray") and Events.has(ev, "refill"), "호스 이벤트: hose_spray + refill")
	check(not Events.has(Events.diff(L, n, Rules.step(L, n, 1, true)), "hose_spray"), "호스 이벤트: 발사 턴이 아니면 없음")
	var nL = Rules.parse_level(base.merged({"map": L.def["map"], "hoseNoErase": true}, true))
	var ns = Rules.step(nL, Rules.step(nL, Rules.create_state(nL), 1, true), 1, true)
	check(Rules.is_wet(ns, Vector2i(3, 2)) and ns.water == 6, "hoseNoErase: 자국은 남고 수분은 찬다")
	# 3: 같은 턴에 카트를 밀어 물줄기를 막으면 카트 뒤 칸은 물줄기가 아니다
	L = Rules.parse_level(base.merged({"map": ["#########", "#.......#", "#SO.....#", "#......E#", "#########"]}, true))
	s = Rules.create_state(L)
	s.paint[Vector2i(3, 1)] = Rules.Paint.new("~", 0, 9)
	s.paint[Vector2i(3, 3)] = Rules.Paint.new("~", 0, 9)
	s = Rules.step(L, s, Rules.WAIT, true)  # turn 0
	n = Rules.step(L, s, 1, true)  # turn 1: 카트 (2,2) → (3,2), 발사
	check(Rules.hose_cells(L, n, h) == [Vector2i(3, 1)], "호스: 카트가 물줄기를 막음")
	check(not n.paint.has(Vector2i(3, 1)) and n.paint.has(Vector2i(3, 3)), "호스: 같은 턴에 민 카트 뒤 자국은 남음")
	# 4: 수분 1에서 발사 턴에 물줄기 칸으로 → 마르지 않고 최대
	L = Rules.parse_level(base.merged({"startWater": 1, "map": ["#########", "#.S.....#", "#.......#", "#......E#", "#########"],
		"hoses": [{"x": 3, "y": 0, "dir": 2, "period": 3, "phase": 0}]}, true))
	s = Rules.create_state(L)
	n = Rules.step(L, s, 1, true)
	check(n.status == "play" and n.water == 6, "호스: 수분 1에서 발사 칸으로 → 회복 (got %s %d)" % [n.status, n.water])
	check(Rules.step_alive(L, s, 1) != null and Rules.step_alive(L, s, 3) == null, "호스: step_alive 도 물줄기를 물로 본다")
	# 5: 얼음 진열대
	L = Rules.parse_level({"rules": "octopus", "guards": [], "tubes": 1, "startWater": 3, "map": ["#######", "#SI..E#", "#######"]})
	s = Rules.create_state(L)
	n = Rules.step(L, s, 1, true)
	check(n.frozen and n.water == 6 and n.paint.is_empty(), "얼음: 들어가면 얼고 수분 최대, 자국 없음")
	check(Rules.step(L, n, 1, true) == null and Rules.step(L, n, 3, true) == null and Rules.step(L, n, 5 + 1, true) == null, "얼음: 얼어 있으면 이동·먹물 불가")
	check(Rules.state_key(n) != Rules.state_key(s), "얼음: frozen 은 상태 키에 들어감")
	var m = Rules.step(L, n, Rules.WAIT, true)
	check(m != null and not m.frozen and m.water == 6, "얼음: 대기하면 풀림 (얼음 위라 수분 최대)")
	check(Events.has(Events.diff(L, s, n), "freeze") and Events.has(Events.diff(L, n, m), "thaw"), "얼음 이벤트: freeze, thaw")
	var m2 = Rules.step(L, m, 1, true)
	check(m2 != null and not m2.frozen, "얼음: 풀린 뒤 이동 가능, 대기로는 다시 얼지 않음")
	var fz = Rules.parse_level({"rules": "octopus", "guards": [], "noWait": true, "map": ["#######", "#SI..E#", "#######"]})
	check(Rules.step(fz, Rules.step(fz, Rules.create_state(fz), 1, true), Rules.WAIT, true) != null, "얼음: noWait 변형에서도 얼었을 때 대기는 가능")
	# 6: 연구원이 따라오던 자국이 물줄기에 지워지면 길을 잃는다
	var td := {"rules": "octopus", "map": ["#########", "#......E#", "#########"],
		"guards": [{"type": "aide", "path": [[1, 1], [1, 1]], "facing": 1}],
		"hoses": [{"x": 2, "y": 0, "dir": 2, "period": 2, "phase": 0}]}
	for erase in [true, false]:
		L = Rules.parse_level(td.merged({"hoseNoErase": not erase}, true))
		s = Rules.create_state(L)
		s.px = 6
		s.py = 1
		s.guards[0].mode = "track"
		s.paint[Vector2i(2, 1)] = Rules.Paint.new("~", 0, 3)
		n = Rules.step(L, s, Rules.WAIT, true)
		if erase:
			check(n.guards[0].mode == "lost", "호스: 따라가던 자국이 지워지면 lost (got %s)" % n.guards[0].mode)
		else:
			check(n.guards[0].mode == "track" and n.guards[0].x == 2, "hoseNoErase: 자국을 계속 따라감")
	# 렌더 전용 키는 규칙이 읽지 않는다
	L = Rules.parse_level({"rules": "octopus", "theme": "market", "map": ["#####", "#S.E#", "#####"],
		"guards": [{"type": "guard", "x": 2, "y": 1, "facing": 0, "look": "stall"}]})
	check(L.theme == "market" and L.looks == ["stall"], "어시장: theme·look 은 읽어 둠 (렌더용)")


# 보스: 포획 로봇팔 (docs/octopus/02-RULES-SPEC.md 9-B)
func test_boss() -> void:
	var base := {"rules": "octopus", "guards": [], "boss": {"x": 1, "y": 1, "hp": 1}, "map": [
		"#######",
		"#.....#",
		"#..T..#",
		"#S....#",
		"#~...E#",
		"#######"]}
	var L = Rules.parse_level(base)
	var s = Rules.create_state(L)
	check(s.has_boss and s.btx == 1 and s.bty == 3, "보스: 자국이 없으면 문어 칸을 노림")
	var w = Rules.step(L, s, Rules.WAIT, false)
	check(w.status == "caught" and w.caught_by == Rules.CAUGHT_BY_BOSS, "보스: 노린 칸에서 대기하면 잡힘")
	# 물자국이 있으면 그쪽을 노린다 (문어가 (2,3)으로 가며 자국을 남김)
	var m = Rules.step(L, s, 1, false)
	check(m.status == "play" and m.bx == 1 and m.by == 3, "보스: 예고 칸을 내려침")
	check(m.btx == 2 and m.bty == 3, "보스: 가장 신선한 자국을 노림 (got %d,%d)" % [m.btx, m.bty])
	# 수조 깨기: 집게가 옆에 있으면 체력 -1, 수조와 주변이 물 칸
	var s2 = Rules.create_state(L)
	s2.px = 2
	s2.py = 1
	s2.bx = 3
	s2.by = 1
	s2.btx = 5
	s2.bty = 1
	var b = Rules.step(L, s2, 2, false)  # (2,2)는 바닥
	check(b != null and b.broken.is_empty(), "보스: 바닥으로는 그냥 이동")
	var s5 = Rules.create_state(L)
	s5.px = 3
	s5.py = 1
	s5.bx = 5
	s5.by = 3
	s5.btx = 5
	s5.bty = 3
	check(Rules.step(L, s5, 2, false) == null, "보스: 집게가 옆에 없으면 수조가 안 깨짐")
	var s3 = Rules.create_state(L)
	s3.px = 3
	s3.py = 1
	s3.bx = 2
	s3.by = 2
	s3.btx = 5
	s3.bty = 3
	var k = Rules.step(L, s3, 2, false)  # 아래가 수조 (3,2)
	check(k != null and k.px == 3 and k.py == 1 and k.broken.size() == 1, "보스: 수조 쪽으로 움직이면 제자리에서 깸")
	check(k.bhp == 0, "보스: 집게가 수조 옆이면 합선 (hp %d)" % k.bhp)
	check(Rules.is_water(L, k, 3, 2) and Rules.is_water(L, k, 3, 1) and Rules.is_water(L, k, 4, 2), "보스: 깨진 수조와 주변이 물 칸")
	check(k.water == L.max_water, "보스: 물 칸이 된 자리에서 수분 회복")
	# 감전: 집게가 물 칸 옆을 내려치면 이어진 물 칸의 문어가 잡힌다
	var s6 = Rules.create_state(L)
	s6.px = 1
	s6.py = 4  # 원래 물 칸 (1,4)
	s6.bx = 3
	s6.by = 3
	s6.btx = 1
	s6.bty = 4  # 물 칸을 직접 내려침 → 물에 있으면 (같은 칸이라) 잡힘. 감전은 이어진 다른 물 칸에서 확인
	check(Rules.shock_cells(L, s6, 1, 4).size() == 1, "보스: 물 칸을 내려치면 그 물 칸에 전기")
	var sh_s = Rules.create_state(L)
	sh_s.broken.append(Vector2i(3, 2))  # 수조를 깨서 (3,1)(2,2)(4,2)(3,3)과 (3,2)가 물 칸
	check(Rules.shock_cells(L, sh_s, 3, 3).size() == 5, "보스: 이어진 물 칸 전체에 전기 (got %d)" % Rules.shock_cells(L, sh_s, 3, 3).size())
	sh_s.px = 2
	sh_s.py = 2
	sh_s.bx = 5
	sh_s.by = 1
	sh_s.btx = 3
	sh_s.bty = 3
	var sh = Rules.step(L, sh_s, Rules.WAIT, false)
	check(sh.status == "caught" and sh.caught_by == Rules.CAUGHT_BY_SHOCK, "보스: 이어진 물 칸에 있으면 감전")
	check(Rules.shock_cells(L, s6, 3, 1).is_empty(), "보스: 물에서 먼 칸은 감전 범위 없음")
	# 배수구 잠금
	var s4 = Rules.create_state(L)
	s4.px = 4
	s4.py = 4
	s4.btx = 1
	s4.bty = 1
	check(Rules.step(L, s4, 1, false) == null, "보스: 체력이 남으면 배수구 잠김")
	s4.bhp = 0
	var e = Rules.step(L, s4, 1, false)
	check(e != null and e.status == "win", "보스: 쓰러뜨리면 배수구로 탈출")


# 힌트: 지금 자리에서 솔버로 길 찾기 (docs/octopus/03-HINTS.md)
func test_hints() -> void:
	# 물 한 번 들르는 방: 시작에서 풀이 = par, 1단계 힌트는 물 칸에서 멈춤
	var L = Rules.parse_level({"rules": "octopus", "guards": [], "map": [
		"#########",
		"#S...~..#",
		"#######.#",
		"#######E#",
		"#########"]})
	var s = Rules.create_state(L)
	var p := Hints.plan(L, s)
	check(p["ok"] and p["path"].size() == 8, "힌트: 시작에서 최단 풀이 8수")
	var wp := Hints.waypoint(L, s, p["path"])
	check(wp["key"] == "water" and wp["target"] == Vector2i(5, 1) and wp["steps"] == 4, "힌트: 처음 중요한 행동(물 채우기)에서 멈춤 (got %s %d)" % [wp["key"], wp["steps"]])
	var s_mid = Rules.step(L, Rules.step(L, Rules.step(L, Rules.step(L, Rules.step(L, s, 1, false), 1, false), 1, false), 1, false), 1, false)
	var wp_mid := Hints.waypoint(L, s_mid, Hints.plan(L, s_mid)["path"])
	check(wp_mid["key"] == "exit", "힌트: 물을 채운 뒤엔 배수구까지 (got %s)" % wp_mid["key"])
	var s2 = Rules.step(L, s, 1, false)
	var wp2 := Hints.waypoint(L, s2, Hints.plan(L, s2)["path"])
	check(wp2["key"] == "water" and wp2["target"] == Vector2i(5, 1), "힌트: 물 채우기 지점에서 멈춤 (got %s %s)" % [wp2["key"], str(wp2["target"])])
	# 먹물을 써야 하는 지점이면 먹물과 방향
	var L2 = Rules.parse_level({"rules": "octopus", "tubes": 1, "map": [
		"#######",
		"#S...E#",
		"#######"], "guards": [{"type": "aide", "path": [[4, 1]], "facing": 3}]})
	var s3 = Rules.create_state(L2)
	var wp3 := Hints.waypoint(L2, s3, [Rules.THROW + 1, 1])
	check(wp3["key"] == "ink" and wp3["dir"] == 1 and wp3["steps"] == 0, "힌트: 먹물 차례면 먹물 + 방향 (got %s %d)" % [wp3["key"], wp3["dir"]])
	# 막힘: 물에 가다 말고 되돌아와 수분 2로 시작점에 서면 못 나감
	var cur = s
	for a in [1, 1, 3, 3]:
		cur = Rules.step(L, cur, a, false)
	check(not Hints.plan(L, cur)["ok"], "힌트: 막힌 자리면 풀이 없음")
	# 나눠 풀기: 조금씩 돌려도 한 번에 푼 것과 같은 길이, 기억한 결과는 바로 나옴
	var big: Dictionary = level_by_id("o6f-ink-review")  # 상태가 많아 여러 번에 나뉘는 방
	var Lb = Rules.parse_level(big)
	var sb = Rules.create_state(Lb)
	Hints.clear_cache()
	var job := Hints.start(Lb, sb)
	var rounds := 0
	while not Hints.run_states(job, 50):
		rounds += 1
	check(rounds > 1 and job["result"]["ok"] and job["result"]["path"].size() == int(big["par"]),
		"힌트: 여러 번에 나눠 풀어도 최단 (%d번)" % rounds)
	check(Hints.start(Lb, sb)["done"], "힌트: 같은 상태는 기억해 둔 결과로 바로")
	var mid = Rules.step(Lb, sb, job["result"]["path"][0], false)
	var again := Hints.start(Lb, mid)
	check(again["done"] and again["result"]["path"].size() == job["result"]["path"].size() - 1,
		"힌트: 풀이 위의 다음 상태도 바로 (남은 풀이)")


func test_events() -> void:
	var L = Rules.parse_level({"map": ["#######", "#SR...#", "#....E#", "#######"], "guards": []})
	var s = Rules.create_state(L)
	var n = Rules.step(L, s, 1, true)
	var ev := Events.diff(L, s, n)
	check(Events.has(ev, "move") and Events.has(ev, "pool"), "웅덩이 이벤트")
	var m = Rules.step(L, n, 1, true)
	check(Events.has(Events.diff(L, n, m), "stamp"), "발자국 이벤트")


# 방 번호로 저장하던 예전 저장이 새 순서에서도 같은 방에서 이어지는지
func test_old_saves() -> void:
	var ids := {}
	for d in Levels.all() + Levels.hard():
		check(not ids.has(d["id"]), "방 id '%s' 는 하나뿐" % d["id"])
		ids[d["id"]] = true
	for id in OldOrder.IDS:
		check(ids.has(OldOrder.current(id)), "예전 방 '%s' 가 남아 있거나 이어받은 방이 있음" % id)
	for id in OldOrder.REPLACED:
		check(not ids.has(id), "바뀐 방 '%s' 의 예전 id 는 다시 쓰지 않음" % id)
	for skin in preload("res://src/game/skins.gd").LIST:
		if skin.get("need", [""])[0] == "room":
			check(ids.has(skin["need"][1]), "스킨 '%s' 를 여는 방이 있음" % skin["id"])
	var none := func(_id): return 0
	var all3 := func(_id): return 3
	check(OldOrder.resume_id(0, none) == "o0a-first", "예전 저장: 처음이면 첫 방 (got %s)" % OldOrder.resume_id(0, none))
	check(OldOrder.resume_id(14, none) == "o2-observe", "예전 저장: 15번을 못 깼으면 그 방 (got %s)" % OldOrder.resume_id(14, none))
	check(OldOrder.resume_id(14, all3) == "o2d-lure-corner", "예전 저장: 깼으면 예전 순서의 다음 방")
	check(OldOrder.resume_id(4, all3) == "o1a-cam-show", "예전 저장: 뒤로 옮긴 08번 수조를 깼어도 카메라 방을 건너뛰지 않음")
	check(OldOrder.resume_id(999, none) == "", "예전 저장: 없는 번호")


# 도전 방: UI 와 맺은 약속 (hard() 는 쉬운 것부터, needStars 는 별 합계)
func test_hard_rooms() -> void:
	var hard := Levels.hard()
	check(hard.size() == 8, "도전 방 8개 (got %d)" % hard.size())
	var main_ids := {}
	for d in Levels.all():
		main_ids[d["id"]] = true
	var par := 0
	for i in hard.size():
		var d: Dictionary = hard[i]
		check(typeof(d.get("needStars")) == TYPE_INT and d["needStars"] == 30 * (i + 1), "도전 방 %d 별 %d개 (got %s)" % [i + 1, 30 * (i + 1), str(d.get("needStars"))])
		check(not main_ids.has(d["id"]), "도전 방 '%s' 는 본편 목록에 없음" % d["id"])
		check(int(d["par"]) >= par, "도전 방은 쉬운 것부터: '%s'" % d["id"])
		check(not d.get("allowStill", false), "도전 방 '%s' 에 서 있기만 하는 연구원 없음" % d["id"])
		par = int(d["par"])
	check(int(hard[-1]["needStars"]) <= Levels.all().size() * 3, "본편 별만 모아도 마지막 도전 방이 열림")


## 모으기: 깬 방·별로 스킨과 도전 방이 열린다 (progress.gd)
func test_progress() -> void:
	var Progress := preload("res://src/game/progress.gd")
	var st = preload("res://src/ui/save_store.gd").new()
	st.readonly = true  # 진짜 저장은 건드리지 않는다
	st.cfg = ConfigFile.new()
	var rooms := Levels.all()
	var open := func(): return Progress.snapshot(st)["skins"].map(func(e): return e["id"])
	check(open.call() == ["classic"], "새 저장: 기본 08만 열림 (got %s)" % [open.call()])
	check(Progress.snapshot(st)["hard"].is_empty(), "새 저장: 도전 방은 모두 잠김")
	for k in 4:
		st.set_best(rooms[k]["id"], 1)
	st.set_setting("skin", "dumbo")
	check(Progress.equipped(st) == "classic", "고른 스킨이 잠겨 있으면 기본")
	var before := Progress.snapshot(st)
	st.set_best(rooms[4]["id"], 1)
	var news := Progress.news(st, before)
	check(news["skins"].map(func(e): return e["id"]) == ["dumbo"] and news["hard"].is_empty(), "5번째 방을 깨면 덤보문어만 새로 열림")
	check(Progress.equipped(st) == "dumbo", "열리면 입을 수 있음")
	st.set_best(rooms[4]["id"], 3)
	check(Progress.totals(st) == {"rooms": 5, "stars": 7}, "같은 방을 다시 깨면 방 수는 그대로, 별은 늘어난 만큼")
	# 예전 저장: 지갑에 있던 스킨은 그대로
	st.cfg.set_value("wallet", "skins", ["takoyaki"])
	check("takoyaki" in open.call() and not "chef" in open.call(), "예전에 받은 스킨은 그대로 보유")
	# 도전 방: 별 수를 채우면 열리고, 거기서 얻은 별도 센다
	var need := Progress.hard_need(0)
	for d in rooms:
		if Progress.totals(st)["stars"] < need:
			check(not Progress.hard_open(st, 0), "별이 모자라면 도전 방 잠김")
			st.set_best(d["id"], 3)
	check(Progress.hard_open(st, 0), "별 %d개면 첫 도전 방 열림" % need)
	var stars: int = Progress.totals(st)["stars"]
	st.set_best(Levels.hard()[0]["id"], 2)
	check(Progress.totals(st)["stars"] == stars + 2, "도전 방 별도 합계에 들어감")
	# 다 깨면 다이아 스킨 말고는 다 열린다 (조건이 방·별 수보다 크지 않음)
	for d in rooms + Levels.hard():
		st.set_best(d["id"], 3)
	var shut := preload("res://src/game/skin_table.gd").LIST.filter(func(e): return not Progress.owns(st, e))
	check(shut.map(func(e): return e["id"]) == ["golden"], "다 깨면 황금 문어만 남음 (got %s)" % [shut.map(func(e): return e["id"])])
	check(Progress.snapshot(st)["hard"].size() == Levels.hard().size(), "별을 다 모으면 도전 방이 모두 열림")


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
		for line in def.get("talk", []):
			check(String(line).length() <= 25, "문어 %d번 방 대사 25자 이하: %s" % [i + 1, line])
		var s = play(L, path)
		check(s != null and s.status == "win", "문어 %d번 방 문서 해답 재생 → win" % (i + 1))
		var r: Dictionary = Rules.solve(L, 70, 4000000)
		check(r["ok"] and r["path"].size() == par, "문어 %d번 방 솔버 최소 수 = %d (got %s)" % [i + 1, par, str(r.get("path", []).size())])
	# 요소마다 처음 소개하는 방이 하나씩 있고, 그 방에는 따라 하기 안내(guide)가 있다
	var taught := {}
	for def in Levels.all():
		if def.has("teach"):
			check(not taught.has(def["teach"]), "teach '%s' 는 한 방에서만 처음 소개" % def["teach"])
			taught[def["teach"]] = true
			# 이미 배운 요소를 조금 넓히는 방(자국 세기 = 자국 유인의 연장)은 화살표 없이 스스로 풀게 한다
			# (2026-12-01 사용자: "흔적 보고 따라가는 건 전 방에서 알려 줬으니 알아서 하게")
			# 호스로 자국 지우기 = 호스 + 자국 유인을 합친 것이라 마찬가지로 스스로 풀게 한다
			var self_try: bool = def["teach"] in ["trail_strength", "hose_erase"]
			check(def.get("tutorial", false) and (def.has("guide") != self_try), "teach 방 '%s' 는 tutorial + guide (스스로 풀기 방은 guide 없음)" % def["title"])
	for id in ["move", "water", "camera", "researcher", "wait_water", "trail_lure", "trail_strength",
			"cart_push", "cart_block", "ink_blind", "ink_bait", "claw", "shock", "ice", "hose", "hose_erase"]:
		check(taught.has(id), "요소 '%s' 를 소개하는 방이 있음" % id)
	# 검증용 키: 대기 불가, 먹물 자국·눈가림 없음
	var vd := {"rules": "octopus", "tubes": 1, "map": ["#######", "#S...E#", "#######"],
		"guards": [{"type": "guard", "x": 3, "y": 1, "facing": 0}]}
	var vL = Rules.parse_level(vd.merged({"noWait": true}))
	check(Rules.step(vL, Rules.create_state(vL), Rules.WAIT, true) == null, "noWait: 대기 불가")
	vL = Rules.parse_level(vd.merged({"inkNoTrail": true, "inkNoBlind": true}))
	var vs = Rules.step(vL, Rules.create_state(vL), 5 + 1, true)
	check(vs != null and vs.paint.is_empty() and vs.guards[0].blind == 0, "inkNoTrail/inkNoBlind: 자국·실명 없음")
	vL = Rules.parse_level(vd)
	vs = Rules.step(vL, Rules.create_state(vL), 5 + 1, true)
	check(not vs.paint.is_empty() and vs.guards[0].blind > 0, "기본 먹물: 자국과 실명")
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
	# 오래된 last 는 따라간 적 없음과 같은 키 (안 그러면 기다리기만 해도 상태가 끝없이 늘어 탐색이 안 끝남)
	var Lk = Rules.parse_level({"rules": "octopus", "map": ["#######", "#S~...#", "####.E#", "#######"],
		"guards": [{"type": "aide", "path": [[4, 1], [5, 1]]}]})
	var k1 = Rules.create_state(Lk)
	var k2 = Rules.create_state(Lk)
	k1.turn = 40
	k2.turn = 60
	k1.guards[0].last = 20
	k2.guards[0].last = 20
	check(Rules.state_key(k1) == Rules.state_key(k2), "상태 키: 오래 전에 따라간 자국은 같은 상태")
	k2.guards[0].last = 59
	check(Rules.state_key(k1) != Rules.state_key(k2), "상태 키: 방금 따라간 자국은 다른 상태")


## 구역 끝 컷: 방 번호가 아니라 레벨 데이터의 구역이 바뀌는 곳에서만
func test_area_cuts() -> void:
	var Story = load("res://src/game/story.gd")
	var lv := []
	for d in [["a", "B1"], ["b", "B1"], ["c", "B2"], ["d", "B6"], ["e", "M1"], ["f", "M2"]]:
		lv.append({"id": d[0], "floor": d[1]})
	check(Story.area_cut(lv, "a", 1).is_empty(), "구역 안에서는 컷 없음")
	var cut: Dictionary = Story.area_cut(lv, "b", 2)
	check(cut.get("from") == "B1" and cut.get("to") == "B2", "구역이 바뀌면 컷")
	check(Story.area_cut(lv, "d", 4).is_empty(), "챕터가 바뀌면 컷 없음 (엔딩이 있음)")
	check(Story.area_cut(lv, "hard_room", 2).is_empty(), "본편 순서에 없는 방은 컷 없음")
	check(Story.area_cut(lv, "f", 6).is_empty(), "다음 방이 없으면 컷 없음")
	check(Story.AREA_CUTS.size() == 9, "구역 끝 컷 9개")
	for k in Story.AREA_CUTS:
		check(String(Story.AREA_CUTS[k]["text"]).length() <= 25, "%s 컷 대사 25자 안쪽" % k)
