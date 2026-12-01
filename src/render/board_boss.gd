# 보스 포획 로봇팔: 예고 칸·그림자·레일, 감전 범위, 집게 몸통, 문어 경고, 잡힌 순간 다시 보기, 체력바.
extends "res://src/render/board_actors.gd"


## 집게(위에 매달림)와 다음에 내려칠 칸(빨간 예고), 남은 체력
func _draw_claw(prev_g, e_g: float, ts: float) -> void:
	var red: Color = pal["red"]
	var yel: Color = pal["yellow"]
	var alive: bool = cur.bhp > 0 and cur.status == "play"
	var tgt := Vector2i(cur.btx, cur.bty)
	var me := Vector2i(cur.px, cur.py)
	# 감전 예고: 다음에 내려칠 칸이 물이면 이어진 물 칸 전체. 칸마다 번개 + 깜빡이는 테두리
	var warn: Array[Vector2i] = []
	if alive:
		warn = Rules.shock_cells(L, cur, cur.btx, cur.bty)
	var in_zone := warn.has(me)
	var blink_on := reduce_motion or int(ts / (90.0 if in_zone else 220.0)) % 2 == 0
	var wp := 0.5 + 0.5 * sin(ts / (60.0 if in_zone else 120.0))
	for wc in warn:
		var p0 := Vector2(wc.x * S, wc.y * S)
		draw_rect(Rect2(p0, Vector2(S, S)), Color(yel, 0.32 + 0.22 * wp))
		if blink_on:
			draw_rect(Rect2(p0 + Vector2(2, 2), Vector2(S - 4, S - 4)), Color(OCTO_INK, 0.6), false, maxf(3.0, S * 0.09))
			draw_rect(Rect2(p0 + Vector2(2, 2), Vector2(S - 4, S - 4)), Color(yel, 0.95), false, maxf(2.0, S * 0.06))
		var jig := Vector2.ZERO if reduce_motion else Vector2(0, sin(ts / 90.0 + wc.x * 1.7 + wc.y) * S * 0.03)
		_bolt(p0 + Vector2(S * 0.26, S * 0.28) + jig, S * 0.21, 1.0)
	# 감전 번개 (내려친 직후 0.5초)
	if not _shock.is_empty():
		var st: float = (ts - _shock["start"]) / 500.0
		if st >= 1.0:
			_shock = {}
		else:
			for sc in _shock["cells"]:
				var cc0 := _center(sc)
				var pts := PackedVector2Array()
				for k in 6:
					var f := k / 5.0
					pts.append(cc0 + Vector2(lerpf(-S * 0.35, S * 0.35, f), (S * 0.18) * (1 if k % 2 == 0 else -1) * (1.0 - st)))
				_ppoly(pts, Color(Color.WHITE, 1.0 - st), maxf(2.0, S * 0.06))
				_ppoly(pts, Color(yel, 1.0 - st), maxf(1.0, S * 0.03))
	_draw_boss_hp()
	if alive:
		var tp := Vector2(cur.btx * S, cur.bty * S)
		var cc := tp + Vector2(S / 2, S / 2)
		var on_me := tgt == me
		var tp_paint = cur.paint.get(tgt)
		var on_trail: bool = not on_me and tp_paint != null and cur.turn < tp_paint.d
		# 내려올 그림자: 한 박자마다 커지고 짙어진다 (= 곧 여기로 떨어진다)
		var sf := 0.7 if reduce_motion else fmod(ts / 1100.0, 1.0)
		_ellipse(cc + Vector2(0, S * 0.22), S * (0.14 + 0.24 * sf), S * (0.05 + 0.08 * sf), Color(0, 0, 0, 0.12 + 0.3 * sf))
		# 예고 칸: 깜빡이는 빨간 테두리 + 가운데 X (문어 칸이면 X 대신 조준선)
		var pulse := 0.55 + 0.45 * sin(ts / 160.0)
		draw_rect(Rect2(tp, Vector2(S, S)), Color(red, 0.22 * pulse))
		draw_rect(Rect2(tp + Vector2(2, 2), Vector2(S - 4, S - 4)), Color(red, 0.9), false, maxf(2.0, S * 0.06))
		var q := S * 0.3
		if not on_me:
			_pline(cc - Vector2(q, q) * 0.6, cc + Vector2(q, q) * 0.6, Color(red, 0.9), maxf(2.0, S * 0.05))
			_pline(cc + Vector2(-q, q) * 0.6, cc + Vector2(q, -q) * 0.6, Color(red, 0.9), maxf(2.0, S * 0.05))
		# 물자국이 집게를 끌어당김: 자국에서 퍼지는 물결 고리
		var water_c: Color = pal.get("water", pal["blue"])
		if on_trail:
			for i in 2:
				var rk := 0.5 if reduce_motion else fmod(ts / 900.0 + i * 0.5, 1.0)
				_parc(cc, S * (0.2 + 0.32 * rk), 0, TAU, 24, Color(water_c, 0.9 * (1.0 - rk)), maxf(2.0, S * 0.06), true)
		if on_me:
			_reticle(cc - Vector2(0, S * 0.12), ts)
		_claw_rail(tgt, water_c if on_trail else red, prev_g, e_g, ts)
	var bp := Vector2(cur.bx, cur.by)
	if prev_g != null and prev_g.has_boss:
		bp = Vector2(prev_g.bx, prev_g.by).lerp(bp, e_g)
	var c := bp * S + Vector2(S / 2, S * 0.18)
	# 맞았을 때: 0.6초 동안 덜덜 떨고 스파크
	var ht := (ts - _claw_hit) / 600.0
	if ht >= 0.0 and ht < 1.0 and not reduce_motion:
		c.x += sin(ts / 22.0) * S * 0.08 * (1.0 - ht)
		if int(ts / 60.0) % 2 == 0:
			for k in 3:
				var ang := ts / 90.0 + k * 2.1
				_pline(c, c + Vector2(cos(ang), sin(ang)) * S * 0.45, Color(yel, 1.0 - ht), maxf(1.5, S * 0.04))
	# 잡힘: 집게가 문어를 집어 들어 올린다
	var close := 0.0
	if _death.get("kind", "") == "grab":
		var gt := (ts - float(_death["start"])) / 600.0
		close = clampf(gt / 0.35, 0.0, 1.0)
		c.y -= _p_lift
	# 쓰러짐: 케이블이 끊겨 바닥으로 떨어진다
	if cur.bhp <= 0:
		var dt := clampf((ts - _claw_down) / 450.0, 0.0, 1.0)
		c.y += S * 0.45 * dt * dt
	var metal := Color("#8a9499")
	var dark := Color("#3b4448")
	# 케이블: 판 위쪽 끝에서 집게까지
	_pline(Vector2(c.x, -S * 0.3), c + Vector2(0, -S * 0.2), dark, maxf(2.0, S * 0.06))
	if cur.bhp <= 0:
		metal = Color("#5c6366")
	# 몸통 + 집게 두 갈래
	draw_rect(Rect2(c + Vector2(-S * 0.22, -S * 0.22), Vector2(S * 0.44, S * 0.26)), dark)
	draw_rect(Rect2(c + Vector2(-S * 0.19, -S * 0.19), Vector2(S * 0.38, S * 0.2)), metal)
	_pdisc(c + Vector2(0, -S * 0.09), S * 0.05, red if cur.bhp > 0 else dark)
	for sgn in [-1.0, 1.0]:
		var a := c + Vector2(sgn * S * 0.16, S * 0.04)
		var b := c + Vector2(sgn * S * lerpf(0.24, 0.3, close), S * 0.26)
		var tip := c + Vector2(sgn * S * lerpf(0.1, 0.2, close), S * lerpf(0.38, 0.5, close))
		_pline(a, b, dark, maxf(3.0, S * 0.09))
		_pline(b, tip, dark, maxf(3.0, S * 0.09))
		_pline(a, b, metal, maxf(1.5, S * 0.05))
		_pline(b, tip, metal, maxf(1.5, S * 0.05))


