# 이전 상태와 다음 상태를 비교해 연출 이벤트를 만든다 (docs/04-TECH.md 3절).
# 렌더러와 소리는 이 이벤트만 본다. 규칙은 바꾸지 않는다.
extends RefCounted

const Rules = preload("res://src/core/rules.gd")


static func diff(L, prev, next) -> Array:
	var ev: Array = []
	var moved: bool = prev.px != next.px or prev.py != next.py
	var tile := Rules.tile_at(L, next.px, next.py)
	if moved:
		ev.append({"type": "move", "pos": Vector2i(next.px, next.py)})
		for i in next.statues.size():
			if next.statues[i] != prev.statues[i]:
				ev.append({"type": "push", "pos": next.statues[i]})
		if L.octo:
			var np = next.paint.get(Vector2i(next.px, next.py))
			if np != null and not is_same(np, prev.paint.get(Vector2i(next.px, next.py))):
				ev.append({"type": "stamp", "pos": Vector2i(next.px, next.py), "c": np.c, "dur": np.d - np.t})
		elif Rules.POOLS.contains(tile):
			ev.append({"type": "pool", "pos": Vector2i(next.px, next.py), "c": tile})
		elif tile == "W":
			ev.append({"type": "wash", "pos": Vector2i(next.px, next.py)})
		elif next.color != "":
			ev.append({"type": "stamp", "pos": Vector2i(next.px, next.py), "c": next.color})
	elif next.last_throw.is_empty():
		ev.append({"type": "wait"})
	# 이번 턴에 마른 발자국
	for k in prev.paint:
		var p = prev.paint[k]
		if prev.turn < p.d and not (next.turn < p.d) and is_same(next.paint.get(k), p):
			ev.append({"type": "dry", "pos": k})
	if not next.last_throw.is_empty():
		ev.append({"type": "throw", "from": next.last_throw["from"], "to": next.last_throw["to"],
			"hit": next.last_throw["hit"], "splash": next.last_splash})
	for i in next.guards.size():
		var g = next.guards[i]
		var pg = prev.guards[i]
		if g.type != "aide" or pg.mode == g.mode:
			continue
		if g.mode == "approach" or (g.mode == "track" and pg.mode == "patrol"):
			ev.append({"type": "spotted", "guard": i, "pos": Vector2i(g.x, g.y)})
		elif g.mode == "lost":
			ev.append({"type": "lost", "guard": i, "pos": Vector2i(g.x, g.y)})
	# 연구원이 새 젖은 자국(물·먹물)을 노리기 시작함 → 그 자국에 눈 표시가 튀어나온다
	if L.octo and next.status == "play":
		for i in next.guards.size():
			var tn := _trail_target(L, next, i)
			if tn.is_empty() or tn["kind"] == "follow":
				continue
			var tp := _trail_target(L, prev, i)
			if tp.is_empty() or tp["pos"] != tn["pos"]:
				ev.append({"type": "eye", "guard": i, "pos": tn["pos"]})
	# 먹물 실명이 풀림 (연구원·카메라 모두)
	for i in mini(prev.guards.size(), next.guards.size()):
		if prev.guards[i].blind > 0 and next.guards[i].blind == 0:
			ev.append({"type": "unblind", "guard": i, "pos": Vector2i(next.guards[i].x, next.guards[i].y)})
	if prev.color != next.color:
		ev.append({"type": "color", "c": next.color})
	# 어시장 (명세 15절): 호스 물줄기, 얼음
	if next.moves > prev.moves:
		for hi in L.hoses.size():
			var h: Dictionary = L.hoses[hi]
			if Rules.hose_fires(h, prev.turn):
				ev.append({"type": "hose_spray", "hose": hi, "from": Vector2i(h["x"], h["y"]), "dir": h["dir"],
					"cells": Rules.hose_cells(L, next, h)})
	if next.frozen and not prev.frozen:
		ev.append({"type": "freeze", "pos": Vector2i(next.px, next.py)})
	elif prev.frozen and not next.frozen:
		ev.append({"type": "thaw", "pos": Vector2i(next.px, next.py)})
	if L.octo and prev.water != next.water:
		ev.append({"type": "water_change", "from": prev.water, "to": next.water})
		if next.water > prev.water:
			ev.append({"type": "refill", "pos": Vector2i(next.px, next.py)})
		elif next.water <= 2 and prev.water > 2 and next.water > 0:
			ev.append({"type": "water_low", "water": next.water})
	if next.has_boss:
		for b in next.broken:
			if not prev.broken.has(b):
				ev.append({"type": "tank_break", "pos": b, "hit": next.bhp < prev.bhp})
		if next.bhp < prev.bhp:
			ev.append({"type": "boss_hit", "pos": Vector2i(next.bx, next.by), "hp": next.bhp})
			if next.bhp == 0:
				ev.append({"type": "boss_down", "pos": Vector2i(next.bx, next.by)})
		elif prev.bhp > 0 and (next.bx != prev.bx or next.by != prev.by or next.status == "caught"):
			ev.append({"type": "boss_slam", "pos": Vector2i(next.bx, next.by)})
		if prev.bhp > 0 and next.bhp > 0:
			var sc: Array[Vector2i] = Rules.shock_cells(L, next, next.bx, next.by)
			if not sc.is_empty():
				ev.append({"type": "shock", "cells": sc})
	if next.status == "caught":
		ev.append({"type": "caught", "guard": next.caught_by})
		# 보스에게 잡힘: 결과 창 전에 어떻게 죽었는지 다시 보여 준다
		if next.caught_by == Rules.CAUGHT_BY_SHOCK:
			ev.append({"type": "zap", "path": water_path(L, next, Vector2i(next.bx, next.by), Vector2i(next.px, next.py))})
		elif next.caught_by == Rules.CAUGHT_BY_BOSS:
			ev.append({"type": "grab", "pos": Vector2i(next.px, next.py)})
	elif next.status == "dried":
		ev.append({"type": "dried", "pos": Vector2i(next.px, next.py)})
	elif next.status == "win":
		ev.append({"type": "win", "pos": Vector2i(next.px, next.py)})
	return ev


