# 규칙을 그림으로 보여 주는 표시: 물자국 남은 턴, 연구원이 노리는 자국(눈·점선), 카트 밀기·시야 막힘,
# 먹물 실명, 힌트 "어디로?".
extends "res://src/render/board_tiles.gd"


## 힌트 "어디로?": 목표 칸에 맥박 치는 노란 고리 + 할 일 꼬리표. 문어 칸에서 목표까지 점선
const HINT_LABEL := {"move": "여기로", "ink": "먹물", "wait": "기다려", "push": "밀기", "water": "물 채우기", "smash": "깨기", "exit": "탈출"}


func _draw_hint(ts: float) -> void:
	if hint.is_empty():
		return
	var tgt: Vector2i = hint["target"]
	var c := _center(tgt)
	var yel: Color = pal["yellow"]
	var pulse := 0.5 + 0.5 * sin(ts / 170.0)
	var from := _center(Vector2i(cur.px, cur.py))
	if from.distance_to(c) > S * 0.5:
		var n := int(from.distance_to(c) / (S * 0.22))
		for k in n:
			var f := (k + fmod(ts / 400.0, 1.0)) / float(n)
			if f > 1.0:
				continue
			_pdisc(from.lerp(c, f), S * 0.035, Color(yel, 0.7))
	_parc(c, S * (0.38 + 0.06 * pulse), 0, TAU, 32, Color(yel, 0.95), maxf(2.0, S * 0.07), true)
	_parc(c, S * (0.52 + 0.12 * pulse), 0, TAU, 32, Color(yel, 0.35 * (1.0 - pulse)), maxf(1.5, S * 0.04), true)
	var key: String = hint.get("key", "move")
	var d: int = hint.get("dir", -1)
	if key in ["ink", "push"] and d >= 0:
		# 먹물을 쏠 방향 / 밀 방향 화살표
		var dv := Vector2(Rules.DX[d], Rules.DY[d])
		var tip := c + dv * S * 0.62
		_pline(c + dv * S * 0.3, tip, yel, maxf(3.0, S * 0.09))
		_pfill_poly(PackedVector2Array([tip + dv * S * 0.14, tip + dv.orthogonal() * S * 0.12, tip - dv.orthogonal() * S * 0.12]), yel)
	var label: String = HINT_LABEL.get(key, "여기로")
	var lp := c - Vector2(0, S * 0.72)
	var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(S * 0.26)).x + S * 0.2
	_prect(Rect2(lp - Vector2(tw / 2, S * 0.18), Vector2(tw, S * 0.34)), Color(0.08, 0.1, 0.12, 0.85))
	_prect(Rect2(lp - Vector2(tw / 2, S * 0.18), Vector2(tw, S * 0.34)), yel, false, 1.5)
	_text(label, lp + Vector2(0, S * 0.02), S * 0.26, yel)


## 물자국·먹물 자국. 남은 턴을 크기·진하기·물방울 점으로 보여 준다.
## 4턴 이상 = 큰 자국, 2턴 = 작은 자국, 1턴 = 더 작고 깜빡임 (곧 마름). 말랐으면 아주 옅은 얼룩.
func _octo_trail(c: Vector2, is_ink: bool, rem: int, sc: float, ts: float) -> void:
	if rem <= 0:
		var dry := "octo/ink" if is_ink else "octo/trail_small"
		_tex_c(_sprite(dry) if is_ink else _tinted(dry), c, S * 0.6 * sc, Color(1, 1, 1, 0.16))
		return
	var blink := 1.0
	if rem == 1 and not reduce_motion:
		blink = 0.55 + 0.45 * (0.5 + 0.5 * sin(ts / 160.0))
	var k: float
	var spr: String
	if is_ink:
		spr = "octo/ink"
		k = 0.62 + 0.38 * clampf(float(rem) / float(Rules.INK_DRY), 0.0, 1.0)
	else:
		spr = "octo/trail_big" if rem >= 3 else "octo/trail_small"
		k = 1.0 if rem >= 3 else (0.85 if rem == 2 else 0.62)
	var al: float = (1.0 if rem >= 2 else 0.75) * blink
	_tex_c(_sprite(spr) if is_ink else _tinted(spr), c, S * 0.8 * k * sc, Color(1, 1, 1, al))
	# 물방울 점 = 남은 턴 (4개까지). 먹물은 길어서 4턴 이하가 되면 보인다.
	if rem > 4:
		return
	# 남은 턴 = 2×2 도트 점 (테두리 한 칸), 격자에 붙여서
	var q := _q()
	var col: Color = OCTO_INK if is_ink else _fx("water", pal.get("water", pal["blue"]))
	var edge: Color = Color("#e8e4da") if is_ink else OCTO_INK
	var gx := floori((c.x - (rem * 4 - 2) * q / 2.0) / q)
	var gy := floori((c.y + S * 0.34) / q)
	if blink < 0.6:
		return
	for i in rem:
		var bx := gx + i * 4
		for dy in range(-1, 3):
			for dx in range(-1, 3):
				_cell(bx + dx, gy + dy, edge if dx < 0 or dy < 0 or dx > 1 or dy > 1 else col)


