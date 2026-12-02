# 판 위 인물·물건: 카트, 연구원·카메라, 문어(수분·마름·스킨), 수분 방울, 느낌표 배지.
extends "res://src/render/board_market.gd"


## 그려진 스프라이트 위 도트 (x, y) 에 칸 하나 (좌우 뒤집힘이면 거울 자리). 지금 변환 안에서 그린다
func _sprite_cell(t: Texture2D, bot: Vector2, hb: float, flip: bool, x: int, y: int, col: Color) -> void:
	var ts := t.get_size()
	var k := hb / ts.y
	var psz := _px_size(ts, k)
	var r := _px_snap_rect(ts, k, bot - Vector2(psz.x / 2.0, psz.y))
	var cell := psz / ts
	var cx := (int(ts.x) - 1 - x) if flip else x
	draw_rect(Rect2(r.position + Vector2(cx, y) * cell, cell), col)


## 빛줄기(golden·glass) / 발광점 번갈아(glow): 스프라이트의 몸 도트 위에만
func _skin_glint(t: Texture2D, bot: Vector2, hb: float, flip: bool, ts_ms: float) -> void:
	if t == null or reduce_motion:
		return
	var img := _tex_image(t)
	var w := img.get_width()
	var h := img.get_height()
	if GLINT.has(skin):
		var period: float = GLINT[skin][0]
		var col: Color = GLINT[skin][1]
		var k := int(fmod(ts_ms, period) / FX_STEP)
		var steps := (w + h) / 3 + 2
		if k >= steps:
			return
		var d0 := k * 3 - 4  # 대각선 x + y 가 [d0, d0+1] 인 도트
		var diag := diag_cells(img)
		for dd in range(maxi(d0, 0), mini(d0 + 2, diag.size())):
			for p in diag[dd]:
				_sprite_cell(t, bot, hb, flip, int(p.x), int(p.y), col)
	elif skin == "glow":
		var beat := int(ts_ms / 330.0)
		for p in _glow_cells(img):
			# 밝은 하늘색 발광점만, 박자마다 반씩 번갈아
			if (int(p.x) + int(p.y) + beat) % 2 == 0:
				_sprite_cell(t, bot, hb, flip, int(p.x), int(p.y), Color("#e8ffff"))


var _glow_cache := {}


## glow 스킨의 발광점 (밝은 하늘색 도트) 자리
func _glow_cells(img: Image) -> PackedVector2Array:
	var key := img.get_instance_id()
	if not _glow_cache.has(key):
		var pts := PackedVector2Array()
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a > 0.5 and c.b > 0.75 and c.g > 0.7 and c.r < 0.6:
					pts.append(Vector2(x, y))
		_glow_cache[key] = pts
	return _glow_cache[key]


var _flourish := {}  # 움직일 때 잠깐 나오는 소품 연출 (chef 타코야끼)
var _flourish_head := Vector2.ZERO


func _skin_flourish(head: Vector2, ts_ms: float) -> void:
	if _flourish.is_empty() or reduce_motion:
		return
	var k := int((ts_ms - float(_flourish["start"])) / FX_STEP)
	if k < 0:
		return
	var arc := [0, 5, 8, 10, 11, 10, 8, 5, 0]  # 도트 높이 (퐁 → 정점 → 떨어짐)
	if k >= arc.size():
		_flourish = {}
		return
	var q := _q()
	var p := ((head + Vector2(S * 0.3, S * 0.1)) / q).floor() - Vector2(0, arc[k])
	var ix := int(p.x)
	var iy := int(p.y)
	# 타코야끼: 7×7 도트 공 (외곽 + 갈색 + 마요 지그재그 + 파래 한 점)
	const BALL := ["..kkk..", ".kbbbk.", "kbmymbk", "kbbmbbk", "kbgbbbk", ".kbbbk.", "..kkk.."]
	var cols := {"k": OCTO_INK, "b": Color("#b5702e"), "m": Color("#fff6dc"), "y": Color("#e0952c"), "g": Color("#3f7a2a")}
	for ry in 7:
		for rx in 7:
			var ch: String = BALL[ry][rx]
			if ch != ".":
				_cell(ix + rx - 3, iy + ry - 3, cols[ch])


## 등장 연출 (2026-12-02 사용자: 스킨 반짝이 대신 "위에서 떨어지는 연출, 늘렸다가 착지하는 순간 살짝 찌그러졌다가
## 다시 원래대로"). 방을 열 때와 처음부터 다시 할 때, 모든 스킨. 문어가 시작 칸 위에서 가속하며 떨어지고(세로로 늘어남),
## 발밑 그림자가 점점 커지고, 닿는 순간 납작 + 물 튐 + 판 살짝 쿵, 250ms 동안 출렁이며 원래대로.
## 위치는 그릴 때 계산한다 (set_level 때는 판 크기가 아직 0). 한 수 두면 바로 끝난 상태로 (board_fx.play)
const DROP_WAIT := 120.0  # 화면이 뜨고 떨어지기 시작할 때까지
const DROP_FALL := 300.0
const DROP_LAND := 260.0
var _drop_t := -1.0  # 떨어지기 시작하는 시각 (연출 시계). -2 = 다음에 그릴 때 시작, -1 = 없음
var _drop_landed := false
var _p_shadow := 1.0  # 문어 발밑 그림자 크기 (떨어지는 동안 작다)


