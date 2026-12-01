# 게임 규칙 (docs/02-RULES-SPEC.md 구현). reference/prototype/logic.js 와 동작이 같아야 한다.
# 레벨에 "rules": "octopus" 가 있으면 문어 규칙(docs/octopus/02-RULES-SPEC.md)으로 동작한다:
# 신발 색 대신 수분, 물 칸 "~", 수분 단계에 따른 물자국, 말라 버림('dried').
# 순수 코드: 노드·타이머·랜덤을 쓰지 않는다. 같은 상태 + 같은 입력 = 같은 결과.
extends RefCounted

const DX: Array[int] = [0, 1, 0, -1]
const DY: Array[int] = [-1, 0, 1, 0]
const DRY := {"Y": 4, "R": 8, "B": 2}
const VISION := {"aide": 3, "guard": 3, "lost": 2, "track": 1}
const POOLS := "YRB"
const WATER := "~"
const DEFAULT_MAX_WATER := 6
const INK_DRY := 8
const TANK := "T"  # 보스 방의 유리 수조 (명세 9-B)
const CAUGHT_BY_BOSS := -2
const CAUGHT_BY_SHOCK := -3

# 행동 번호: 0~3 이동, 4 대기, 5~8 튜브 던지기 (a - 5 = 방향)
const WAIT := 4
const THROW := 5


class Paint:
	extends RefCounted
	var c: String
	var t: int
	var d: int

	func _init(c_: String, t_: int, d_: int) -> void:
		c = c_
		t = t_
		d = d_


class Guard:
	extends RefCounted
	var type := "aide"
	var x := 0
	var y := 0
	var facing := 0
	var mode := "patrol"
	var idx := 0
	var step_dir := 1
	var last := -1
	var tx := 0
	var ty := 0
	var blind := 0

	func copy():
		var g := Guard.new()
		g.type = type
		g.x = x
		g.y = y
		g.facing = facing
		g.mode = mode
		g.idx = idx
		g.step_dir = step_dir
		g.last = last
		g.tx = tx
		g.ty = ty
		g.blind = blind
		return g


class Level:
	extends RefCounted
	var def: Dictionary
	var w := 0
	var h := 0
	var rows: PackedStringArray = []
	var start := Vector2i.ZERO
	var statues: Array[Vector2i] = []
	var octo := false  # 문어 규칙
	var max_water := 0
	var trail_override := -1  # 검증용: 0 이상이면 수분과 관계없이 물자국 지속 턴 고정
	var trail_table: Array = []  # 실험용: 수분 w -> 물자국 지속 턴 (비면 trail_duration)
	var track_vision := 0  # 실험용: 추적 중 시야 (0 = 기본 1)
	var track_speed := 1  # 실험용: 추적 중 한 턴에 따라가는 칸 수
	var ink_no_trail := false  # 검증용: 먹물이 자국을 남기지 않음 (먹물 미끼가 필수인지)
	var ink_no_blind := false  # 검증용: 먹물이 눈을 가리지 않음 (먹물 눈가림이 필수인지)
	var no_shock := false  # 검증용: 감전 없음
	var no_wait := false  # 검증용: 대기 불가
	var splash := 0  # 실험용: 물 칸에 들어갈 때 상하좌우 바닥에 튀는 물자국 지속 턴 (0 = 없음)
	var paths: Array = []  # 적마다 순찰 경로 Array[Vector2i] (조교만, 경비는 빈 배열). 매 턴 사전 조회를 피하려고 미리 바꿔 둔다