## 연구원 → 노리는 자국: 흐르는 점선 + 다음에 들어갈 칸 화살표 (액터 밑에 그림)
func _octo_intent(v_alpha: float, ts: float) -> void:
	if cur.status != "play":
		return
	for i in cur.guards.size():
		var tg := Events.trail_target(L, cur, i)
		if tg.is_empty():
			continue
		var g = cur.guards[i]
		var col: Color = pal["red"] if tg["kind"] != "notice" else pal["yellow"]
		col.a *= v_alpha
		var a := _center(Vector2i(g.x, g.y)) - Vector2(0, S * 0.25)
		var b := _center(tg["pos"])
		var d := b - a
		var n := maxi(2, int(d.length() / (S * 0.22)))
		var phase := 0.0 if reduce_motion else fmod(ts / 450.0, 1.0)
		for k in n:
			var t := (k + phase) / float(n)
			if t > 0.92:
				continue
			var p := a + d * t
			_pdisc(p, S * 0.055 + 1.5, Color(OCTO_INK, 0.6 * v_alpha))
			_pdisc(p, S * 0.055, col)
		# 다음 칸 화살표 (따라갈 자국 칸이면 그 칸 위에)
		var nx: Vector2i = tg["next"]
		if Rules.tile_at(L, nx.x, nx.y) != "#":
			var bob := 0.0 if reduce_motion else sin(ts / 200.0) * S * 0.05
			var dir: int = tg["dir"]
			_chevron(_center(nx) + Vector2(Rules.DX[dir], Rules.DY[dir]) * bob, dir, S * 0.2, col)


## 자국 위 눈 표시 (액터 위에 그림): "이 연구원이 이 자국을 봤다"
func _octo_eyes(v_alpha: float, ts: float) -> void:
	if cur.status != "play":
		return
	for i in cur.guards.size():
		var tg := Events.trail_target(L, cur, i)
		if tg.is_empty() or tg["kind"] == "follow":
			continue
		var sc := 1.0
		if _eye_pop.has(i):
			var bt: float = (ts - _eye_pop[i]) / 380.0
			if bt < 0.0:
				continue
			if bt < 1.0:
				sc = _ease(bt / 0.4) * 1.5 if bt < 0.4 else 1.5 - 0.5 * _ease((bt - 0.4) / 0.6)
		var pulse := 1.0 if reduce_motion else 1.0 + 0.07 * sin(ts / 180.0)
		var col: Color = pal["red"] if tg["kind"] == "chase" else pal["yellow"]
		var at := _center(tg["pos"]) - Vector2(0, S * 0.2)
		var r := S * 0.24 * sc * pulse
		_pdisc(at, r * 1.2, Color(col, 0.4 * v_alpha))
		_eye_icon(at, r, col, v_alpha, false)


## 눈 아이콘: 흰자 + 색 홍채 + 짙은 외곽. slash = 가린 눈 (빗금)
func _eye_icon(c: Vector2, r: float, col: Color, alpha: float, slash: bool) -> void:
	if r <= 0.5:
		return
	var pts := PackedVector2Array()
	var segs := 12
	for k in segs + 1:
		var t := float(k) / segs
		pts.append(c + Vector2(lerpf(-r, r, t), -sin(PI * t) * r * 0.62))
	for k in range(1, segs):
		var t := 1.0 - float(k) / segs
		pts.append(c + Vector2(lerpf(-r, r, t), sin(PI * t) * r * 0.62))
	var dark := Color(OCTO_INK, alpha)
	var ring := pts.duplicate()
	ring.append(pts[0])
	_pfill_poly(pts, Color(1, 1, 1, alpha))
	_pdisc(c, r * 0.4, Color(col, alpha))
	_pdisc(c, r * 0.18, dark)
	_pdisc(c + Vector2(-r * 0.14, -r * 0.14), r * 0.08, Color(1, 1, 1, alpha))
	_ppoly(ring, dark, maxf(1.5, r * 0.16), true)
	if slash:
		_pline(c + Vector2(-r * 0.85, r * 0.7), c + Vector2(r * 0.85, -r * 0.7), dark, maxf(2.5, r * 0.3), true)
		_pline(c + Vector2(-r * 0.85, r * 0.7), c + Vector2(r * 0.85, -r * 0.7), Color(col, alpha), maxf(1.2, r * 0.13), true)


