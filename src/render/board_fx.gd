# 게임 주스: 한 수 결과(이벤트)를 받아 연출 시작, 히트스톱·흔들림·고리·파티클, 클리어 아이리스,
# 다시 그리기 빈도(가만히 있으면 30fps), 개발용 측정(--bench).
extends "res://src/render/board_teach.gd"


## 잘못된 행동: 판을 살짝 흔든다
func nudge(dir := -1) -> void:
	_busy_until = _now() + 600.0
	if dir < 0 and _now() - _last_dir_t < 400.0:
		dir = _last_dir
	if dir >= 0 and dir < 4:
		# 그쪽으로 몸을 내밀었다가 튕겨 돌아온다 + 판이 그쪽으로 툭
		var d := Vector2(Rules.DX[dir], Rules.DY[dir])
		_bump = {"d": d, "start": _now()}
		_punch(d, 4.0)
		if cur != null:
			var wall := _center(Vector2i(cur.px, cur.py)) + d * S * 0.5
			_later(60, func(): _burst(wall, pal["ink_soft"], 5, 120, S * 0.035, 300))
	else:
		_shake = maxf(_shake, 5.0)
	_sfx("bump")


## 한 수 진행 결과를 받아 연출을 시작한다 (prototype ui.js act)
func play(result: Dictionary) -> void:
	var prev = result["prev"]
	var n = result["next"]
	var events: Array = result["events"]
	cur = n
	if prev.px != n.px or prev.py != n.py:
		_player_facing = Rules.DX.find(n.px - prev.px) if n.px != prev.px else (0 if n.py < prev.py else 2)
	elif not n.last_throw.is_empty():
		var tv: Vector2i = n.last_throw["to"] - n.last_throw["from"]
		_player_facing = (1 if tv.x > 0 else 3) if tv.x != 0 else (0 if tv.y < 0 else 2)
	var t := _now()
	_busy_until = t + 1200.0
	_still_from = t  # 스킨 연기를 바로 끊는다
	_drop_end()  # 등장 중에 두면 바로 끝난 상태로
	if _teach != "" and _teach_out < 0.0:
		_teach_out = t
	var g_delay := 320.0 if (not n.last_throw.is_empty() and not reduce_motion) else 0.0
	_anim = {"start": t, "dur": 1.0 if reduce_motion else 150.0, "g_delay": g_delay, "prev": prev,
		"moved": prev.px != n.px or prev.py != n.py}
	var pc := _center(Vector2i(n.px, n.py))
	_market_play(prev, n, events, t)
	for e in events:
		match e["type"]:
			"wait":
				# 대기했다는 걸 바로 알 수 있게 문어 머리 위에 잠깐 "쉿"
				if n.status == "play":
					pop("쉿…", pc - Vector2(0, S * 0.8), Color("#eaf6ff"), S * 0.46, 700)
			"move":
				_sfx("step")
				if skin == "chef" and not reduce_motion:
					_flourish = {"start": t + 60.0}
				elif skin == "party" and not reduce_motion:
					var tip := pc - Vector2(0, S * 0.95)
					_later(90, func():
						for cc in [Color("#ff5a54"), Color("#ffd166"), Color("#5ad6f2"), Color("#b06cff")]:
							_burst(tip, cc, 2, 170, S * 0.075, 420))
				if L.octo and n.water > 0 and not Rules.is_water(L, n, n.px, n.py):
					# 착지 물방울: 몸에서 튄 물이 사방으로
					var wc: Color = _fx("water", pal.get("water", pal["blue"]))
					_later(140, func(): _burst(pc + Vector2(0, S * 0.3), wc, 6, 130, S * 0.035, 520))
				if SKIN_FX.has(skin) and not reduce_motion:
					# 좋은 스킨: 착지할 때 스킨 색 반짝이가 발밑에서 튐 + 작은 고리
					var sc2: Array = _fx("win", [pal["yellow"]])
					_later(150, func():
						_burst(pc + Vector2(0, S * 0.25), sc2[0], 5, 200, S * 0.06, 600)
						_burst(pc + Vector2(0, S * 0.25), sc2[1], 3, 170, S * 0.05, 600)
						_ring(pc + Vector2(0, S * 0.3), sc2[0], S * 0.15, S * 0.55, 260))
			"push":
				_sfx("push")
				var sp: Vector2 = _center(e["pos"])
				var pd := Vector2.ZERO
				for si in n.statues.size():
					if n.statues[si] != prev.statues[si]:
						pd = Vector2(n.statues[si] - prev.statues[si])
						_push = {"i": si, "d": pd, "start": t}
				# 무거운 카트: 살짝 늦게 따라오고, 멈출 때 쿵 + 바퀴 먼지 양옆
				_later(180, func():
					_shake = maxf(_shake, 2.5)
					_punch(pd, 3.0)
					_hitstop(30)
					var side := Vector2(-pd.y, pd.x)
					_burst(sp + Vector2(0, S * 0.32) + side * S * 0.3, pal["ink_soft"], 7, 110, S * 0.05, 250)
					_burst(sp + Vector2(0, S * 0.32) - side * S * 0.3, pal["ink_soft"], 7, 110, S * 0.05, 250))
			"pool":
				var col := paint_col(e["c"])
				_later(120, func():
					_burst(pc, col, 22, 260, S * 0.09)
					_sfx("splash")
					pop("첨벙!", pc - Vector2(0, S * 0.5), col, S * 0.42)
					_shake = maxf(_shake, 4.0))
			"wash":
				_later(120, func():
					_burst(pc, pal["blue"], 16, 200, S * 0.06, 200)
					_sfx("wash")
					pop("뽀득", pc - Vector2(0, S * 0.5), pal["blue"], S * 0.36))
			"stamp":
				var col2 := paint_col(e["c"])
				_stamp = {"key": e["pos"], "start": t + 110}
				_later(110, func():
					_burst(pc + Vector2(0, S * 0.1), col2, 7, 140, S * 0.045)
					_sfx("stamp"))
			"dry":
				var dp := _center(e["pos"])
				_later(170, func():
					_burst(dp, pal["ink_soft"], 5, 60, S * 0.04, -80)
					_sfx("dry"))
			"throw":
				var keys: Array = e["splash"]
				var to_p := _center(e["to"])
				var hit: int = e["hit"]
				_projectile = {"from": _center(e["from"]), "to": to_p, "start": t, "dur": 1.0 if reduce_motion else 300.0, "keys": keys}
				_sfx("whoosh")
				var tdir: Vector2 = Vector2(e["to"] - e["from"])
				_punch(-tdir, 2.5)  # 뿜는 반동
				_later(300, func():
					_projectile = {}
					# 명중: 히트스톱 + 임팩트 프레임 + 맞은 쪽으로 판이 밀림
					_hitstop(70 if hit >= 0 else 35)
					_impact = {"p": to_p, "start": _now(), "hit": hit >= 0}
					_punch(tdir, 7.0 if hit >= 0 else 4.0)
					_ring(to_p, Color.WHITE, S * 0.2, S * 1.0, 320)
					_burst(to_p, pal["red"], 34, 360, S * 0.1)
					_sfx("splat")
					_shake = maxf(_shake, 9.0)
					for i in range(1, keys.size()):
						_burst(_center(keys[i]), pal["red"], 10, 200, S * 0.07)
					pop("철퍽! 명중" if hit >= 0 else "철퍽!", to_p - Vector2(0, S * 0.55), pal["red"], S * 0.48, 1000))
			"spotted":
				var gi: int = e["guard"]
				var gp := _center(e["pos"])
				_badge_pop[gi] = t + 150 + g_delay
				_later(150 + g_delay, func():
					_sfx("alert")
					pop("발견!", gp - Vector2(0, S * 0.75), pal["red"], S * 0.4)
					# 연구원이 자국을 봤다: 짧게 멈추고 그쪽으로 살짝 줌
					_hitstop(45)
					_zoom = {"at": gp, "start": _now()}
					_shake = maxf(_shake, 2.0))
			"eye":
				_eye_pop[e["guard"]] = t + 150 + g_delay
			"unblind":
				_wipe[e["guard"]] = t + g_delay
			"zap":
				_death = {"kind": "zap", "start": t + 150 + g_delay, "path": e["path"]}
			"grab":
				_death = {"kind": "grab", "start": t + 150 + g_delay}
			"lost":
				var gi2: int = e["guard"]
				var gp2 := _center(e["pos"])
				_badge_pop[gi2] = t + 150 + g_delay
				_later(160 + g_delay, func():
					_sfx("lost")
					pop("따돌림!", gp2 - Vector2(0, S * 0.8), pal["exit"], S * 0.55, 1300)
					_burst(gp2 - Vector2(0, S * 0.4), pal["yellow"], 18, 220, S * 0.06, 400))
			"refill":
				var broke := false
				for e2 in events:
					if e2["type"] == "tank_break":
						broke = true
				if not broke:  # 수조를 깬 턴엔 "합선!"과 겹치지 않게
					var rc: Color = _fx("water", pal["blue"])
					var fancy := SKIN_FX.has(skin) and not reduce_motion
					_later(120, func():
						_burst(pc, rc, 20 if not fancy else 34, 240 if not fancy else 320, S * 0.08)
						if fancy:
							_ring(pc, rc, S * 0.2, S * 1.1, 380)
							_burst(pc, Color.WHITE, 10, 260, S * 0.05)
						_sfx("splash")
						pop("촉촉!", pc - Vector2(0, S * 0.5), rc, S * 0.4))
			"water_low":
				_later(160, func():
					_sfx("dry")
					_burst(pc - Vector2(0, S * 0.3), pal["ink_soft"], 6, 70, S * 0.035, -90))
			"dried":
				_later(150, func():
					_sfx("caught")
					_shake = 8.0
					_flash = 0.35
					_burst(pc, pal["ink_soft"], 18, 120, S * 0.06, -60)
					pop("말라 버렸다", pc - Vector2(0, S * 0.7), pal["red"], S * 0.5, 1200))
			"boss_slam":
				var sp2 := _center(e["pos"])
				_later(180 + g_delay, func():
					_sfx("push")
					# 집게 내려치기: 히트스톱 + 아래로 쿵 + 충격파 고리
					_hitstop(50)
					_punch(Vector2.DOWN, 5.0)
					_shake = maxf(_shake, 3.0)
					_ring(sp2 + Vector2(0, S * 0.2), Color.WHITE, S * 0.15, S * 1.1, 380)
					_ring(sp2 + Vector2(0, S * 0.2), pal["ink_soft"], S * 0.1, S * 0.7, 300)
					_burst(sp2 + Vector2(0, S * 0.2), pal["ink_soft"], 12, 180, S * 0.06, 400))
			"tank_break":
				var tb := _center(e["pos"])
				var hit2: bool = e["hit"]
				_later(100, func():
					_sfx("splash")
					_shake = maxf(_shake, 7.0)
					_burst(tb, pal.get("water", pal["blue"]), 30, 320, S * 0.09)
					pop("합선!" if hit2 else "와장창", tb - Vector2(0, S * 0.6), pal["yellow"] if hit2 else pal["blue"], S * 0.5, 1100))
			"boss_hit":
				var hp2 := Vector2(cur.bx * S + S / 2, cur.by * S)
				_later(140, func():
					_claw_hit = _now()
					# 합선: 긴 히트스톱 + 큰 스파크 + 집게 쪽으로 세게 흔들림
					_hitstop(90)
					_sparks = _now()
					_punch(hp2 - pc, 9.0)
					_ring(hp2, pal["yellow"], S * 0.2, S * 1.6, 420)
					_sfx("caught")
					_flash = maxf(_flash, 0.25)
					_shake = maxf(_shake, 11.0)
					_burst(hp2, pal["yellow"], 36, 420, S * 0.07, 200)
					_burst(hp2, Color.WHITE, 14, 300, S * 0.05, 200))
			"shock":
				var cells: Array = e["cells"]
				_later(180 + g_delay, func():
					_shock = {"cells": cells, "start": _now()}
					_sfx("alert")
					for sc in cells:
						_burst(_center(sc), pal["yellow"], 4, 160, S * 0.05, 100))
			"boss_down":
				var bd := _center(e["pos"])
				_later(320, func(): _claw_down = _now())
				_later(500, func():
					_sfx("win")
					_flash = 0.3
					pop("집게 멈춤! 배수구가 열렸다", bd - Vector2(0, S * 0.8), pal["yellow"], S * 0.42, 1600))
			"caught":
				var cg: int = e["guard"]
				_later(150 + g_delay, func():
					_sfx("caught")
					_shake = 12.0
					_flash = 0.5
					if cg >= 0 and cg < cur.guards.size():
						var g = cur.guards[cg]
						pop("들켰다!", _center(Vector2i(g.x, g.y)) - Vector2(0, S * 0.7), pal["red"], S * 0.55, 1200))
			"win":
				_win_t = t + 120.0
				clip_contents = true  # 클리어 줌인 때 판이 HUD·버튼 위로 넘치지 않게
				_freeze = maxf(_freeze, 70.0)  # 닿는 순간 짧은 히트스톱 (40~160ms 권장 범위)
				var wc: Color = _fx("water", pal.get("water", pal["blue"]))
				_ring(pc, wc, S * 0.9, S * 0.1, 450)  # 안쪽으로 모이는 고리
				var wcols: Array = _fx("win", [pal["yellow"], pal["red"], pal["blue"]])
				_later(150, func():
					_sfx("win")
					_burst(pc, wcols[0], 30, 300, S * 0.08)
					_burst(pc, wcols[1], 16, 260, S * 0.07)
					_burst(pc, wcols[2], 16, 260, S * 0.07))
				# 쏙 빨려 들어간 뒤: 잠깐 멈췄다가 배수구에서 물기둥이 솟고 고리가 퍼진다
				_later(430, func():
					_freeze = maxf(_freeze, 110.0)
					_flash = maxf(_flash, 0.18)
					_shake = maxf(_shake, 7.0)
					for k in 4:
						_burst(pc + Vector2((k - 1.5) * S * 0.12, 0), wc, 14, 520, S * 0.07, 1300)
					_burst(pc, Color.WHITE, 18, 420, S * 0.05, 1100)
					_ring(pc, wc, S * 0.2, S * 2.2, 600)
					_ring(pc, wcols[0], S * 0.1, S * 1.6, 450)
					if SKIN_FX.has(skin) and not reduce_motion:
						# 좋은 스킨 클리어: 스킨 색 고리 두 겹 더 + 큰 폭죽 세 번
						_ring(pc, wcols[1], S * 0.1, S * 2.6, 620)
						_ring(pc, wcols[2], S * 0.1, S * 3.2, 760)
						for kx in 3:
							var pp := pc + Vector2((kx - 1) * S * 0.9, -S * 0.4)
							var col3: Color = wcols[kx]
							_later(120 + kx * 140, func():
								_burst(pp, col3, 24, 380, S * 0.08, 700)
								_burst(pp, Color.WHITE, 8, 300, S * 0.05, 700)
								_sfx("star", kx))
					pop("탈출!", pc - Vector2(0, S * 0.9), pal["yellow"], S * 0.75, 1100))
	queue_redraw()


