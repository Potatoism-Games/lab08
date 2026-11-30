# 모든 레벨 솔버 검증 (docs/03-LEVELS.md 2절)
# 실행: godot --headless --path . -s res://tools/levels_check.gd
extends SceneTree

const Rules = preload("res://src/core/rules.gd")
const Levels = preload("res://src/levels/index.gd")

const MAX_DEPTH := 70
const MAX_STATES := 4000000


func _init() -> void:
	var failed := 0
	var all := Levels.all() + Levels.hard()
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
		# 메카닉 필수 검사
		for mech in def.get("requires", []):
			var vr: Dictionary = Rules.solve(Rules.parse_level(variant(def, mech)), MAX_DEPTH, MAX_STATES)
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
	quit(1 if failed else 0)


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
		"water":  # 문어 규칙: 물 칸을 바닥으로
			repl = "~"
		"lure":  # 문어 규칙: 물자국이 전혀 안 남으면 못 풀어야 함
			v["trailOverride"] = 0
		"dry_timing":  # 문어 규칙: 늘 흠뻑 젖어 있으면(자국 4턴) 못 풀어야 함
			v["trailOverride"] = 4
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