func _drop_arm() -> void:
	_drop_t = -1.0 if reduce_motion else -2.0
	_drop_landed = false


func _drop_end() -> void:
	_drop_t = -1.0
	_drop_landed = true
	_p_shadow = 1.0


## 이번 프레임 문어 등장 상태: {"hide", "off"(위로 띄울 px), "st"(늘어남 가로·세로)}
func _drop_state(ts: float, pfoot: Vector2) -> Dictionary:
	var out := {"hide": false, "off": 0.0, "st": Vector2.ONE}
	_p_shadow = 1.0
	if _drop_t == -1.0 or style != "octo":
		return out
	if _drop_t == -2.0:
		if S <= 8.0 or size.x <= 1.0:
			out["hide"] = true
			return out
		_drop_t = ts + DROP_WAIT
		_busy_until = maxf(_busy_until, _drop_t + DROP_FALL + DROP_LAND + 100.0)
	var t := ts - _drop_t
	if _dev_drop_ms >= 0.0:
		t = _dev_drop_ms
		_drop_landed = t >= DROP_FALL  # 착지 효과는 터뜨리지 않고 자세만
	if t < 0.0:
		out["hide"] = true
		return out
	# 판 위쪽 바깥(또는 두 칸 반 위)에서 출발
	var fall_h := pfoot.y - minf(pfoot.y - S * 2.5, -S * 0.3)
	if t < DROP_FALL:
		var k := t / DROP_FALL
		var e := k * k  # 점점 빨라짐
		out["off"] = fall_h * (1.0 - e)
		var stretch := lerpf(1.0, 1.3, minf(1.0, k * 2.0))
		out["st"] = Vector2(lerpf(1.0, 0.8, minf(1.0, k * 2.0)), stretch)
		_p_shadow = lerpf(0.25, 1.0, e)
		return out
	if not _drop_landed:
		_drop_landed = true
		_drop_land(pfoot)
	var lt := (t - DROP_FALL) / DROP_LAND
	if lt >= 1.0:
		if _dev_drop_ms < 0.0:
			_drop_t = -1.0
		return out
	# 착지: 납작(1.3 × 0.7) → 살짝 넘쳤다가(0.92 × 1.1) → 원래대로. 발을 기준으로 (sq 는 발 기준 변환)
	var amt := 0.3 * exp(-lt * 4.5) * cos(lt * PI * 2.6)
	out["st"] = Vector2(1.0 + amt, 1.0 - amt)
	return out


func _drop_land(pfoot: Vector2) -> void:
	var water_c: Color = _fx("water", pal.get("water", pal["blue"]))
	_burst(pfoot - Vector2(0, S * 0.05), water_c, 9, 170, S * 0.05, 420)
	_burst(pfoot - Vector2(0, S * 0.05), Color(1, 1, 1, 0.9), 4, 120, S * 0.035, 360)
	_ring(pfoot - Vector2(0, S * 0.04), water_c, S * 0.12, S * 0.55, 240)
	_punch(Vector2.DOWN, 2.0)
	_shake = maxf(_shake, 1.2)
	_sfx("splash_in")
	_still_from = _now()  # 스킨 연기는 착지하고 2초 뒤부터


func _draw_pixel_person(c: Vector2, g) -> void:
	var x0 := c.x - S / 2
	var q := S / 16.0
	var y0 := roundf(c.y / q) * q - S / 2
	_tex(_px.body_tex(g.type), Vector2(x0, y0), S)
	if g.type == "guard":
		_tex(_px.cap_tex(), Vector2(x0, y0), S)
	var pal_h := Color(PixelArt.PAL_AIDE["h"] if g.type == "aide" else PixelArt.PAL_GUARD["h"])
	var eyes: Array = []
	match g.facing:
		2:
			eyes = [[5, 6], [9, 6]]
		1:
			eyes = [[8, 6], [10, 6]]
		3:
			eyes = [[4, 6], [6, 6]]
		0:
			draw_rect(Rect2(Vector2(x0 + 4 * q, y0 + 4 * q).round(), Vector2(ceilf(8 * q), ceilf(3 * q))), pal_h)
	for ey in eyes:
		draw_rect(Rect2(Vector2(x0 + ey[0] * q, y0 + ey[1] * q).round(), Vector2(ceilf(q), ceilf(q * 2))), Color("#111111"))
	if g.blind > 0:
		var red := Color("#e0453b")
		draw_rect(Rect2(Vector2(x0 + 3 * q, y0 + 5 * q).round(), Vector2(ceilf(10 * q), ceilf(3 * q))), red)
		draw_rect(Rect2(Vector2(x0 + 5 * q, y0 + 8 * q).round(), Vector2(ceilf(q), ceilf(q * 2))), red)
		draw_rect(Rect2(Vector2(x0 + 10 * q, y0 + 8 * q).round(), Vector2(ceilf(q), ceilf(q * 3))), red)


