extends SceneTree
# 문어 버전 방 후보를 무작위로 만들고 솔버로 거른다 (개발용).
# 실행: godot --headless --path . -s res://tools/gen_octo_rooms.gd -- seed=7 need=lure guards=1 carts=0 n=12 iters=6000
#   need: 쉼표로 여러 개. 그 메카닉이 없으면 못 풀어야 통과
#     lure        물자국이 안 남으면 못 풂 (유인 필수)
#     dry_timing  늘 흠뻑 젖어 있으면 못 풂 (말라 갈 때 지나가기 필수)
#     statue      카트를 빼면 못 풂 (push 도 같이 주면 카트를 실제로 밀어야 풂)
#     water       물 칸을 바닥으로 바꾸면 못 풂 (거의 항상 참이라 기본으로는 안 씀)
#   guards: 연구원 수, carts: 카트 수, cams: 감시 카메라 수, ink: 먹물 수
#     tube        먹물이 없으면 못 풂
#     ink_bait    먹물 자국이 안 남으면 못 풂, ink_blind  먹물이 눈을 못 가리면 못 풂
#     wait        대기를 못 하면 못 풂, wet_timing  늘 촉촉(자국 2턴)이면 못 풂
#     enemy       적을 빼면 par 가 줄어야 함 (적이 실제로 방해하는지)
#     hose        호스를 빼면 못 풂, ice  얼음을 바닥으로 하면 못 풂
#     hose_erase  호스가 자국을 안 지우면 par 가 mingain(기본 1) 수 이상 늘어야 함 (도움 요소)
#   ice: 얼음 진열대 칸 수, hoses: 호스 수 (어시장, 명세 15절), pools=0-0: 물웅덩이 수 범위 (기본 1-3)
#   hosenear=1: 호스 물줄기가 연구원 순찰 칸 2칸 안을 지나게 (hose_erase 방 찾기용)
#   maxwait=N: 풀이의 대기 수가 N 보다 많으면 버린다 (호스 기다리기만 하는 방 거르기)
#   market=1: theme market, 연구원 look merchant(또는 look=cat), 카메라 look stall 을 붙여 출력
#   쉬운 연습 방용: cells=10-15 (길 칸 수), dist=4 (시작~출구 최소 거리), maxstates=N (솔버가 펼친 상태가 적은 방만)
#   tanks=N: 집게 방 (유리 수조 N개, 보스 체력 N. 명세 9-B)
#   nolure=1: 최단 풀이가 자국 유인에 기대지 않는 방만 (유인을 배우기 전 구역용)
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
var EXTRA := {}  # 실험용 레벨 수치 (maxWater)
var POOL_MIN := 1
var POOL_MAX := 3
var N_ICE := 0
var N_HOSES := 0
var N_TANKS := 0
var CELLS_MIN := 16
var CELLS_MAX := 26
var MIN_DIST := 6
var HOSE_NEAR := false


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
	var target := rng.randi_range(CELLS_MIN, CELLS_MAX)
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
	if fl.size() < mini(12, CELLS_MIN) + n_guards * 2 + n_carts + n_cams + N_ICE + N_TANKS - (4 if CELLS_MIN < 16 else 0):
		return {}
	var s: Vector2i = fl[0]
	var e: Vector2i = fl[1]
	if absi(s.x - e.x) + absi(s.y - e.y) < MIN_DIST:
		return {}
	g[s.y][s.x] = "S"
	g[e.y][e.x] = "E"
	var k := 2
	var nw := rng.randi_range(POOL_MIN, POOL_MAX)
	for i in nw:
		var wp: Vector2i = fl[k]
		k += 1
		g[wp.y][wp.x] = "~"
	for i in N_ICE:
		var ip: Vector2i = fl[k]
		k += 1
		g[ip.y][ip.x] = "I"
	for i in n_carts:
		var cp: Vector2i = fl[k]
		k += 1
		g[cp.y][cp.x] = "O"
	for i in N_TANKS:
		var tp: Vector2i = fl[k]
		k += 1
		g[tp.y][tp.x] = "T"
	var boss_at: Vector2i = fl[k] if N_TANKS > 0 else Vector2i.ZERO
	if N_TANKS > 0:
		k += 1
	var guards: Array = []
	for gi in n_guards:
		# 연구원: 바닥 칸에서 직선 순찰 경로 (길이 2~4). 한 칸 경로는 서 있기만 해서
		# 고장 난 것처럼 보이므로 만들지 않는다 (2026-12-02 플레이 테스트, levels_check 도 거름)
		var gp: Vector2i = fl[k]
		k += 1
		if g[gp.y][gp.x] != ".":
			return {}
		var dirs := [0, 1, 2, 3]
		shuffle(dirs)
		var want := rng.randi_range(2, 4)
		var path: Array = []
		for dd in dirs:
			path = [[gp.x, gp.y]]
			var c := gp
			for i in want - 1:
				var n := c + Vector2i(Rules.DX[dd], Rules.DY[dd])
				if g[n.y][n.x] != ".":
					break
				path.append([n.x, n.y])
				c = n
			if path.size() >= 2:
				break
		if path.size() < 2:
			return {}
		var gd := {"type": "aide", "path": path}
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
	if N_TANKS > 0:
		def["boss"] = {"x": boss_at.x, "y": boss_at.y, "hp": N_TANKS}
	if N_HOSES > 0:
		var near := {}
		if HOSE_NEAR:
			# 연구원 순찰 칸 주변 2칸 안을 지나는 호스만 (자국 지우기 방을 찾기 쉽게)
			for gd in guards:
				for q in gd.get("path", []):
					for dy in range(-2, 3):
						for dx in range(-2, 3):
							if absi(dx) + absi(dy) <= 2:
								near[Vector2i(int(q[0]) + dx, int(q[1]) + dy)] = true
		var hoses := make_hoses(g, near)
		if hoses.size() < N_HOSES:
			return {}
		def["hoses"] = hoses
	if n_ink > 0:
		def["tubes"] = n_ink
	def.merge(EXTRA, true)
	# 시작하자마자 시야 안이면 불공평하니 버린다
	var L = Rules.parse_level(def)
	if Rules.seen_by(L, Rules.create_state(L)) >= 0:
		return {}
	# 순찰로가 다른 적·카트에 막힌 방도 버린다 (서 있기만 하는 연구원)
	if not Check.stuck_patrols(L).is_empty():
		return {}
	return def


