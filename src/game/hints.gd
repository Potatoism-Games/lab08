# 힌트 계산 (docs/octopus/03-HINTS.md). 규칙은 바꾸지 않고 솔버로 지금 자리에서 길을 찾는다.
# 노드·랜덤을 쓰지 않는 순수 코드라 테스트에서 바로 부를 수 있다.
#
# 속도 (웹에서 끊기지 않게, 2026-12-02):
#   - 결과를 방·상태별로 기억한다. 찾은 풀이 위의 모든 상태도 함께 기억하므로,
#     힌트대로 몇 걸음 가서 다시 열면 바로 나온다.
#   - plan()은 한 번에 끝까지 푼다 (테스트·개발용, 가장 어려운 방에서 데스크톱 1초 안팎).
#   - 게임 화면은 start() + run_for(job, usec) 로 프레임마다 조금씩 풀면 화면이 멈추지 않는다.
extends RefCounted

const Rules = preload("res://src/core/rules.gd")

# 힌트 탐색 한도. 지금 방들은 어느 자리에서든 1만여 상태 안에 풀린다. 넘으면 "모르겠어요"로 처리
const MAX_DEPTH := 60
const MAX_STATES := 150000
# 1단계 힌트가 보여 줄 최대 걸음 (중요한 행동이 나오면 그 전에 끊는다)
const STEP_CAP := 4
# run_for 가 시계를 볼 때까지 펼치는 상태 수
const CHUNK := 32

# 방 하나의 힌트 결과 (상태 키 -> {"ok", "path"}). 다른 방이면 비운다
static var _cache := {}
static var _cache_room := 0


## 힌트 결과 기억을 비운다 (측정·테스트용. 방이 바뀌면 저절로 비워진다)
static func clear_cache() -> void:
	_cache = {}
	_cache_room = 0


## 지금 상태에서 탈출까지의 최단 풀이를 한 번에 구한다. {"ok": bool, "path": Array[int]}
static func plan(L, s) -> Dictionary:
	var job := start(L, s)
	run_states(job, -1)
	return job["result"]


## 프레임에 나눠 푸는 힌트 계산. 기억해 둔 결과가 있으면 바로 끝난 상태로 돌려준다.
## 쓰는 법 (게임 화면):
##   var job := Hints.start(L, s)
##   매 프레임: if Hints.run_for(job, 4000): 결과 = job["result"]  ({"ok", "path"}, plan 과 같은 형식)
static func start(L, s) -> Dictionary:
	var room: int = L.def.hash()
	if room != _cache_room:
		_cache = {}
		_cache_room = room
	var job := {"L": L, "s": s, "done": false, "result": {"ok": false, "path": []}, "search": null}
	var key := Rules.state_key(s)
	if _cache.has(key):
		job["done"] = true
		job["result"] = _cache[key]
		return job
	job["search"] = Rules.search_begin(L, s, MAX_DEPTH, MAX_STATES)
	run_states(job, 0)  # 이미 끝난 상태(승리 등)면 바로 done
	return job


## 최대 usec 마이크로초 동안 푼다. 끝났으면 true
static func run_for(job: Dictionary, usec: int) -> bool:
	var until := Time.get_ticks_usec() + usec
	while not job["done"] and Time.get_ticks_usec() < until:
		run_states(job, CHUNK)
	return job["done"]


## 상태를 최대 n 개 더 펼친다 (n < 0 이면 끝까지). 끝났으면 true
static func run_states(job: Dictionary, n: int) -> bool:
	if job["done"]:
		return true
	if Rules.search_run(job["search"], n):
		var r: Dictionary = job["search"].result
		job["done"] = true
		job["search"] = null
		job["result"] = {"ok": r["ok"], "path": r["path"] if r["ok"] else []}
		_remember(job["L"], job["s"], job["result"])
	return job["done"]


## 결과를 기억한다. 풀이가 있으면 그 길 위의 상태마다 남은 풀이도 기억한다
## (최단 풀이의 뒷부분은 그 자리에서의 최단 풀이다).
static func _remember(L, s, result: Dictionary) -> void:
	if L.def.hash() != _cache_room:
		return
	_cache[Rules.state_key(s)] = result
	if not result["ok"]:
		return
	var path: Array = result["path"]
	var cur = s
	for i in path.size() - 1:
		cur = Rules.step(L, cur, path[i], false)
		if cur == null or cur.status != "play":
			break
		_cache[Rules.state_key(cur)] = {"ok": true, "path": path.slice(i + 1)}


## 1단계 힌트 "어디로?": 풀이의 앞부분을 따라가다 처음 나오는 중요한 행동(먹물·대기·카트 밀기·
## 물 채우기·수조 깨기)에서 멈춘다. 없으면 STEP_CAP 걸음까지. 그 지점과 할 일을 돌려준다.
## {"target": Vector2i, "key": "move|ink|wait|push|water|smash|exit", "dir": int, "steps": int}
static func waypoint(L, s, path: Array) -> Dictionary:
	var cur = s
	var steps := 0
	for a in path:
		var key := ""
		var before = cur
		if a >= 5:
			# 먹물: 지금 자리에서 그 방향으로 쏜다
			return {"target": Vector2i(cur.px, cur.py), "key": "ink", "dir": a - 5, "steps": steps}
		if a == Rules.WAIT:
			return {"target": Vector2i(cur.px, cur.py), "key": "wait", "dir": -1, "steps": steps}
		var n = Rules.step(L, cur, a, false)
		if n == null:
			break
		steps += 1
		if n.statues != before.statues:
			key = "push"
		elif n.broken.size() > before.broken.size():
			key = "smash"
		elif Rules.is_water(L, n, n.px, n.py) and not Rules.is_water(L, before, before.px, before.py):
			key = "water"
		elif n.status == "win":
			key = "exit"
		cur = n
		if key != "":
			return {"target": Vector2i(cur.px, cur.py), "key": key, "dir": a, "steps": steps}
		if steps >= STEP_CAP:
			break
	return {"target": Vector2i(cur.px, cur.py), "key": "move", "dir": -1, "steps": steps}
