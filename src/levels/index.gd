# 레벨 목록과 순서. 방을 추가하면 여기에 한 줄 넣는다.
extends RefCounted

const FILES := [
	preload("res://src/levels/f5_painting.gd"),
	preload("res://src/levels/f4_corridor.gd"),
	preload("res://src/levels/f4_sculpture.gd"),
	preload("res://src/levels/f3_print.gd"),
	preload("res://src/levels/f2_design.gd"),
	preload("res://src/levels/f1_lobby.gd"),
	# 문어 버전 (rules: octopus)
	preload("res://src/levels/o1_tank.gd"),
	preload("res://src/levels/o2_observe.gd"),
]


static func all() -> Array:
	var out: Array = []
	for f in FILES:
		out.append(f.DEF)
	return out
