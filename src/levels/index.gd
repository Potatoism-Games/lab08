# 레벨 목록과 순서. 방을 추가하면 여기에 한 줄 넣는다.
extends RefCounted

# octopus 브랜치는 문어 버전(실험체 08)만 보여 준다.
const FILES := [
	preload("res://src/levels/o1_tank.gd"),
	preload("res://src/levels/o2_observe.gd"),
	preload("res://src/levels/o3_cart.gd"),
	preload("res://src/levels/o4_pair.gd"),
	preload("res://src/levels/o5_center.gd"),
]

# 미대 버전 방 (main 브랜치의 게임). 규칙 코드가 미대 규칙도 계속 지원하므로
# 회귀 테스트(tests/run_tests.gd)에서만 쓴다.
const ART_FILES := [
	preload("res://src/levels/f5_painting.gd"),
	preload("res://src/levels/f4_corridor.gd"),
	preload("res://src/levels/f4_sculpture.gd"),
	preload("res://src/levels/f3_print.gd"),
	preload("res://src/levels/f2_design.gd"),
	preload("res://src/levels/f1_lobby.gd"),
]


static func all() -> Array:
	var out: Array = []
	for f in FILES:
		out.append(f.DEF)
	return out


static func art() -> Array:
	var out: Array = []
	for f in ART_FILES:
		out.append(f.DEF)
	return out
