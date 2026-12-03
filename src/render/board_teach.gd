# 새 요소 소개 (레벨 "teach" 키): 스포트라이트, 그림 말풍선, 반투명 유령 연출. 첫 행동을 하면 사라진다.
extends "res://src/render/board_boss.gd"


# 방에 들어오면 (1) 그 요소 주변만 밝게 하는 스포트라이트, (2) 물건 위 그림 말풍선,
# (3) 할 수 있는 일을 보여 주는 반투명 "유령" 연출을 한다. 첫 행동을 하면 사라진다.
# 유령은 0.6초 뒤 한 번 1.8초 동안 나오고, 손대지 않으면 4초마다 다시 나온다.
# 유령은 그림일 뿐이라 상태를 바꾸지 않는다 (규칙 함수는 읽기만).
const TEACH_GHOST_DELAY := 0.6
const TEACH_GHOST_LEN := 1.8
const TEACH_GHOST_EVERY := 4.0


func _teach_draw(ts: float) -> void:
	var ta := _teach_alpha(ts)
	if ta <= 0.0:
		return
	var plan := _teach_plan()
	if plan.is_empty():
		return
	var focus: Array = plan["focus"]
	_teach_spot(focus, ta, ts)
	# 유령 진행도 k (0..1), 쉬는 동안은 -1
	var u := (ts - _teach_t0) / 1000.0 - TEACH_GHOST_DELAY
	var k := -1.0
	if u >= 0.0:
		var m := fmod(u, TEACH_GHOST_EVERY)
		if m < TEACH_GHOST_LEN:
			k = m / TEACH_GHOST_LEN
	if reduce_motion and k >= 0.0:
		k = 0.7  # 움직임 줄이기: 유령은 멈춘 한 장면으로
	if k >= 0.0:
		var env := clampf(k / 0.12, 0.0, 1.0) * clampf((1.0 - k) / 0.15, 0.0, 1.0)
		_teach_ghost(plan, k, env * ta, ts)
	_teach_bubble(plan["anchor"], plan["icon"], String(plan.get("label", "")), ta, ts)


## 요소별로 비출 칸, 말풍선 자리, 아이콘, 유령 재료를 고른다. 대상이 방에 없으면 빈 사전.
func _teach_plan() -> Dictionary:
	var me := Vector2i(cur.px, cur.py)
	var aide := _teach_guard("aide")
	var cam := _teach_guard("guard")
	match _teach:
		"move":
			var d := _teach_free_dir(me)
			return {"focus": [me], "anchor": me, "icon": "move", "to": me + _dv(d) if d >= 0 else me}
		"water", "wait_water":
			var w := _teach_nearest_water(me)
			var f: Array = [me]
			if w != me and w.x >= 0:
				f.append(w)
			# wait_water: 글자 없이 물방울만 (톡 = 기다리기 손가락 안내는 조작 세션의 "hint"가 맡는다)
			return {"focus": f, "anchor": me, "icon": "drop" if _teach == "water" else "wait", "water": w}
		"camera":
			if cam < 0:
				return {}
			var g = cur.guards[cam]
			return {"focus": [Vector2i(g.x, g.y)], "anchor": Vector2i(g.x, g.y), "icon": "cam", "g": cam}
		"researcher":
			if aide < 0:
				return {}
			var g2 = cur.guards[aide]
			return {"focus": [Vector2i(g2.x, g2.y)], "anchor": Vector2i(g2.x, g2.y), "icon": "eye", "g": aide}
		"trail_lure", "ink_bait":
			if aide < 0:
				return {}
			var g3 = cur.guards[aide]
			var gp := Vector2i(g3.x, g3.y)
			var bait := _teach_bait_cell(aide)
			return {"focus": [gp, bait] if _teach == "trail_lure" else [gp, bait, me], "anchor": gp,
				"icon": "lure" if _teach == "trail_lure" else "bait", "g": aide, "bait": bait}
		"trail_strength":
			var d2 := _teach_free_dir(me)
			var c2 := me + _dv(d2) if d2 >= 0 else me
			return {"focus": [me, c2], "anchor": me, "icon": "strength", "cell": c2}
		"cart_push":
			var best := {}
			for i in cur.statues.size():
				var sp: Vector2i = cur.statues[i]
				for d3 in [1, 2, 3, 0]:
					if _teach_can_push(sp, d3):
						best = {"i": i, "d": d3}
						break
				if not best.is_empty():
					break
			if best.is_empty():
				if cur.statues.is_empty():
					return {}
				best = {"i": 0, "d": -1}
			var cp: Vector2i = cur.statues[best["i"]]
			return {"focus": [cp], "anchor": cp, "icon": "push", "cart": cp, "d": best["d"]}
		"cart_block":
			if cur.statues.is_empty():
				return {}
			var cp2: Vector2i = cur.statues[0]
			var gi := _teach_nearest_guard(cp2)
			var f2: Array = [cp2]
			var spot := Vector2i(-1, -1)
			if gi >= 0:
				var g4 = cur.guards[gi]
				f2.append(Vector2i(g4.x, g4.y))
				var vt := Rules.vision_tiles(L, cur, g4)
				if not vt.is_empty():
					spot = vt[0]
			return {"focus": f2, "anchor": cp2, "icon": "block", "g": gi, "spot": spot}
		"ink_blind":
			var t := aide if aide >= 0 else cam
			if t < 0:
				return {}
			var g5 = cur.guards[t]
			return {"focus": [Vector2i(g5.x, g5.y), me], "anchor": Vector2i(g5.x, g5.y), "icon": "ink_eye", "g": t}
		"claw":
			if not cur.has_boss:
				return {}
			var tgt := Vector2i(cur.btx, cur.bty)
			return {"focus": [Vector2i(cur.bx, cur.by), tgt], "anchor": tgt, "icon": "claw", "tgt": tgt}
		"shock":
			var cells: Array = []
			if cur.has_boss:
				cells = Rules.shock_cells(L, cur, cur.btx, cur.bty)
			if cells.is_empty():
				for y in L.h:
					for x in L.w:
						if Rules.is_water(L, cur, x, y):
							cells.append(Vector2i(x, y))
			if cells.is_empty():
				return {}
			return {"focus": cells, "anchor": cells[0], "icon": "bolt", "cells": cells}
	return {}