## 집게 → 목표 칸 점선 (흐르는 점 = 집게가 그쪽으로 끌려감)
func _claw_rail(tgt: Vector2i, col: Color, prev_g, e_g: float, ts: float) -> void:
	var bp := Vector2(cur.bx, cur.by)
	if prev_g != null and prev_g.has_boss:
		bp = Vector2(prev_g.bx, prev_g.by).lerp(bp, e_g)
	var a := bp * S + Vector2(S / 2, S * 0.5)
	var b := _center(tgt)
	var d := b - a
	if d.length() < S * 1.3:
		return  # 바로 옆 칸이면 점선 없이 그림자·테두리만 (문어를 가리지 않게)
	var n := maxi(2, int(d.length() / (S * 0.24)))
	var phase := 0.0 if reduce_motion else fmod(ts / 500.0, 1.0)
	for k in n:
		var t := (k + phase) / float(n)
		if t < 0.12 or t > 0.85:
			continue
		var p := a + d * t
		_pdisc(p, S * 0.055 + 1.5, Color(OCTO_INK, 0.6))
		_pdisc(p, S * 0.055, col)
	var dir := (1 if d.x > 0 else 3) if absf(d.x) > absf(d.y) else (2 if d.y > 0 else 0)
	_chevron(a + d * 0.86, dir, S * 0.14, col)