## 방향 화살표 (뾰족한 쪽이 dir)
func _chevron(c: Vector2, dir: int, r: float, col: Color) -> void:
	var f := Vector2(Rules.DX[dir], Rules.DY[dir])
	var side := Vector2(-f.y, f.x)
	var tri := PackedVector2Array([c + f * r, c - f * r * 0.55 + side * r * 0.9, c - f * r * 0.15, c - f * r * 0.55 - side * r * 0.9])
	var ring := tri.duplicate()
	ring.append(tri[0])
	_pfill_poly(tri, col)
	_ppoly(ring, Color(OCTO_INK, col.a), maxf(1.5, S * 0.035), true)


## 카트: 문어가 옆에 서면 밀 수 있는 쪽에 화살표, 시야를 막고 있으면 막힌 자리에 가린 눈
func _octo_cart_hints(prev, v_alpha: float, ts: float) -> void:
	if cur.status != "play":
		return
	# 시야 막힘: 시야 줄이 카트에서 끊긴 자리 (카트 가장자리)
	for g in cur.guards:
		if g.blind > 0:
			continue
		var fd: int = g.facing
		var x: int = g.x
		var y: int = g.y
		for k in Rules.vision_range(g, L):
			x += Rules.DX[fd]
			y += Rules.DY[fd]
			if Rules.tile_at(L, x, y) == "#" or Rules.tank_intact(L, cur, x, y):
				break
			if Rules.statue_at(cur, x, y) >= 0:
				var f := Vector2(Rules.DX[fd], Rules.DY[fd])
				var edge := _center(Vector2i(x, y)) - f * S * 0.5
				var side := Vector2(-f.y, f.x)
				var bar: Color = pal["yellow"]
				bar.a = 0.95 * v_alpha
				_pline(edge - side * S * 0.36, edge + side * S * 0.36, Color(OCTO_INK, v_alpha), maxf(4.0, S * 0.14), true)
				_pline(edge - side * S * 0.33, edge + side * S * 0.33, bar, maxf(2.0, S * 0.08), true)
				_eye_icon(edge + f * S * 0.3 - Vector2(0, S * 0.1), S * 0.17, pal["yellow"], v_alpha, true)
				break
	# 밀기 화살표: 움직임이 끝난 뒤, 카트가 문어 바로 옆이고 실제로 밀리는 방향일 때만
	if prev != null or aiming or _teach_alpha(ts) > 0.0:
		return  # 소개 연출 중엔 소개가 같은 것을 보여 준다
	for i in cur.statues.size():
		var sp: Vector2i = cur.statues[i]
		var rel := sp - Vector2i(cur.px, cur.py)
		if absi(rel.x) + absi(rel.y) != 1:
			continue
		var d := Rules.DX.find(rel.x) if rel.x != 0 else (0 if rel.y < 0 else 2)
		var n = Rules.step(L, cur, d, false)
		if n == null or n.statues[i] == sp:
			continue
		var f2 := Vector2(rel)
		var bob := 0.0 if reduce_motion else (0.5 + 0.5 * sin(ts / 170.0)) * S * 0.12
		var c := _center(sp) - Vector2(0, S * 0.12) + f2 * (S * 0.42 + bob)
		_chevron(c, d, S * 0.2, Color(pal["yellow"], 0.95))
		_chevron(c - f2 * S * 0.16, d, S * 0.14, Color(pal["yellow"], 0.6))


## 먹물을 맞은 얼굴/렌즈: 먹물 덩어리 + 흘러내리는 방울. local 좌표(이미 _xf 걸린 상태)에서 그린다
func _ink_face(c: Vector2, w: float, ts: float, alpha := 1.0, drop := 0.0) -> void:
	var ink := Color(OCTO_INK, 0.95 * alpha)
	var off := Vector2(0, drop)
	_ellipse(c + off, w, w * 0.55, ink)
	_ellipse(c + off + Vector2(-w * 0.55, w * 0.2), w * 0.45, w * 0.4, ink)
	_ellipse(c + off + Vector2(w * 0.6, -w * 0.1), w * 0.4, w * 0.35, ink)
	for k in 3:
		var drip := w * (0.35 + 0.3 * fmod(ts / 900.0 + k * 0.37, 1.0)) if not reduce_motion else w * 0.4
		var x := (k - 1) * w * 0.55
		var top := c + off + Vector2(x, w * 0.3)
		_pline(top, top + Vector2(0, drip), ink, maxf(1.5, w * 0.18), true)
		_pdisc(top + Vector2(0, drip), maxf(1.2, w * 0.13), ink)
	_pdisc(c + off + Vector2(-w * 0.35, -w * 0.18), w * 0.12, Color(1, 1, 1, 0.5 * alpha))


