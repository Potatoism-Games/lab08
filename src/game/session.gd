# 현재 레벨, 히스토리(되돌리기), 별점 계산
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


func can_undo() -> bool:
	return hist.size() > 1


func undo() -> bool:
	if hist.size() <= 1:
		return false
	hist.pop_back()
	cur = hist.back()
	return true


func restart() -> void:
	cur = hist[0]
	hist = [cur]


func par() -> int:
	return int(def.get("par", 0))


static func stars_for(moves: int, par_: int) -> int:
	if moves <= par_:
		return 3
	if moves <= ceili(par_ * 1.5):
		return 2
	return 1
