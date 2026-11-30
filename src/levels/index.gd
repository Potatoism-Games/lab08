# 레벨 목록과 순서. 방을 추가하면 여기에 한 줄 넣는다.
extends RefCounted

# octopus 브랜치는 문어 버전(실험체 08)만 보여 준다.
const FILES := [
	# 1구역 B1: 한 방에 하나씩 배운다 (이동 → 수분 → 물 두 번 → 카메라 → 카메라 둘 → 연구원 → 유인 → 카트 → 섞기)
	# 카메라는 움직이지 않고 돌기만 하는 쉬운 적이라 연구원보다 먼저 (2026-12-01 친구 테스트 피드백)
	preload("res://src/levels/o0a_first.gd"),
	preload("res://src/levels/o0b_water.gd"),
	preload("res://src/levels/o1_tank.gd"),
	preload("res://src/levels/o6a_camera.gd"),
	preload("res://src/levels/o6b_cameras.gd"),
	preload("res://src/levels/o0c_cross.gd"),
	preload("res://src/levels/o2_observe.gd"),
	preload("res://src/levels/o2b_cart_intro.gd"),
	preload("res://src/levels/o3_cart.gd"),
	preload("res://src/levels/o3b_two.gd"),
	preload("res://src/levels/o3c_lure2.gd"),
	# 2구역 B2 화학 실험실: 먹물 → 카메라에 먹물 → 순찰에 먹물 → 먹물 복습 (연구원 + 카메라)
	preload("res://src/levels/o6c_ink.gd"),
	preload("res://src/levels/o6d_ink_cam.gd"),
	preload("res://src/levels/o6e_ink_patrol.gd"),
	preload("res://src/levels/o6f_ink_review.gd"),
	# 2구역 보스: 연습(수조 하나) → 포획 로봇팔 (명세 9-B)
	preload("res://src/levels/o7a_claw.gd"),
	preload("res://src/levels/o7b_boss.gd"),
]

# 풀이가 길고 왔다 갔다가 많아 초반에 너무 어려운 방. 나중 구역의 도전 방 후보로 남겨 둔다.
const HARD_FILES := [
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


static func hard() -> Array:
	var out: Array = []
	for f in HARD_FILES:
		out.append(f.DEF)
	return out


static func art() -> Array:
	var out: Array = []
	for f in ART_FILES:
		out.append(f.DEF)
	return out
