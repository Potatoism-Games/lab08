extends SceneTree
# 문어 버전 방 후보를 무작위로 만들고 솔버로 거른다 (개발용).
# 실행: godot --headless --path . -s res://tools/gen_octo_rooms.gd -- seed=7 need=lure guards=1 carts=0 n=12 iters=6000
#   need: 쉼표로 여러 개. 그 메카닉이 없으면 못 풀어야 통과
#     lure        물자국이 안 남으면 못 풂 (유인 필수)
#     dry_timing  늘 흠뻑 젖어 있으면 못 풂 (말라 갈 때 지나가기 필수)
#     statue      카트를 빼면 못 풂
#     water       물 칸을 바닥으로 바꾸면 못 풂 (거의 항상 참이라 기본으로는 안 씀)
#   guards: 연구원 수, carts: 카트 수, cams: 감시 카메라 수, ink: 먹물 수
#     tube        먹물이 없으면 못 풂
#     ink_bait    먹물 자국이 안 남으면 못 풂, ink_blind  먹물이 눈을 못 가리면 못 풂
#     wait        대기를 못 하면 못 풂, wet_timing  늘 촉촉(자국 2턴)이면 못 풂
#     enemy       적을 빼면 par 가 줄어야 함 (적이 실제로 방해하는지)
#   noback=1 이면 풀이에 바로 되돌아가기(→← 등)가 있는 방은 버린다
# 출력된 방은 사람이 보고 다듬은 뒤 levels_check 로 다시 검증한다.
# 속도: 싼 검사부터 한다. 출구까지 걸어서 못 가는 방은 솔버 전에 버리고,
# 적을 뺀 방(상태가 위치·수분뿐)이 par 상한 안에 안 풀리면 버린다. 그다음 need 변형, 마지막에 원래 방.
const Rules = preload("res://src/core/rules.gd")
const Check = preload("res://tools/levels_check.gd")

var rng := RandomNumberGenerator.new()
var W := 7
var H := 9
var PAR_MIN := 12
var PAR_MAX := 26
var EXTRA := {}  # 실험용 규칙 수치 (maxWater, trailTable, splash)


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
	var target := rng.randi_range(16, 26)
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


func make(n_guards: int, n_carts: int, n_cams := 0, n_ink := 0) -> Dictionary:
	var g := carve()
	var fl := floors(g)
	shuffle(fl)
	if fl.size() < 12 + n_guards * 2 + n_carts + n_cams:
		return {}
	var s: Vector2i = fl[0]
	var e: Vector2i = fl[1]
	if absi(s.x - e.x) + absi(s.y - e.y) < 6:
		return {}
	g[s.y][s.x] = "S"
	g[e.y][e.x] = "E"
	var k := 2
	var nw := rng.randi_range(1, 3)
	for i in nw:
		var wp: Vector2i = fl[k]
		k += 1
		g[wp.y][wp.x] = "~"
	for i in n_carts:
		var cp: Vector2i = fl[k]
		k += 1
		g[cp.y][cp.x] = "O"
	var guards: Array = []
	for gi in n_guards:
		# 연구원: 바닥 칸에서 직선 순찰 경로 (길이 1~4)
		var gp: Vector2i = fl[k]
		k += 1
		if g[gp.y][gp.x] != ".":
			return {}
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
		guards.append(gd)
	for ci in n_cams:
		# 감시 카메라: 제자리에서 매 턴 시계방향으로 돈다
		var cp: Vector2i = fl[k]
		k += 1
		if g[cp.y][cp.x] != ".":
			return {}
		guards.append({"type": "guard", "x": cp.x, "y": cp.y, "facing": rng.randi() % 4})
	var m: Array = []
	for row in g:
		m.append("".join(row))
	var def := {"rules": "octopus", "map": m, "guards": guards}
	if n_ink > 0:
		def["tubes"] = n_ink
	def.merge(EXTRA, true)
	# 시작하자마자 시야 안이면 불공평하니 버린다
	var L = Rules.parse_level(def)
	if Rules.seen_by(L, Rules.create_state(L)) >= 0:
		return {}
	return def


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


static func variant(def: Dictionary, mech: String) -> Dictionary:
	return Check.variant(def, mech)


static func has_backtrack(path: Array) -> bool:
	for i in range(1, path.size()):
		var a: int = path[i - 1]
		var b: int = path[i]
		if a < 4 and b < 4 and (a + 2) % 4 == b:
			return true
	return false