func _process(delta: float) -> void:
	if not _bench.is_empty():
		_bench_frame(delta)
	var dt := minf(0.05, delta)
	if _freeze > 0.0:
		# 히트스톱: 연출 시계와 파티클을 멈춘 채 그 장면만 다시 그린다
		_freeze -= delta * 1000.0
		queue_redraw()
		return
	_vt += dt * 1000.0
	_kick *= pow(0.0015, dt)  # 약 0.15초에 거의 돌아옴
	if _kick.length() < 0.15:
		_kick = Vector2.ZERO
	for p in _particles:
		p["life"] += dt
		var v: Vector2 = p["v"]
		v.y += p["g"] * dt
		p["p"] += v * dt
		v.x *= 0.96
		p["v"] = v
	_particles = _particles.filter(func(p): return p["life"] < p["max"])
	var ts := _now()
	_pops = _pops.filter(func(p): return ts - p["start"] < p["dur"])
	_rings = _rings.filter(func(r): return ts - r["start"] < r["dur"])
	_shake *= 0.82
	if _shake < 0.2:
		_shake = 0.0
	_flash *= 0.9
	if _flash < 0.02:
		_flash = 0.0
	# 움직이는 연출이 있으면 매 프레임, 가만히 있으면 IDLE_FPS 로만 다시 그린다
	# (가만히 있을 때 연출은 대부분 12fps 계단이라 30fps 면 충분하다. 웹에서 끊김 줄이기)
	if _busy(ts):
		_idle_acc = 0.0
		queue_redraw()
	else:
		_idle_acc += delta
		if _idle_acc >= 1.0 / IDLE_FPS:
			_idle_acc = fmod(_idle_acc, 1.0 / IDLE_FPS)
			queue_redraw()