func _riso_statue(c: Vector2) -> void:
	var blue: Color = pal["blue"]
	var paper: Color = pal["plaster"]
	var mis := _mis()
	var base := PackedVector2Array([c + Vector2(-S * 0.26, S * 0.38), c + Vector2(S * 0.26, S * 0.38), c + Vector2(S * 0.2, S * 0.1), c + Vector2(-S * 0.2, S * 0.1)])
	draw_colored_polygon(base, paper)
	_ellipse(c + Vector2(0, -S * 0.1), S * 0.17, S * 0.21, paper)
	# 망점 그림자
	_tex(_ri.halftone(10, 0.38), c + Vector2(0, -S * 0.31), S * 0.36, Color(blue, 0.55))
	var outline := base.duplicate()
	for i in outline.size():
		outline[i] += mis
	outline.append(outline[0])
	draw_polyline(outline, blue, maxf(1.5, S * 0.035), true)
	_ellipse_line(c + Vector2(0, -S * 0.1) + mis, S * 0.17, S * 0.21, blue, maxf(1.5, S * 0.035))


func _riso_eyes(c: Vector2, r: float, facing: int, white: Color, dark: Color) -> void:
	var dx: float = Rules.DX[facing]
	var dy: float = Rules.DY[facing]
	for s in [-1, 1]:
		draw_circle(c + Vector2(dx * r * 0.45 + dy * s * r * 0.35, dy * r * 0.45 - dx * s * r * 0.35), r * 0.2, white)
		draw_circle(c + Vector2(dx * r * 0.58 + dy * s * r * 0.35, dy * r * 0.58 - dx * s * r * 0.35), r * 0.09, dark)


func _riso_person(c: Vector2, ground: Vector2, g) -> void:
	var r := S * 0.32
	var mis := _mis()
	var body: Color = pal["aide"] if g.type == "aide" else pal["guard"]
	_tex(_ri.halftone(8, 0.4), ground + Vector2(-r, r * 0.6), r * 2, Color(pal["blue"], 0.25))
	draw_circle(c + mis, r, Color(pal["yellow"], 0.55) if g.type == "aide" else Color(pal["red"], 0.45))
	draw_circle(c, r, body)
	if g.type == "guard":
		draw_rect(Rect2(c + Vector2(-r * 0.85, -r * 1.05), Vector2(r * 1.7, r * 0.36)), pal["red"])
	else:
		# 앞치마 끈
		draw_arc(c, r * 0.72, PI * 0.15, PI * 0.85, 12, Color(pal["yellow"], 0.9), maxf(1.5, S * 0.035), true)
	var pupil: Color = Color("#14151d") if pal["dark"] else pal["ink"]
	_riso_eyes(c, r, g.facing, pal["paper"] if not pal["dark"] else Color("#f5efe1"), pupil)
	if g.blind > 0:
		var dx: float = Rules.DX[g.facing]
		var dy: float = Rules.DY[g.facing]
		var bc := Color(pal["red"], 0.95)
		_ellipse(c + Vector2(dx, dy) * r * 0.45, r * 0.66, r * 0.34, bc, PI / 2 if g.facing % 2 else 0.0)
		for k in 3:
			draw_circle(c + Vector2(dx * r * 0.45 + (k - 1) * r * 0.3, dy * r * 0.45 + r * 0.45 + k * 2), r * 0.08, bc)


func _riso_player(bx: float, by: float, phop: float, sq: float) -> void:
	var r := S * 0.3
	var blue: Color = pal["blue"]
	var mis := _mis()
	_tex(_ri.halftone(8, 0.4), Vector2(bx - r, by + r * 0.75), r * 2, Color(blue, 0.25 * (1.0 - phop / S)))
	_xf(Vector2(bx, by - phop + r), 0.0, Vector2(1.0 / sqrt(sq), sq))
	var o := Vector2(0, -r)
	var shoe: Color = paint_col(cur.color) if cur.color != "" else pal["paper"]
	_ellipse(o + Vector2(0, r * 0.85), r * 0.9, r * 0.32, shoe)
	_ellipse_line(o + Vector2(0, r * 0.85) + mis, r * 0.9, r * 0.32, blue, 1.2)
	draw_circle(o, r, pal["hero"])
	_ellipse(o + Vector2(-r * 0.15, -r * 0.75), r * 0.78, r * 0.34, pal["beret"], -0.2)
	draw_circle(o + Vector2(-r * 0.15, -r * 1.05), r * 0.12, pal["beret"])
	draw_arc(o + mis, r, 0, TAU, 32, blue, maxf(1.5, S * 0.045), true)
	_reset_xf()