func _init() -> void:
	var args := {"seed": "1", "need": "lure", "guards": "1", "carts": "0", "n": "12", "iters": "6000", "parmin": "12", "parmax": "26", "w": "7", "h": "9"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
		else:
			args["seed"] = a  # 예전 형식: 시드만
	rng.seed = int(args["seed"])
	W = int(args["w"])
	H = int(args["h"])
	PAR_MIN = int(args["parmin"])
	PAR_MAX = int(args["parmax"])
	var needs: PackedStringArray = String(args["need"]).split(",", false)
	# 실험용 수치: maxw=6 trail=0,0,2,2,4,4,4 (수분 0..max 순서) splash=3
	if args.has("maxw"):
		EXTRA["maxWater"] = int(args["maxw"])
	if args.has("trail"):
		var tt: Array = []
		for x in String(args["trail"]).split(",", false):
			tt.append(int(x))
		EXTRA["trailTable"] = tt
	if args.has("splash"):
		EXTRA["splash"] = int(args["splash"])
	if args.has("tvis"):
		EXTRA["trackVision"] = int(args["tvis"])
	if args.has("tspeed"):
		EXTRA["trackSpeed"] = int(args["tspeed"])
	var n_guards := int(args["guards"])
	var n_carts := int(args["carts"])
	var n_cams := int(args.get("cams", "0"))
	var n_ink := int(args.get("ink", "0"))
	var t_start := Time.get_ticks_msec()
	var found := 0
	var tried := 0
	var stats := {"walk": 0, "free": 0, "need": 0, "solve": 0, "par": 0}
	for it in int(args["iters"]):
		var def := make(n_guards, n_carts, n_cams, n_ink)
		if def.is_empty():
			continue
		tried += 1
		var wd := walk_dist(def)
		if wd < 0 or wd > PAR_MAX:
			stats["walk"] += 1
			continue
		# 적 없는 변형: 적은 방해만 하므로 적이 없어도 상한 안에 못 나가면 원래 방도 못 푼다.
		var v0 := def.duplicate(true)
		v0["guards"] = []
		v0["trailOverride"] = 0  # 적이 없으면 물자국은 아무 영향이 없다
		if not solve(v0, PAR_MAX)["ok"]:
			stats["free"] += 1
			continue
		# need 변형: 하나라도 풀리면(또는 판정 불가면) 그 메카닉이 필수가 아니다
		var bad := false
		for mech in needs:
			if Check.RELAXED.has(mech):
				continue
			var rv := solve(variant(def, mech))
			if rv["ok"] or rv.get("overflow", false):
				bad = true
				stats["need_overflow" if not rv["ok"] else "need_ok"] = stats.get("need_overflow" if not rv["ok"] else "need_ok", 0) + 1
				break
		if bad:
			stats["need"] += 1
			continue
		var r := solve(def, PAR_MAX)
		if not r["ok"]:
			stats["solve"] += 1
			continue
		var par: int = r["path"].size()
		if par < PAR_MIN:
			stats["par"] += 1
			continue
		if args.get("noback", "0") == "1" and has_backtrack(r["path"]):
			stats["par"] += 1
			continue
		var relaxed_bad := false
		for mech in needs:
			if Check.RELAXED.has(mech):
				var rr := solve(variant(def, mech), par)
				if rr["ok"] and rr["path"].size() >= par:
					relaxed_bad = true
		if relaxed_bad:
			stats["need"] += 1
			continue
		# 참고 정보: 다른 메카닉도 필수인지
		var also: PackedStringArray = []
		for mech in ["lure", "dry_timing", "statue", "water", "tube"]:
			if needs.has(mech) or (mech == "statue" and n_carts == 0) or (mech == "tube" and n_ink == 0):
				continue
			if not solve(variant(def, mech))["ok"]:
				also.append(mech)
		var rg := solve(variant(def, "lure").merged({"guards": []}, true))
		print("---- par %d  noGuardPar %s  alsoNeeds %s" % [par, str(rg["path"].size()) if rg["ok"] else "x", ",".join(also)])
		print("  ", Rules.path_to_string(r["path"]))
		print("  ", JSON.stringify(def))
		found += 1
		if found >= int(args["n"]):
			break
	print("need 내역: 풀림 %d, 한도 초과 %d" % [stats.get("need_ok", 0), stats.get("need_overflow", 0)])
	print("done %d  (후보 %d, 탈락: 걸어서 못 감 %d, 적 없어도 못 나감 %d, need 불필요 %d, 상한 안에 안 풀림 %d, par<%d %d)  %d ms" % [
		found, tried, stats["walk"], stats["free"], stats["need"], stats["solve"], PAR_MIN, stats["par"], Time.get_ticks_msec() - t_start])
	quit()
