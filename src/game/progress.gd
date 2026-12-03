# 모으기: 깬 방 수와 별 합계, 그걸로 열리는 스킨(skin_table.gd 의 need)과 도전 방(Levels.hard() 의 needStars).
# 저장에는 방별 별 수만 있고 (save_store best), 열렸는지는 늘 여기서 계산한다. 별은 쓰는 게 아니라 쌓이기만 한다.
# store = save_store.gd
extends RefCounted

const Levels = preload("res://src/levels/index.gd")
const Table = preload("res://src/game/skin_table.gd")
const DEV_ALL_DEFAULT := false  # 개발자 모드 (제목 7번 톡): 스킨·도전 방 전부 열림
const HARD_STEP := 30           # needStars 가 없는 도전 방: 첫 방 30개, 다음 60개 …

static var _by_id := {}
static var _hard: Array = []


## {"rooms": 깬 방 수, "stars": 별 합계}. 도전 방도 센다. 별이 바뀔 때만 다시 센다 (store 가 비운다)
static func totals(store) -> Dictionary:
	if store.totals.is_empty():
		var rooms := 0
		var stars := 0
		for d in Levels.all() + Levels.hard():
			var b: int = store.best(d["id"])
			rooms += int(b > 0)
			stars += b
		store.totals = {"rooms": rooms, "stars": stars}
	return store.totals


static func dev_all(store) -> bool:
	return bool(store.get_setting("dev_all", DEV_ALL_DEFAULT))


# ---------- 스킨 ----------

static func skin(id: String) -> Dictionary:
	if _by_id.is_empty():
		for e in Table.LIST:
			_by_id[e["id"]] = e
	return _by_id.get(id, {})


static func owns(store, e: Dictionary) -> bool:
	if e.is_empty():
		return false
	if not e.has("need") or dev_all(store) or e["id"] in store.cfg.get_value("wallet", "skins", []):
		return true
	var need: Array = e["need"]
	match need[0]:
		"rooms", "stars":
			return totals(store)[need[0]] >= need[1]
		"room":
			return store.best(need[1]) > 0
	return false  # gems: 아직 팔지 않는다


## 지금 입고 있는 스킨. 고른 스킨이 잠겨 있으면 기본
static func equipped(store) -> String:
	if store.forced_skin != "":
		return store.forced_skin
	var id := String(store.get_setting("skin", "classic"))
	return id if owns(store, skin(id)) else "classic"


## 잠금 버튼 글: [조건, 진행]. 진행은 없을 수 있다
static func condition(store, e: Dictionary) -> Array:
	var need: Array = e.get("need", [])
	if need.is_empty():
		return ["", ""]
	match need[0]:
		"rooms":
			return ["방 %d개 깨기" % need[1], "(%d/%d)" % [totals(store)["rooms"], need[1]]]
		"stars":
			return ["별 %d개 모으기" % need[1], "(%d/%d)" % [totals(store)["stars"], need[1]]]
		"room":
			for d in Levels.all() + Levels.hard():
				if d["id"] == need[1]:
					return ["'%s' 깨기" % d["title"], ""]
	return ["준비 중", ""]


# ---------- 도전 방 ----------

static func hard_rooms() -> Array:
	if _hard.is_empty():
		_hard = Levels.hard()
	return _hard


static func hard_need(k: int) -> int:
	return int(hard_rooms()[k].get("needStars", HARD_STEP * (k + 1)))


static func hard_open(store, k: int) -> bool:
	return dev_all(store) or totals(store)["stars"] >= hard_need(k)


# ---------- 탈출 화면 ----------

## 지금 열려 있는 것. 별을 저장하기 전에 찍어 두고 news() 에 넘긴다
static func snapshot(store) -> Dictionary:
	return {
		"skins": Table.LIST.filter(func(e): return owns(store, e)),
		"hard": range(hard_rooms().size()).filter(func(k): return hard_open(store, k)),
	}


## before 뒤로 새로 열린 것 (같은 모양)
static func news(store, before: Dictionary) -> Dictionary:
	var now := snapshot(store)
	for key in now:
		now[key] = now[key].filter(func(x): return not before[key].has(x))
	return now


## 가장 가까운 다음 해금 한 줄 ("냥문어까지 3방"). 다 열었으면 "". 방 하나 = 별 3개로 쳐서 비교한다
static func nearest(store) -> String:
	var t := totals(store)
	var best := INF
	var text := ""
	for e in Table.LIST:
		var need: Array = e.get("need", [""])
		if not need[0] in ["rooms", "stars"] or owns(store, e):
			continue
		var left: int = need[1] - t[need[0]]
		var cost := float(left) if need[0] == "rooms" else left / 3.0
		if cost < best:
			best = cost
			text = "%s까지 %s" % [e["name"], "%d방" % left if need[0] == "rooms" else "별 %d개" % left]
	for k in hard_rooms().size():
		var left: int = hard_need(k) - t["stars"]
		if not hard_open(store, k) and left / 3.0 < best:
			best = left / 3.0
			text = "도전 방까지 별 %d개" % left
	return text