const IDLE_FPS := 30.0
var _idle_acc := 0.0


func _busy(ts: float) -> bool:
	return ts < _busy_until or aiming or _freeze > 0.0 or _shake > 0.0 or _flash > 0.0 \
		or _kick != Vector2.ZERO or (_win_t >= 0.0 and ts < _win_t + 1500.0) or not _particles.is_empty() or not _pops.is_empty() \
		or not _rings.is_empty() or not _projectile.is_empty() or not _impact.is_empty() \
		or not _death.is_empty() or not _bump.is_empty() or not _push.is_empty() or not _shock.is_empty() \
		or not _zoom.is_empty() or not _flourish.is_empty() or _teach_alpha(ts) > 0.0 or _drop_t != -1.0


## 클리어: 화면이 배수구를 중심으로 동그랗게 닫힌다 (아이리스 아웃). 물기둥은 그 구멍 안에서 솟는다
func _win_iris(ts: float) -> void:
	if _win_t < 0.0:
		return
	var ik := clampf((ts - (_win_t + 200.0)) / 520.0, 0.0, 1.0)
	if ik <= 0.0:
		return
	var at := _center(Vector2i(cur.px, cur.py))
	var far: float = (L.w + L.h) * S
	var e := 1.0 - pow(1.0 - ik, 3.0)
	# 픽셀 아이리스: 반지름이 두 칸씩 계단으로 줄고, 가장자리도 칸 단위 계단 원
	var q := _q()
	var r := floorf(lerpf(far, S * 1.05, e) / (q * 2.0)) * q * 2.0
	var dark := Color(0.02, 0.05, 0.06, 0.94)
	# 화면 전체를 덮는다 (판 밖 UI 영역까지)
	var left := -_origin.x - 1200.0
	var right: float = size.x - _origin.x + 1200.0
	for iy in range(floori((-_origin.y - 1200.0) / q), ceili((size.y - _origin.y + 1200.0) / q)):
		var cy := (iy + 0.5) * q - at.y
		var y := iy * q
		if absf(cy) >= r:
			draw_rect(Rect2(Vector2(left, y), Vector2(right - left, q)), dark)
			continue
		var hx := floorf(sqrt(r * r - cy * cy) / q) * q
		draw_rect(Rect2(Vector2(left, y), Vector2(at.x - hx - left, q)), dark)
		draw_rect(Rect2(Vector2(at.x + hx, y), Vector2(right - at.x - hx, q)), dark)
	# 테두리: 물빛 한 칸 고리
	_pring(at, r - q * 0.5, q, _fx("water", pal.get("water", pal["blue"])))