## 판은 매 프레임 연구원마다 trail_target을 부른다 (board.gd _octo_intent, _octo_eyes).
## 규칙 상태는 step마다 새로 만들고 고치지 않으므로, 마지막으로 본 상태에 대한 결과를 기억해 두고
## 같은 상태면 다시 계산하지 않는다. diff()는 캐시 없이 _trail_target을 직접 쓴다.
static var _tt_state = null
static var _tt_cache := {}


## 연구원 gi 가 다음 턴에 노리는 젖은 자국 (렌더러 표시용, 규칙 함수를 읽기만 한다).
## kind: "notice" = 시야 안 자국을 봤고 다음 턴에 다가감, "chase" = 다가가는 중,
## "follow" = 자국을 밟고 따라가는 중 (pos = 다음에 밟을 자국).
## next = 다음 턴에 들어갈 칸, dir = 그 방향. 연구원이 아니거나 실명이면 빈 사전.
static func trail_target(L, s, gi: int) -> Dictionary:
	if not is_same(s, _tt_state):
		_tt_state = s
		_tt_cache = {}
	if not _tt_cache.has(gi):
		_tt_cache[gi] = _trail_target(L, s, gi)
	return _tt_cache[gi]


static func _trail_target(L, s, gi: int) -> Dictionary:
	if gi < 0 or gi >= s.guards.size():
		return {}
	var g = s.guards[gi]
	if g.type != "aide" or g.blind > 0:
		return {}
	var ahead := Vector2i(g.x + Rules.DX[g.facing], g.y + Rules.DY[g.facing])
	match g.mode:
		"approach":
			return {"kind": "chase", "pos": Vector2i(g.tx, g.ty), "next": ahead, "dir": g.facing}
		"track":
			var b: Dictionary = Rules._best_trail(L, s, g, gi)
			if b.is_empty():
				return {}
			var nb := Vector2i(b["nx"], b["ny"])
			return {"kind": "follow", "pos": nb, "next": nb, "dir": b["d"]}
		"patrol", "lost":
			var own := Vector2i(g.x, g.y)
			if Rules.is_wet(s, own) and s.paint[own].t > g.last:
				return {}  # 자기 칸 자국: 다음 턴부터 따라간다 (따라갈 칸은 그때 보인다)
			for v in Rules.vision_tiles(L, s, g):
				if Rules.is_wet(s, v) and s.paint[v].t > g.last:
					return {"kind": "notice", "pos": v, "next": ahead, "dir": g.facing}
	return {}


## 물 칸만 밟아 a 에서 b 까지 가는 가장 짧은 길 (감전이 흐른 길 그리기용). 없으면 [a, b]
static func water_path(L, s, a: Vector2i, b: Vector2i) -> Array:
	var prev := {a: a}
	var q: Array[Vector2i] = [a]
	var head := 0
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		if c == b:
			break
		for d in 4:
			var n := Vector2i(c.x + Rules.DX[d], c.y + Rules.DY[d])
			if not prev.has(n) and Rules.is_water(L, s, n.x, n.y):
				prev[n] = c
				q.append(n)
	if not prev.has(b):
		return [a, b]
	var out: Array = [b]
	var c2: Vector2i = b
	while c2 != a:
		c2 = prev[c2]
		out.push_front(c2)
	return out


static func has(ev: Array, type: String) -> bool:
	for e in ev:
		if e["type"] == type:
			return true
	return false
