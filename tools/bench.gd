extends SceneTree
# 솔버·힌트 속도 측정 (개발용). 규칙을 바꾸지 않고 최적화할 때 전후 비교에 쓴다.
# 실행: godot --headless --path . -s res://tools/bench.gd
#   1) 방마다 처음 상태에서 솔버 시간
#   2) 힌트: 모범 풀이를 따라가는 모든 상태 + 막다른 상태(못 푸는 상태)에서 Hints.plan 시간
const Rules = preload("res://src/core/rules.gd")
const Levels = preload("res://src/levels/index.gd")
const Hints = preload("res://src/game/hints.gd")


func _init() -> void:
	var all: Array = Levels.all() + Levels.hard()
	var t_solve := 0
	var worst_hint := 0
	var worst_name := ""
	var t_hint := 0
	var n_hint := 0
	for i in all.size():
		var def: Dictionary = all[i]
		var L = Rules.parse_level(def)
		var t0 := Time.get_ticks_usec()
		var r: Dictionary = Rules.solve(L, 70, 4000000)
		var us := Time.get_ticks_usec() - t0
		t_solve += us
		# 힌트: 풀이 위 상태들 + 각 상태에서 한 걸음 엇나간 상태
		var probes: Array = []
		var s = Rules.create_state(L)
		for a in Rules.parse_path(def["solution"]):
			probes.append(s)
			for b in 5:
				if b != a:
					var x = Rules.step(L, s, b, false)
					if x != null and x.status == "play":
						probes.append(x)
			s = Rules.step(L, s, a, false)
		Hints.clear_cache()
		var room_worst := 0
		var room_total := 0
		for p in probes:
			var h0 := Time.get_ticks_usec()
			Hints.plan(L, p)
			var hu := Time.get_ticks_usec() - h0
			room_total += hu
			room_worst = maxi(room_worst, hu)
		t_hint += room_total
		n_hint += probes.size()
		if room_worst > worst_hint:
			worst_hint = room_worst
			worst_name = def["title"]
		print("%2d. %-16s solve %6.1f ms (상태 %6d)   힌트 %3d개 최악 %6.1f ms" % [
			i + 1, def["title"], us / 1000.0, r.get("states", 0), probes.size(), room_worst / 1000.0])
	print("")
	print("솔버 합계 %.0f ms, 힌트 %d번 합계 %.0f ms, 힌트 최악 %.1f ms (%s)" % [
		t_solve / 1000.0, n_hint, t_hint / 1000.0, worst_hint / 1000.0, worst_name])
	quit()