func _juice_under(ts: float) -> void:
	if _win_t < 0.0 or ts < _win_t - 120.0:
		return
	var c := _center(Vector2i(cur.px, cur.py))
	var wk := clampf((ts - _win_t + 120.0) / 600.0, 0.0, 1.0)
	var al := sin(PI * wk)
	var water_c: Color = _fx("water", pal.get("water", pal["blue"]))
	# 소용돌이: 더 많은 물줄기가 점점 빨리 돈다
	for i in 5:
		var a0 := (0.0 if reduce_motion else ts / (90.0 - 40.0 * wk)) + i * TAU / 5.0
		_parc(c, S * (0.14 + 0.08 * i), a0, a0 + PI * 1.2, 16, Color(water_c, 0.9 * al), maxf(2.0, S * 0.05), true)
	if reduce_motion:
		return
	# 빨려 드는 물방울: 둘레에서 나선을 그리며 구멍으로 모인다 (2×2 도트, 12fps)
	var q := _q()
	var tq := floorf((ts - _win_t + 120.0) / FX_STEP) * FX_STEP
	if tq > 720.0:
		return
	for i in 12:
		var f := fposmod(tq / 360.0 + i / 12.0, 1.0)
		var r := S * (1.1 - 1.0 * f)
		var ang := i * TAU / 12.0 + f * PI * 1.6
		var p := c + Vector2(cos(ang), sin(ang) * 0.6) * r
		var cell := (p / q).floor()
		var n := 2.0 if f < 0.7 else 1.0
		draw_rect(Rect2(cell * q, Vector2(n, n) * q), water_c if i % 3 else Color("#e8f8ff"))