func _dv(d: int) -> Vector2i:
	return Vector2i(Rules.DX[d], Rules.DY[d])


func _teach_guard(type: String) -> int:
	var best := -1
	var bd := 1 << 20
	for i in cur.guards.size():
		var g = cur.guards[i]
		if g.type != type:
			continue
		var dd: int = absi(g.x - cur.px) + absi(g.y - cur.py)
		if dd < bd:
			bd = dd
			best = i
	return best


func _teach_nearest_guard(c: Vector2i) -> int:
	var best := -1
	var bd := 1 << 20
	for i in cur.guards.size():
		var g = cur.guards[i]
		var dd: int = absi(g.x - c.x) + absi(g.y - c.y)
		if dd < bd:
			bd = dd
			best = i
	return best


## 문어가 실제로 갈 수 있는 방향 (오른쪽 → 아래 → 왼쪽 → 위 순서로)
func _teach_free_dir(c: Vector2i) -> int:
	for d in [1, 2, 3, 0]:
		var n := c + _dv(d)
		if Rules.tile_at(L, n.x, n.y) == "." and Rules.statue_at(cur, n.x, n.y) < 0 and Rules.guard_at(cur, n.x, n.y, -1) < 0:
			return d
	return -1


func _teach_nearest_water(c: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var bd := 1 << 20
	for y in L.h:
		for x in L.w:
			if Rules.tile_at(L, x, y) != "#" and Rules.is_water(L, cur, x, y):
				var dd: int = absi(x - c.x) + absi(y - c.y)
				if dd < bd:
					bd = dd
					best = Vector2i(x, y)
	return best


## 카트를 d 쪽으로 밀 수 있는 자리인지 (뒤에 문어가 설 칸, 앞에 빈 바닥)
func _teach_can_push(sp: Vector2i, d: int) -> bool:
	var back := sp - _dv(d)
	var front := sp + _dv(d)
	if Rules.tile_at(L, back.x, back.y) == "#" or Rules.statue_at(cur, back.x, back.y) >= 0:
		return false
	return Rules.tile_at(L, front.x, front.y) == "." and Rules.statue_at(cur, front.x, front.y) < 0 and Rules.guard_at(cur, front.x, front.y, -1) < 0


## 미끼 자국을 놓을 칸: 연구원 시야의 가장 먼 칸 (없으면 바로 옆 빈 칸)
func _teach_bait_cell(gi: int) -> Vector2i:
	var g = cur.guards[gi]
	var vt := Rules.vision_tiles(L, cur, g)
	if not vt.is_empty():
		return vt[vt.size() - 1]
	var d := _teach_free_dir(Vector2i(g.x, g.y))
	return Vector2i(g.x, g.y) + _dv(d) if d >= 0 else Vector2i(g.x, g.y)


## 스포트라이트: 비출 칸에서 멀수록 어둡게 (칸 단위 그러데이션이라 픽셀 판과 어울림) + 맥박 고리
func _teach_spot(focus: Array, ta: float, ts: float) -> void:
	for y in L.h:
		for x in L.w:
			var dmin := 1e9
			for f in focus:
				dmin = minf(dmin, Vector2(x - f.x, y - f.y).length())
			var a := clampf((dmin - 0.8) * 0.32, 0.0, 0.62) * ta
			if a > 0.01:
				draw_rect(Rect2(Vector2(x * S, y * S), Vector2(S, S)), Color(0.02, 0.04, 0.06, a))
	var pulse := 0.0 if reduce_motion else 0.5 + 0.5 * sin(ts / 260.0)
	var f0: Vector2i = focus[0]
	var col: Color = pal["yellow"]
	_parc(_center(f0), S * (0.62 + 0.06 * pulse), 0, TAU, 32, Color(OCTO_INK, 0.5 * ta), maxf(4.0, S * 0.1), true)
	_parc(_center(f0), S * (0.62 + 0.06 * pulse), 0, TAU, 32, Color(col, (0.65 + 0.3 * pulse) * ta), maxf(2.0, S * 0.05), true)


## 그림 말풍선: 대상 칸 위 (판 위쪽 끝이면 아래). 글자는 짧은 label 하나만
func _teach_bubble(anchor: Vector2i, icon: String, label: String, ta: float, ts: float) -> void:
	var c := _center(anchor)
	var r := S * 0.4
	var up := anchor.y >= 1 and c.y - S * 1.0 - r > -S * 0.1
	var bob := 0.0 if reduce_motion else sin(ts / 300.0) * S * 0.04
	var at := c + Vector2(0, (-S * 1.02 if up else S * 1.0) + bob)
	var half_w := r + (S * 0.3 if label != "" else 0.0)
	at.x = clampf(at.x, half_w + 2.0, L.w * S - half_w - 2.0)
	var fill := Color("#fbf6ea") if not pal["dark"] else Color("#f0eadc")
	var ink := Color(OCTO_INK, ta)
	# 꼬리
	var tip := c + Vector2(0, -S * 0.42 if up else S * 0.42)
	var tail_y := at.y + (r * 0.8 if up else -r * 0.8)
	var tail := PackedVector2Array([Vector2(at.x - r * 0.3, tail_y), Vector2(at.x + r * 0.3, tail_y), tip.lerp(Vector2(at.x, tail_y), 0.35)])
	_pfill_poly(tail, Color(fill, ta))
	_ppoly(PackedVector2Array([tail[0], tail[2], tail[1]]), ink, maxf(1.5, S * 0.04), true)
	# 몸통 (알약)
	var body := Rect2(at - Vector2(half_w, r), Vector2(half_w * 2.0, r * 2.0))
	_prect(Rect2(body.position + Vector2(2, 3), body.size).grow(-r * 0.0), Color(0, 0, 0, 0.3 * ta))
	_pdisc(at - Vector2(half_w - r, 0), r, Color(fill, ta))
	_pdisc(at + Vector2(half_w - r, 0), r, Color(fill, ta))
	_prect(Rect2(at - Vector2(half_w - r, r), Vector2((half_w - r) * 2.0, r * 2.0)), Color(fill, ta))
	_parc(at - Vector2(half_w - r, 0), r, PI / 2, PI * 1.5, 16, ink, maxf(1.5, S * 0.04), true)
	_parc(at + Vector2(half_w - r, 0), r, -PI / 2, PI / 2, 16, ink, maxf(1.5, S * 0.04), true)
	_pline(at + Vector2(-(half_w - r), -r), at + Vector2(half_w - r, -r), ink, maxf(1.5, S * 0.04), true)
	_pline(at + Vector2(-(half_w - r), r), at + Vector2(half_w - r, r), ink, maxf(1.5, S * 0.04), true)
	# 꼬리 이음새 가리기
	_pline(Vector2(at.x - r * 0.26, tail_y), Vector2(at.x + r * 0.26, tail_y), Color(fill, ta), maxf(2.0, S * 0.06))
	var ic := at - Vector2(S * 0.3 if label != "" else 0.0, 0)
	_teach_icon(icon, ic, r * 0.78, ta, ts)
	if label != "":
		_text(label, at + Vector2(S * 0.28, 0), S * 0.3, ink)


func _teach_icon(icon: String, c: Vector2, r: float, ta: float, ts: float) -> void:
	var water_c: Color = pal.get("water", pal["blue"])
	match icon:
		"move":
			for d in 4:
				_chevron(c + Vector2(Rules.DX[d], Rules.DY[d]) * r * 0.62, d, r * 0.36, Color(pal["yellow"], ta))
			_pdisc(c, r * 0.18, Color(OCTO_INK, ta))
		"drop", "wait":
			_drop(c + Vector2(0, r * 0.08), r * 0.72, Color(water_c, ta), ta)
		"cam":
			_tex_c(_sprite("octo/camera_down"), c + Vector2(0, r * 0.08), r * 1.25, Color(1, 1, 1, ta))
			var a0 := -PI * 0.15 if reduce_motion else fmod(ts / 500.0, TAU)
			_parc(c, r * 0.95, a0, a0 + PI * 1.2, 18, Color(pal["red"], ta), maxf(2.0, r * 0.14), true)
			var tip := c + Vector2(cos(a0 + PI * 1.2), sin(a0 + PI * 1.2)) * r * 0.95
			_pdisc(tip, r * 0.16, Color(pal["red"], ta))
		"eye":
			_eye_icon(c, r * 0.85, pal["yellow"], ta, false)
		"lure", "bait":
			var spr := "octo/trail_big" if icon == "lure" else "octo/ink"
			_tex_c(_sprite(spr), c + Vector2(-r * 0.3, r * 0.25), r * 1.2, Color(1, 1, 1, ta))
			_eye_icon(c + Vector2(r * 0.35, -r * 0.35), r * 0.5, pal["red"], ta, false)
		"strength":
			_tex_c(_sprite("octo/trail_big"), c + Vector2(-r * 0.5, 0), r * 0.95, Color(1, 1, 1, ta))
			_tex_c(_sprite("octo/trail_small"), c + Vector2(r * 0.6, r * 0.1), r * 0.55, Color(1, 1, 1, ta * 0.8))
			_chevron(c + Vector2(r * 0.05, 0), 1, r * 0.2, Color(OCTO_INK, ta))
		"push":
			_tex_c(_sprite("octo/cart"), c + Vector2(-r * 0.2, 0), r * 1.2, Color(1, 1, 1, ta))
			var nudge := 0.0 if reduce_motion else (0.5 + 0.5 * sin(ts / 170.0)) * r * 0.2
			_chevron(c + Vector2(r * 0.65 + nudge, 0), 1, r * 0.32, Color(pal["yellow"], ta))
		"block":
			_eye_icon(c, r * 0.85, pal["yellow"], ta, true)
		"ink_eye":
			_drop(c + Vector2(-r * 0.4, -r * 0.1), r * 0.5, Color(OCTO_INK, ta), ta)
			_parc(c + Vector2(r * 0.35, -r * 0.05), r * 0.42, PI * 0.15, PI * 0.85, 10, Color(OCTO_INK, ta), maxf(1.5, r * 0.16), true)
		"claw":
			_chevron(c + Vector2(0, -r * 0.2), 2, r * 0.45, Color(pal["red"], ta))
			_pline(c + Vector2(-r * 0.6, r * 0.55), c + Vector2(r * 0.6, r * 0.55), Color(OCTO_INK, ta), maxf(2.0, r * 0.16), true)
		"bolt":
			_bolt(c, r, ta)


## 반투명 유령 그림 (스프라이트를 옅고 푸르스름하게)
func _ghost(name: String, foot: Vector2, h: float, a: float, flip := false) -> void:
	_tex_bottom(_sprite(name), foot, h, Color(0.75, 0.92, 1.0, 0.55 * a), flip)


func _ghost_octo(cell_pos: Vector2, facing: int, a: float, hop := 0.0) -> void:
	var spec := _facing_sprite("octo/octo", facing)
	var foot := cell_pos * S + Vector2(S / 2, S * 0.86 - hop)
	# 지금 고른 스킨으로. 모자로 키가 큰 그림은 도트 한 칸이 기본 문어와 같게 높이를 늘린다 (board_actors 와 같은 방식)
	var h := S * 0.82
	var tex := Skins.tex(spec[0], skin)
	var base := _sprite(spec[0])
	if tex == null or base == null:
		return
	h *= tex.get_height() / float(base.get_height())
	_tex_bottom(tex, foot, h, Color(0.75, 0.92, 1.0, 0.55 * a), spec[1])
	var dsz := _px_size(tex.get_size(), h / tex.get_height())
	Skins.draw_props(self, skin, spec[0], dsz.y, dsz.x, spec[1], 0.0, 0.55 * a, foot, -1.0)


func _ghost_guard(cell_pos: Vector2, facing: int, a: float) -> void:
	var spec := _facing_sprite("octo/researcher", facing)
	_ghost(spec[0], cell_pos * S + Vector2(S / 2, S * 0.86), S * 1.08, a, spec[1])


## 점선 (흐르는 점), from → to
func _teach_dots(a: Vector2, b: Vector2, col: Color, k: float, alpha: float) -> void:
	var d := b - a
	var n := maxi(2, int(d.length() / (S * 0.2)))
	for i in n:
		var t := float(i) / float(n)
		if t > k:
			break
		var p := a + d * t
		_pdisc(p, S * 0.05 + 1.5, Color(OCTO_INK, 0.6 * alpha))
		_pdisc(p, S * 0.05, Color(col, alpha))


func _teach_ghost(plan: Dictionary, k: float, a: float, ts: float) -> void:
	var me := Vector2(cur.px, cur.py)
	match _teach:
		"move":
			var to := Vector2(plan["to"])
			if to != me:
				var d := Rules.dir_to_v(Vector2i(me), Vector2i(to))
				var t := _ease(clampf((k - 0.15) / 0.5, 0.0, 1.0))
				_ghost_octo(me.lerp(to, t), d, a, sin(PI * t) * S * 0.2)
		"water", "wait_water":
			var w: Vector2i = plan["water"]
			if w.x < 0:
				return
			var wc := _center(w)
			if _teach == "wait_water":
				# 톡: 물 위에서 기다리면 물방울이 다시 찬다 → 퍼지는 물결 + 차오르는 방울
				for i in 2:
					var rk := fmod(k * 2.0 + i * 0.5, 1.0)
					_parc(_center(Vector2i(me)), S * (0.2 + 0.45 * rk), 0, TAU, 24, Color(1, 1, 1, (1.0 - rk) * a), maxf(2.0, S * 0.05), true)
			for i in 3:
				var dk := clampf(k * 1.4 - i * 0.18, 0.0, 1.0)
				if dk <= 0.0 or dk >= 1.0:
					continue
				var p := wc + Vector2((i - 1) * S * 0.22, -S * 0.1 - dk * S * 0.45)
				_drop(p, S * 0.12, Color(pal.get("water", pal["blue"]), a * (1.0 - dk)), a * (1.0 - dk))
			if Vector2(w) != me and _teach == "water":
				_teach_dots(_center(Vector2i(me)), wc, Color.WHITE, clampf(k * 1.6, 0.0, 1.0), a)
				_ghost_octo(Vector2(w), 2, a * clampf((k - 0.5) * 3.0, 0.0, 1.0))
		"camera":
			var g = cur.guards[plan["g"]]
			# 도는 화살만: 지금 보는 방향 → 다음 방향 (다음 시야 칸은 미리 그리지 않는다. 헷갈린다는 피드백, 2026-12-01)
			var lf: int = g.facing
			var nf: int = Rules.cam_look(g)
			var c := _center(Vector2i(g.x, g.y)) - Vector2(0, S * 0.36)
			var a0 := atan2(Rules.DY[lf], Rules.DX[lf])
			var a1 := a0 + PI / 2 * _ease(clampf(k * 1.5, 0.0, 1.0))
			_parc(c, S * 0.55, a0, a1, 16, Color(pal["red"], a), maxf(2.5, S * 0.07), true)
			_chevron(c + Vector2(cos(a1), sin(a1)) * S * 0.55, nf if a1 - a0 > PI / 4 else lf, S * 0.13, Color(pal["red"], a))
		"researcher":
			var gi: int = plan["g"]
			var g2 = cur.guards[gi]
			var path: Array = L.paths[gi]
			if path.size() >= 2:
				var ni: int = clampi(g2.idx + g2.step_dir, 0, path.size() - 1)
				if ni == g2.idx:
					ni = clampi(g2.idx - g2.step_dir, 0, path.size() - 1)
				var to2 := Vector2(path[ni])
				var t2 := _ease(clampf((k - 0.1) / 0.6, 0.0, 1.0))
				_ghost_guard(Vector2(g2.x, g2.y).lerp(to2, t2), Rules.dir_to_v(Vector2i(g2.x, g2.y), Vector2i(to2)), a)
			for v in Rules.vision_tiles(L, cur, g2):
				var pv := 0.5 + 0.5 * sin(k * TAU * 2.0)
				draw_rect(Rect2(Vector2(v.x * S + 3, v.y * S + 3), Vector2(S - 6, S - 6)), Color(pal["yellow"], 0.9 * a), false, maxf(2.0, S * 0.05 * (1.0 + pv)))
		"trail_lure", "ink_bait":
			var g3 = cur.guards[plan["g"]]
			var gp := Vector2(g3.x, g3.y)
			var bait: Vector2i = plan["bait"]
			var bc := _center(bait)
			var k0 := 0.0
			if _teach == "ink_bait":
				# 먹물을 뿜어 자국을 만든다 (포물선)
				k0 = 0.3
				var tp := clampf(k / k0, 0.0, 1.0)
				if tp < 1.0:
					var p0 := _center(Vector2i(me))
					var pp := p0.lerp(bc, tp) - Vector2(0, sin(PI * tp) * S * 0.8)
					_pdisc(pp, S * 0.1, Color(OCTO_INK, a))
			var appear := clampf((k - k0) / 0.12, 0.0, 1.0)
			if appear > 0.0:
				var spr := "octo/trail_big" if _teach == "trail_lure" else "octo/ink"
				_tex_c(_sprite(spr), bc, S * 0.8 * (0.6 + 0.4 * appear), Color(1, 1, 1, 0.8 * a))
			var walk := clampf((k - k0 - 0.12) / (0.85 - k0 - 0.12), 0.0, 1.0)
			if walk > 0.0:
				_teach_dots(_center(Vector2i(gp)) - Vector2(0, S * 0.25), bc, pal["red"], walk, a)
				var to3 := Vector2(bait)
				_ghost_guard(gp.lerp(to3, _ease(walk)), Rules.dir_to_v(Vector2i(gp), bait), a)
				if walk > 0.15:
					_eye_icon(bc - Vector2(0, S * 0.2), S * 0.22, pal["red"], a, false)
		"trail_strength":
			var cell: Vector2i = plan["cell"]
			var rem := 4 - int(clampf(k * 4.6, 0.0, 4.0))
			if rem > 0:
				var cc := _center(cell)
				var big := rem >= 3
				_tex_c(_sprite("octo/trail_big" if big else "octo/trail_small"), cc, S * 0.8 * (1.0 if big else (0.85 if rem == 2 else 0.62)), Color(1, 1, 1, a))
				var r := maxf(1.5, S * 0.05)
				var gap := r * 2.6
				var x0 := cc.x - gap * (rem - 1) / 2.0
				for i in rem:
					_pdisc(Vector2(x0 + gap * i, cc.y + S * 0.36), r + 1.0, Color(0, 0, 0, 0.45 * a))
					_pdisc(Vector2(x0 + gap * i, cc.y + S * 0.36), r, Color(pal.get("water", pal["blue"]), a))
		"cart_push":
			var d4: int = plan["d"]
			if d4 < 0:
				return
			var cp := Vector2(plan["cart"])
			var f := Vector2(_dv(d4))
			var t4 := _ease(clampf((k - 0.15) / 0.55, 0.0, 1.0))
			_ghost_octo(cp - f + f * t4, d4, a)
			_ghost("octo/cart", (cp + f * t4) * S + Vector2(S / 2, S * 0.92), S * 0.95, a)
			if t4 > 0.0:
				for i in 3:
					var puff := cp * S + Vector2(S / 2, S * 0.85) + f * S * t4 - f * S * (0.3 + 0.12 * i)
					_pdisc(puff, S * 0.05 * (1.0 + i * 0.3), Color(1, 1, 1, 0.5 * a * (1.0 - t4 * 0.5)))
		"cart_block":
			var spot: Vector2i = plan["spot"]
			var gi2: int = plan["g"]
			if spot.x < 0 or gi2 < 0:
				return
			var g4 = cur.guards[gi2]
			var f2 := Vector2(_dv(g4.facing))
			var cp2 := Vector2(plan["anchor"])
			var t5 := _ease(clampf((k - 0.1) / 0.45, 0.0, 1.0))
			_ghost("octo/cart", cp2.lerp(Vector2(spot), t5) * S + Vector2(S / 2, S * 0.92), S * 0.95, a)
			if t5 >= 1.0:
				var edge := _center(spot) - f2 * S * 0.5
				var side := Vector2(-f2.y, f2.x)
				_pline(edge - side * S * 0.36, edge + side * S * 0.36, Color(OCTO_INK, a), maxf(4.0, S * 0.14), true)
				_pline(edge - side * S * 0.33, edge + side * S * 0.33, Color(pal["yellow"], a), maxf(2.0, S * 0.08), true)
				_eye_icon(edge + f2 * S * 0.3 - Vector2(0, S * 0.1), S * 0.2, pal["yellow"], a, true)
		"ink_blind":
			var g5 = cur.guards[plan["g"]]
			var gc := _center(Vector2i(g5.x, g5.y))
			var head := gc - Vector2(0, S * (0.36 if g5.type == "aide" else 0.55))
			var tp2 := clampf(k / 0.35, 0.0, 1.0)
			if tp2 < 1.0:
				var p1 := _center(Vector2i(me))
				_pdisc(p1.lerp(head, tp2) - Vector2(0, sin(PI * tp2) * S * 0.8), S * 0.1, Color(OCTO_INK, a))
			else:
				_ink_face(head, S * 0.17, ts, a)
				_blind_bubble(head + Vector2(S * 0.42, -S * 0.2), 2)
		"claw":
			var tgt: Vector2i = plan["tgt"]
			var tc := _center(tgt)
			var drop := _ease(clampf(k / 0.5, 0.0, 1.0))
			_parc(tc, S * (0.9 - 0.5 * drop), 0, TAU, 24, Color(pal["red"], a), maxf(2.5, S * 0.07), true)
			if drop >= 1.0:
				var ring := clampf((k - 0.5) / 0.4, 0.0, 1.0)
				_parc(tc, S * (0.3 + 0.5 * ring), 0, TAU, 24, Color(Color.WHITE, a * (1.0 - ring)), maxf(2.0, S * 0.05), true)
		"shock":
			var cells: Array = plan["cells"]
			for i in cells.size():
				var lk := clampf(k * 1.3 - float(i) / maxf(1.0, cells.size()) * 0.3, 0.0, 1.0)
				if lk <= 0.0 or lk >= 1.0:
					continue
				var cc2 := _center(cells[i])
				var pts := PackedVector2Array()
				for j in 6:
					var fj := j / 5.0
					pts.append(cc2 + Vector2(lerpf(-S * 0.35, S * 0.35, fj), S * 0.16 * (1 if (j + int(ts / 90.0)) % 2 == 0 else -1)))
				_ppoly(pts, Color(Color.WHITE, a), maxf(3.0, S * 0.08))
				_ppoly(pts, Color(pal["yellow"], a), maxf(1.5, S * 0.04))
