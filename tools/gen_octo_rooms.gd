extends SceneTree
# 문어 버전 연구원 방 후보를 무작위로 만들고 솔버로 거른다 (개발용).
# 실행: godot --headless --path . -s res://tools/gen_octo_rooms.gd -- <seed>
# 조건: 풀림, par 12~26, 물자국이 없으면 못 풂(lure). 출력된 방은 사람이 보고 다듬은 뒤 levels_check 로 다시 검증한다.
# 속도: 싼 검사부터 한다. 출구까지 걸어서 못 가는 방은 솔버 전에 버리고,
# 적을 뺀 방(상태가 위치·수분뿐)이 26수 안에 안 풀리면 버린다. 다음은 lure 변형(물자국 없음)인데,
# 자국이 없으면 상태가 적어 금방 끝나고 대부분 여기서 걸러진다. 원래 방은 마지막에 par 상한(26수)까지만 찾는다.
const Rules = preload("res://src/core/rules.gd")
const PAR_MIN := 12
const PAR_MAX := 26

var rng := RandomNumberGenerator.new()
const W := 7
const H := 9


func carve() -> Array:
	# 미로 비슷하게: 벽으로 채우고 무작위 걷기로 길을 판다
	var g: Array = []
	for y in H:
		var row: Array = []
		for x in W:
			row.append("#")
		g.append(row)
	var p := Vector2i(1 + rng.randi() % (W - 2), 1 + rng.randi() % (H - 2))
	var cells := 0
	var target := rng.randi_range(16, 24)
	var d := rng.randi() % 4
	var guard := 0
	while cells < target and guard < 2000:
		guard += 1
		if g[p.y][p.x] == "#":
			g[p.y][p.x] = "."
			cells += 1
		if rng.randf() < 0.35:
			d = rng.randi() % 4
		var n := p + Vector2i(Rules.DX[d], Rules.DY[d])
		if n.x >= 1 and n.y >= 1 and n.x < W - 1 and n.y < H - 1:
			p = n
	return g


