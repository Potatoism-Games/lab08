# 레벨 목록과 순서. 방을 추가하면 여기에 한 줄 넣는다.
extends RefCounted

# octopus 브랜치는 문어 버전(실험체 08)만 보여 준다.
const FILES := [
	# 요소마다 "보여 주기(tutorial, guide) → 혼자 써 보기" 순서 (2026-12-01 피드백: 규칙을 잘 안 알려 줌)
	# B1: 이동 → 물 → 감시 카메라
	preload("res://src/levels/o0a_first.gd"),
	preload("res://src/levels/o0a2_zigzag.gd"),
	preload("res://src/levels/o0b_water.gd"),
	preload("res://src/levels/o0b2_fork.gd"),
	preload("res://src/levels/o1_tank.gd"),
	preload("res://src/levels/o1a_cam_show.gd"),
	preload("res://src/levels/o6a_camera.gd"),
	preload("res://src/levels/o1b_cam_wait.gd"),
	preload("res://src/levels/o6b_cameras.gd"),
	# B2: 연구원 → 물에서 기다리기 → 자국 유인 → 자국 세기
	preload("res://src/levels/o2a_res_show.gd"),
	preload("res://src/levels/o2b2_res_cross.gd"),
	preload("res://src/levels/o0c_cross.gd"),
	preload("res://src/levels/o2c_wait_pool.gd"),
	preload("res://src/levels/o3b_two.gd"),
	preload("res://src/levels/o2_observe.gd"),
	preload("res://src/levels/o2d_lure_corner.gd"),
	preload("res://src/levels/o3c_lure2.gd"),
	preload("res://src/levels/o3d_lure_long.gd"),
	# B3: 카트 밀기 → 카트로 시야 막기
	preload("res://src/levels/o4a_push_show.gd"),
	preload("res://src/levels/o4b_push.gd"),
	preload("res://src/levels/o4c_block_show.gd"),
	preload("res://src/levels/o2b_cart_intro.gd"),
	preload("res://src/levels/o4d_cart_shelf.gd"),
	preload("res://src/levels/o3_cart.gd"),
	# B4: 먹물 눈가림 → 먹물 미끼
	preload("res://src/levels/o6g_ink_show.gd"),
	preload("res://src/levels/o6d_ink_cam.gd"),
	preload("res://src/levels/o6h_ink_two_cams.gd"),
	preload("res://src/levels/o6i_bait_show.gd"),
	preload("res://src/levels/o6c_ink.gd"),
	preload("res://src/levels/o6e_ink_patrol.gd"),
	preload("res://src/levels/o6f_ink_review.gd"),
	# B5 보스: 집게 → 감전 → 포획 로봇팔 (명세 9-B)
	preload("res://src/levels/o7a_claw.gd"),
	preload("res://src/levels/o7c_claw_two.gd"),
	preload("res://src/levels/o7d_shock_show.gd"),
	preload("res://src/levels/o7e_shock.gd"),
	preload("res://src/levels/o7b_boss.gd"),
	# ---- 2부 어시장 (명세 15절). 1부 규칙 그대로 + 호스·얼음. theme "market" ----
	# M1 활어 골목: 복습 (상인·고양이 = 연구원, 좌판 주인 = 카메라, 상자 = 카트)
	preload("res://src/levels/m1a_alley.gd"),
	preload("res://src/levels/m1b_cat.gd"),
	preload("res://src/levels/m1c_stall.gd"),
	# M2 얼음 창고: 얼음 → 얼음 + 상인 → 호스 → 호스로 자국 지우기
	preload("res://src/levels/m2a_ice_show.gd"),
	preload("res://src/levels/m2b_ice_merchant.gd"),
	preload("res://src/levels/m2c_hose_show.gd"),
	preload("res://src/levels/m2d_hose_erase.gd"),
	# M3 경매장: 바닥 물웅덩이 없음 (물은 호스·얼음뿐)
	preload("res://src/levels/m3a_auction_gate.gd"),
	preload("res://src/levels/m3b_auction_back.gd"),
	preload("res://src/levels/m3c_auction.gd"),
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
