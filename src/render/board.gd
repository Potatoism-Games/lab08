# 게임판 렌더러 + 게임 주스. 상태를 읽기만 한다 (규칙은 src/core 에만).
# 그리는 순서(_draw_board)와 입력만 여기 있고, 나머지는 board_base.gd 부터 이어받은 파일들에 나눠 두었다.
extends "res://src/render/board_fx.gd"


func set_level(level, state) -> void:
	L = level
	cur = state
	_void = _find_void(level)
	_player_facing = 2
	_teach = String(level.def.get("teach", "")) if level.octo else ""
	clear_fx()
	_teach_arm()
	_layout()
	_drop_arm()  # 등장: 위에서 떨어져 착지 (board_actors.gd)


func set_state(state) -> void:
	cur = state
	_still_from = _now()
	clear_fx()
	if state != null and state.moves == 0:
		_teach_arm()  # 처음부터 다시: 소개를 다시 보여 준다
		_drop_arm()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag_from = event.position
			if sfx and sfx.has_method("unlock"):
				sfx.unlock()
		elif _drag_from != null:
			var d: Vector2 = event.position - _drag_from
			var start: Vector2 = _drag_from
			_drag_from = null
			if maxf(absf(d.x), absf(d.y)) >= SWIPE_MIN:
				swiped.emit((1 if d.x > 0 else 3) if absf(d.x) > absf(d.y) else (2 if d.y > 0 else 0))
			else:
				# 탭은 무조건 대기. 이동은 스와이프(PC는 방향키)만.
				# 단, 먹물 조준 중에는 문어 옆 칸을 누르면 그쪽으로 뿜는다 (그 밖은 조준 취소)
				if aiming and L and cur:
					var cell := ((start - _origin) / S).floor()
					var rel := Vector2i(cell) - Vector2i(cur.px, cur.py)
					if absi(rel.x) + absi(rel.y) == 1:
						swiped.emit(Rules.DX.find(rel.x) if rel.x != 0 else (0 if rel.y < 0 else 2))
						accept_event()
						return
				tapped.emit()
		accept_event()


func _draw() -> void:
	if _bench.is_empty():
		_draw_board()
		return
	var t0 := Time.get_ticks_usec()
	_draw_board()
	_bench["draw"].append(Time.get_ticks_usec() - t0)


