extends SceneTree
# 문어 버전 연구원 방 후보를 무작위로 만들고 솔버로 거른다 (개발용).
# 실행: godot --headless --path . -s res://tools/gen_octo_rooms.gd -- <seed>
# 조건: 풀림, par 12~26, 물자국이 없으면 못 풂(lure). 출력된 방은 사람이 보고 다듬은 뒤 levels_check 로 다시 검증한다.
const Rules = preload("res://src/core/rules.gd")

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


func make() -> Dictionary:
	var g := carve()
	var fl := floors(g)
	fl.shuffle()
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
	dirs.shuffle()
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


func solve(def: Dictionary) -> Dictionary:
	return Rules.solve(Rules.parse_level(def), 45, 300000)


func _init() -> void:
	rng.seed = int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 1
	var found := 0
	for it in 6000:
		var def := make()
		if def.is_empty():
			continue
		var r := solve(def)
		if not r["ok"]:
			continue
		var par: int = r["path"].size()
		if par < 12 or par > 26:
			continue
		var v := def.duplicate(true)
		v["trailOverride"] = 0
		var rl := solve(v)
		if rl["ok"] or rl.get("overflow", false):
			continue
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
	print("done ", found)
	quit()