func _riso_actors(prev, e: float, prev_g, e_g: float, g_raw: float, raw: float, ts: float) -> void:
	var items: Array = []
	# 석고상
	for i in cur.statues.size():
		var sp := Vector2(cur.statues[i])
		if prev != null:
			# 무거운 카트: 문어보다 살짝 늦게 출발한다
			var lag := _ease(clampf((raw - 0.3) / 0.7, 0.0, 1.0)) if style == "octo" else e
			sp = Vector2(prev.statues[i]).lerp(sp, lag)
		var foot := sp * S + Vector2(S / 2, S * 0.9)
		items.append({"y": foot.y, "kind": "statue", "foot": foot, "i": i})
	# 적
	for i in cur.guards.size():
		var g = cur.guards[i]
		var gp := Vector2(g.x, g.y)
		var hop := 0.0
		if prev_g != null and i < prev_g.guards.size():
			var pg = prev_g.guards[i]
			gp = Vector2(pg.x, pg.y).lerp(gp, e_g)
			if pg.x != g.x or pg.y != g.y:
				hop = sin(PI * g_raw) * S * 0.12
		var foot := gp * S + Vector2(S / 2, S * 0.86)
		items.append({"y": foot.y, "kind": "guard", "foot": foot, "hop": hop, "g": g, "i": i})
	# 플레이어
	var fp := Vector2(cur.px, cur.py)
	var phop := 0.0
	var sq := 1.0
	if prev != null:
		fp = Vector2(prev.px, prev.py).lerp(fp, e)
		var moved: bool = prev.px != cur.px or prev.py != cur.py
		phop = sin(PI * raw) * S * (0.22 if moved else 0.05)
		if style == "octo" and moved:
			# 출발: 위로 쭉 늘어남 (착지 찌그러짐은 아래에서 이동이 끝난 뒤)
			sq = 1.0 + 0.2 * sin(PI * clampf(raw / 0.6, 0.0, 1.0))
		else:
			sq = 1.0 - 0.12 * sin(PI * (raw - 0.75) / 0.25) if raw > 0.75 else 1.0 + 0.06 * sin(PI * raw)
	elif style == "octo" and not _anim.is_empty() and _anim.get("moved", false):
		# 착지: 납작하게 찌그러졌다가 살짝 튕기며 돌아온다
		var lt: float = (ts - _anim["start"] - _anim["dur"]) / 200.0
		if lt >= 0.0 and lt < 1.0:
			sq = 1.0 - 0.24 * sin(PI * minf(lt / 0.5, 1.0)) * (1.0 - lt) + 0.06 * sin(PI * clampf((lt - 0.5) / 0.5, 0.0, 1.0))
	if reduce_motion:
		sq = lerpf(1.0, sq, 0.4)
	# 벽에 부딪힘: 그쪽으로 몸을 내밀었다가 튕겨 돌아옴
	if not _bump.is_empty():
		var bk: float = (ts - _bump["start"]) / 220.0
		if bk >= 1.0:
			_bump = {}
		elif bk >= 0.0:
			var bd: Vector2 = _bump["d"]
			fp += bd * 0.16 * sin(PI * bk) * (0.4 if reduce_motion else 1.0)
			sq *= 1.0 - (0.12 * sin(PI * bk) if bd.y == 0 else -0.1 * sin(PI * bk))
	var pfoot := fp * S + Vector2(S / 2, S * 0.86)
	# 클리어: 배수구로 빙글빙글 빨려 들어간다
	_p_spin = 0.0
	_p_scale = 1.0
	_p_stretch = Vector2.ONE
	if _win_t >= 0.0 and ts >= _win_t:
		# 빨려 들어가기 (12fps 계단 애니메이션):
		#  ① 0~120ms 버팀: 배수구 쪽으로 눌리며 세로로 쭉 늘어나고 가로는 가늘어진다 (빨대에 빨리는 느낌)
		#  ② 120~540ms 소용돌이: 배수구 둘레를 한 바퀴 돌며 반지름·크기가 줄고 90도씩 돈다
		var dt := floorf((ts - _win_t) / FX_STEP) * FX_STEP
		if reduce_motion:
			_p_scale = clampf(1.0 - dt / 400.0, 0.0, 1.0)
		elif dt < 120.0:
			var a := dt / 120.0
			_p_stretch = Vector2(1.0 - 0.3 * a, 1.0 + 0.45 * a)
			pfoot.y += S * 0.06 * a
			pfoot.x += sin(dt / 25.0) * S * 0.03  # 버티며 부르르
		else:
			var k := clampf((dt - 120.0) / 420.0, 0.0, 1.0)
			var ek := k * k
			_p_scale = 1.0 - 0.35 * k - 0.65 * ek  # 처음부터 조금씩 줄고 끝에 쏙
			_p_spin = k * TAU * 1.5
			_p_stretch = Vector2(0.7 + 0.3 * k, 1.45 - 0.45 * k)
			var ang := k * TAU * 1.0
			pfoot += Vector2(cos(ang), sin(ang) * 0.5) * S * 0.14 * (1.0 - k)
			pfoot.y += S * 0.06 - S * 0.36 * ek  # 몸 가운데(배수구 구멍)로 모인다
	var drop := _drop_state(ts, pfoot)
	if not drop["hide"]:
		phop += drop["off"]
		if drop["st"] != Vector2.ONE:
			_p_stretch = drop["st"]
		items.append({"y": pfoot.y + 0.1, "kind": "player", "foot": pfoot, "hop": phop + _p_lift, "sq": sq})
	items.sort_custom(func(a, b): return a["y"] < b["y"])

	var blue: Color = pal["blue"]
	var octo := style == "octo"
	var shadow: Color = Color(0, 0, 0, 0.25) if octo else Color(blue, 0.3)
	for it in items:
		var foot: Vector2 = it["foot"]
		match it["kind"]:
			"statue":
				_ellipse(foot + Vector2(2, 0), S * 0.3, S * 0.09, Color(shadow, 0.25) if not octo else shadow)
				var csq := Vector2.ONE
				if octo and not _push.is_empty() and _push["i"] == it["i"]:
					# 멈출 때 쿵: 살짝 찌그러졌다 돌아옴
					var ck: float = (ts - float(_push["start"]) - 150.0) / 200.0
					if ck >= 0.0 and ck < 1.0:
						var amt := 0.1 * sin(PI * ck) * (0.4 if reduce_motion else 1.0)
						csq = Vector2(1.0 + amt, 1.0 - amt)
					elif ck >= 1.0:
						_push = {}
				_xf(foot + Vector2(0, S * 0.02), 0.0, csq)
				if octo and _market():
					_tex_bottom(_sprite("octo/market/styro"), Vector2.ZERO, S * 0.86, Color.WHITE)  # 스티로폼 생선 상자
				else:
					_tex_bottom(_sprite("octo/cart" if octo else "statue"), Vector2.ZERO, S * (0.95 if octo else 1.12), Color.WHITE)
				_reset_xf()
			"guard":
				var g = it["g"]
				var kind := "aide" if g.type == "aide" else "guard"
				if octo and kind == "guard":
					# 감시 카메라: 위·오른쪽·아래 세 장, 왼쪽은 오른쪽을 뒤집어서
					# 지금 보는 방향. 행동하면 화살표 쪽으로 돈 뒤 그쪽만 본다 (명세 5절)
					var cf: int = g.facing
					var cam: String = ["octo/camera_up", "octo/camera_right", "octo/camera_down", "octo/camera_right"][cf]
					var cc: Vector2 = foot - Vector2(0, S * 0.36)
					var blind_now: bool = g.blind > 0 and _projectile.is_empty()
					var jit := Vector2.ZERO
					if blind_now and not reduce_motion:
						jit.x = sin(ts / 55.0) * S * 0.015  # 지지직: 렌즈가 가려져 떨림
					if not _stall_sprite(it["i"], g, cc, jit):
						_tex_c(_sprite(cam), cc + jit, S * 0.78, Color.WHITE, cf == 3)
					var lens := cc + jit + Vector2(Rules.DX[cf] * S * 0.05, -S * 0.19)  # 빨간 렌즈 쪽
					if blind_now:
						_ink_face(lens, S * 0.17, ts)
						_blind_bubble(cc + Vector2(S * 0.34, -S * 0.32), g.blind)
					else:
						_wipe_off(it["i"], lens, S * 0.17, ts)
						# 다음에 도는 쪽만 살짝: 지금 방향에서 시계방향으로 짧은 호 + 꺾쇠
						var la := atan2(Rules.DY[cf], Rules.DX[cf])
						var la1 := la + 1.05
						var acol := Color(pal["red"], 0.8)
						_parc(cc, S * 0.46, la + 0.3, la1, 8, acol, maxf(2.0, S * 0.045), true)
						_chevron(cc + Vector2(cos(la1), sin(la1)) * S * 0.46, Rules.cam_look(g), S * 0.09, acol)
					_badge(it["i"], g, cc + Vector2(S * 0.32, -S * 0.3), ts)
					continue
				var spec := _facing_sprite(_aide_sprite(it["i"]) if octo else kind, g.facing)
				var h := _aide_height(it["i"]) if octo else S * (1.42 if kind == "aide" else 1.3)
				_ellipse(foot + Vector2(2, 0), S * 0.3, S * 0.09, shadow)
				var body_foot := foot - Vector2(0, it["hop"])
				var head := body_foot - Vector2(0, h * 0.82)
				if octo and g.blind > 0 and _projectile.is_empty():
					# 실명: 얼굴에 먹물, 비틀비틀, 머리 위에 별, 남은 턴 말풍선
					var sway := 0.0 if reduce_motion else sin(ts / 210.0) * 0.12
					var slide := 0.0 if reduce_motion else sin(ts / 210.0) * S * 0.04
					_xf(body_foot + Vector2(slide, 0), sway)
					_tex_bottom(_sprite(spec[0]), Vector2.ZERO, h, Color(0.85, 0.85, 0.9), spec[1])
					_ink_face(Vector2(0, -h * 0.68), S * 0.16, ts)
					_reset_xf()
					_dizzy(head + Vector2(slide, -S * 0.12), ts)
					_blind_bubble(head + Vector2(S * 0.38, -S * 0.05), g.blind)
				else:
					if octo and _is_cat(it["i"]):
						var pgc = prev_g.guards[it["i"]] if prev_g != null and it["i"] < prev_g.guards.size() else null
						_cat_draw(it["i"], g, pgc, g_raw, body_foot, h, ts)
					else:
						_tex_bottom(_sprite(spec[0]), body_foot, h, Color.WHITE, spec[1])
					if octo:
						_wipe_off(it["i"], body_foot - Vector2(0, h * 0.68), S * 0.16, ts)
					elif g.blind > 0:
						_tex_c(_sprite("splat"), head + Vector2(0, h * 0.06), S * 0.62, Color(1, 1, 1, 0.95))
				_badge(it["i"], g, head + Vector2(S * 0.32, -S * 0.08), ts)
			"player":
				var spec2 := _facing_sprite("octo/octo" if octo else "hero", _player_facing)
				var h2 := S * (0.82 if octo else 1.3)
				# 신발 물감: 발밑에 젖은 물감 자국으로 보여 준다
				if cur.color != "":
					var pc := paint_col(cur.color)
					_ellipse(foot + Vector2(2, 1), S * 0.32, S * 0.11, Color(pc, 0.45))
					_ellipse(foot, S * 0.28, S * 0.09, Color(pc, 0.95))
				else:
					_ellipse(foot + Vector2(2, 0), S * 0.3 * _p_shadow, S * 0.09 * _p_shadow, shadow)
				var sq2: float = it["sq"]
				if octo and cur.water >= 0:
					_octo_player(foot, it["hop"], sq2, h2, spec2, ts)
					if _market():
						_frozen_fx(foot - Vector2(0, it["hop"]), h2, ts)
					continue
				_xf(foot - Vector2(0, it["hop"]), 0.0, Vector2(1.0 / sqrt(sq2), sq2))
				_tex_bottom(_sprite(spec2[0]), Vector2.ZERO, h2, Color.WHITE, spec2[1])
				_reset_xf()


