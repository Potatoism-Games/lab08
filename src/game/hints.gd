# 힌트 계산 (docs/octopus/03-HINTS.md). 규칙은 바꾸지 않고 솔버로 지금 자리에서 길을 찾는다.
# 노드·타이머·랜덤을 쓰지 않는 순수 코드라 테스트에서 바로 부를 수 있다.
extends RefCounted

const Rules = preload("res://src/core/rules.gd")

# 힌트 탐색 한도: 방이 작아서 이 안에서 거의 다 풀린다. 넘으면 "모르겠어요"로 처리
const MAX_DEPTH := 60
const MAX_STATES := 400000
# 1단계 힌트가 보여 줄 최대 걸음 (중요한 행동이 나오면 그 전에 끊는다)
const STEP_CAP := 4


## 지금 상태에서 탈출까지의 최단 풀이. {"ok": bool, "path": Array[int]}
static func plan(L, s) -> Dictionary:
	var r: Dictionary = Rules.solve_from(L, s, MAX_DEPTH, MAX_STATES)
	if r["ok"]:
		return {"ok": true, "path": r["path"]}
	return {"ok": false, "path": []}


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


## 막혔을 때: 히스토리를 거꾸로 보며 다시 풀 수 있는 가장 가까운 지점까지 몇 번 되돌려야 하는지.
## hist 는 [처음 상태, ..., 지금 상태]. 찾지 못하면 -1 (처음부터 다시가 낫다는 뜻)
static func undo_to_solvable(L, hist: Array, max_checks := 12) -> int:
	var n := hist.size()
	for back in range(1, mini(n, max_checks + 1)):
		var st = hist[n - 1 - back]
		if plan(L, st)["ok"]:
			return back
	return -1
