# 게임 규칙. 미대 규칙(docs/02-RULES-SPEC.md, reference/prototype/logic.js 와 같은 동작)과
# 문어 규칙(docs/octopus/02-RULES-SPEC.md, 레벨에 "rules": "octopus")을 함께 구현한다.
# 순수 코드: 노드·타이머·랜덤을 쓰지 않는다. 같은 상태 + 같은 입력 = 같은 결과.
#
# 구역 (위에서 아래로):
#   1. 상수와 자료형      Paint, Guard, Level, State
#   2. 레벨 읽기·첫 상태  parse_level, create_state
#   3. 판 조회            tile_at, blocked, is_water, statue_at, guard_at, is_wet ...
#   4. 시야               vision_range, vision_tiles, seen_by, cam_look
#   5. 연구원 행동        _aide_act (명세 9절)
#   6. 보스: 포획 로봇팔  _boss_pick, shock_cells, claw_next_to (명세 9-B)
#   7. 한 턴 처리         step, step_alive (명세 6절)
#   8. 솔버               state_key, prune_dry, solve, solve_from, search_begin/search_run (A*)
#   9. 풀이 문자열        path_to_string, parse_path
extends RefCounted


# ======== 1. 상수와 자료형 ========

const DX: Array[int] = [0, 1, 0, -1]
const DY: Array[int] = [-1, 0, 1, 0]
const DRY := {"Y": 4, "R": 8, "B": 2}
const VISION := {"aide": 3, "guard": 3, "lost": 2, "track": 1}
const POOLS := "YRB"
const WATER := "~"
const DEFAULT_MAX_WATER := 6
const INK_DRY := 8
const TANK := "T"  # 보스 방의 유리 수조 (명세 9-B)
const ICE := "I"  # 어시장 얼음 진열대 (명세 15-2)
const CAUGHT_BY_BOSS := -2  # State.caught_by: 집게에 잡힘
const CAUGHT_BY_SHOCK := -3  # State.caught_by: 감전

# 행동 번호: 0~3 이동(DX/DY 방향), 4 대기, 5~8 먹물 던지기(미대 규칙은 튜브, a - 5 = 방향)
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
	var cells := PackedStringArray()  # rows 를 한 칸씩 편 것 (tile_at 이 글자를 새로 만들지 않게)
	var solid := PackedByteArray()  # 칸마다 0 열림, 1 벽, 2 유리 수조 (시야·이동 판정용)
	var start := Vector2i.ZERO
	var statues: Array[Vector2i] = []
	var octo := false  # 문어 규칙
	var max_water := 0
	var trail_override := -1  # 검증용: 0 이상이면 수분과 관계없이 물자국 지속 턴 고정
	var ink_no_trail := false  # 검증용: 먹물이 자국을 남기지 않음 (먹물 미끼가 필수인지)
	var ink_no_blind := false  # 검증용: 먹물이 눈을 가리지 않음 (먹물 눈가림이 필수인지)
	var no_shock := false  # 검증용: 감전 없음
	var no_wait := false  # 검증용: 대기 불가
	var cart_fixed := false  # 검증용: 카트를 밀 수 없음 (카트를 밀어야 풀리는지)
	var hose_no_erase := false  # 검증용: 호스가 자국을 지우지 않음 (명세 15-3)
	var hoses: Array = []  # 어시장 호스 (명세 15-1). {"x", "y", "dir", "period", "phase"} 정수 사전
	var theme := ""  # 렌더 전용 ("market" 등). 규칙은 읽지 않는다
	var looks: Array = []  # 적마다 렌더 전용 모습 ("merchant", "cat", "stall", 없으면 "")
	var exit_dist := PackedInt32Array()  # exit_dist() 가 처음 부를 때 채운다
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
	var hose_mod := 0  # 호스 주기들의 최소공배수 (솔버 키용, 호스 없으면 0). 레벨마다 고정
	var frozen := false  # 얼음 진열대에 들어가 얼어 있음: 다음 행동은 대기만 (명세 15-2)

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
		n.frozen = frozen
		n.hose_mod = hose_mod
		return n