## 조준선: 네 귀퉁이 꺾쇠가 좁혀 들어온다 (문어 칸이 집게 목표)
func _reticle(c: Vector2, ts: float) -> void:
	var red: Color = pal["red"]
	var k := 0.5 if reduce_motion else 0.5 + 0.5 * sin(ts / 140.0)
	var r := S * (0.46 - 0.08 * k)
	var l := S * 0.16
	var w := maxf(2.5, S * 0.07)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := c + Vector2(sx * r, sy * r)
			_pline(corner, corner - Vector2(sx * l, 0), Color(OCTO_INK, 0.7), w + 2.0)
			_pline(corner, corner - Vector2(0, sy * l), Color(OCTO_INK, 0.7), w + 2.0)
			_pline(corner, corner - Vector2(sx * l, 0), red, w)
			_pline(corner, corner - Vector2(0, sy * l), red, w)


## 문어 경고·죽음 연출 값 (_octo_player 의 색, _riso_actors 의 들림 높이). 액터 그리기 전에 매 프레임
func _boss_player_fx(ts: float) -> void:
	_p_flash = Color(0, 0, 0, 0)
	_p_lift = 0.0
	var yel: Color = pal["yellow"]
	if not _death.is_empty():
		var dt := ts - float(_death["start"])
		if dt < 0.0:
			return
		if _death["kind"] == "zap":
			if dt > 250.0:  # 번개가 문어에 닿은 뒤: 흰색·노랑 번쩍
				var on := reduce_motion or int(dt / 60.0) % 2 == 0
				_p_flash = Color(Color.WHITE if on else yel, 0.85)
		else:
			_p_lift = S * 0.4 * _ease(clampf((dt - 220.0) / 380.0, 0.0, 1.0))
		return
	if cur.status != "play" or cur.bhp <= 0:
		return
	if Rules.shock_cells(L, cur, cur.btx, cur.bty).has(Vector2i(cur.px, cur.py)):
		var on2 := reduce_motion or int(ts / 110.0) % 2 == 0
		_p_flash = Color(yel, 0.7 if on2 else 0.15)


