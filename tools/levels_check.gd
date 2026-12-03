# 모든 레벨 솔버 검증 (docs/03-LEVELS.md 2절)
# 실행: godot --headless --path . -s res://tools/levels_check.gd
extends SceneTree

const Rules = preload("res://src/core/rules.gd")
const Levels = preload("res://src/levels/index.gd")

const MAX_DEPTH := 70
const MAX_STATES := 4000000
# 방해 요소(적·감전)는 없애도 풀린다. 대신 없애면 par 가 줄어야 의미가 있다
const RELAXED := ["enemy", "shock"]
# 도움 요소: 없애도 풀릴 수 있다. 대신 없애면 par 가 **늘거나** 못 풀어야 의미가 있다.
# hose_erase: 자국은 길어야 4턴이고 연구원은 문어와 같은 속도라, 자국을 안 지워도 어디선가
# 기다려서 마르게 하면 거의 늘 풀린다 (생성기·템플릿 3만여 개 중 엄격히 필수인 방 0개, 명세 15-3).
const HELPFUL := ["hose_erase"]
# 세 세션 공통 teach id (그 방이 처음 소개하는 요소)
const TEACH_IDS := ["move", "water", "camera", "researcher", "wait_water", "trail_lure", "trail_strength",
	"cart_push", "cart_block", "ink_blind", "ink_bait", "claw", "shock", "ice", "hose", "hose_erase"]


func _init() -> void:
	var t_all := Time.get_ticks_msec()
	var failed := 0
	var all := Levels.all() + Levels.hard()
	# 개발용: -- json=경로 로 후보 방(JSON 배열)만 검사한다
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("json="):
			all = JSON.parse_string(FileAccess.get_file_as_string(arg.substr(5)))
	for i in all.size():
		var def: Dictionary = all[i]
		var L = Rules.parse_level(def)
		var t0 := Time.get_ticks_msec()
		var r: Dictionary = Rules.solve(L, MAX_DEPTH, MAX_STATES)
		var ms := Time.get_ticks_msec() - t0
		var head := "%2d. %s %s" % [i + 1, def["floor"], def["title"]]
		if not r["ok"]:
			print("FAIL %s: 풀리지 않음 (%s, 상태 %d)" % [head, "한도 초과" if r["overflow"] else "해 없음", r["states"]])
			failed += 1
			continue
		var path: Array = r["path"]
		var par := path.size()
		var line := "%s  par %d  (%d ms, 상태 %d)  %s" % [head, par, ms, r["states"], Rules.path_to_string(path)]
		var ok := true
		if int(def.get("par", -1)) != par:
			line += "\n     FAIL par 불일치: 레벨 %s, 솔버 %d" % [str(def.get("par")), par]
			ok = false
		# 따라 하기 안내(guide)는 이기는 풀이여야 한다
		if def.has("guide"):
			var gs = Rules.create_state(L)
			for a in Rules.parse_path(def["guide"]):
				if gs == null:
					break
				gs = Rules.step(L, gs, a, false)
			if gs == null or gs.status != "win":
				line += "\n     FAIL guide 를 따라 해도 못 이김"
				ok = false
		# 문어 규칙: 한 칸 경로 연구원(상인·고양이)은 서 있기만 해서 고장 난 것처럼 보인다.
		# 정말 세워 둬야 하면 "allowStill": true, 아니면 좌판 주인(카메라)을 쓴다 (2026-12-02 플레이 테스트)
		if String(def.get("rules", "")) == "octopus" and not def.get("allowStill", false):
			for gd in def.get("guards", []):
				if gd["type"] == "aide" and gd["path"].size() < 2:
					line += "
     FAIL 한 칸 경로 연구원 (%s): 움직이지 않음" % str(gd["path"][0])
					ok = false
		# 순찰로가 다른 적·카트에 막혀 제자리에 멈춘 연구원도 같은 문제다 (76번 상인이 좌판 주인 칸에 막혀 있었음)
		if L.octo and not def.get("allowStill", false):
			for gi in stuck_patrols(L):
				line += "
     FAIL 순찰로가 막혀 다 돌지 못하는 연구원: %s" % str(L.paths[gi])
				ok = false
		if def.has("teach") and not TEACH_IDS.has(def["teach"]):
			line += "\n     FAIL 모르는 teach id '%s'" % def["teach"]
			ok = false
		# 메카닉 필수 검사
		var mechs: Array = def.get("requires", []).duplicate()
		if mechs.has("statue"):
			mechs.append("push")  # 카트 방은 카트를 실제로 밀어야 풀려야 한다 (가만히 있는 카트만 쓰면 안 됨)
		for mech in mechs:
			var vr: Dictionary = Rules.solve(Rules.parse_level(variant(def, mech)), MAX_DEPTH, MAX_STATES)
			if HELPFUL.has(mech):
				if vr["ok"] and vr["path"].size() <= par:
					line += "
     FAIL '%s' 가 없어도 par 그대로 (%d)" % [mech, vr["path"].size()]
					ok = false
				else:
					line += "
     ok   '%s' 없으면 %s" % [mech, ("%d수" % vr["path"].size()) if vr["ok"] else "못 품"]
				continue
			if RELAXED.has(mech):
				# 방해 요소: 없애면 더 쉬워야(최소 수가 줄거나 원래 방만 못 풀거나) 그 요소가 의미 있다
				if vr["ok"] and vr["path"].size() >= par:
					line += "\n     FAIL '%s' 가 없어도 par 그대로 (%d)" % [mech, vr["path"].size()]
					ok = false
				else:
					line += "\n     ok   '%s' 없으면 %s" % [mech, ("%d수" % vr["path"].size()) if vr["ok"] else "판정 불가"]
				continue
			if vr["ok"]:
				line += "\n     FAIL '%s' 없이도 풀림: %s" % [mech, Rules.path_to_string(vr["path"])]
				ok = false
			elif vr["overflow"]:
				line += "\n     WARN '%s' 변형 검사가 한도에 걸림 (판정 불가)" % mech
			else:
				line += "\n     ok   '%s' 없으면 못 품" % mech
		# 너무 쉬운지 (경고만, 튜토리얼 제외)
		if not def.get("tutorial", false):
			var dist := shortest_walk(L)
			if dist >= 0 and par <= dist + 2:
				line += "\n     WARN par %d ≤ 출구 최단거리 %d + 2" % [par, dist]
		print(("ok   " if ok else "FAIL ") + line)
		if not ok:
			failed += 1
	print("")
	if failed:
		print("결과: %d개 중 %d개 실패" % [all.size(), failed])
	else:
		print("결과: %d개 모두 통과" % all.size())
	print("(%.1f초)" % ((Time.get_ticks_msec() - t_all) / 1000.0))
	quit(1 if failed else 0)