## 호스: 바닥(벽이 아닌 칸)을 바라보는 벽 칸에 건다. 물줄기가 2칸 이상인 곳만, 같은 벽에 둘은 안 건다
func make_hoses(g: Array, near := {}) -> Array:
	var cand: Array = []
	for y in H:
		for x in W:
			if g[y][x] != "#":
				continue
			for d in 4:
				var run := 0
				var hits := near.is_empty()
				var cx := x + Rules.DX[d]
				var cy := y + Rules.DY[d]
				while cx >= 0 and cy >= 0 and cx < W and cy < H and g[cy][cx] != "#" and g[cy][cx] != "O":
					run += 1
					if near.has(Vector2i(cx, cy)):
						hits = true
					cx += Rules.DX[d]
					cy += Rules.DY[d]
				if run >= 2 and hits:
					cand.append([x, y, d])
	shuffle(cand)
	var out: Array = []
	var used := {}
	for c in cand:
		if out.size() >= N_HOSES:
			break
		var key := Vector2i(c[0], c[1])
		if used.has(key):
			continue
		used[key] = true
		var period := rng.randi_range(2, 4)
		out.append({"x": c[0], "y": c[1], "dir": c[2], "period": period, "phase": rng.randi() % period})
	return out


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
	# 실험용 수치: maxw=4 (최대 수분)
	if args.has("maxw"):
		EXTRA["maxWater"] = int(args["maxw"])
	if args.has("pools"):
		var pr: PackedStringArray = String(args["pools"]).split("-")
		POOL_MIN = int(pr[0])
		POOL_MAX = int(pr[pr.size() - 1])
	N_ICE = int(args.get("ice", "0"))
	N_HOSES = int(args.get("hoses", "0"))
	N_TANKS = int(args.get("tanks", "0"))
	MIN_DIST = int(args.get("dist", "6"))
	if args.has("cells"):
		var cr: PackedStringArray = String(args["cells"]).split("-")
		CELLS_MIN = int(cr[0])
		CELLS_MAX = int(cr[cr.size() - 1])
	HOSE_NEAR = args.get("hosenear", "0") == "1"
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
		if N_TANKS == 0 and not solve(v0, PAR_MAX)["ok"]:  # 집게 방은 물자국이 있어야 풀리니 이 검사를 건너뜀
			stats["free"] += 1
			continue
		# need 변형: 하나라도 풀리면(또는 판정 불가면) 그 메카닉이 필수가 아니다
		var bad := false
		for mech in needs:
			if Check.RELAXED.has(mech) or Check.HELPFUL.has(mech):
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
		if args.has("maxstates") and int(r["states"]) > int(args["maxstates"]):
			stats["par"] += 1
			continue
		if args.has("maxwait") and r["path"].count(Rules.WAIT) > int(args["maxwait"]):
			stats["par"] += 1
			continue
		# nolure=1: 자국 유인을 배우기 전의 방. 물자국이 안 남아도 같은 수로 풀려야 한다
		if args.get("nolure", "0") == "1" and not solve(variant(def, "lure"), par)["ok"]:
			stats["need"] += 1
			continue
		var relaxed_bad := false
		for mech in needs:
			if Check.RELAXED.has(mech):
				var rr := solve(variant(def, mech), par)
				if rr["ok"] and rr["path"].size() >= par:
					relaxed_bad = true
			elif Check.HELPFUL.has(mech):
				# 도움 요소: 없으면 par 가 mingain 수 이상 늘어야 한다 (par + mingain - 1 수 안에 풀리면 탈락)
				if solve(variant(def, mech), par + int(args.get("mingain", "1")) - 1)["ok"]:
					relaxed_bad = true
		if relaxed_bad:
			stats["need"] += 1
			continue
		# 참고 정보: 다른 메카닉도 필수인지
		var also: PackedStringArray = []
		for mech in ["lure", "dry_timing", "statue", "water", "tube", "ice", "hose"]:
			if needs.has(mech) or (mech == "statue" and n_carts == 0) or (mech == "tube" and n_ink == 0):
				continue
			if (mech == "ice" and N_ICE == 0) or (mech == "hose" and N_HOSES == 0):
				continue
			if not solve(variant(def, mech))["ok"]:
				also.append(mech)
		var rg := solve(variant(def, "lure").merged({"guards": []}, true))
		print("---- par %d  noGuardPar %s  alsoNeeds %s" % [par, str(rg["path"].size()) if rg["ok"] else "x", ",".join(also)])
		print("  ", Rules.path_to_string(r["path"]))
		if args.get("market", "0") == "1":
			def["theme"] = "market"
			for gd in def["guards"]:
				gd["look"] = String(args.get("look", "merchant")) if gd["type"] == "aide" else "stall"
		print("  ", JSON.stringify(def))
		found += 1
		if found >= int(args["n"]):
			break
	print("need 내역: 풀림 %d, 한도 초과 %d" % [stats.get("need_ok", 0), stats.get("need_overflow", 0)])
	print("done %d  (후보 %d, 탈락: 걸어서 못 감 %d, 적 없어도 못 나감 %d, need 불필요 %d, 상한 안에 안 풀림 %d, par<%d %d)  %d ms" % [
		found, tried, stats["walk"], stats["free"], stats["need"], stats["solve"], PAR_MIN, stats["par"], Time.get_ticks_msec() - t_start])
	quit()