## 문어 머리 위 경고 (감전 범위 안 / 집게 목표) + 죽는 순간 번개 길
func _boss_overlay(ts: float) -> void:
	var me := Vector2i(cur.px, cur.py)
	var head := _center(me) - Vector2(0, S * 0.95)
	if not _death.is_empty():
		var dt := ts - float(_death["start"])
		if dt < 0.0 or _death["kind"] != "zap":
			return
		var path: Array = _death["path"]
		if path.size() < 2:
			return
		# 내려친 칸에서 문어까지 물을 따라 번개가 달려간다 (0.25초), 그 뒤 번쩍임
		var prog := clampf(dt / 250.0, 0.0, 1.0)
		var pts := PackedVector2Array()
		var total := float(path.size() - 1)
		var flick := int(dt / 70.0)
		for i in path.size() - 1:
			var a := _center(path[i])
			var b := _center(path[i + 1])
			var side := Vector2(-(b - a).y, (b - a).x).normalized()
			for k in 4:
				var t := (i + k / 4.0) / total
				if t > prog:
					break
				var jag := 0.0 if k == 0 else S * 0.16 * (1.0 if (k + i + flick) % 2 == 0 else -1.0)
				pts.append(a.lerp(b, k / 4.0) + side * jag)
		if prog >= 1.0:
			pts.append(_center(path[path.size() - 1]))
		if pts.size() >= 2:
			_ppoly(pts, Color(OCTO_INK, 0.7), maxf(6.0, S * 0.18))
			_ppoly(pts, Color.WHITE, maxf(4.0, S * 0.11))
			_ppoly(pts, pal["yellow"], maxf(2.0, S * 0.05))
		if prog >= 1.0:
			_bolt(head + Vector2(0, S * 0.1), S * 0.3, 1.0)
		return
	if cur.status != "play" or cur.bhp <= 0:
		return
	var zone := Rules.shock_cells(L, cur, cur.btx, cur.bty).has(me)
	var aimed: bool = cur.btx == me.x and cur.bty == me.y
	if not zone and not aimed:
		return
	# 경고 말풍선: 번개 = 감전 범위 안, ! = 집게가 바로 이 칸을 내려침
	var bob := 0.0 if reduce_motion else sin(ts / 120.0) * S * 0.04
	var at := head + Vector2(0, bob)
	var r := S * 0.24
	var both := zone and aimed
	var spots: Array = []
	if zone:
		spots.append(["bolt", at - Vector2(r * 1.05 if both else 0.0, 0)])
	if aimed:
		spots.append(["!", at + Vector2(r * 1.05 if both else 0.0, 0)])
	for sp in spots:
		var bc: Vector2 = sp[1]
		_pdisc(bc + Vector2(2, 3), r, Color(0, 0, 0, 0.35))
		_pdisc(bc, r, pal["yellow"] if sp[0] == "bolt" else pal["red"])
		_parc(bc, r, 0, TAU, 24, OCTO_INK, maxf(1.5, S * 0.04), true)
		if sp[0] == "bolt":
			_bolt(bc, r * 0.75, 1.0)
		else:
			_text("!", bc + Vector2(0, -S * 0.01), S * 0.36, Color("#fbf6ea"))


## 보스 체력바: 판 맨 윗줄(벽) 위에 크게
func _draw_boss_hp() -> void:
	var hp_max := int(L.def["boss"].get("hp", 3))
	var red: Color = pal["red"]
	var bar_w := minf(L.w * S - S * 0.6, S * 1.3 * hp_max)
	var cell_w := bar_w / hp_max
	var x0: float = (L.w * S - bar_w) / 2.0
	var y0 := S * 0.22
	var h := S * 0.42
	_prect(Rect2(Vector2(x0 - 4, y0 - 4), Vector2(bar_w + 8, h + 8)), Color(0, 0, 0, 0.7))
	for i in hp_max:
		var r := Rect2(Vector2(x0 + i * cell_w + 2, y0 + 2), Vector2(cell_w - 4, h - 4))
		if i < cur.bhp:
			_prect(r, red)
			_prect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.3)), Color(1, 1, 1, 0.25))
		else:
			_prect(r, Color(1, 1, 1, 0.08))
	_text("집게", Vector2(x0 - S * 0.45, y0 + h / 2.0 + S * 0.02), S * 0.26, pal["paper"])
