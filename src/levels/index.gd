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
	preload("res://src/levels/o1a_cam_show.gd"),
	preload("res://src/levels/o6a_camera.gd"),
	preload("res://src/levels/o1b_cam_wait.gd"),
	preload("res://src/levels/o6b_cameras.gd"),
	preload("res://src/levels/o1_tank.gd"),
	# B2: 연구원 → 물에서 기다리기 (요소마다 쉬운 연습 방 하나 이상, 2026-12-03)
	preload("res://src/levels/o2a_res_show.gd"),
	preload("res://src/levels/o2e_detour.gd"),
	preload("res://src/levels/o2f_footsteps.gd"),
	preload("res://src/levels/o2b2_res_cross.gd"),
	preload("res://src/levels/o0c_cross.gd"),
	preload("res://src/levels/o2g_pool_beat.gd"),
	preload("res://src/levels/o2c_wait_pool.gd"),
	preload("res://src/levels/o3b_two.gd"),
	preload("res://src/levels/o3g_night_shift.gd"),
	# B3: 자국 유인 → 자국 세기 (2026-12-04: 16방이던 B2 를 둘로 나눔)
	preload("res://src/levels/o2_observe.gd"),
	preload("res://src/levels/o2h_one_step.gd"),
	preload("res://src/levels/o2i_this_way.gd"),
	preload("res://src/levels/o2d_lure_corner.gd"),
	preload("res://src/levels/o3e_fresh_foot.gd"),
	preload("res://src/levels/o3f_wet_start.gd"),
	preload("res://src/levels/o3c_lure2.gd"),
	preload("res://src/levels/o3d_lure_long.gd"),
	# B4: 카트 밀기 → 카트로 시야 막기
	preload("res://src/levels/o4a_push_show.gd"),
	preload("res://src/levels/o4e_shove.gd"),
	preload("res://src/levels/o4f_side_lane.gd"),
	preload("res://src/levels/o4b_push.gd"),
	preload("res://src/levels/o4c_block_show.gd"),
	preload("res://src/levels/o4g_cart_shield.gd"),
	preload("res://src/levels/o4d_cart_shelf.gd"),
	preload("res://src/levels/o2b_cart_intro.gd"),
	preload("res://src/levels/o4h_cart_lane.gd"),
	preload("res://src/levels/o3_cart.gd"),
	# B5: 먹물 눈가림 → 먹물 미끼 → 둘 다 → 자국 유인과 함께
	preload("res://src/levels/o6g_ink_show.gd"),
	preload("res://src/levels/o6j_blind_easy.gd"),
	preload("res://src/levels/o6d_ink_cam.gd"),
	preload("res://src/levels/o6h_ink_two_cams.gd"),
	preload("res://src/levels/o6i_bait_show.gd"),
	preload("res://src/levels/o6k_bait_easy.gd"),
	preload("res://src/levels/o6c_ink.gd"),
	preload("res://src/levels/o6e_ink_patrol.gd"),
	preload("res://src/levels/o6f_ink_review.gd"),
	preload("res://src/levels/o6l_ink_both.gd"),
	preload("res://src/levels/o6m_ink_final.gd"),
	# B6 보스: 집게 → 감전 → 포획 로봇팔 (명세 9-B)
	preload("res://src/levels/o7a_claw.gd"),
	preload("res://src/levels/o7f_claw_come.gd"),
	preload("res://src/levels/o7g_claw_lead.gd"),
	preload("res://src/levels/o7c_claw_two.gd"),
	preload("res://src/levels/o7h_zap_show.gd"),
	preload("res://src/levels/o7i_dry_spot.gd"),
	preload("res://src/levels/o7d_shock_show.gd"),
	preload("res://src/levels/o7e_shock.gd"),
	preload("res://src/levels/o7b_boss.gd"),
	# ---- 2부 어시장 (명세 15절). 1부 규칙 그대로 + 호스·얼음. theme "market" ----
	# M1 활어 골목: 1부 복습 (상인·고양이 = 연구원, 좌판 주인 = 카메라, 상자 = 카트, 먹물)
	preload("res://src/levels/m1a_alley.gd"),
	preload("res://src/levels/m1b_cat.gd"),
	preload("res://src/levels/m1c_stall.gd"),
	preload("res://src/levels/m1d_cat_nap.gd"),
	preload("res://src/levels/m1e_stall_ink.gd"),
	preload("res://src/levels/m1f_cat_bait.gd"),
	preload("res://src/levels/m1g_strong_trail.gd"),
	preload("res://src/levels/m1h_box_alley.gd"),
	# M2 얼음 창고: 얼음 보여 주기 → 혼자 → 1부 요소와 섞기
	preload("res://src/levels/m2a_ice_show.gd"),
	preload("res://src/levels/m2e_ice_solo.gd"),
	preload("res://src/levels/m2b_ice_merchant.gd"),
	preload("res://src/levels/m2f_ice_stall.gd"),
	preload("res://src/levels/m2h_ice_cat.gd"),
	preload("res://src/levels/m2i_ice_ink.gd"),
	preload("res://src/levels/m2g_ice_box.gd"),
	preload("res://src/levels/m2j_ice_mix.gd"),
	# M3 경매장: 호스 보여 주기 → 혼자 → 자국 지우기 → 섞기. 끝은 경매장
	preload("res://src/levels/m2c_hose_show.gd"),
	preload("res://src/levels/m3d_hose_solo.gd"),
	preload("res://src/levels/m2d_hose_erase.gd"),
	preload("res://src/levels/m3a_auction_gate.gd"),
	preload("res://src/levels/m3e_hose_stall.gd"),
	preload("res://src/levels/m3b_auction_back.gd"),
	preload("res://src/levels/m3f_hose_box.gd"),
	preload("res://src/levels/m3c_auction.gd"),
	# M4 냉동 창고: 웅덩이 없음 (물은 호스·얼음뿐). 호스 + 얼음 + 1부 요소
	preload("res://src/levels/m4a_cold_ink.gd"),
	preload("res://src/levels/m4b_cold_wait.gd"),
	preload("res://src/levels/m4c_cold_cat.gd"),
	preload("res://src/levels/m4e_ice_cave.gd"),
	preload("res://src/levels/m4d_cold_blind.gd"),
	preload("res://src/levels/m4h_fish_box.gd"),
	preload("res://src/levels/m4f_cold_stalls.gd"),
	preload("res://src/levels/m4g_cold_box.gd"),
	# M5 위판장: 웅덩이 없음. 다 섞기, 마지막이 챕터 끝 방
	preload("res://src/levels/m5a_dock_gate.gd"),
	preload("res://src/levels/m5d_dock_cat.gd"),
	preload("res://src/levels/m5i_dock_lens.gd"),
	preload("res://src/levels/m5j_dock_sweep.gd"),
	preload("res://src/levels/m5b_dock_pair.gd"),
	preload("res://src/levels/m5k_dock_crate.gd"),
	preload("res://src/levels/m5l_dock_stroll.gd"),
	preload("res://src/levels/m5h_finale.gd"),
]

# 도전 방: 별을 모으면 열린다 (레벨의 "needStars" = 필요한 별 합계, 별은 안 쓰인다). 쉬운 것부터.
# 본편 목록(all)에는 안 들어간다. 지도의 잠긴 카드는 UI 가 hard() 로 만든다.
const HARD_FILES := [
	preload("res://src/levels/o4_pair.gd"),
	preload("res://src/levels/x_cat_night.gd"),
	preload("res://src/levels/x_crate_yard.gd"),
	preload("res://src/levels/x_one_drop.gd"),
	preload("res://src/levels/o5_center.gd"),
	preload("res://src/levels/x_night_stalls.gd"),
	preload("res://src/levels/x_watch_room.gd"),
	preload("res://src/levels/x_deep_tank.gd"),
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