## 문어 없이 적만 움직여 봤을 때 순찰로의 칸을 다 밟지 못하는 연구원 번호들
static func stuck_patrols(L) -> Array:
	var s = Rules.create_state(L)
	var seen: Array = []
	for g in s.guards:
		seen.append({})
	for t in 16:
		for k in s.guards.size():
			var g = s.guards[k]
			seen[k][Vector2i(g.x, g.y)] = true
			if g.type == "aide":
				Rules._aide_act(L, s, g, k)
		s.turn += 1
	var out: Array = []
	for k in s.guards.size():
		if s.guards[k].type == "aide" and seen[k].size() < L.paths[k].size():
			out.append(k)
	return out


static func variant(def: Dictionary, mech: String) -> Dictionary:
	var v := def.duplicate(true)
	var repl := ""
	match mech:
		"footprints":
			v["startColor"] = null
			repl = "YRBW"
		"wash":
			repl = "W"
		"red":
			repl = "R"
		"blue":
			repl = "B"
		"yellow":
			repl = "Y"
		"tube":
			v["tubes"] = 0
		"statue":
			repl = "O"
		"push":  # 카트를 못 밀면(제자리 벽) 못 풀어야 함. requires 에 statue 가 있으면 저절로 검사
			v["cartFixed"] = true
		"water":  # 문어 규칙: 물 칸을 바닥으로
			repl = "~"
		"lure":  # 문어 규칙: 물자국이 전혀 안 남으면 못 풀어야 함
			v["trailOverride"] = 0
		"dry_timing":  # 문어 규칙: 늘 흠뻑 젖어 있으면(자국 4턴) 못 풀어야 함
			v["trailOverride"] = 4
		"wet_timing":  # 문어 규칙: 늘 촉촉(자국 2턴)이면 못 풀어야 함 (오래 남는 자국이 필수)
			v["trailOverride"] = 2
		"ink_bait":  # 먹물 자국이 안 남으면 못 풀어야 함 (먹물 미끼가 필수)
			v["inkNoTrail"] = true
		"ink_blind":  # 먹물이 눈을 못 가리면 못 풀어야 함
			v["inkNoBlind"] = true
		"wait":  # 대기를 못 하면 못 풀어야 함
			v["noWait"] = true
		"hose":  # 어시장: 호스를 모두 뺀다 (호스 물이 필수인지)
			v["hoses"] = []
		"hose_erase":  # 어시장: 호스가 자국을 안 지우면 못 풀어야 함
			v["hoseNoErase"] = true
		"ice":  # 어시장: 얼음 진열대를 바닥으로
			repl = "I"
		"enemy":  # 적을 모두 뺀다 (RELAXED)
			v["guards"] = []
		"shock":  # 감전 없음 (RELAXED)
			v["noShock"] = true
	if repl != "":
		var m: Array = []
		for row in v["map"]:
			var r := String(row)
			for ch in repl:
				r = r.replace(ch, ".")
			m.append(r)
		v["map"] = m
	return v


static func shortest_walk(L) -> int:
	var start: Vector2i = L.start
	var dist := {start: 0}
	var q: Array[Vector2i] = [start]
	while not q.is_empty():
		var p: Vector2i = q.pop_front()
		if Rules.tile_at(L, p.x, p.y) == "E":
			return dist[p]
		for d in 4:
			var n := Vector2i(p.x + Rules.DX[d], p.y + Rules.DY[d])
			if Rules.tile_at(L, n.x, n.y) != "#" and not dist.has(n):
				dist[n] = dist[p] + 1
				q.append(n)
	return -1