func _draw_board() -> void:
	if L == null or cur == null or font == null:
		return
	var ts := _now()
	var shake_off := Vector2.ZERO
	if _shake > 0.0 and not reduce_motion:
		shake_off = Vector2((_rng.randf() - 0.5) * _shake, (_rng.randf() - 0.5) * _shake)
	shake_off += _kick
	if style == "octo":
		# 흔들림도 판 픽셀 단위로 (반 칸씩 어긋나면 픽셀이 뭉개져 보인다)
		shake_off = (shake_off / _q()).round() * _q()
	_base = Transform2D(0.0, _origin + shake_off)
	if style == "octo":
		_zoom = {}  # 픽셀 판은 비정수 확대를 하지 않는다 (픽셀 크기가 들쭉날쭉해짐)
	if not _zoom.is_empty():
		var zk: float = (ts - _zoom["start"]) / 340.0
		if zk >= 1.0 or reduce_motion:
			_zoom = {}
		elif zk > 0.0:
			var z := 1.0 + 0.05 * sin(PI * zk)
			var at: Vector2 = _zoom["at"]
			_base = _base * Transform2D(0.0, Vector2(z, z), 0.0, at * (1.0 - z))
	# 클리어: 배수구에 닿는 순간 짧게 "쿵" 당겼다가(펀치) 살짝만 남긴다.
	# 줌 펀치는 50~150ms로 짧게 스냅하고 되돌아오는 게 정석이고, 세기는 "멋져 보이는" 값의 20% 정도에서 시작한다.
	# (처음엔 0.56초 동안 1.85배로 부드럽게 들어가게 했는데 너무 느리고 크다는 피드백)
	if _win_t >= 0.0 and not reduce_motion and style != "octo":
		var wt := ts - (_win_t - 120.0)
		var z := 1.0
		if wt >= 0.0 and wt < 70.0:
			z = 1.0 + 0.14 * (wt / 70.0)  # 70ms 만에 스냅
		elif wt >= 70.0:
			var back := clampf((wt - 70.0) / 220.0, 0.0, 1.0)
			z = 1.14 - 0.08 * (1.0 - pow(1.0 - back, 3.0))  # 220ms 동안 1.06배로 내려앉음
		var wat := _center(Vector2i(cur.px, cur.py))
		_base = _base * Transform2D(0.0, Vector2(z, z), 0.0, wat * (1.0 - z))
	elif _win_t >= 0.0 and not reduce_motion:
		# 문어(픽셀): 클리어 줌을 계단식으로. 부드럽게 늘리면 도트 크기가 프레임마다 바뀌어 지글거리므로
		# 도트 한 칸이 반 픽셀 단위로 떨어지는 배율만 쓴다 (q = 1.5 이면 1 → 4/3 → 5/3).
		# 70ms 만에 1.5배 근처로 "쿵", 한 박자 머문 뒤 1.35배 근처로 내려앉아 아이리스가 닫힐 때까지 유지
		var wt2 := ts - (_win_t - 120.0)
		var z2 := 1.0
		if wt2 >= 0.0 and wt2 < 70.0:
			z2 = 1.0 + 0.25 * (wt2 / 70.0)
		elif wt2 >= 70.0 and wt2 < 70.0 + FX_STEP * 2.0:
			z2 = 1.5
		elif wt2 >= 70.0:
			z2 = 1.35
		var q0 := _q()
		z2 = maxf(1.0, roundf(q0 * z2 * 2.0) / (q0 * 2.0))
		var wat2 := _center(Vector2i(cur.px, cur.py))
		var off2 := (wat2 * (1.0 - z2)).round()
		_base = _base * Transform2D(0.0, Vector2(z2, z2), 0.0, off2)
	_cur_xf = _base
	_reset_xf()
	var pixel := style == "pixel"
	var riso := style == "riso"
	var octo := style == "octo"  # 문어 버전 픽셀 (스프라이트 + 절차 타일)
	var market := _market()  # 어시장 챕터 (board_market.gd)
	_static_layer.visible = octo
	if octo:
		_static_layer.sync(L, S, pal)
		_static_layer.transform = _base
	_backdrop.visible = market
	if market:
		# 판 둘레 화면 배경: 흔들림 없이 판 왼쪽 위 기준 (바뀔 때만 다시 그림)
		_backdrop.sync(L, S, get_global_transform() * Transform2D(0.0, _origin), get_viewport_rect(), reduce_motion)
	var ink: Color = pal["ink"]
	var paper: Color = pal["paper"]

	var raw := 1.0
	var e := 1.0
	var prev = null
	var g_raw := 1.0
	var prev_g = null
	if not _anim.is_empty():
		raw = clampf((ts - _anim["start"]) / _anim["dur"], 0.0, 1.0)
		e = _ease(raw)
		if raw < 1.0:
			prev = _anim["prev"]
		g_raw = clampf((ts - _anim["start"] - _anim["g_delay"]) / maxf(1.0, _anim["dur"]), 0.0, 1.0)
		if g_raw < 1.0:
			prev_g = _anim["prev"]
	var e_g := _ease(g_raw)

	# 종이 그림자 (판 뒤)
	if riso:
		_riso_sheet()
	elif not pixel and not octo:
		draw_rect(Rect2(Vector2(-6, -6), Vector2(L.w * S + 12, L.h * S + 12)), pal["card"])

	# 타일
	for y in L.h:
		for x in L.w:
			var t: String = L.rows[y][x]
			var p0 := Vector2(x * S, y * S)
			if riso:
				_riso_tile(x, y, t, p0, ts)
				continue
			if octo:
				if t != "#" and not (market and _market_tile(x, y, t, p0, ts)):
					_octo_tile_dynamic(x, y, t, p0, ts)
				continue
			if pixel:
				if t == "#":
					_tex(_px.wall_tex(x, y, pal["wall"], pal["ink_soft"]), p0, S)
					continue
				_tex(_px.floor_tex(x, y, paper, pal["wall"]), p0, S)
				if t == Rules.WATER:
					_tex(_px.pool_tex(pal["blue"], int(ts / 400.0) % 2), p0, S)
				elif Rules.POOLS.contains(t):
					_tex(_px.pool_tex(paint_col(t), int(ts / 400.0) % 2), p0, S)
				elif t == "W":
					_tex(_px.wash_tex(pal["wash"], pal["blue"]), p0, S)
				elif t == "E":
					_tex(_px.door_tex(), p0, S)
				continue
			if t == "#":
				draw_rect(Rect2(p0, Vector2(S, S)), pal["wall"])
				_hatch(p0.x, p0.y, S, pal["line"])
				continue
			draw_rect(Rect2(p0, Vector2(S, S)), paper)
			draw_rect(Rect2(p0 + Vector2(0.5, 0.5), Vector2(S - 1, S - 1)), pal["line"], false, 1.0)
			if t == Rules.WATER:
				_water_tile(p0, x, y, ts)
			elif Rules.POOLS.contains(t):
				var wob := 1.0 + sin(ts / 500.0 + x + y) * 0.03
				_ellipse(p0 + Vector2(S / 2, S / 2), S * 0.36 * wob, S * 0.28 / wob, paint_col(t), 0.3)
				_ellipse(p0 + Vector2(S * 0.42, S * 0.4), S * 0.08, S * 0.05, Color(1, 1, 1, 0.55), 0.3)
			elif t == "W":
				draw_rect(Rect2(p0 + Vector2(3, 3), Vector2(S - 6, S - 6)), pal["wash"])
				var pts := PackedVector2Array([p0 + Vector2(S / 2, S * 0.22)])
				_bezier(p0 + Vector2(S / 2, S * 0.22), p0 + Vector2(S * 0.75, S * 0.55), p0 + Vector2(S / 2, S * 0.74), pts)
				_bezier(p0 + Vector2(S / 2, S * 0.74), p0 + Vector2(S * 0.25, S * 0.55), p0 + Vector2(S / 2, S * 0.22), pts)
				pts.remove_at(pts.size() - 1)
				draw_colored_polygon(pts, pal["blue"])
			elif t == "E":
				draw_rect(Rect2(p0 + Vector2(S * 0.18, S * 0.1), Vector2(S * 0.64, S * 0.82)), pal["exit"])
				draw_circle(p0 + Vector2(S * 0.68, S * 0.55), S * 0.05, paper)
				_text("출구", p0 + Vector2(S / 2, S * 0.34), S * 0.22, paper)

	# 물감 (발자국·튀김)
	var proj_keys: Array = _projectile.get("keys", [])
	for a in cur.art:
		if a["c"] == "":
			continue
		var k := Vector2i(a["x"], a["y"])
		var p = cur.paint.get(k)
		if p == null or p.t != a["t"]:
			continue
		var splat: bool = a.get("splat", false)
		if not _projectile.is_empty() and splat and proj_keys.has(k):
			continue
		var wet: bool = cur.turn < p.d
		var frac: float = float(p.d - cur.turn) / float(maxi(1, p.d - p.t)) if wet else 0.0
		var sc := 1.0
		var al: float = 0.55 + 0.42 * frac if wet else 0.28
		if not _stamp.is_empty() and _stamp["key"] == k and p.t == cur.turn - 1:
			var st: float = (ts - _stamp["start"]) / 200.0
			if st < 0.0:
				continue
			if st < 1.0:
				sc = 1.6 - 0.6 * _ease(st)
				al *= clampf(st * 2.0, 0.0, 1.0)
		var c := _center(k)
		if a.get("small", false):
			sc *= 0.65
		var col := paint_col(a["c"])
		if octo:
			_octo_trail(c, a["c"] == "K", p.d - cur.turn if wet else 0, sc, ts)
		elif pixel:
			var sz := S * sc
			var tex: Texture2D = _px.splat_tex() if splat else _px.foot_tex(a["d"])
			_tex(tex, c - Vector2(sz, sz) / 2.0, sz, Color(col, al))
		elif riso:
			# 판 어긋남: 같은 잉크를 살짝 밀린 자리에 한 번 더
			var mis := _mis()
			if splat:
				_tex_c(_sprite("splat"), c, S * 0.95 * sc, Color(1, 1, 1, al))
			else:
				_foot(c + mis, a["d"], col, al * 0.35, sc)
				_foot(c, a["d"], col, al, sc)
		elif splat:
			_splat(c, col, al, sc)
		else:
			_foot(c, a["d"], col, al, sc)
		if wet:
			if not pixel and not riso and not octo:
				var sh := 0.35 + 0.3 * sin(ts / 260.0 + a["x"] * 2 + a["y"])
				_ellipse(c + Vector2(-S * 0.12, -S * 0.12), S * 0.07, S * 0.035, Color(1, 1, 1, sh), -0.6)
			if not octo:  # 문어: 남은 턴 숫자 대신 자국 크기·투명도로만 보여 준다
				_text(str(p.d - cur.turn), Vector2(k.x * S + S - 4, k.y * S + S - 5 - S * 0.08), S * 0.22, ink, HORIZONTAL_ALIGNMENT_RIGHT)

	# 시야 (이동이 끝난 뒤에)
	var v_alpha := g_raw if prev_g != null else 1.0
	for g in cur.guards:
		for v in Rules.vision_tiles(L, cur, g):
			if pixel or octo:
				# 8×8 체커 (칸 하나에 그림 한 장)
				var col: Color = pal["sight_px"]
				col.a *= v_alpha
				draw_texture_rect(_checker_tex(), Rect2(Vector2(v.x * S, v.y * S), Vector2(S, S)), false, col)
			elif riso:
				var col3: Color = pal["sight"]
				col3.a *= v_alpha
				_tex(_ri.halftone(6, 0.42), Vector2(v.x * S, v.y * S), S, col3)
			else:
				var col2: Color = pal["sight"]
				col2.a *= v_alpha
				draw_rect(Rect2(Vector2(v.x * S + 2, v.y * S + 2), Vector2(S - 4, S - 4)), col2)

	# 조준 미리보기
	if aiming:
		for d in 4:
			var x: int = cur.px
			var y: int = cur.py
			for i in 3:
				var nx: int = x + Rules.DX[d]
				var ny: int = y + Rules.DY[d]
				if Rules.tile_at(L, nx, ny) == "#" or Rules.statue_at(cur, nx, ny) >= 0:
					break
				x = nx
				y = ny
				if Rules.guard_at(cur, nx, ny, -1) >= 0:
					break
			if x == cur.px and y == cur.py:
				continue
			var r := Rect2(Vector2(x * S + 6, y * S + 6), Vector2(S - 12, S - 12))
			var red: Color = pal["red"]
			draw_dashed_line(r.position, r.position + Vector2(r.size.x, 0), red, 2.0, 4.0)
			draw_dashed_line(r.position + Vector2(r.size.x, 0), r.end, red, 2.0, 4.0)
			draw_dashed_line(r.end, r.position + Vector2(0, r.size.y), red, 2.0, 4.0)
			draw_dashed_line(r.position + Vector2(0, r.size.y), r.position, red, 2.0, 4.0)

	if market:
		_hose_under(ts)
	if octo:
		_octo_intent(v_alpha, ts)
	if riso or octo:
		if cur.has_boss:
			_boss_player_fx(ts)
		_juice_under(ts)
		_riso_actors(prev, e, prev_g, e_g, g_raw, raw, ts)
	if market:
		_spray_draw(ts)
		_hose_over(ts)
	if octo:
		_octo_cart_hints(prev, v_alpha, ts)
		_octo_eyes(v_alpha, ts)
		_teach_draw(ts)
	if cur.has_boss:
		_draw_claw(prev_g, e_g, ts)
		_boss_overlay(ts)
	if octo:
		_juice_over(ts)
	_draw_hint(ts)

	# 석고상
	for i in cur.statues.size():
		var sp := Vector2(cur.statues[i])
		if prev != null:
			sp = Vector2(prev.statues[i]).lerp(sp, e)
		var c := sp * S + Vector2(S / 2, S / 2)
		if pixel:
			_tex(_px.statue_tex(), c - Vector2(S, S) / 2, S)
			continue
		if riso or octo:
			continue
		_ellipse(c + Vector2(0, S * 0.37), S * 0.3, S * 0.07, Color(0, 0, 0, 0.12))
		var base := PackedVector2Array([c + Vector2(-S * 0.28, S * 0.36), c + Vector2(S * 0.28, S * 0.36), c + Vector2(S * 0.18, S * 0.08), c + Vector2(-S * 0.18, S * 0.08)])
		draw_colored_polygon(base, pal["plaster"])
		var outline := base.duplicate()
		outline.append(base[0])
		draw_polyline(outline, ink, 1.5, true)
		_ellipse(c + Vector2(0, -S * 0.1), S * 0.16, S * 0.2, pal["plaster"])
		_ellipse_line(c + Vector2(0, -S * 0.1), S * 0.16, S * 0.2, ink, 1.5)

	# 적
	for i in cur.guards.size():
		if riso or octo:
			break
		var g = cur.guards[i]
		var gp := Vector2(g.x, g.y)
		var hop := 0.0
		if prev_g != null and i < prev_g.guards.size():
			var pg = prev_g.guards[i]
			gp = Vector2(pg.x, pg.y).lerp(gp, e_g)
			if pg.x != g.x or pg.y != g.y:
				hop = sin(PI * g_raw) * S * 0.1
		var c := gp * S + Vector2(S / 2, S / 2 - hop)
		var r := S * 0.32
		if pixel:
			_draw_pixel_person(c, g)
		elif riso:
			_riso_person(c, gp * S + Vector2(S / 2, S / 2), g)
		else:
			_ellipse(gp * S + Vector2(S / 2, S / 2 + r * 0.95), r * 0.8, r * 0.22, Color(0, 0, 0, 0.15))
			draw_circle(c, r, pal["aide"] if g.type == "aide" else pal["guard"])
			if g.type == "guard":
				draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 1.05), Vector2(r * 1.6, r * 0.35)), ink)
			var dx: float = Rules.DX[g.facing]
			var dy: float = Rules.DY[g.facing]
			for s in [-1, 1]:
				draw_circle(c + Vector2(dx * r * 0.45 + dy * s * r * 0.35, dy * r * 0.45 - dx * s * r * 0.35), r * 0.2, Color.WHITE)
			for s in [-1, 1]:
				draw_circle(c + Vector2(dx * r * 0.6 + dy * s * r * 0.35, dy * r * 0.6 - dx * s * r * 0.35), r * 0.09, Color("#111111"))
			if g.blind > 0:
				var bc := Color(pal["red"], 0.92)
				_ellipse(c + Vector2(dx, dy) * r * 0.45, r * 0.66, r * 0.34, bc, PI / 2 if g.facing % 2 else 0.0)
				for k in 3:
					draw_circle(c + Vector2(dx * r * 0.45 + (k - 1) * r * 0.3, dy * r * 0.45 + r * 0.45 + k * 2), r * 0.08, bc)
		var badge := "!" if g.mode == "approach" or g.mode == "track" else ("?" if g.mode == "lost" else "")
		if badge != "":
			var bs := 1.0
			var rot := 0.0
			if _badge_pop.has(i):
				var bt: float = (ts - _badge_pop[i]) / 350.0
				if bt < 0.0:
					bs = 0.0
				elif bt < 1.0:
					bs = _ease(bt / 0.4) * 1.6 if bt < 0.4 else 1.6 - 0.6 * _ease((bt - 0.4) / 0.6)
					rot = (1.0 - bt) * TAU if g.mode == "lost" else 0.0
			if bs > 0.01:
				_xf(c + Vector2(r * 0.9, -r * 0.85), rot, Vector2(bs, bs))
				_text(badge, Vector2.ZERO, S * 0.38, pal["ink_soft"] if g.mode == "lost" else pal["red"], HORIZONTAL_ALIGNMENT_CENTER, S * 0.08, paper)
				_reset_xf()

	# 플레이어
	var fp := Vector2(cur.px, cur.py)
	var phop := 0.0
	var sq := 1.0
	if prev != null:
		fp = Vector2(prev.px, prev.py).lerp(fp, e)
		var moved: bool = prev.px != cur.px or prev.py != cur.py
		phop = sin(PI * raw) * S * (0.22 if moved else 0.05)
		sq = 1.0 - 0.18 * sin(PI * (raw - 0.75) / 0.25) if raw > 0.75 else 1.0 + 0.08 * sin(PI * raw)
	var bx := fp.x * S + S / 2
	var by := fp.y * S + S / 2
	if pixel:
		var q := S / 16.0
		var top := Vector2(bx - S / 2, roundf((by - phop) / q) * q - S / 2)
		_tex(_px.player_tex(), top, S)
		_tex(_px.shoe_tex(), top, S, paint_col(cur.color) if cur.color != "" else Color("#f4f1ea"))
	elif riso or octo:
		pass
	else:
		var r := S * 0.3
		_ellipse(Vector2(bx, by + r * 1.1), r * (0.9 - phop / S), r * 0.22, Color(0, 0, 0, 0.15))
		_xf(Vector2(bx, by - phop + r), 0.0, Vector2(1.0 / sqrt(sq), sq))
		var o := Vector2(0, -r)
		_ellipse(o + Vector2(0, r * 0.85), r * 0.9, r * 0.32, paint_col(cur.color) if cur.color != "" else paper)
		_ellipse_line(o + Vector2(0, r * 0.85), r * 0.9, r * 0.32, ink, 1.0)
		draw_circle(o, r, pal["hero"])
		_ellipse(o + Vector2(-r * 0.15, -r * 0.75), r * 0.75, r * 0.32, pal["beret"], -0.2)
		draw_arc(o, r, 0, TAU, 32, ink, 2.0, true)
		_reset_xf()

	# 날아가는 튜브
	if not _projectile.is_empty():
		var pt := clampf((ts - _projectile["start"]) / _projectile["dur"], 0.0, 1.0)
		var a0: Vector2 = _projectile["from"]
		var a1: Vector2 = _projectile["to"]
		var pos := a0.lerp(a1, pt) - Vector2(0, sin(PI * pt) * S * 0.9)
		_xf(pos, pt * PI * 4)
		if riso:
			_tex_c(_sprite("tube"), Vector2.ZERO, S * 0.7, Color.WHITE)
		else:
			var rr := Rect2(Vector2(-S * 0.16, -S * 0.07), Vector2(S * 0.26, S * 0.14))
			draw_rect(rr, pal["plaster"])
			draw_rect(rr, ink, false, 1.5)
			draw_rect(Rect2(Vector2(S * 0.1, -S * 0.05), Vector2(S * 0.08, S * 0.1)), pal["red"])
		_reset_xf()

	_win_iris(ts)  # 파티클·팝 글자(탈출!)는 아이리스 위에 그린다
	# 파티클
	for p in _particles:
		var col := Color(p["col"], clampf(1.0 - p["life"] / p["max"], 0.0, 1.0))
		if octo:
			# 픽셀 파티클: 칸에 붙은 네모. 수명 따라 크기가 칸 단위로 줄고, 끝 30%는 깜빡이다 사라진다
			var lf: float = p["life"] / p["max"]
			if lf > 0.7 and (_fx_tick(ts) + int(p["r"] * 7.0)) % 2 == 1:
				continue
			var q := _q()
			var n := maxi(1, roundi(p["r"] * 1.6 / q))
			n = maxi(1, ceili(n * (1.0 - lf * 0.75)))
			draw_rect(Rect2((p["p"] / q).floor() * q, Vector2(n, n) * q), Color(p["col"], 1.0))
		elif pixel:
			var q := S / 16.0
			var sz := maxf(q, roundf(p["r"] * 1.6 / q) * q)
			draw_rect(Rect2((p["p"] / q).round() * q, Vector2(sz, sz)), col)
		else:
			draw_circle(p["p"], p["r"], col)

	# 팝 글자
	for p in _pops:
		var pt: float = (ts - p["start"]) / p["dur"]
		if octo:
			# 픽셀 팝 글자: 크기 애니메이션 없이 처음 두 박자만 한 칸 위로 튀고, 네 칸까지 계단식으로 오른 뒤
			# 끝 30%는 깜빡이며 사라진다
			if pt > 0.7 and _fx_tick(ts) % 2 == 1:
				continue
			var q := _q()
			var rise := floorf(minf(pt / 0.35, 1.0) * 4.0) * q
			var hop := q * 2.0 if ts - p["start"] < FX_STEP * 2.0 else 0.0
			_text_px(p["text"], p["p"] - Vector2(0, rise + hop), p["size"], p["col"], OCTO_INK)
			continue
		var sc := _ease(pt / 0.15) * 1.3 if pt < 0.15 else (1.3 - 0.3 * ((pt - 0.15) / 0.15) if pt < 0.3 else 1.0)
		var al := 1.0 - (pt - 0.7) / 0.3 if pt > 0.7 else 1.0
		_xf(p["p"] - Vector2(0, pt * S * 0.5), 0.0, Vector2(sc, sc))
		_text(p["text"], Vector2.ZERO, p["size"], Color(p["col"], al), HORIZONTAL_ALIGNMENT_CENTER, maxf(3.0, p["size"] * 0.18), Color(paper, al))
		_reset_xf()

	if _flash > 0.0 and octo:
		# 번쩍임은 처음 1~2 프레임만, 단색으로 딱
		if _flash > 0.3:
			draw_rect(Rect2(Vector2(-20, -20), Vector2(L.w * S + 40, L.h * S + 40)), Color(pal["red"], 0.45))
	elif _flash > 0.0:
		draw_rect(Rect2(Vector2(-20, -20), Vector2(L.w * S + 40, L.h * S + 40)), Color(pal["red"], _flash))
	draw_set_transform_matrix(Transform2D.IDENTITY)
