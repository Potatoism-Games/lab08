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
	if prev.color != next.color:
		ev.append({"type": "color", "c": next.color})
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
	elif next.status == "dried":
		ev.append({"type": "dried", "pos": Vector2i(next.px, next.py)})
	elif next.status == "win":
		ev.append({"type": "win", "pos": Vector2i(next.px, next.py)})
	return ev


static func has(ev: Array, type: String) -> bool:
	for e in ev:
		if e["type"] == type:
			return true
	return false
