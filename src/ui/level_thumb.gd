# 방 선택 카드의 작은 평면도 (리소 잉크로. 문어 방은 판과 같은 픽셀 색으로)
extends Control

const Rules = preload("res://src/core/rules.gd")

var L
var pal: Dictionary


func setup(level, p: Dictionary) -> void:
	L = level
	pal = p
	queue_redraw()


func _draw() -> void:
	if L == null:
		return
	if L.octo:
		_draw_octo()
		return
	var s := floorf(minf(size.x / L.w, size.y / L.h))
	var o := ((size - Vector2(L.w, L.h) * s) / 2.0).floor()
	for y in L.h:
		for x in L.w:
			var t: String = L.rows[y][x]
			var r := Rect2(o + Vector2(x, y) * s, Vector2(s, s))
			if t == "#":
				continue
			draw_rect(r.grow(-0.5), Color(pal["blue"], 0.16))
			match t:
				"E":
					draw_rect(r.grow(-s * 0.15), pal["red"])
				"Y", "R", "B":
					draw_circle(r.get_center(), s * 0.32, Color(pal[{"Y": "yellow", "R": "red", "B": "blue"}[t]]))
				"W":
					draw_rect(r.grow(-s * 0.2), Color(pal["blue"], 0.6), false, 1.5)
	for st in L.statues:
		draw_rect(Rect2(o + Vector2(st) * s, Vector2(s, s)).grow(-s * 0.22), Color(pal["blue"], 0.7))
	for g in L.def.get("guards", []):
		var p := Vector2(g["path"][0][0], g["path"][0][1]) if g["type"] == "aide" else Vector2(g["x"], g["y"])
		draw_circle(o + p * s + Vector2(s, s) / 2, s * 0.34, pal["blue"])
	draw_circle(o + Vector2(L.start) * s + Vector2(s, s) / 2, s * 0.34, pal["red"])


## 문어 방: 청록 벽, 베이지 바닥, 물 칸, 배수구, 연구원·카메라, 문어
func _draw_octo() -> void:
	var s := floorf(minf(size.x / L.w, size.y / L.h))
	var o := ((size - Vector2(L.w, L.h) * s) / 2.0).floor()
	draw_rect(Rect2(o, Vector2(L.w, L.h) * s), pal["wall"])
	for y in L.h:
		for x in L.w:
			var t: String = L.rows[y][x]
			var r := Rect2(o + Vector2(x, y) * s, Vector2(s, s))
			if t == "#":
				continue
			draw_rect(r, pal["floor_a"] if (x + y) % 2 == 0 else pal["floor_b"])
			match t:
				Rules.WATER:
					draw_rect(r.grow(-s * 0.12), pal["water"])
				"I":  # 얼음 진열대 (어시장, 명세 15-2)
					draw_rect(r.grow(-s * 0.1), Color("#cfeff5"))
					draw_rect(Rect2(r.position + Vector2(s * 0.2, s * 0.2), Vector2(s * 0.25, s * 0.12)), Color.WHITE)
				"E":
					draw_circle(r.get_center(), s * 0.34, pal["wall_dark"])
					draw_circle(r.get_center(), s * 0.2, pal["grout"])
	for st in L.statues:
		draw_rect(Rect2(o + Vector2(st) * s, Vector2(s, s)).grow(-s * 0.18), pal["wall_dark"])
	for g in L.def.get("guards", []):
		var p := Vector2(g["path"][0][0], g["path"][0][1]) if g["type"] == "aide" else Vector2(g["x"], g["y"])
		var cc := o + p * s + Vector2(s, s) / 2
		if g["type"] == "aide":
			draw_circle(cc, s * 0.34, Color("#f4efe3"))
			draw_arc(cc, s * 0.34, 0, TAU, 16, pal["wall_dark"], 1.5, true)
		else:
			draw_rect(Rect2(cc - Vector2(s, s) * 0.28, Vector2(s, s) * 0.56), pal["yellow"])
	# 호스 (어시장, 명세 15-1): 벽에 걸린 칸에 파란 점 + 뿌리는 쪽으로 짧은 선
	for h in L.def.get("hoses", []):
		var hc := o + Vector2(int(h["x"]), int(h["y"])) * s + Vector2(s, s) / 2
		var dv := Vector2(Rules.DX[int(h["dir"])], Rules.DY[int(h["dir"])])
		draw_line(hc, hc + dv * s * 0.9, Color("#7fd3e0"), maxf(1.5, s * 0.2))
		draw_circle(hc, s * 0.26, Color("#3a8fd0"))
	draw_circle(o + Vector2(L.start) * s + Vector2(s, s) / 2, s * 0.36, pal["red"])
