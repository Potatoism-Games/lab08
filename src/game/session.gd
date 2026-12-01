# 현재 레벨, 지나온 상태 목록, 별점 계산.
# 되돌리기는 2026-12-01 사용자 결정으로 없앴다. hist는 [처음 상태, ..., 지금 상태]로,
# 막혔을 때 몇 수 전으로 가야 풀리는지 보는 힌트(hints.gd undo_to_solvable)용으로 남겨 둔다.
# 처음부터 다시는 main이 load_level을 다시 부른다.
extends RefCounted

const Rules = preload("res://src/core/rules.gd")
const Events = preload("res://src/game/events.gd")

var index := 0
var def: Dictionary
var level
var hist: Array = []
var cur


func load_level(i: int, d: Dictionary) -> void:
	index = i
	def = d
	level = Rules.parse_level(d)
	cur = Rules.create_state(level)
	hist = [cur]


## 행동을 적용한다. 성공하면 {"prev", "next", "events"}, 불가능하면 빈 Dictionary
func act(a: int) -> Dictionary:
	if cur == null or cur.status != "play":
		return {}
	var n = Rules.step(level, cur, a, true)
	if n == null:
		return {}
	var prev = cur
	hist.append(n)
	cur = n
	return {"prev": prev, "next": n, "events": Events.diff(level, prev, n)}


func par() -> int:
	return int(def.get("par", 0))


static func stars_for(moves: int, par_: int) -> int:
	if moves <= par_:
		return 3
	if moves <= ceili(par_ * 1.5):
		return 2
	return 1