# ======== 2. 레벨 읽기·첫 상태 ========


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
		for x in L.w:
			var c := out[x]
			L.cells.append(c)
			L.solid.append(1 if c == "#" else (2 if c == TANK else 0))
	for gd in def.get("guards", []):
		var pv: Array[Vector2i] = []
		if gd["type"] == "aide":
			for q in gd["path"]:
				pv.append(Vector2i(int(q[0]), int(q[1])))
		L.paths.append(pv)
		L.looks.append(String(gd.get("look", "")))
	L.theme = String(def.get("theme", ""))
	L.octo = String(def.get("rules", "")) == "octopus"
	if L.octo:
		L.max_water = int(def.get("maxWater", DEFAULT_MAX_WATER))
		L.trail_override = int(def.get("trailOverride", -1))
		L.ink_no_trail = bool(def.get("inkNoTrail", false))
		L.ink_no_blind = bool(def.get("inkNoBlind", false))
		L.no_shock = bool(def.get("noShock", false))
		L.no_wait = bool(def.get("noWait", false))
		L.cart_fixed = bool(def.get("cartFixed", false))
		L.hose_no_erase = bool(def.get("hoseNoErase", false))
		for hd in def.get("hoses", []):
			L.hoses.append({"x": int(hd["x"]), "y": int(hd["y"]), "dir": int(hd["dir"]),
				"period": maxi(2, int(hd["period"])), "phase": int(hd.get("phase", 0))})
	return L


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
	if not L.hoses.is_empty():
		s.hose_mod = 1
		for h in L.hoses:
			var p: int = h["period"]
			var a := s.hose_mod
			var b := p
			while b != 0:
				var r := a % b
				a = b
				b = r
			s.hose_mod = s.hose_mod / a * p
	if L.def.has("boss"):
		var bd: Dictionary = L.def["boss"]
		s.has_boss = true
		s.bx = int(bd["x"])
		s.by = int(bd["y"])
		s.bhp = int(bd.get("hp", 3))
		_boss_pick(s)
	return s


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


# ======== 3. 판 조회 ========