## 문어 수분을 몸으로 보여 준다 (화면 위 게이지 대신):
## - 발밑 물방울 점: 남은 수분 칸 수 (정확한 수는 여기서만 읽는다)
## - 몸 색: 젖으면 윤기 있는 빨강, 마를수록 탁하고 허옇게. 윤기 점도 사라진다
## - 2 이하: 몸이 떨리고 점이 빨갛게 깜박인다
func _octo_player(foot: Vector2, hop: float, sq: float, h: float, spec: Array, ts: float) -> void:
	var mw := maxi(1, int(L.max_water))
	var w := clampi(int(cur.water), 0, mw)
	var frac := float(w) / float(mw)
	var low := w <= 2
	var water_c: Color = pal.get("water", pal["blue"])
	# 발밑: 몸에서 흘러내린 물 웅덩이. 젖을수록 넓다
	_ellipse(foot + Vector2(1, 0), S * (0.2 + 0.12 * frac) * _p_shadow, S * (0.07 + 0.03 * frac) * _p_shadow, Color(0, 0, 0, 0.22))
	if w > 0 and _p_shadow >= 1.0:
		_ellipse(foot, S * (0.12 + 0.16 * frac), S * (0.04 + 0.04 * frac), Color(water_c, 0.25 + 0.35 * frac))
	# 몸: 마를수록 탁한 살구색으로
	var dry_tint := Color(0.8, 0.7, 0.66)
	var tint := Color.WHITE.lerp(dry_tint, pow(1.0 - frac, 0.8))
	if _p_flash.a > 0.0:
		tint = tint.lerp(Color(_p_flash, 1.0), _p_flash.a)  # 감전 위험·감전: 노랗게
	if _is_frozen(cur) and _market():
		tint = tint.lerp(ICE_TINT, 0.4)  # 꽁꽁: 파랗게
	sq *= 1.0 - 0.08 * (1.0 - frac)  # 마르면 살짝 쪼그라든다
	var shake := Vector2.ZERO
	if low and w > 0 and not reduce_motion:
		shake.x = sin(ts / 35.0) * S * 0.012
	if _p_scale <= 0.01:
		return
	# 픽셀 스프라이트는 비스듬히 돌리면 픽셀이 뭉개진다: 회전은 90도 단위, 크기는 1/4 단위 계단
	var spin_px := snappedf(_p_spin, PI / 2.0)
	var scale_px := ceilf(_p_scale * 4.0) / 4.0 if _p_scale < 1.0 else _p_scale
	var st_px := (_p_stretch * 8.0).round() / 8.0  # 늘어남도 1/8 계단
	var sc_v := Vector2(1.0 / sqrt(sq), sq) * scale_px * st_px
	# 빨려 들어갈 땐 몸 가운데를 축으로 돈다 (발을 축으로 돌면 거꾸로 선 문어가 배수구 밖에 그려짐)
	var piv := h * 0.5 if spin_px != 0.0 or scale_px < 1.0 else 0.0
	# 맞춤 애니메이션: 가만히 있을 때만 (움직이는 중·클리어 중엔 쉼)
	# 스킨 연기(skin_idle.gd): 멈춘 지 2초 뒤부터. 한 수 두면 _still_from 이 바뀌어 바로 끊긴다.
	# reduce_motion·얼음·클리어 중엔 연기 없이 숨쉬기만 (reduce_motion 은 숨쉬기도 없음)
	var still := ts - _still_from
	if _dev_idle_k >= 0.0:
		still = Skins.SkinIdle.START + Skins.SkinIdle.BIT.get(skin, Skins.SkinIdle.BIT["classic"])[1] * _dev_idle_k + 1.0
	if reduce_motion or hop != 0.0 or _win_t >= 0.0 or _is_frozen(cur) or cur.status != "play" or _drop_t != -1.0:
		still = -1.0
	var ia := {"off": Vector2i.ZERO, "hide": false}
	if not reduce_motion and hop == 0.0 and _win_t < 0.0:
		ia = idle_anim(skin, ts, still)
	foot += Vector2(ia["off"]) * _q()
	if ia["hide"]:
		# 몸을 숨긴 박자 (닌자 연기·흉내문어 변신): 연기 그림만
		var ht := Skins.tex(spec[0], skin)
		var hb0 := h
		var bt0 := _sprite(spec[0])
		if ht != null and bt0 != null and ht != bt0:
			hb0 = h * ht.get_height() / float(bt0.get_height())
		Skins.draw_idle(self, skin, spec[0], _px_size(ht.get_size(), hb0 / ht.get_size().y).y if ht != null else hb0, spec[1], foot, still)
		return
	_xf(foot - Vector2(0, hop + piv * sc_v.y) + shake, spin_px, sc_v)
	var bot := Vector2(0, piv)
	var body_tex := Skins.SkinIdle.swap_tex(skin, Skins._view(spec[0]), Skins.tex(spec[0], skin), still)  # 냥문어 귀 쫑긋
	# 스킨 전용 그림(모자·헬멧 때문에 기본 문어보다 클 수 있음)은 도트 크기를 기본 문어와 같게: 높이를 도트 수 비율만큼
	var hb := h
	var base_tex := _sprite(spec[0])
	if body_tex != null and base_tex != null and body_tex != base_tex:
		hb = h * body_tex.get_height() / float(base_tex.get_height())
	_tex_bottom(body_tex, bot, hb, tint, spec[1])
	if _win_t < 0.0:
		_skin_glint(body_tex, bot, hb, spec[1], ts)
	# 마른 몸: 미리 만든 허연 그림(_dry_sprite)을 마른 만큼 겹친다
	var dryness := 1.0 - frac
	if dryness > 0.0:
		_tex_bottom(_dry_sprite(spec[0]), bot, hb, Color(1, 1, 1, clampf(dryness * 1.15, 0.0, 1.0)), spec[1])
	# 윤기: 머리 위 반짝임 두 점. 수분이 반 넘게 있을 때만
	if frac > 0.5:
		var a := (frac - 0.5) * 2.0 * 0.85
		_pdisc(bot + Vector2(-h * 0.16, -h * 0.78), S * 0.035, Color(1, 1, 1, a))
		_pdisc(bot + Vector2(-h * 0.08, -h * 0.86), S * 0.022, Color(1, 1, 1, a * 0.8))
	# 스킨 소품 (모자·안경·헬멧 등): 같은 변환 안이라 늘어남·찌그러짐·회전을 같이 탄다
	if body_tex != null:
		# 실제로 그려진 크기(도트 격자에 맞춘 크기)와 발 자리(bot)를 넘겨야 소품 도트가 몸 도트와 맞는다
		var bsz := body_tex.get_size()
		var dsz := _px_size(bsz, hb / bsz.y)  # 스킨 그림 높이 기준 (큰 전용 그림도 도트 한 칸이 몸과 같게)
		Skins.draw_props(self, skin, spec[0], dsz.y, dsz.x, spec[1], ts, 1.0, bot, still)
	_reset_xf()
	_skin_spark(foot - Vector2(0, hop), h, ts)
	_flourish_head = foot - Vector2(0, hop + h * 0.95)  # 벽에 가리지 않게 _juice_over 에서 그린다
	if _p_scale < 1.0 or _win_t >= 0.0:
		return  # 빨려 들어가는 중엔 물방울 점을 숨긴다
	# 물방울 점 줄: 발밑 칸 아래 끝
	# 수분 방울은 벽 앞면에 가리지 않게 액터 다 그린 뒤 (_juice_over) 그린다
	_pip_req = {"foot": foot, "w": w, "mw": mw, "low": low, "water": water_c}


