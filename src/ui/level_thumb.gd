# 방 선택 카드의 작은 평면도 (리소 잉크로)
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