class State:
	extends RefCounted
	var turn := 0
	var px := 0
	var py := 0
	var color := ""  # "" = 깨끗한 신발
	var tubes := 0  # 문어 규칙에서는 먹물
	var water := 0  # 문어 규칙의 수분. 미대 규칙에서는 항상 0
	var statues: Array[Vector2i] = []
	var guards: Array = []
	var paint := {}  # Vector2i -> Paint (Paint 객체는 공유, 수정 금지)
	var art: Array = []  # 클리어 작품 기록. 규칙에 영향 없음
	var status := "play"
	var moves := 0
	# 연출용 기록 (규칙 판정에는 쓰지 않음)
	var caught_by := -1
	var last_throw := {}
	var last_splash: Array = []
	# 보스: 포획 로봇팔 (명세 9-B). has_boss 가 false 면 나머지는 의미 없음
	var has_boss := false
	var bx := 0  # 집게가 지금 있는 칸
	var by := 0
	var btx := 0  # 다음에 내려칠 칸
	var bty := 0
	var bhp := 0
	var blast := -1  # 마지막으로 노린 물자국의 t
	var broken: Array[Vector2i] = []  # 깨진 수조

	func clone():
		var n := State.new()
		n.turn = turn
		n.px = px
		n.py = py
		n.color = color
		n.tubes = tubes
		n.water = water
		n.statues = statues.duplicate()
		var gs: Array = []
		for g in guards:
			gs.append(g.copy())
		n.guards = gs
		n.paint = paint.duplicate()
		n.art = art
		n.status = status
		n.moves = moves
		n.has_boss = has_boss
		n.bx = bx
		n.by = by
		n.btx = btx
		n.bty = bty
		n.bhp = bhp
		n.blast = blast
		n.broken = broken.duplicate()
		return n


static func parse_level(def: Dictionary) -> Level:
	var L := Level.new()
	L.def = def
	var m: Array = def["map"]
	L.h = m.size()
	L.w = String(m[0]).length()
	for y in L.h:
		var row := String(m[y])
		var out := ""
		for x in L.w:
			var ch := row[x]
			if ch == "S":
				L.start = Vector2i(x, y)
				ch = "."
			elif ch == "O":
				L.statues.append(Vector2i(x, y))
				ch = "."
			out += ch
		L.rows.append(out)
	for gd in def.get("guards", []):
		var pv: Array[Vector2i] = []
		if gd["type"] == "aide":
			for q in gd["path"]:
				pv.append(Vector2i(int(q[0]), int(q[1])))
		L.paths.append(pv)
	L.octo = String(def.get("rules", "")) == "octopus"
	if L.octo:
		L.max_water = int(def.get("maxWater", DEFAULT_MAX_WATER))
		L.trail_override = int(def.get("trailOverride", -1))
		L.trail_table = def.get("trailTable", [])
		L.splash = int(def.get("splash", 0))
		L.track_vision = int(def.get("trackVision", 0))
		L.track_speed = int(def.get("trackSpeed", 1))
		L.ink_no_trail = bool(def.get("inkNoTrail", false))
		L.ink_no_blind = bool(def.get("inkNoBlind", false))
		L.no_shock = bool(def.get("noShock", false))
		L.no_wait = bool(def.get("noWait", false))
	return L


static func dir_to(a: Array, b: Array) -> int:
	for d in 4:
		if int(a[0]) + DX[d] == int(b[0]) and int(a[1]) + DY[d] == int(b[1]):
			return d
	return 2


static func dir_to_v(a: Vector2i, b: Vector2i) -> int:
	for d in 4:
		if a.x + DX[d] == b.x and a.y + DY[d] == b.y:
			return d
	return 2


static func start_color(def: Dictionary) -> String:
	if not def.has("startColor"):
		return "Y"
	var c = def["startColor"]
	return "" if c == null else String(c)


static func create_state(L: Level) -> State:
	var s := State.new()
	for gd in L.def.get("guards", []):
		var g := Guard.new()
		if gd["type"] == "aide":
			var path: Array = gd["path"]
			g.type = "aide"
			g.x = int(path[0][0])
			g.y = int(path[0][1])
			g.facing = int(gd["facing"]) if gd.has("facing") else dir_to(path[0], path[1])
			g.mode = "patrol"
		else:
			g.type = "guard"
			g.x = int(gd["x"])
			g.y = int(gd["y"])
			g.facing = int(gd["facing"])
			g.mode = "rotate"
		s.guards.append(g)
	s.px = L.start.x
	s.py = L.start.y
	if L.octo:
		s.color = ""
		s.water = int(L.def.get("startWater", L.max_water))
	else:
		s.color = start_color(L.def)
	s.statues = L.statues.duplicate()
	s.art = [{"x": L.start.x, "y": L.start.y, "c": "", "t": -1, "d": 0}]
	s.tubes = int(L.def.get("tubes", 0))
	if L.def.has("boss"):
		var bd: Dictionary = L.def["boss"]
		s.has_boss = true
		s.bx = int(bd["x"])
		s.by = int(bd["y"])
		s.bhp = int(bd.get("hp", 3))
		_boss_pick(s)
	return s