## 비싼 스킨: 1.6초마다 몸 둘레 한 곳에서 도트 반짝 (점 → 십자 → 점, 12fps 세 박자). 자리는 돌아가며
func _skin_spark(foot: Vector2, h: float, ts: float) -> void:
	var col = _fx("spark", null)
	if col == null or reduce_motion or _win_t >= 0.0:
		return
	# 0.8초마다 두 자리에서 반짝 (점 → 십자 → 긴 십자 → 십자 → 점)
	var cyc := int(ts / 800.0)
	var ph := int(fmod(ts, 800.0) / FX_STEP)
	if ph > 4:
		return
	var spots := [Vector2(-0.42, -0.85), Vector2(0.4, -0.7), Vector2(-0.3, -0.35), Vector2(0.45, -0.3), Vector2(0.0, -1.0), Vector2(-0.5, -0.55)]
	var q := _q()
	var arm: int = [0, 1, 2, 1, 0][ph]
	for j in 2:
		var o: Vector2 = spots[(cyc * 2 + j * 3) % spots.size()]
		var p := ((foot + Vector2(o.x * S, o.y * h)) / q).floor()
		_cell(int(p.x), int(p.y), Color.WHITE if arm == 2 else col)
		for a in range(1, arm + 1):
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				_cell(int(p.x) + d.x * a, int(p.y) + d.y * a, col)