func floors(g: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in H:
		for x in W:
			if g[y][x] == ".":
				out.append(Vector2i(x, y))
	return out


## 전역 랜덤 대신 시드를 쓰는 rng 로 섞는다 (같은 시드 = 같은 결과)
func shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


func make() -> Dictionary:
	var g := carve()
	var fl := floors(g)
	shuffle(fl)
	if fl.size() < 14:
		return {}
	var s: Vector2i = fl[0]
	var e: Vector2i = fl[1]
	if absi(s.x - e.x) + absi(s.y - e.y) < 6:
		return {}
	g[s.y][s.x] = "S"
	g[e.y][e.x] = "E"
	var nw := rng.randi_range(1, 3)
	for i in nw:
		var wp: Vector2i = fl[2 + i]
		g[wp.y][wp.x] = "~"
	# 연구원: 바닥 칸에서 직선 순찰 경로 (길이 1~4)
	var gp: Vector2i = fl[6]
	var dirs := [0, 1, 2, 3]
	shuffle(dirs)
	var path: Array = [[gp.x, gp.y]]
	var dd: int = dirs[0]
	var want := rng.randi_range(1, 4)
	var c := gp
	for i in want - 1:
		var n := c + Vector2i(Rules.DX[dd], Rules.DY[dd])
		if g[n.y][n.x] != ".":
			break
		path.append([n.x, n.y])
		c = n
	var gd := {"type": "aide", "path": path}
	if path.size() == 1:
		gd["facing"] = rng.randi() % 4
	var m: Array = []
	for row in g:
		m.append("".join(row))
	return {"rules": "octopus", "map": m, "guards": [gd]}


func solve(def: Dictionary, depth := 45, states := 300000) -> Dictionary:
	return Rules.solve(Rules.parse_level(def), depth, states)


## 벽만 보고 출구까지 걷는 최단 거리 (적·물 무시). 못 가면 -1
func walk_dist(def: Dictionary) -> int:
	var L = Rules.parse_level(def)
	var dist := {L.start: 0}
	var q: Array[Vector2i] = [L.start]
	var head := 0
	while head < q.size():
		var p: Vector2i = q[head]
		head += 1
		if Rules.tile_at(L, p.x, p.y) == "E":
			return dist[p]
		for d in 4:
			var n := Vector2i(p.x + Rules.DX[d], p.y + Rules.DY[d])
			if Rules.tile_at(L, n.x, n.y) != "#" and not dist.has(n):
				dist[n] = dist[p] + 1
				q.append(n)
	return -1


func _init() -> void:
	rng.seed = int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 1
	var t_start := Time.get_ticks_msec()
	var found := 0
	var tried := 0
	var stats := {"walk": 0, "free": 0, "solve": 0, "par": 0, "lure": 0}
	var ms_free := 0
	var ms_solve := 0
	var ms_lure := 0
	for it in 6000:
		var def := make()
		if def.is_empty():
			continue
		tried += 1
		var wd := walk_dist(def)
		if wd < 0 or wd > PAR_MAX:
			stats["walk"] += 1
			continue
		# 적 없는 변형: 적은 방해만 하므로(시야·길막기) 적이 없어도 26수 안에 못 나가면 원래 방도 못 푼다.
		# 상태가 위치·수분뿐이라 아주 싸다. 말라 버리는 방이 대부분 여기서 걸러진다
		var v0 := def.duplicate(true)
		v0["guards"] = []
		v0["trailOverride"] = 0  # 적이 없으면 물자국은 아무 영향이 없다. 끄면 상태가 크게 준다
		var t0 := Time.get_ticks_msec()
		var r0 := solve(v0, PAR_MAX)
		ms_free += Time.get_ticks_msec() - t0
		if not r0["ok"]:
			stats["free"] += 1
			continue
		# lure 변형(물자국 없음)을 먼저 본다. 자국이 없으면 상태 공간이 작아서 '안 풀림' 증명도 싸다.
		# 이 변형으로 풀리면 물자국 미끼가 필요 없는 방이니 버린다
		var v := def.duplicate(true)
		v["trailOverride"] = 0
		t0 = Time.get_ticks_msec()
		var rl := solve(v)
		ms_lure += Time.get_ticks_msec() - t0
		if rl["ok"] or rl.get("overflow", false):
			stats["lure"] += 1
			continue
		# 원래 방은 par 상한까지만 찾는다. 그보다 길면 어차피 버리는 방
		t0 = Time.get_ticks_msec()
		var r := solve(def, PAR_MAX)
		ms_solve += Time.get_ticks_msec() - t0
		if not r["ok"]:
			stats["solve"] += 1
			continue
		var par: int = r["path"].size()
		if par < PAR_MIN:
			stats["par"] += 1
			continue
		# 아래는 참고 정보 출력용. 통과한 방에만 돈다
		var v2 := def.duplicate(true)
		v2["guards"] = []
		var rg := solve(v2)
		var v3 := def.duplicate(true)
		var m3: Array = []
		for row in v3["map"]:
			m3.append(String(row).replace("~", "."))
		v3["map"] = m3
		var rw := solve(v3)
		var v4 := def.duplicate(true)
		v4["trailOverride"] = 4
		var rs := solve(v4)
		print("---- par %d  noGuardPar %s  needsWater %s  soakedOk %s" % [par, str(rg["path"].size()) if rg["ok"] else "x", str(not rw["ok"]), str(rs["ok"])])
		print("  ", Rules.path_to_string(r["path"]))
		print("  ", JSON.stringify(def))
		found += 1
		if found >= 12:
			break
	print("done %d  (후보 %d, 탈락: 걸어서 못 감 %d, 적 없어도 못 나감 %d, lure 불필요 %d, 26수 안에 안 풀림 %d, par<%d %d)  %d ms (적 없는 변형 %d, lure 변형 %d, 원래 방 풀기 %d)" % [
		found, tried, stats["walk"], stats["free"], stats["lure"], stats["solve"], PAR_MIN, stats["par"], Time.get_ticks_msec() - t_start, ms_free, ms_lure, ms_solve])
	quit()