## 액터 위: 충격파 고리, 먹물 임팩트 프레임, 합선 스파크
func _juice_over(ts: float) -> void:
	_draw_pips(ts)
	_skin_flourish(_flourish_head, ts)
	for r in _rings:
		var k: float = (ts - r["start"]) / r["dur"]
		if k < 0.0 or k >= 1.0:
			continue
		var ek := _ease(k)
		var rad: float = lerpf(r["r0"], r["r1"], ek)
		var col: Color = r["col"]
		# 픽셀 고리: 반지름은 두 칸씩 계단, 두께 2칸→1칸, 뒤 40%는 깜빡이며 사라짐 (반투명 점선이 겹치면 지저분해서)
		if k > 0.6 and _fx_tick(ts) % 2 == 1:
			continue
		var q2 := _q()
		rad = floorf(rad / (q2 * 2.0)) * q2 * 2.0
		_parc(r["p"], rad, 0, TAU, 32, Color(col, 1.0), q2 * (2.0 if k < 0.4 else 1.0))
	if not _impact.is_empty():
		# 임팩트 프레임 (약 0.1초): 흰 별 모양 + 짙은 테두리, 명중이면 더 크게
		var k2: float = (ts - _impact["start"]) / 110.0
		if k2 >= 1.0:
			_impact = {}
		elif k2 >= 0.0:
			var p: Vector2 = _impact["p"]
			var big: float = 1.0 if _impact.get("hit", false) else 0.7
			var star := PackedVector2Array()
			for j in 16:
				var a := j * TAU / 16.0 + 0.2
				var rr := S * (0.75 if j % 2 == 0 else 0.3) * big * (1.0 - 0.3 * k2)
				star.append(p + Vector2(cos(a), sin(a)) * rr)
			var ring := star.duplicate()
			ring.append(star[0])
			_pfill_poly(star, Color(1, 1, 1, 0.95 * (1.0 - k2)))
			_ppoly(ring, Color(OCTO_INK, 0.9 * (1.0 - k2)), maxf(2.0, S * 0.06), true)
			_pdisc(p, S * 0.22 * big, Color(OCTO_INK, 0.95 * (1.0 - k2)))
	var sk := (ts - _sparks) / 420.0
	if sk >= 0.0 and sk < 1.0 and cur.has_boss:
		# 합선: 집게에서 사방으로 튀는 큰 번개 10줄
		var c := Vector2(cur.bx * S + S / 2, cur.by * S + S * 0.18)
		var yel: Color = pal["yellow"]
		for j in 10:
			var a2 := j * TAU / 10.0 + (0.0 if reduce_motion else float(int(ts / 50.0)) * 0.37)
			var len := S * (0.9 + 0.7 * ((j * 7) % 3) / 2.0) * _ease(minf(sk * 2.5, 1.0))
			var dirv := Vector2(cos(a2), sin(a2))
			var side := Vector2(-dirv.y, dirv.x)
			var pts := PackedVector2Array([c])
			for q in 4:
				var f := (q + 1) / 4.0
				pts.append(c + dirv * len * f + side * S * 0.08 * (1.0 if (q + j + int(ts / 40.0)) % 2 == 0 else -1.0) * (1.0 if q < 3 else 0.0))
			_ppoly(pts, Color(Color.WHITE, 1.0 if sk < 0.5 or _fx_tick(ts) % 2 == 0 else 0.0), S * 0.13)
			_ppoly(pts, Color(yel, 1.0 if sk < 0.5 or _fx_tick(ts) % 2 == 0 else 0.0), S * 0.06)