var _dry_cache := {}


## 문어 그림의 마른 버전: 밝은 색은 탁한 살구빛 회색으로, 외곽선(어두운 픽셀)은 그대로
func _dry_sprite(name: String) -> Texture2D:
	var key := name + "|" + skin
	if _dry_cache.has(key):
		return _dry_cache[key]
	var tex := Skins.tex(name, skin)
	if tex == null:
		return null
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var dusty := Color(0.86, 0.76, 0.7)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.05 or c.get_luminance() < 0.18:
				continue
			var g := c.get_luminance()
			var d := Color(g, g, g).lerp(dusty, 0.6)
			img.set_pixel(x, y, Color(c.lerp(d, 0.7), c.a))
	var out := ImageTexture.create_from_image(img)
	_dry_cache[key] = out
	return out


func _badge(i: int, g, at: Vector2, ts: float) -> void:
	var badge := "!" if g.mode == "approach" or g.mode == "track" else ("?" if g.mode == "lost" else "")
	if badge == "" or (g.blind > 0 and _projectile.is_empty()):
		return  # 실명 중엔 실명 말풍선이 대신 나온다
	var bs := 1.0
	var rot := 0.0
	if _badge_pop.has(i):
		var bt: float = (ts - _badge_pop[i]) / 350.0
		if bt < 0.0:
			bs = 0.0
		elif bt < 1.0:
			bs = _ease(bt / 0.4) * 1.6 if bt < 0.4 else 1.6 - 0.6 * _ease((bt - 0.4) / 0.6)
			rot = (1.0 - bt) * TAU if g.mode == "lost" else 0.0
	if bs <= 0.01:
		return
	_xf(at, rot, Vector2(bs, bs))
	var col: Color = pal["red"] if badge == "!" else pal["blue"]
	_pdisc(Vector2(2, 3), S * 0.24, Color(pal["yellow"], 0.9))
	_pdisc(Vector2.ZERO, S * 0.24, col)
	_text(badge, Vector2(0, -S * 0.01), S * 0.34, pal["paper"])
	_reset_xf()