## 문어 규칙: 행동 직전 수분 w 로 이번 이동이 남길 물자국 지속 턴 (명세 4-1)
static func trail_duration(w: int) -> int:
	if w >= 5:
		return 4
	if w >= 3:
		return 2
	return 0


static func tile_at(L: Level, x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= L.w or y >= L.h:
		return "#"
	return L.rows[y][x]


## 안 깨진 유리 수조 칸인가 (벽처럼 막고 시야도 가림)
static func tank_intact(L: Level, s: State, x: int, y: int) -> bool:
	return tile_at(L, x, y) == TANK and not s.broken.has(Vector2i(x, y))


## 집게가 (x, y) 칸의 바로 상하좌우에 있는가
static func claw_next_to(s: State, x: int, y: int) -> bool:
	return s.has_boss and s.bhp > 0 and absi(s.bx - x) + absi(s.by - y) == 1


## 집게가 (cx, cy)를 내려칠 때 전기가 흐르는 칸: 그 칸이 물 칸이면 이어진 물 칸 전체 (명세 9-B)
static func shock_cells(L: Level, s: State, cx: int, cy: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var seen := {}
	var q: Array[Vector2i] = []
	if is_water(L, s, cx, cy):
		seen[Vector2i(cx, cy)] = true
		q.append(Vector2i(cx, cy))
	var head := 0
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		out.append(c)
		for d in 4:
			var n := Vector2i(c.x + DX[d], c.y + DY[d])
			if not seen.has(n) and is_water(L, s, n.x, n.y):
				seen[n] = true
				q.append(n)
	return out


## 물 칸인가: 원래 물 칸 + 깨진 수조 칸 + 깨진 수조 상하좌우의 바닥 (명세 9-B)
static func is_water(L: Level, s: State, x: int, y: int) -> bool:
	var t := tile_at(L, x, y)
	if t == WATER:
		return true
	if s.broken.is_empty():
		return false
	if t == TANK:
		return s.broken.has(Vector2i(x, y))
	if t != ".":
		return false
	for b in s.broken:
		if absi(b.x - x) + absi(b.y - y) == 1:
			return true
	return false


## 집게의 다음 목표: 문어 칸을 뺀 가장 신선한 젖은 자국 (t > blast), 없으면 문어 칸
static func _boss_pick(s: State) -> void:
	var best_t := -1
	var best := Vector2i(-1, -1)
	for c in s.paint:
		var p: Paint = s.paint[c]
		if s.turn >= p.d or p.t <= s.blast:
			continue
		if c.x == s.px and c.y == s.py:
			continue  # 문어가 서 있는 칸의 자국은 빼고 (뒤에 남긴 자국을 노림)
		if p.t > best_t or (p.t == best_t and (c.y < best.y or (c.y == best.y and c.x < best.x))):
			best_t = p.t
			best = c
	if best_t >= 0:
		s.btx = best.x
		s.bty = best.y
		s.blast = best_t
	else:
		s.btx = s.px
		s.bty = s.py


static func statue_at(s: State, x: int, y: int) -> int:
	for i in s.statues.size():
		if s.statues[i].x == x and s.statues[i].y == y:
			return i
	return -1


static func guard_at(s: State, x: int, y: int, except: int) -> int:
	for i in s.guards.size():
		if i != except and s.guards[i].x == x and s.guards[i].y == y:
			return i
	return -1


static func is_wet(s: State, k: Vector2i) -> bool:
	var p = s.paint.get(k)
	return p != null and s.turn < p.d


static func vision_range(g: Guard, L: Level = null) -> int:
	if g.mode == "lost":
		return VISION["lost"]
	if g.mode == "track":
		if L != null and L.track_vision > 0:
			return L.track_vision
		return VISION["track"]
	return VISION["guard"] if g.type == "guard" else VISION["aide"]


## 문어 규칙 카메라가 "다음 행동 뒤에" 볼 방향 (명세 5절). 먹물이 이번 턴에 풀리면(blind 1) 돌지 않고 지금 방향
static func cam_look(g: Guard) -> int:
	return g.facing if g.blind > 0 else (g.facing + 1) % 4


## 문어 규칙 카메라인가: 돈 뒤(6절 9단계)에만 보고, 판에는 그 방향을 "지금 보는 곳"으로 그린다 (명세 5절)
static func cam_danger(L: Level, g: Guard) -> bool:
	return L != null and L.octo and g.type == "guard"


## 그릴 시야 = 다음 행동 뒤에 들키는 칸. 연구원·미대 경비는 지금 시야, 문어 규칙 카메라는 cam_look 방향 (명세 5절)
static func vision_tiles(L: Level, s: State, g: Guard) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var cam := cam_danger(L, g)
	if g.blind > (1 if cam else 0):
		return out
	var f := cam_look(g) if cam else g.facing
	var r := vision_range(g, L)
	var x := g.x
	var y := g.y
	for i in r:
		x += DX[f]
		y += DY[f]
		if tile_at(L, x, y) == "#" or statue_at(s, x, y) >= 0 or tank_intact(L, s, x, y):
			break
		out.append(Vector2i(x, y))
	return out


## before_turn: 6절 4단계(적이 움직이기 전) 검사. 문어 규칙 카메라는 이때 보지 않는다 (돌아간 뒤 9단계에서만)
static func seen_by(L: Level, s: State, before_turn := false) -> int:
	# 시야 판정을 배열 없이 한다 (매 step 마다 불려서)
	for i in s.guards.size():
		var g: Guard = s.guards[i]
		if g.x == s.px and g.y == s.py:
			return i
		if g.blind > 0:
			continue
		if before_turn and L.octo and g.type == "guard":
			continue
		var dx := DX[g.facing]
		var dy := DY[g.facing]
		# 플레이어가 시선 직선 위에 없으면 볼 필요 없음
		if dx == 0:
			if s.px != g.x or (s.py - g.y) * dy <= 0:
				continue
		elif s.py != g.y or (s.px - g.x) * dx <= 0:
			continue
		var x := g.x
		var y := g.y
		for k in vision_range(g, L):
			x += dx
			y += dy
			if tile_at(L, x, y) == "#" or statue_at(s, x, y) >= 0 or tank_intact(L, s, x, y):
				break
			if x == s.px and y == s.py:
				return i
	return -1


static func passable_for_guard(L: Level, s: State, x: int, y: int, gi: int) -> bool:
	if tile_at(L, x, y) == "#" or tank_intact(L, s, x, y):
		return false
	if statue_at(s, x, y) >= 0:
		return false
	if guard_at(s, x, y, gi) >= 0:
		return false
	return true


static func _best_trail(L: Level, s: State, g: Guard, gi: int) -> Dictionary:
	var best := {}
	for d in 4:
		var nx := g.x + DX[d]
		var ny := g.y + DY[d]
		var k := Vector2i(nx, ny)
		if not is_wet(s, k):
			continue
		var p: Paint = s.paint[k]
		if p.t <= g.last:
			continue
		if not passable_for_guard(L, s, nx, ny, gi):
			continue
		if best.is_empty() or p.t > int(best["t"]):
			best = {"d": d, "nx": nx, "ny": ny, "t": p.t}
	return best


static func _aide_act(L: Level, s: State, g: Guard, gi: int) -> void:
	if g.mode == "patrol" or g.mode == "lost":
		# 1) 자기 칸의 젖은 발자국
		var own := Vector2i(g.x, g.y)
		if is_wet(s, own) and s.paint[own].t > g.last:
			g.mode = "track"
			g.last = s.paint[own].t
		else:
			# 2) 시야 안의 가장 가까운 젖은 발자국
			for v in vision_tiles(L, s, g):
				if is_wet(s, v) and s.paint[v].t > g.last:
					g.mode = "approach"
					g.tx = v.x
					g.ty = v.y
					break
	if g.mode == "approach":
		var nx := g.x + DX[g.facing]
		var ny := g.y + DY[g.facing]
		if not passable_for_guard(L, s, nx, ny, gi):
			g.mode = "lost"
			g.facing = (g.facing + 1) % 4
			return
		g.x = nx
		g.y = ny
		if nx == g.tx and ny == g.ty:
			var p = s.paint.get(Vector2i(nx, ny))
			g.mode = "track"
			if p != null:
				g.last = p.t
		return
	if g.mode == "track":
		var b := _best_trail(L, s, g, gi)
		if not b.is_empty():
			g.facing = b["d"]
			g.x = b["nx"]
			g.y = b["ny"]
			# 실험용: 신선한 자국이면 한 턴에 더 따라간다 (플레이어 칸에 닿으면 멈춤)
			for extra in L.track_speed - 1:
				g.last = b["t"]
				if g.x == s.px and g.y == s.py:
					break
				var b2 := _best_trail(L, s, g, gi)
				if b2.is_empty():
					break
				g.facing = b2["d"]
				g.x = b2["nx"]
				g.y = b2["ny"]
				b = b2
			g.last = b["t"]
			return
		g.mode = "lost"
		g.facing = (g.facing + 1) % 4
		return
	if g.mode == "lost":
		g.facing = (g.facing + 1) % 4
		return
	# patrol
	var path: Array[Vector2i] = L.paths[gi]
	if path.size() < 2:
		return
	var ni := g.idx + g.step_dir
	if ni < 0 or ni >= path.size():
		g.step_dir = -g.step_dir
		ni = g.idx + g.step_dir
	var tx := path[ni].x
	var ty := path[ni].y
	if not passable_for_guard(L, s, tx, ty, gi):
		g.step_dir = -g.step_dir
		var bi := g.idx + g.step_dir
		var back_ok := bi >= 0 and bi < path.size()
		if L.octo and not (back_ok and passable_for_guard(L, s, path[bi].x, path[bi].y, gi)):
			# 문어 규칙 9-5: 앞뒤 경로가 다 막혔다 (짧은 순찰로가 카트에 막힘 등).
			# 제자리에서 멈춰 서 있지 않고 시계방향으로 두리번거린다. 길이 열리면 다시 순찰한다.
			g.facing = (g.facing + 1) % 4
			return
		if back_ok:
			g.facing = dir_to_v(path[g.idx], path[bi])
		return
	g.x = tx
	g.y = ty
	g.idx = ni
	var nn := ni + g.step_dir
	if nn < 0 or nn >= path.size():
		nn = ni - g.step_dir
	g.facing = dir_to_v(path[ni], path[nn])


## 행동 a 를 적용한 새 상태를 돌려준다. 불가능한 행동이면 null.
static func step(L: Level, s: State, a: int, keep_art: bool) -> State:
	if s.status != "play":
		return null
	# 불가능한 이동은 복제 전에 거른다 (솔버에서 벽 쪽 이동이 많아 복제 비용이 큼)
	if a < 4:
		var mx := s.px + DX[a]
		var my := s.py + DY[a]
		var mt := tile_at(L, mx, my)
		if mt == "#":
			return null
		if mt == "E" and s.has_boss and s.bhp > 0:
			return null  # 보스가 남아 있으면 배수구가 잠겨 있다
		if tank_intact(L, s, mx, my) and not claw_next_to(s, mx, my):
			return null  # 수조는 집게가 바로 옆에 있을 때만 깨진다 (헛되이 깨서 막히는 일 방지)
		if statue_at(s, mx, my) >= 0:
			var qx := mx + DX[a]
			var qy := my + DY[a]
			if tile_at(L, qx, qy) != "." or statue_at(s, qx, qy) >= 0 or guard_at(s, qx, qy, -1) >= 0:
				return null
	elif a >= 5 and s.tubes <= 0:
		return null
	elif a == WAIT and L.no_wait:
		return null
	var n: State = s.clone()
	if a >= 5 and a <= 8:
		var d := a - 5
		if n.tubes <= 0:
			return null
		var lx := n.px
		var ly := n.py
		var hit := -1
		for i in 3:
			var tx := lx + DX[d]
			var ty := ly + DY[d]
			if tile_at(L, tx, ty) == "#" or statue_at(n, tx, ty) >= 0 or tank_intact(L, n, tx, ty):
				break
			lx = tx
			ly = ty
			var gi := guard_at(n, tx, ty, -1)
			if gi >= 0:
				hit = gi
				break
		if lx == n.px and ly == n.py:
			return null
		n.tubes -= 1
		# 착지 칸 + 상하좌우로 퍼짐 (벽·석고상·웅덩이·세면대·던진 사람 칸 제외)
		var tiles: Array = [[lx, ly, true]]
		for k in 4:
			var sx := lx + DX[k]
			var sy := ly + DY[k]
			var st := tile_at(L, sx, sy)
			if st == "#" or "YRBW~".contains(st) or statue_at(n, sx, sy) >= 0 or tank_intact(L, n, sx, sy) or is_water(L, n, sx, sy):
				continue
			if sx == n.px and sy == n.py:
				continue
			tiles.append([sx, sy, false])
		var blinded: Array[int] = []
		for tt in tiles:
			var sx: int = tt[0]
			var sy: int = tt[1]
			var sc := "K" if L.octo else "R"
			var sd: int = INK_DRY if L.octo else DRY["R"]
			if not L.ink_no_trail:
				n.paint[Vector2i(sx, sy)] = Paint.new(sc, n.turn, n.turn + sd)
			if keep_art:
				n.art = n.art + [{"x": sx, "y": sy, "c": sc, "t": n.turn, "d": d, "splat": true, "small": not tt[2]}]
			var gi2 := guard_at(n, sx, sy, -1)
			if gi2 >= 0 and not L.ink_no_blind:
				n.guards[gi2].blind = 2
				blinded.append(gi2)
		if hit < 0 and not blinded.is_empty():
			hit = blinded[0]
		var splash: Array = []
		for tt in tiles:
			splash.append(Vector2i(tt[0], tt[1]))
		n.last_splash = splash
		n.last_throw = {"from": Vector2i(n.px, n.py), "to": Vector2i(lx, ly), "hit": hit}
	elif a < 4 and tank_intact(L, n, n.px + DX[a], n.py + DY[a]):
		# 수조 깨기 (명세 9-B): 움직이지 않고 수조를 깬다. 집게가 바로 옆일 때만 가능하고 늘 합선
		var tk := Vector2i(n.px + DX[a], n.py + DY[a])
		n.broken.append(tk)
		n.bhp -= 1
	elif a < 4:
		var nx := n.px + DX[a]
		var ny := n.py + DY[a]
		if tile_at(L, nx, ny) == "#":
			return null
		var si := statue_at(n, nx, ny)
		if si >= 0:
			var bx := nx + DX[a]
			var by := ny + DY[a]
			if tile_at(L, bx, by) != "." or statue_at(n, bx, by) >= 0 or guard_at(n, bx, by, -1) >= 0:
				return null
			n.statues[si] = Vector2i(bx, by)
		n.px = nx
		n.py = ny
		var t := tile_at(L, nx, ny)
		if L.octo:
			# 수분 단계로 물자국 (명세 4-3). 갱신 전 수분 s.water 를 쓴다
			var dur := trail_duration(s.water)
			if not L.trail_table.is_empty():
				dur = int(L.trail_table[clampi(s.water, 0, L.trail_table.size() - 1)])
			if L.trail_override >= 0:
				dur = L.trail_override
			if t == WATER and L.splash > 0:
				# 실험용: 물에 뛰어들면 사방으로 물이 튄다
				for k in 4:
					var sx := nx + DX[k]
					var sy := ny + DY[k]
					if tile_at(L, sx, sy) == "." and statue_at(n, sx, sy) < 0:
						n.paint[Vector2i(sx, sy)] = Paint.new(WATER, n.turn, n.turn + L.splash)
			if t == "." and dur > 0 and not is_water(L, n, nx, ny):
				n.paint[Vector2i(nx, ny)] = Paint.new(WATER, n.turn, n.turn + dur)
				if keep_art:
					n.art = n.art + [{"x": nx, "y": ny, "c": WATER, "t": n.turn, "d": a}]
			elif keep_art:
				n.art = n.art + [{"x": nx, "y": ny, "c": "", "t": n.turn, "d": a}]
		else:
			if POOLS.contains(t):
				n.color = t
			elif t == "W":
				n.color = ""
			if n.color != "" and not POOLS.contains(t) and t != "W":
				n.paint[Vector2i(nx, ny)] = Paint.new(n.color, n.turn, n.turn + DRY[n.color])
				if keep_art:
					n.art = n.art + [{"x": nx, "y": ny, "c": n.color, "t": n.turn, "d": a}]
			elif keep_art:
				n.art = n.art + [{"x": nx, "y": ny, "c": "", "t": n.turn, "d": a}]
	n.moves += 1
	if L.octo:
		# 수분 갱신 (명세 4-2)
		if is_water(L, n, n.px, n.py):
			n.water = L.max_water
		else:
			n.water -= 1
	var who := seen_by(L, n, true)
	if who >= 0:
		n.status = "caught"
		n.caught_by = who
		return n
	if tile_at(L, n.px, n.py) == "E":
		n.status = "win"
		return n
	if L.octo and n.water <= 0:
		n.status = "dried"
		return n
	for i in n.guards.size():
		var g: Guard = n.guards[i]
		if g.blind > 0:
			g.blind -= 1
			continue
		if g.type == "aide":
			_aide_act(L, n, g, i)
		else:
			g.facing = (g.facing + 1) % 4
	if n.has_boss and n.bhp > 0:
		# 집게: 예고한 칸을 내려치고 다음 목표를 고른다 (명세 9-B)
		n.bx = n.btx
		n.by = n.bty
		if n.px == n.bx and n.py == n.by:
			n.status = "caught"
			n.caught_by = CAUGHT_BY_BOSS
			return n
		# 감전: 내려친 칸에 닿은 물이 이어진 데까지 전기가 흐른다
		if not L.no_shock and is_water(L, n, n.px, n.py) and shock_cells(L, n, n.bx, n.by).has(Vector2i(n.px, n.py)):
			n.status = "caught"
			n.caught_by = CAUGHT_BY_SHOCK
			return n
		_boss_pick(n)
	n.turn += 1
	who = seen_by(L, n)
	if who >= 0:
		n.status = "caught"
		n.caught_by = who
	return n


const _COLOR_ID := {"": 0, "Y": 1, "R": 2, "B": 3}
const _MODE_ID := {"patrol": 0, "approach": 1, "track": 2, "lost": 3}
const _NO_LAST := -1000000


## 솔버용 상태 키 (02-RULES-SPEC 10절). state_key_text 와 같은 정보를 정수 배열로 담는다.
## 문자열을 만들고 정렬하는 것보다 빠르고, Dictionary 키로 내용 비교된다.
## 석고상·적 수는 레벨마다 고정이라 칸 구분 없이 이어 붙여도 겹치지 않는다.
static func state_key(s: State) -> PackedInt32Array:
	var k := PackedInt32Array([s.px, s.py, _COLOR_ID.get(s.color, 4), s.tubes, s.water])
	if s.statues.size() > 0:
		var st := PackedInt32Array()
		for a in s.statues:
			st.append((a.x << 8) | a.y)
		st.sort()
		k.append_array(st)
	for g in s.guards:
		if g.type == "aide":
			var appr: bool = g.mode == "approach"
			k.append_array([1, g.x, g.y, g.facing, _MODE_ID[g.mode], g.idx, g.step_dir,
				g.last - s.turn if g.last >= 0 else _NO_LAST,
				g.tx if appr else -1, g.ty if appr else -1, g.blind])
		else:
			k.append_array([0, g.x, g.y, g.facing, g.blind])
	if s.has_boss:
		k.append_array([7, s.bx, s.by, s.btx, s.bty, s.bhp, s.blast - s.turn if s.blast >= 0 else _NO_LAST])
		var bk := PackedInt32Array()
		for b in s.broken:
			bk.append((b.x << 8) | b.y)
		bk.sort()
		k.append_array(bk)
		k.append(-7)
	var wet := PackedInt32Array()
	for c in s.paint:
		var p: Paint = s.paint[c]
		if s.turn < p.d:
			# 칸(x,y) + t-turn(-8~0) + d-turn(1~8). 젖은 자국은 지속이 8턴 이하라 5비트씩이면 충분
			wet.append((c.x << 18) | (c.y << 10) | ((p.t - s.turn + 16) << 5) | (p.d - s.turn))
	wet.sort()
	k.append_array(wet)
	return k


## 솔버가 마른 자국을 지운다. 규칙은 마른 자국을 보지 않는데(is_wet), 예외는 접근 중인
## 조교의 목표 칸뿐이라(도착하면 그 자국의 t 로 last 를 맞춤) 그 칸만 남긴다.
## 사전이 계속 커지면 복제·키 계산이 느려진다. 게임 화면용 상태에는 쓰지 않는다.
static func prune_dry(s: State) -> void:
	var drop: Array = []
	for c in s.paint:
		if s.turn >= s.paint[c].d:
			drop.append(c)
	if drop.is_empty():
		return
	for c in drop:
		var keep := false
		for g in s.guards:
			if g.mode == "approach" and g.tx == c.x and g.ty == c.y:
				keep = true
				break
		if not keep:
			s.paint.erase(c)


## 사람이 읽는 상태 키 (예전 문자열 형식, 디버그용). logic.js 의 stateKey 와 같은 문자열.
static func state_key_text(s: State) -> String:
	var parts := PackedStringArray([str(s.px), str(s.py), s.color if s.color != "" else "-", str(s.tubes)])
	if s.water != 0:
		parts.append("w%d" % s.water)
	var st := PackedStringArray()
	for a in s.statues:
		st.append("%d:%d" % [a.x, a.y])
	st.sort()
	parts.append("|".join(st))
	for g in s.guards:
		var gp: PackedStringArray
		if g.type == "aide":
			gp = PackedStringArray([str(g.x), str(g.y), str(g.facing), g.mode, str(g.idx), str(g.step_dir),
				str(g.last - s.turn) if g.last >= 0 else "n",
				"%d.%d" % [g.tx, g.ty] if g.mode == "approach" else "", str(g.blind)])
		else:
			gp = PackedStringArray([str(g.x), str(g.y), str(g.facing), "rotate", "", "", "n", "", str(g.blind)])
		parts.append(":".join(gp))
	var wet := PackedStringArray()
	for k in s.paint:
		var p: Paint = s.paint[k]
		if s.turn < p.d:
			wet.append("%d,%d:%d:%d" % [k.x, k.y, p.t - s.turn, p.d - s.turn])
	wet.sort()
	parts.append("|".join(wet))
	return ";".join(parts)


## BFS 솔버. {"ok": true, "path": [...], "states": n} 또는 {"ok": false, "overflow": bool}
static func solve(L: Level, max_depth := 80, max_states := 3000000) -> Dictionary:
	return solve_from(L, create_state(L), max_depth, max_states)


## 주어진 상태에서 시작하는 BFS (힌트가 지금 자리에서 길을 찾을 때 쓴다). s0 는 바꾸지 않는다.
static func solve_from(L: Level, s0: State, max_depth := 80, max_states := 3000000) -> Dictionary:
	if s0.status == "win":
		return {"ok": true, "path": [], "states": 1}
	if s0.status != "play":
		return {"ok": false, "overflow": false, "states": 0}
	var k0 := state_key(s0)
	var seen := {k0: true}
	var parent := {}  # 키 -> [부모 키, 행동]
	var frontier: Array = [[s0, k0]]
	for depth in max_depth:
		var next: Array = []
		for node in frontier:
			var s: State = node[0]
			var n_act := 9 if s.tubes > 0 else 5
			for a in n_act:
				var ns := step(L, s, a, false)
				if ns == null or ns.status == "caught" or ns.status == "dried":
					continue
				if ns.status == "win":
					var actions: Array[int] = [a]
					var cur: PackedInt32Array = node[1]
					while parent.has(cur):
						var p: Array = parent[cur]
						actions.append(p[1])
						cur = p[0]
					actions.reverse()
					return {"ok": true, "path": actions, "states": seen.size()}
				prune_dry(ns)
				var k := state_key(ns)
				if seen.has(k):
					continue
				seen[k] = true
				parent[k] = [node[1], a]
				next.append([ns, k])
				if seen.size() > max_states:
					return {"ok": false, "overflow": true, "depth": depth, "states": seen.size()}
		if next.is_empty():
			return {"ok": false, "overflow": false, "states": seen.size()}
		frontier = next
	return {"ok": false, "overflow": true, "depth": max_depth, "states": seen.size()}


const ARROWS := ["↑", "→", "↓", "←", "·"]


static func path_to_string(path: Array) -> String:
	var out := ""
	for a in path:
		out += ARROWS[a] if a < 5 else "T" + ARROWS[a - 5]
	return out


## "↑→↓←·" 와 "T↑" 형식 문자열을 행동 배열로
static func parse_path(text: String) -> Array[int]:
	var out: Array[int] = []
	var throwing := false
	for ch in text:
		if ch == "T":
			throwing = true
			continue
		var a := ARROWS.find(ch)
		if a < 0:
			continue
		out.append(a + 5 if throwing else a)
		throwing = false
	return out