## 실명 남은 턴: 감은 눈 말풍선 + 먹물 점 (점 하나 = 다음 한 턴 동안 못 봄)
func _blind_bubble(at: Vector2, turns: int) -> void:
	var r := S * 0.22
	_pdisc(at + Vector2(2, 3), r, Color(0, 0, 0, 0.35))
	_pdisc(at, r, Color(pal["paper"].lightened(0.4) if not pal["dark"] else Color("#f5efe1")))
	_pdisc(at, r, OCTO_INK, false, maxf(1.5, S * 0.035), true)
	# 감은 눈 ︶ + 속눈썹
	_parc(at + Vector2(0, -r * 0.35), r * 0.6, PI * 0.15, PI * 0.85, 10, OCTO_INK, maxf(1.5, S * 0.045), true)
	for k in 3:
		var a := PI * (0.3 + 0.2 * k)
		var p := at + Vector2(0, -r * 0.35) + Vector2(cos(a), sin(a)) * r * 0.6
		_pline(p, p + Vector2(cos(a), sin(a)) * r * 0.25, OCTO_INK, maxf(1.0, S * 0.025), true)
	# 말풍선 아래 먹물 점 = 남은 실명 턴
	var pr := maxf(2.0, S * 0.06)
	var gap := pr * 2.8
	var x0 := at.x - gap * (turns - 1) / 2.0
	for i in turns:
		var pc := Vector2(x0 + gap * i, at.y + r + pr + 1.0)
		_pdisc(pc, pr + 1.5, Color(1, 1, 1, 0.85))
		_pdisc(pc, pr, OCTO_INK)


## 실명이 풀린 턴: 먹물이 얼굴에서 뚝뚝 떨어지며 사라진다 (_wipe 시각부터 0.7초)
func _wipe_off(i: int, c: Vector2, w: float, ts: float) -> void:
	if not _wipe.has(i):
		return
	var t: float = (ts - _wipe[i]) / 700.0
	if t < 0.0:
		_ink_face(c, w, ts)  # 시야가 돌아오기 전까지는 그대로
		return
	if t >= 1.0:
		return
	_ink_face(c, w * (1.0 - 0.4 * t), ts, 1.0 - t, _ease(t) * S * 0.35)


## 실명 중 머리 위를 도는 별 (어지러움)
func _dizzy(at: Vector2, ts: float) -> void:
	var t := 0.0 if reduce_motion else ts / 320.0
	for k in 3:
		var a := t + k * TAU / 3.0
		var p := at + Vector2(cos(a) * S * 0.24, sin(a) * S * 0.07)
		var front := sin(a) > 0.0
		var r := S * (0.1 if front else 0.075)
		var col: Color = pal["yellow"] if front else pal["yellow"].darkened(0.25)
		var star := PackedVector2Array()
		for j in 8:
			var rr := r if j % 2 == 0 else r * 0.42
			var aa := j * TAU / 8.0 - PI / 2.0
			star.append(p + Vector2(cos(aa), sin(aa)) * rr)
		var ring := star.duplicate()
		ring.append(star[0])
		_pfill_poly(star, col)
		_ppoly(ring, OCTO_INK, maxf(1.0, S * 0.025), true)


func _drop(c: Vector2, r: float, col: Color, ta: float) -> void:
	var pts := PackedVector2Array()
	pts.append(c + Vector2(0, -r))  # 뾰족한 위
	for k in 13:
		var a := -PI * 0.2 + PI * 1.4 * k / 12.0  # 오른쪽 → 아래 → 왼쪽 둥근 부분
		pts.append(c + Vector2(cos(a), sin(a)) * r * 0.62 + Vector2(0, r * 0.25))
	_pfill_poly(pts, col)
	var ring := pts.duplicate()
	ring.append(pts[0])
	_ppoly(ring, Color(OCTO_INK, ta), maxf(1.5, r * 0.12), true)
	_pdisc(c + Vector2(-r * 0.22, r * 0.12), r * 0.14, Color(1, 1, 1, 0.7 * ta))


func _bolt(c: Vector2, r: float, ta: float) -> void:
	var pts := PackedVector2Array([c + Vector2(r * 0.2, -r), c + Vector2(-r * 0.45, r * 0.1), c + Vector2(-r * 0.02, r * 0.1),
		c + Vector2(-r * 0.25, r), c + Vector2(r * 0.45, -r * 0.15), c + Vector2(r * 0.03, -r * 0.15)])
	_pfill_poly(pts, Color(pal["yellow"], ta))
	var ring := pts.duplicate()
	ring.append(pts[0])
	_ppoly(ring, Color(OCTO_INK, ta), maxf(1.5, r * 0.12), true)