static func tile_at(L: Level, x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= L.w or y >= L.h:
		return "#"
	return L.cells[y * L.w + x]


## 시야와 연구원 걸음을 막는 칸인가: 벽, 안 깨진 수조, 카트 (판 밖도 막힘)
static func blocked(L: Level, s: State, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= L.w or y >= L.h:
		return true
	var c := L.solid[y * L.w + x]
	if c == 1:
		return true
	if c == 2 and not s.broken.has(Vector2i(x, y)):
		return true
	for st in s.statues:
		if st.x == x and st.y == y:
			return true
	return false


## 안 깨진 유리 수조 칸인가 (벽처럼 막고 시야도 가림)
static func tank_intact(L: Level, s: State, x: int, y: int) -> bool:
	return tile_at(L, x, y) == TANK and not s.broken.has(Vector2i(x, y))


## 물 칸인가: 원래 물 칸 + 깨진 수조 칸 + 깨진 수조 상하좌우의 바닥 (명세 9-B)
static func is_water(L: Level, s: State, x: int, y: int) -> bool:
	var t := tile_at(L, x, y)
	if t == WATER or t == ICE:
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


## 문어 규칙: 행동 직전 수분 w 로 이번 이동이 남길 물자국 지속 턴 (명세 4-1)
static func trail_duration(w: int) -> int:
	if w >= 5:
		return 4
	if w >= 3:
		return 2
	return 0


## 호스 h 가 이번 행동(턴 turn)에 물을 뿌리는가 (명세 15-1)
static func hose_fires(h: Dictionary, turn: int) -> bool:
	return turn % int(h["period"]) == int(h["phase"])


## 호스 h 의 물줄기 칸: 걸린 벽에서 dir 로 나아가 벽·카트·수조 앞까지. 적·문어는 막지 않는다
static func hose_cells(L: Level, s: State, h: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var d: int = h["dir"]
	var x: int = int(h["x"]) + DX[d]
	var y: int = int(h["y"]) + DY[d]
	while not blocked(L, s, x, y):
		out.append(Vector2i(x, y))
		x += DX[d]
		y += DY[d]
	return out


## (x, y)가 이번 행동(턴 turn)에 물줄기를 맞는 칸인가
static func hose_wet(L: Level, s: State, x: int, y: int, turn: int) -> bool:
	for h in L.hoses:
		if hose_fires(h, turn) and hose_cells(L, s, h).has(Vector2i(x, y)):
			return true
	return false


static func passable_for_guard(L: Level, s: State, x: int, y: int, gi: int) -> bool:
	return not blocked(L, s, x, y) and guard_at(s, x, y, gi) < 0


# ======== 4. 시야 (명세 5절) ========


static func vision_range(g: Guard, _L: Level = null) -> int:
	if g.mode == "lost":
		return VISION["lost"]
	if g.mode == "track":
		return VISION["track"]
	return VISION["guard"] if g.type == "guard" else VISION["aide"]


## 그릴 시야 = 적이 지금 보는 칸. 문어 규칙 카메라는 돈 뒤(6절 9단계)에만 보므로,
## 행동이 끝난 판에서 이 칸 안에 있으면 이미 들킨 것이다 (명세 5절)
static func vision_tiles(L: Level, s: State, g: Guard) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if g.blind > 0:
		return out
	var f := g.facing
	var r := vision_range(g, L)
	var x := g.x
	var y := g.y
	for i in r:
		x += DX[f]
		y += DY[f]
		if blocked(L, s, x, y):
			break
		out.append(Vector2i(x, y))
	return out


## before_turn: 6절 4단계(적이 움직이기 전) 검사. 문어 규칙에서는 이때 적과 같은 칸만 잡히고
## 시야로는 안 잡힌다 (2026-12-02부터 연구원도 카메라처럼 움직인 뒤 9단계에서만 본다)
static func seen_by(L: Level, s: State, before_turn := false) -> int:
	return _seen_at(L, s, s.px, s.py, before_turn)


## seen_by 의 본체: 문어가 (px, py)에 있다고 치고 본다. 솔버가 복제 전에 미리 판정할 때도 쓴다
static func _seen_at(L: Level, s: State, px: int, py: int, before_turn: bool) -> int:
	# 시야 판정을 배열 없이 한다 (매 step 마다 불려서)
	for i in s.guards.size():
		var g: Guard = s.guards[i]
		if g.x == px and g.y == py:
			return i
		if g.blind > 0:
			continue
		if before_turn and L.octo:
			continue  # 문어 규칙: 모든 적이 움직인(돈) 뒤에만 본다 (명세 5절). 같은 칸만 바로 잡힘
		var dx := DX[g.facing]
		var dy := DY[g.facing]
		# 플레이어가 시선 직선 위에 없으면 볼 필요 없음
		if dx == 0:
			if px != g.x or (py - g.y) * dy <= 0:
				continue
		elif py != g.y or (px - g.x) * dx <= 0:
			continue
		var x := g.x
		var y := g.y
		for k in vision_range(g, L):
			x += dx
			y += dy
			if blocked(L, s, x, y):
				break
			if x == px and y == py:
				return i
	return -1


## 문어 규칙 카메라가 다음 행동 뒤에 돌아갈 방향 (판의 작은 화살표). 먹물이 이번 턴에 풀리면(blind 1) 돌지 않는다
static func cam_look(g: Guard) -> int:
	return g.facing if g.blind > 0 else (g.facing + 1) % 4


# ======== 5. 연구원 행동 (명세 9절) ========


static func _aide_act(L: Level, s: State, g: Guard, gi: int) -> void:
	if g.mode == "patrol" or g.mode == "lost":
		# 1) 자기 칸의 젖은 발자국
		var own = s.paint.get(Vector2i(g.x, g.y))
		# 문어가 이번 턴에 연구원 칸으로 들어와 남긴 자국은 무시한다 (2026-12-07 플레이 테스트, 명세 9절).
		# 이걸 따라가면 연구원이 순찰을 멈추고 제자리에서 두리번거려 같은 칸이라 늘 잡혔다
		var under_octo: bool = L.octo and s.px == g.x and s.py == g.y and own != null and own.t == s.turn
		if own != null and s.turn < own.d and own.t > g.last and not under_octo:
			g.mode = "track"
			g.last = own.t
		elif g.blind <= 0:
			# 2) 시야 안의 가장 가까운 젖은 발자국 (vision_tiles 와 같은 칸을 배열 없이 훑는다)
			var x := g.x
			var y := g.y
			for i in vision_range(g, L):
				x += DX[g.facing]
				y += DY[g.facing]
				if blocked(L, s, x, y):
					break
				var p = s.paint.get(Vector2i(x, y))
				if p != null and s.turn < p.d and p.t > g.last:
					g.mode = "approach"
					g.tx = x
					g.ty = y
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


# ======== 6. 보스: 포획 로봇팔 (명세 9-B) ========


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


# ======== 7. 한 턴 처리 (명세 6절) ========


## 행동 a 를 적용한 새 상태를 돌려준다. 불가능한 행동이면 null.
static func step(L: Level, s: State, a: int, keep_art: bool) -> State:
	if s.status != "play":
		return null
	if s.frozen and a != WAIT:
		return null  # 얼어 있으면 대기만 (명세 15-2)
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
			if L.cart_fixed:
				return null
			var qx := mx + DX[a]
			var qy := my + DY[a]
			if tile_at(L, qx, qy) != "." or statue_at(s, qx, qy) >= 0 or guard_at(s, qx, qy, -1) >= 0:
				return null
	elif a >= 5 and s.tubes <= 0:
		return null
	elif a == WAIT and L.no_wait and not s.frozen:
		return null
	var n: State = s.clone()
	if a == WAIT:
		n.frozen = false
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
			if blocked(L, n, tx, ty):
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
		if t == ICE:
			n.frozen = true
		if L.octo:
			# 수분 단계로 물자국 (명세 4-3). 갱신 전 수분 s.water 를 쓴다
			var dur := trail_duration(s.water)
			if L.trail_override >= 0:
				dur = L.trail_override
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
	var sprayed := false
	if not L.hoses.is_empty():
		# 호스 뿌리기 (명세 6절 2-1, 15-1): 밀기가 끝난 카트 위치로 물줄기 칸을 잰다
		for h in L.hoses:
			if not hose_fires(h, n.turn):
				continue
			var cells := hose_cells(L, n, h)
			if cells.has(Vector2i(n.px, n.py)):
				sprayed = true
			if not L.hose_no_erase:
				for c in cells:
					n.paint.erase(c)
	if L.octo:
		# 수분 갱신 (명세 4-2, 15절: 얼음·이번 턴 물줄기도 물)
		if sprayed or is_water(L, n, n.px, n.py):
			n.water = L.max_water
		else:
			n.water -= 1
	# 문어 규칙: 4단계에서는 잡지 않는다. 부딪힘(같은 칸)·시야 모두 적이 움직인 뒤 9단계에서 본다 (명세 5절)
	var who := -1 if L.octo else seen_by(L, n, true)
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
	if who < 0 and L.octo:
		# 엇갈림 (명세 6절 9단계): 연구원과 문어가 이번 턴에 서로 자리를 바꿨으면 마주 지나간 것이라 잡힌다
		for i in n.guards.size():
			var ga: Guard = s.guards[i]
			var gb: Guard = n.guards[i]
			if gb.type == "aide" and ga.x == n.px and ga.y == n.py and gb.x == s.px and gb.y == s.py:
				who = i
				break
	if who >= 0:
		n.status = "caught"
		n.caught_by = who
	return n


## 솔버용 step: 불가능하거나 **지는**(잡힘·마름) 행동이면 null. 결과는 step 과 같고,
## 흔한 패배(그냥 이동·대기로 시야에 들어감, 말라 버림)는 상태를 복제하기 전에 걸러서 빠르다.
static func step_alive(L: Level, s: State, a: int) -> State:
	if s.status != "play":
		return null
	if a <= WAIT and L.octo:
		var nx := s.px
		var ny := s.py
		if a < 4:
			nx += DX[a]
			ny += DY[a]
		var t := tile_at(L, nx, ny)
		# 카트 밀기·수조 깨기·배수구는 판이 바뀌거나 이기므로 그대로 step 에 맡긴다
		if t != "#" and t != "E" and t != TANK and statue_at(s, nx, ny) < 0:
			if a == WAIT and L.no_wait:
				return null
			if _seen_at(L, s, nx, ny, true) >= 0:
				return null  # 6절 4단계에서 잡힘
			if s.water <= 1 and not is_water(L, s, nx, ny) and not (not L.hoses.is_empty() and hose_wet(L, s, nx, ny, s.turn)):
				return null  # 6절 6단계에서 마름
	var n := step(L, s, a, false)
	if n == null or n.status == "caught" or n.status == "dried":
		return null
	return n


# ======== 8. 솔버 (명세 11절) ========

const _COLOR_ID := {"": 0, "Y": 1, "R": 2, "B": 3}
const _MODE_ID := {"patrol": 0, "approach": 1, "track": 2, "lost": 3}
const _NO_LAST := -1000000
const _LAST_AGE := 8  # 젖은 자국은 아무리 오래돼도 8턴 안에 찍힌 것이다 (먹물·빨강)


## 마지막으로 따라간 자국이 얼마나 됐나 (상태 키용). 지금 젖어 있을 수 있는 어떤 자국보다도 오래됐으면
## "따라간 적 없음"과 똑같이 움직이므로 같은 값으로 합친다. 안 합치면 기다리기만 해도 값이 끝없이 커져
## 탐색이 끝나지 않는다 (풀이 없는 방을 "판정 불가"로 만들던 원인)
static func _last_age(last: int, turn: int) -> int:
	return last - turn if last >= 0 and turn - last <= _LAST_AGE else _NO_LAST


## 솔버용 상태 키 (02-RULES-SPEC 10절). state_key_text 와 같은 정보를 정수 배열로 담는다.
## 문자열을 만들고 정렬하는 것보다 빠르고, Dictionary 키로 내용 비교된다.
## 석고상·적 수는 레벨마다 고정이라 칸 구분 없이 이어 붙여도 겹치지 않는다.
static func state_key(s: State) -> PackedInt32Array:
	var k := PackedInt32Array([s.px, s.py, _COLOR_ID.get(s.color, 4), s.tubes, s.water, 1 if s.frozen else 0])
	if s.hose_mod > 0:
		k.append(s.turn % s.hose_mod)
	if s.statues.size() > 0:
		var st := PackedInt32Array()
		for a in s.statues:
			st.append((a.x << 8) | a.y)
		st.sort()
		k.append_array(st)
	for g in s.guards:
		# 적 하나를 정수 몇 개로 (위치·방향을 한 정수에, 실명을 따로)
		k.append((g.x << 12) | (g.y << 4) | g.facing)
		k.append(g.blind)
		if g.type == "aide":
			var appr: bool = g.mode == "approach"
			k.append((_MODE_ID[g.mode] << 16) | (g.idx << 2) | (g.step_dir + 1))
			k.append(_last_age(g.last, s.turn))
			k.append(((g.tx << 8) | g.ty) if appr else -1)
		else:
			k.append(-2)
	if s.has_boss:
		k.append_array([7, s.bx, s.by, s.btx, s.bty, s.bhp, _last_age(s.blast, s.turn)])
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
	if s.frozen:
		parts.append("frozen")
	if s.hose_mod > 0:
		parts.append("h%d" % (s.turn % s.hose_mod))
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


## 처음 상태에서 최단 풀이. {"ok": true, "path": [...], "states": n} 또는 {"ok": false, "overflow": bool, "states": n}
## overflow 는 한도(상태 수·깊이)에 걸려 "못 푼다"고 단정할 수 없다는 뜻이다.
static func solve(L: Level, max_depth := 80, max_states := 3000000) -> Dictionary:
	return solve_from(L, create_state(L), max_depth, max_states)


## 주어진 상태에서 최단 풀이 (힌트가 지금 자리에서 길을 찾을 때 쓴다). s0 는 바꾸지 않는다.
static func solve_from(L: Level, s0: State, max_depth := 80, max_states := 3000000) -> Dictionary:
	var sr := search_begin(L, s0, max_depth, max_states)
	search_run(sr, -1)
	return sr.result


## 진행 중인 탐색 하나. search_begin 으로 만들고 search_run 으로 조금씩(또는 끝까지) 돌린다.
## 웹처럼 스레드가 없는 곳에서 힌트 계산을 여러 프레임에 나눠 화면이 멈추지 않게 하려고 나눴다.
class Search:
	extends RefCounted
	var L: Level
	var max_depth := 0
	var max_states := 0
	var done := false
	var result := {}  # done 이 되면 solve_from 과 같은 형식
	var hd := PackedInt32Array()  # exit_dist
	var best := {}  # 상태 키 -> 가장 짧은 g (지금까지 본 상태 전부)
	var parent := {}  # 상태 키 -> [부모 키, 행동]
	var heap := Heap.new()
	var seq := 0
	var cut := false  # 깊이 한도 때문에 펼치지 않은 상태가 있었다


## A* 탐색 시작. 휴리스틱(exit_dist)이 일관적이라 처음 만나는 승리가 최단이다 (BFS 와 같은 최소 수).
## 같은 f 면 더 깊은 쪽, 그다음 먼저 넣은 쪽을 먼저 펼친다 (늘 같은 순서 = 같은 풀이).
static func search_begin(L: Level, s0: State, max_depth := 80, max_states := 3000000) -> Search:
	var sr := Search.new()
	sr.L = L
	sr.max_depth = max_depth
	sr.max_states = max_states
	if s0.status == "win":
		sr.done = true
		sr.result = {"ok": true, "path": [], "states": 1}
		return sr
	if s0.status != "play":
		sr.done = true
		sr.result = {"ok": false, "overflow": false, "states": 0}
		return sr
	sr.hd = exit_dist(L)
	var k0 := state_key(s0)
	sr.best[k0] = 0
	sr.heap.push(_pri(sr.hd[s0.py * L.w + s0.px], 0, 0), [s0, k0, 0])
	return sr


## 상태를 최대 budget 개 펼친다 (budget < 0 이면 끝날 때까지). 끝났으면 true 이고 sr.result 에 답이 있다.
static func search_run(sr: Search, budget := -1) -> bool:
	if sr.done:
		return true
	var L := sr.L
	var expanded := 0
	while not sr.heap.is_empty():
		if budget >= 0 and expanded >= budget:
			return false
		var node: Array = sr.heap.pop()
		var s: State = node[0]
		var g: int = node[2]
		if sr.best.get(node[1], -1) != g:
			continue  # 더 짧은 길로 이미 넣은 상태
		if g >= sr.max_depth:
			sr.cut = true
			continue
		expanded += 1
		var n_act := 9 if s.tubes > 0 else 5
		for a in n_act:
			var ns := step_alive(L, s, a)
			if ns == null:
				continue
			if ns.status == "win":
				var actions: Array[int] = [a]
				var cur: PackedInt32Array = node[1]
				while sr.parent.has(cur):
					var p: Array = sr.parent[cur]
					actions.append(p[1])
					cur = p[0]
				actions.reverse()
				return _search_end(sr, {"ok": true, "path": actions, "states": sr.best.size()})
			prune_dry(ns)
			var k := state_key(ns)
			var g2 := g + 1
			if sr.best.get(k, 1 << 30) <= g2:
				continue
			sr.best[k] = g2
			sr.parent[k] = [node[1], a]
			sr.seq += 1
			sr.heap.push(_pri(sr.hd[ns.py * L.w + ns.px], g2, sr.seq), [ns, k, g2])
			if sr.best.size() > sr.max_states:
				return _search_end(sr, {"ok": false, "overflow": true, "states": sr.best.size()})
	return _search_end(sr, {"ok": false, "overflow": sr.cut, "states": sr.best.size()})


static func _search_end(sr: Search, r: Dictionary) -> bool:
	sr.done = true
	sr.result = r
	# 다 쓴 탐색 자료는 바로 놓아 준다 (힌트가 결과만 오래 들고 있어도 메모리가 남지 않게)
	sr.best = {}
	sr.parent = {}
	sr.heap = Heap.new()
	return true


## 우선순위 (작을수록 먼저): f = g + h, 같으면 g 가 큰 쪽(목표에 가까움), 같으면 먼저 넣은 쪽
static func _pri(h: int, g: int, seq: int) -> int:
	return ((g + h) << 40) | ((1023 - mini(g, 1023)) << 28) | (seq & 0xFFFFFFF)


## 벽만 보고 잰 각 칸에서 배수구까지 걸음 수 (적·카트 무시, 수조는 지나갈 수 있다고 봄).
## 한 행동에 문어는 최대 한 칸 움직이므로 실제 남은 수보다 절대 크지 않다 (A* 휴리스틱).
static func exit_dist(L: Level) -> PackedInt32Array:
	if L.exit_dist.size() == L.w * L.h:
		return L.exit_dist
	var far := L.w * L.h + 1
	var dist := PackedInt32Array()
	dist.resize(L.w * L.h)
	dist.fill(far)
	var q: Array[Vector2i] = []
	for y in L.h:
		for x in L.w:
			if tile_at(L, x, y) == "E":
				dist[y * L.w + x] = 0
				q.append(Vector2i(x, y))
	var head := 0
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		var dc := dist[c.y * L.w + c.x]
		for d in 4:
			var nx := c.x + DX[d]
			var ny := c.y + DY[d]
			if tile_at(L, nx, ny) == "#":
				continue
			var i := ny * L.w + nx
			if dist[i] > dc + 1:
				dist[i] = dc + 1
				q.append(Vector2i(nx, ny))
	L.exit_dist = dist
	return dist


## 이진 힙 (우선순위가 작은 것부터). 우선순위가 모두 달라서 꺼내는 순서가 늘 같다.
class Heap:
	extends RefCounted
	var pri := PackedInt64Array()
	var val: Array = []

	func is_empty() -> bool:
		return pri.is_empty()

	func push(p: int, v) -> void:
		pri.append(p)
		val.append(v)
		var i := pri.size() - 1
		while i > 0:
			var up := (i - 1) >> 1
			if pri[up] <= p:
				break
			pri[i] = pri[up]
			val[i] = val[up]
			i = up
		pri[i] = p
		val[i] = v

	func pop():
		var top = val[0]
		var last_p := pri[pri.size() - 1]
		var last_v = val[val.size() - 1]
		pri.resize(pri.size() - 1)
		val.resize(val.size() - 1)
		var n := pri.size()
		if n == 0:
			return top
		var i := 0
		while true:
			var c := i * 2 + 1
			if c >= n:
				break
			if c + 1 < n and pri[c + 1] < pri[c]:
				c += 1
			if pri[c] >= last_p:
				break
			pri[i] = pri[c]
			val[i] = val[c]
			i = c
		pri[i] = last_p
		val[i] = last_v
		return top


# ======== 9. 풀이 문자열 ========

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