var _pip_req := {}


## 문어 발밑 수분 방울. _octo_player 가 자리를 남기고, 액터·벽을 다 그린 뒤 여기서 그린다
func _draw_pips(ts: float) -> void:
	if _pip_req.is_empty() or (_drop_t != -1.0 and not _drop_landed):
		return  # 등장하며 떨어지는 중엔 수분 방울 줄을 숨긴다
	var foot: Vector2 = _pip_req["foot"]
	var w: int = _pip_req["w"]
	var mw: int = _pip_req["mw"]
	var low: bool = _pip_req["low"]
	var water_c: Color = _pip_req["water"]
	_pip_req = {}
	# 수분 = 발밑 물방울 (한 방울 5×6 도트, 검은 테두리). 띠 없이 방울만
	# (2026-12-01 사용자: 막대처럼 보여 이상함 → 하나하나 떨어진 방울로)
	var q := _q()
	var dw := 6  # 방울 간격 (도트)
	var x0 := floori(foot.x / q) - (mw * dw - 1) / 2
	var y0 := floori((foot.y - S * 0.02) / q)  # 발 바로 아래
	var on := not low or _fx_tick(ts) % 4 != 0
	var fill_full: Color = pal["red"] if low else water_c
	if not on:
		fill_full = fill_full.darkened(0.45)
	var tex := _pip_tex(w, mw, fill_full)
	draw_texture_rect(tex, Rect2(Vector2(x0, y0) * q, tex.get_size() * q), false)


var _pip_cache := {}


## 수분 방울 줄 그림 (한 도트 = 텍스처 한 픽셀). 수분·색이 바뀔 때만 새로 만든다
func _pip_tex(w: int, mw: int, fill_full: Color) -> ImageTexture:
	var key := [w, mw, fill_full]
	if _pip_cache.has(key):
		return _pip_cache[key]
	const DROP := ["..#..", ".#f#.", "#fff#", "#hff#", "#fff#", ".###."]
	var dw := 6
	var img := Image.create(mw * dw - 1, 6, false, Image.FORMAT_RGBA8)
	for i in mw:
		var full := i < w
		var fill: Color = fill_full if full else Color("#1a2326")
		for ry in 6:
			var row: String = DROP[ry]
			for rx in 5:
				var ch := row[rx]
				if ch == ".":
					continue
				img.set_pixel(i * dw + rx, ry, OCTO_INK if ch == "#" else (fill.lightened(0.5) if ch == "h" and full else fill))
	if _pip_cache.size() > 64:
		_pip_cache.clear()
	_pip_cache[key] = ImageTexture.create_from_image(img)
	return _pip_cache[key]
