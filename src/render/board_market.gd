# 어시장 챕터 (레벨 "theme": "market", docs/octopus/02-RULES-SPEC.md 15절) 판 그림:
# 적 생김새(look: merchant·cat·stall), 수조·하수구·얼음 칸의 움직이는 부분, 호스(노즐·남은 턴·발사 예고·물줄기),
# 꽁꽁 언 문어와 녹는 연출. 바닥·벽·얼음 진열대는 market_tiles.gd 가 static_layer 에 그린다.
#
# 규칙 쪽 함수(Rules.hose_cells, Rules.hose_fires)와 상태(frozen)가 아직 없는 브랜치에서도 그려지도록
# 있으면 그걸 쓰고, 없으면 명세대로 여기서 계산한다 (렌더 전용, 규칙은 바꾸지 않음).
extends "res://src/render/board_markers.gd"

const MarketTiles = preload("res://src/render/market_tiles.gd")
const MarketBackdrop = preload("res://src/render/market_backdrop.gd")
const ICE_TINT := Color("#a8e2f6")
const ICE_EDGE := Color("#e6f8ff")
const ICE_DARK := Color("#2a6c8c")
const HOSE_GREEN := [Color("#1d5a34"), Color("#2f8a4c"), Color("#5cc070")]
const BRASS := [Color("#7a5512"), Color("#c99a2e"), Color("#f2d36a")]
const SPRAY_MS := 700.0

var _spray: Array = []  # 물줄기 연출 {"cells": Array, "hose": Dictionary, "start": ms}
var _freeze_t := -100000.0
var _thaw_t := -100000.0
var _thaw_at := Vector2.ZERO
var _market_demo := ""  # 개발용 --market-demo=spray|frozen|thaw (스크린샷)
var _rule_has := {}
var _backdrop: Node2D  # 판 둘레 화면 배경 (market_backdrop.gd)


func _ready() -> void:
	super()
	_backdrop = MarketBackdrop.new()
	_backdrop.visible = false
	add_child(_backdrop)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--market-demo="):
			_market_demo = a.trim_prefix("--market-demo=")


func _market() -> bool:
	return L != null and style == "octo" and MarketTiles.is_market(L)


## 적 i 의 생김새 (레벨 guards[i].look). 규칙은 읽지 않는 렌더 전용 키
func _guard_look(i: int) -> String:
	if L == null:
		return ""
	var gs: Array = L.def.get("guards", [])
	return String(gs[i].get("look", "")) if i < gs.size() else ""


func _rules_has(fn: String) -> bool:
	if not _rule_has.has(fn):
		var ok := false
		for m in _rules_script().get_script_method_list():
			if m["name"] == fn:
				ok = true
				break
		_rule_has[fn] = ok
	return _rule_has[fn]


## 규칙 스크립트를 Script 로 (정적 함수가 있는지 이름으로 찾고 call 로 부르려고)
func _rules_script() -> Script:
	return Rules


func _hoses() -> Array:
	return L.def.get("hoses", []) if L != null else []


func _hose_fires(h: Dictionary, turn: int) -> bool:
	if _rules_has("hose_fires"):
		return _rules_script().call("hose_fires", h, turn)
	return _hose_wait(h, turn) == 0


## 지금 turn 에서 몇 번 더 행동해야 발사 턴이 오는지 (0 = 다음 행동에 발사)
func _hose_wait(h: Dictionary, turn: int) -> int:
	var p := maxi(2, int(h.get("period", 2)))
	return posmod(int(h.get("phase", 0)) - turn, p)


func _hose_cells(s, h: Dictionary) -> Array:
	if _rules_has("hose_cells"):
		return _rules_script().call("hose_cells", L, s, h)
	# 명세 15-1: 벽 칸에서 dir 로 나아가며 벽·카트 앞까지 (적·문어는 막지 않음)
	var out: Array = []
	var d := int(h["dir"])
	var x := int(h["x"])
	var y := int(h["y"])
	for _i in L.w + L.h:
		x += Rules.DX[d]
		y += Rules.DY[d]
		if x < 0 or y < 0 or x >= L.w or y >= L.h or Rules.tile_at(L, x, y) == "#" or Rules.statue_at(s, x, y) >= 0:
			break
		out.append(Vector2i(x, y))
	return out


func _is_frozen(s) -> bool:
	if _market_demo == "frozen":
		return true
	return s != null and s.get("frozen") == true


# ---------- 칸 ----------

## 물웅덩이·하수구·얼음 반짝임. 그렸으면 true (아니면 1부 그림).
## 활어 수조는 뺐다 (2026-12-02 사용자: "수조인지 분간이 안 가"): 시장의 ~ 는 모두 바닥 물웅덩이
func _market_tile(x: int, y: int, t: String, p0: Vector2, ts: float) -> bool:
	var c := p0 + Vector2(S / 2, S / 2)
	if t != "I" and (t == Rules.WATER or (cur != null and Rules.is_water(L, cur, x, y))):
		# 바닥 물웅덩이: 스킨 물색으로 물들이지 않는다 (시장 바닷물. 초록 스킨이면 점액처럼 보였음)
		_tex_c(_sprite("octo/puddle"), c, S * 0.96, Color.WHITE)
		if not reduce_motion:
			# 물빛 반사 두 점이 천천히 미끄러진다
			var q3 := _q()
			var o := (p0 / q3).floor()
			var k2 := (_fx_tick(ts) / 3 + x * 3 + y * 5) % 12
			_cell(int(o.x) + 9 + k2, int(o.y) + 13, Color("#d8f4ff"))
			_cell(int(o.x) + 10 + k2, int(o.y) + 13, Color("#d8f4ff"))
			_cell(int(o.x) + 20 - k2 / 2, int(o.y) + 19, Color("#9fe0f4"))
		return true
	if t == "E":
		_sewer(p0, ts)
		if cur != null and cur.has_boss and cur.bhp > 0:
			var lc: Color = pal["red"]
			_pline(p0 + Vector2(S * 0.2, S * 0.2), p0 + Vector2(S * 0.8, S * 0.8), lc, S * 0.09)
			_pline(p0 + Vector2(S * 0.8, S * 0.2), p0 + Vector2(S * 0.2, S * 0.8), lc, S * 0.09)
		return true
	if t == "I":
		if reduce_motion:
			return true
		var q2 := _q()
		var o2 := (p0 / q2).floor()
		# 얼음 더미 반짝임: 칸마다 다른 때 덩어리 윗면에서 십자 한 번
		var ph := (_fx_tick(ts) + (x * 13 + y * 7)) % 24
		if ph < 3:
			var spots := [Vector2i(8, 12), Vector2i(22, 11), Vector2i(13, 20)]
			var g: Vector2i = spots[((_fx_tick(ts) + x * 5 + y * 3) / 24) % 3]
			_cell(int(o2.x) + g.x, int(o2.y) + g.y, Color.WHITE)
			if ph == 1:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					_cell(int(o2.x) + g.x + d.x, int(o2.y) + g.y + d.y, ICE_EDGE)
		# 냉기: 흰 점 두 개가 더미 위로 천천히 올라가며 흔들리다 사라진다
		for j in 2:
			var k := ((_fx_tick(ts) / 2) + j * 6 + x * 3 + y * 5) % 12
			if k < 9:
				var mx := 10 + j * 10 + (1 if (k / 3) % 2 == 0 else 0)
				_cell(int(o2.x) + mx, int(o2.y) + 4 - k, Color(0.88, 0.97, 1.0))
		return true
	return false


## 바다로 가는 하수구: 쇠 격자 + 틈 사이로 출렁이는 물빛 + 물결 표시
func _sewer(p0: Vector2, ts: float) -> void:
	var q := _q()
	var o := (p0 / q).round()
	var ox := int(o.x)
	var oy := int(o.y)
	var rim := Color("#26292c")
	var iron := Color("#6b6f72")
	var iron_hi := Color("#9aa0a2")
	var sea := Color("#0f3a52")
	var sea_hi := Color("#3aa0c8")
	PX.block(self, q, ox + 4, oy + 4, 24, rim, _clip())
	for yy in range(6, 26):
		PX.span(self, q, oy + yy, ox + 6, ox + 25, sea, _clip())
	var wave := 0 if reduce_motion else _fx_tick(ts) % 6
	for k in 4:
		PX.span(self, q, oy + 9 + k * 4, ox + 7 + (wave + k * 2) % 6, ox + 9 + (wave + k * 2) % 6, sea_hi, _clip())
	for k in 5:
		var bx := ox + 6 + k * 4
		for yy in range(5, 27):
			_cell(bx, oy + yy, iron)
		_cell(bx, oy + 5, iron_hi)
	PX.span(self, q, oy + 5, ox + 5, ox + 26, iron_hi, _clip())
	PX.span(self, q, oy + 26, ox + 5, ox + 26, iron, _clip())
	# 작은 물결 표시 (바다 쪽이라는 뜻) — 격자 아래 턱에
	for k in 3:
		_cell(ox + 12 + k * 3, oy + 29, sea_hi)
		_cell(ox + 13 + k * 3, oy + 28, sea_hi)


# ---------- 적 생김새 ----------

## 상인·고양이 스프라이트 접두어 (없으면 연구원)
func _aide_sprite(i: int) -> String:
	if not _market():
		return "octo/researcher"
	match _guard_look(i):
		"cat":
			return "octo/market/cat"
		"merchant":
			return "octo/market/merchant"
	return "octo/researcher"


func _aide_height(i: int) -> float:
	return S * 0.8 if _market() and _guard_look(i) == "cat" else S * 1.08


## 고양이 애니메이션 시트 (assets/sprites/octo_px/market_sprites.py 의 cat_<view>_sheet):
## 줄 = 표정, 칸 = 꼬리 흔들림 4장. 한 장 크기는 시트를 만들 때 정해진다 (모든 장이 같은 상자)
const CAT_FW := 19
const CAT_FH := 27
const CAT_ROW := {"open": 0, "blink": 1, "twitch": 2, "alert": 3, "lick": 4, "yawn": 5}
const CAT_SWAY := [0, 1, 2, 3, 2, 1]  # 꼬리 왕복
var _cat_atlas := {}


func _is_cat(i: int) -> bool:
	return _market() and _guard_look(i) == "cat"


func _cat_tex(view: String, row: String, col: int) -> Texture2D:
	var key := "%s|%s|%d" % [view, row, col]
	if not _cat_atlas.has(key):
		var at := AtlasTexture.new()
		at.atlas = _sprite("octo/market/cat_%s_sheet" % view)
		at.region = Rect2(col * CAT_FW, CAT_ROW[row] * CAT_FH, CAT_FW, CAT_FH)
		_cat_atlas[key] = at
	return _cat_atlas[key]


## 고양이 한 마리 (발 기준). 시트의 장을 골라 그리고 작은 변환만 건다 (정적 층은 건드리지 않음):
## - 가만히: 숨쉬기(1도트 오르내림), 꼬리 왕복, 깜빡임, 가끔 귀 쫑긋, 앞모습이면 가끔 발 핥기·하품
## - 칸을 옮길 때: 꼬리 빨리 + 몸이 늘었다 찌그러지는 총총 (hop 은 board_actors 가 이미 줌)
## - 돌 때: 처음 잠깐 이전 방향, 뒤로 돌면 중간에 옆모습
## - 쫓는 중(approach·track): 귀 쫑긋 세우고 꼬리 부풂, 꼬리 빨리
## 고양이마다 박자(ph)가 달라 여러 마리가 같이 움직이지 않는다. reduce_motion 이면 멈춘 한 장
func _cat_draw(i: int, g, pg, g_raw: float, body_foot: Vector2, h: float, ts: float) -> void:
	var tick := _fx_tick(ts)
	var ph := i * 7 + 3
	var moving: bool = pg != null and g_raw < 1.0 and (pg.x != g.x or pg.y != g.y)
	var alert: bool = g.mode == "approach" or g.mode == "track"
	var facing: int = g.facing
	if pg != null and pg.facing != g.facing and g_raw < 0.5 and not reduce_motion:
		if g_raw < 0.2:
			facing = pg.facing
		elif absi(pg.facing - g.facing) == 2:
			facing = 1 if (pg.facing + 1) % 4 == g.facing or g.facing == 1 else 3  # 뒤돌기: 옆모습을 거친다
	var spec := _facing_sprite("x", facing)
	var view: String = String(spec[0]).trim_prefix("x_")
	var row := "alert" if alert else "open"
	var col := 1
	var off := Vector2.ZERO
	var sc := Vector2.ONE
	if not reduce_motion:
		col = CAT_SWAY[(tick / (1 if alert or moving else 2) + ph) % CAT_SWAY.size()]
		if not alert:
			if (tick + ph * 5) % 41 < 2:
				row = "blink"
			elif (tick + ph * 3) % 67 < 3:
				row = "twitch"
			elif view == "front" and not moving and g.mode == "patrol":
				var cyc := (tick + ph * 13) % 150
				if cyc < 16:
					row = "lick" if ((tick + ph * 13) / 150) % 2 == 0 else "yawn"
		if moving:
			# 총총: 출발 때 위로 늘었다가 착지 때 납작 (1/8 계단)
			var s := 1.0 + 0.16 * sin(TAU * g_raw)
			s = roundf(s * 8.0) / 8.0
			sc = Vector2(1.0 / s, s)
		elif (tick / 6 + i) % 2 == 0:
			off.y = -_q()  # 숨쉬기
	var tex := _cat_tex(view, row, col)
	_xf(body_foot + off, 0.0, sc)
	_tex_bottom(tex, Vector2.ZERO, h, Color.WHITE, spec[1])
	_reset_xf()


## 좌판 주인(look stall): 카메라 자리에 앉아 보는 쪽으로 몸을 돌린다. 그렸으면 true
func _stall_sprite(i: int, g, cc: Vector2, jit: Vector2) -> bool:
	if not _market() or _guard_look(i) != "stall":
		return false
	var spec := _facing_sprite("octo/market/stall", g.facing)
	_ellipse(cc + Vector2(0, S * 0.5), S * 0.36, S * 0.09, Color(0, 0, 0, 0.25))
	_tex_bottom(_sprite(spec[0]), cc + jit + Vector2(0, S * 0.5), S * 0.98, Color.WHITE, spec[1])
	return true


# ---------- 호스 ----------

## 발사 예고(물줄기 칸)와 노즐·남은 턴. 액터 아래에 그린다
func _hose_under(ts: float) -> void:
	if cur == null or cur.status != "play":
		return
	var water_c: Color = pal.get("water", pal["blue"])
	for h in _hoses():
		var wait := _hose_wait(h, cur.turn)
		if wait != 0 or _spraying(h, ts):
			continue
		# 다음 행동에 뿜는다: 물줄기 칸에 물빛 체커 + 노즐에서 흘러나가는 점
		var on := reduce_motion or _fx_tick(ts) % 6 < 4
		var cells := _hose_cells(cur, h)
		for v in cells:
			draw_texture_rect(_checker_tex(), Rect2(Vector2(v) * S, Vector2(S, S)), false, Color(water_c, 0.55 if on else 0.35))
		if not cells.is_empty():
			var a := _nozzle_tip(h)
			var b := _center(cells[-1])
			var n := maxi(2, int(a.distance_to(b) / (S * 0.3)))
			var phase := 0.0 if reduce_motion else fmod(ts / 380.0, 1.0)
			for k in n:
				var t := (k + phase) / float(n)
				_pdisc(a.lerp(b, t), S * 0.05, Color("#e6f8ff"))


func _nozzle_tip(h: Dictionary) -> Vector2:
	var d := int(h["dir"])
	return _center(Vector2i(int(h["x"]), int(h["y"]))) + Vector2(Rules.DX[d], Rules.DY[d]) * S * 0.48


## 벽에 걸린 호스: 감긴 초록 호스 + 놋쇠 노즐(뿜는 쪽) + 남은 턴 표시. 액터 위에 (벽 앞면에 안 가리게)
func _hose_over(ts: float) -> void:
	if cur == null:
		return
	for h in _hoses():
		var d := int(h["dir"])
		var wc := _center(Vector2i(int(h["x"]), int(h["y"])))
		var dv := Vector2(Rules.DX[d], Rules.DY[d])
		var coil := wc - dv * S * 0.08
		_pdisc(coil, S * 0.25, OCTO_INK)
		_pdisc(coil, S * 0.22, HOSE_GREEN[0])
		_pring(coil, S * 0.15, S * 0.05, HOSE_GREEN[1])
		_pring(coil, S * 0.07, S * 0.04, HOSE_GREEN[1])
		_pdisc(coil, S * 0.03, OCTO_INK)
		_pdisc(coil + Vector2(-S * 0.09, -S * 0.12), S * 0.035, HOSE_GREEN[2])
		var tip := _nozzle_tip(h)
		_pline(coil + dv * S * 0.18, tip - dv * S * 0.12, HOSE_GREEN[1], S * 0.08)
		var kick := 0.0
		if _spraying(h, ts) and not reduce_motion:
			kick = -S * 0.04 if _fx_tick(ts) % 2 == 0 else 0.0  # 뿜을 때 반동
		_pline(tip - dv * (S * 0.2 - kick), tip + dv * kick, OCTO_INK, S * 0.17)
		_pline(tip - dv * (S * 0.18 - kick), tip + dv * kick, BRASS[0], S * 0.12)
		_pline(tip - dv * (S * 0.17 - kick), tip + dv * kick, BRASS[1], S * 0.06)
		_pdisc(tip - dv * S * 0.1 + Vector2(-S * 0.02, -S * 0.03), S * 0.025, BRASS[2])
		if cur.status != "play":
			continue
		# 남은 행동 수: 1이면 다음 행동에 뿜는다 (물빛으로 깜빡)
		var n := _hose_wait(h, cur.turn) + 1
		var side := Vector2(-dv.y, dv.x)
		if side.y > 0.0 or (side.y == 0.0 and side.x < 0.0):
			side = -side
		var pc := wc + side * S * 0.36 + Vector2(0, -S * 0.08)
		var hot := n == 1
		var blink := hot and not reduce_motion and _fx_tick(ts) % 6 >= 4
		var bg: Color = pal.get("water", pal["blue"]) if hot else Color("#1b2228")
		var r := Rect2(pc - Vector2(S * 0.19, S * 0.15), Vector2(S * 0.38, S * 0.3))
		_prect(r.grow(_q()), OCTO_INK)
		_prect(r, bg.lightened(0.3) if blink else bg)
		# 물방울 아이콘 + 숫자
		var ic := r.position + Vector2(S * 0.09, S * 0.15)
		_pdisc(ic + Vector2(0, S * 0.025), S * 0.05, Color("#e6f8ff"))
		_pline(ic + Vector2(0, -S * 0.07), ic + Vector2(0, -S * 0.02), Color("#e6f8ff"), S * 0.04)
		_text_px(str(n), r.position + Vector2(S * 0.26, S * 0.15), S * 0.26, Color.WHITE, OCTO_INK)


func _spraying(h: Dictionary, ts: float) -> bool:
	for sp in _spray:
		if sp["hose"] == h and ts - sp["start"] < SPRAY_MS:
			return true
	return false


## 물줄기: 노즐에서 끝 칸까지 0.25초에 뻗고, 끝에서 물보라. 뒤 0.25초는 깜빡이며 사라진다
func _spray_draw(ts: float) -> void:
	if _market_demo == "spray" and not _hoses().is_empty():
		# 개발용: 1.4초마다 모든 호스를 다시 뿜는다
		# 개발용: 물줄기가 끝까지 뻗은 순간에 멈춰 둔다 (스크린샷)
		_spray = []
		for h in _hoses():
			_spray.append({"hose": h, "cells": _hose_cells(cur, h), "start": ts - SPRAY_MS * 0.5})
	var keep: Array = []
	var q := _q()
	for sp in _spray:
		var k: float = (ts - sp["start"]) / SPRAY_MS
		if k >= 1.0:
			continue
		keep.append(sp)
		if k < 0.0:
			continue
		if k > 0.65 and _fx_tick(ts) % 2 == 1 and not reduce_motion and _market_demo != "spray":
			continue
		var cells: Array = sp["cells"]
		if cells.is_empty():
			continue
		var a := _nozzle_tip(sp["hose"])
		var end := _center(cells[-1]) + (_center(cells[-1]) - a).normalized() * S * 0.3
		var reach := clampf(k / 0.35, 0.0, 1.0)
		var b := a.lerp(end, reach)
		var dv := (end - a).normalized()
		var side := Vector2(-dv.y, dv.x)
		var tick := _fx_tick(ts)
		# 굵은 물줄기 (바깥 물빛, 안쪽 흰 줄) + 가장자리에 튀는 물방울
		_pline(a, b, Color("#1f6fb0"), S * 0.34)
		_pline(a, b, Color("#3aa0e0"), S * 0.26)
		_pline(a, b, Color("#8fd8f8"), S * 0.14)
		_pline(a, b, Color.WHITE, S * 0.05)
		var len := a.distance_to(b)
		var nd := int(len / (S * 0.18))
		for j in nd:
			var hh := (j * 37 + tick * 11) % 17
			var off := (float(hh) / 17.0 - 0.5) * S * 0.5
			var p := a + dv * (j * S * 0.18 + float(hh % 5) * q) + side * off
			_cell(int(floorf(p.x / q)), int(floorf(p.y / q)), Color("#cdefff") if hh % 3 else Color.WHITE)
		if reach >= 1.0:
			# 끝 물보라: 부채꼴로 흩어지는 점
			for j in 7:
				var ang := (float(j) / 6.0 - 0.5) * 2.2
				var dd := dv.rotated(ang)
				var rr := S * (0.15 + 0.35 * clampf((k - 0.35) / 0.4, 0.0, 1.0)) * (0.7 + 0.3 * float((j + tick) % 3))
				var p2 := end - dv * S * 0.25 + dd * rr
				PX.block(self, q, int(floorf(p2.x / q)), int(floorf(p2.y / q)), 2, Color("#cdefff"), _clip())
	_spray = keep


# ---------- 얼음 ----------

## 꽁꽁: 문어를 감싼 얼음 덩어리 + 서리 점 + "꽁꽁" 말풍선. 녹을 땐 금 → 조각이 튀고 물방울
func _frozen_fx(foot: Vector2, h: float, ts: float) -> void:
	var q := _q()
	var w := S * 0.78
	var hh := h * 1.08
	var r := Rect2(foot - Vector2(w / 2.0, hh - S * 0.04), Vector2(w, hh))
	r = Rect2((r.position / q).round() * q, (r.size / q).round() * q)
	if _is_frozen(cur):
		var grow := 1.0
		var fk := (ts - _freeze_t) / 220.0
		if fk >= 0.0 and fk < 1.0 and not reduce_motion:
			grow = floorf(fk * 4.0 + 1.0) / 4.0  # 아래부터 네 계단으로 얼어 올라옴
		var rr := Rect2(Vector2(r.position.x, r.end.y - r.size.y * grow), Vector2(r.size.x, r.size.y * grow))
		_ice_block(rr, ts)
		# 말풍선: 머리 위 "꽁꽁"
		var bob := 0.0 if reduce_motion else float(_fx_tick(ts) / 6 % 2) * q
		var bc := Vector2(foot.x, rr.position.y - S * 0.3 - bob)
		var br := Rect2(bc - Vector2(S * 0.5, S * 0.22), Vector2(S * 1.0, S * 0.44))
		_prect(br.grow(q), ICE_DARK)
		_prect(br, ICE_EDGE)
		_pline(bc + Vector2(-S * 0.04, S * 0.22), bc + Vector2(0, S * 0.3), ICE_EDGE, q * 2.0)
		_text_px("꽁꽁", bc, S * 0.42, ICE_DARK, ICE_EDGE)
		return
	if _market_demo == "thaw":
		_thaw_t = ts - 520.0 * 0.5  # 개발용: 녹아 흘러내리는 순간에 멈춰 둔다
	var tk := (ts - _thaw_t) / 520.0
	if tk >= 0.0 and tk < 1.0:
		if tk < 0.3:
			# 금이 쩍
			_ice_block(r, ts)
			var c := r.get_center()
			_pline(c + Vector2(-S * 0.05, -hh * 0.4), c + Vector2(S * 0.06, -hh * 0.05), ICE_DARK, q)
			_pline(c + Vector2(S * 0.06, -hh * 0.05), c + Vector2(-S * 0.08, hh * 0.2), ICE_DARK, q)
			_pline(c + Vector2(S * 0.06, -hh * 0.05), c + Vector2(S * 0.2, hh * 0.08), ICE_DARK, q)
		else:
			# 녹아 흘러내림: 아래로 줄어드는 반투명 테두리 + 떨어지는 물방울
			var mk := (tk - 0.3) / 0.7
			var top := r.position.y + r.size.y * mk
			_prect(Rect2(Vector2(r.position.x, top), Vector2(r.size.x, r.end.y - top)), Color(ICE_TINT, 0.5 * (1.0 - mk)))
			for j in 4:
				var dx := r.position.x + r.size.x * (0.15 + 0.23 * j)
				var dy := r.position.y + r.size.y * (0.3 + mk * 0.7) + float(j % 2) * S * 0.1
				PX.block(self, q, int(floorf(dx / q)), int(floorf(dy / q)), 2, ICE_EDGE, _clip())


func _ice_block(r: Rect2, ts: float) -> void:
	var q := _q()
	_prect(r, Color(ICE_TINT, 0.3))
	_prect(r.grow(q), Color("#123a52"), false)  # 얼음 진열대와 같은 짙은 남색 테두리
	_prect(r, ICE_EDGE, false)
	_pline(r.position + Vector2(r.size.x * 0.55, q * 2), r.position + Vector2(r.size.x - q * 2, r.size.y * 0.35), Color("#6cc4e2"), q)  # 깨진 면
	# 위·왼쪽 밝은 모서리, 빗금 반사 두 줄
	_pline(r.position + Vector2(q, q), Vector2(r.end.x - q, r.position.y + q), Color.WHITE, q)
	_pline(r.position + Vector2(q * 3, r.size.y * 0.55), r.position + Vector2(r.size.x * 0.45, q * 3), Color(1, 1, 1, 0.8), q)
	_pline(r.position + Vector2(q * 3, r.size.y * 0.8), r.position + Vector2(r.size.x * 0.65, q * 4), Color(1, 1, 1, 0.55), q)
	# 서리 점: 테두리 둘레 고정 자리 + 하나는 반짝
	var ix0 := int(r.position.x / q)
	var iy0 := int(r.position.y / q)
	var iw := int(r.size.x / q)
	var ih := int(r.size.y / q)
	for k in 10:
		var hsh := (k * 7919) % 97
		var along := hsh % maxi(1, iw)
		_cell(ix0 + along, iy0 - 1 + (k % 2) * (ih + 1), ICE_EDGE)
		_cell(ix0 - 1 + (k % 2) * (iw + 1), iy0 + hsh % maxi(1, ih), ICE_EDGE)
	if not reduce_motion and _fx_tick(ts) % 12 < 2:
		var gx := ix0 + iw - 3
		var gy := iy0 + 2
		_cell(gx, gy, Color.WHITE)
		_cell(gx - 1, gy, ICE_EDGE)
		_cell(gx + 1, gy, ICE_EDGE)
		_cell(gx, gy - 1, ICE_EDGE)
		_cell(gx, gy + 1, ICE_EDGE)


# ---------- 한 수 결과 ----------

## board_fx.play 가 부른다: 물줄기(hose_spray)·얼음(freeze·thaw). 이벤트가 아직 없으면 상태를 비교해 만든다
func _market_play(prev, n, events: Array, t: float) -> void:
	if not _market():
		return
	var sprayed := false
	for e in events:
		match e["type"]:
			"hose_spray":
				sprayed = true
				var hz = e.get("hose", {})
				if hz is int:
					hz = _hoses()[hz]
				_start_spray(hz, e.get("cells", _hose_cells(n, hz)), t)
	if not sprayed and n.turn > prev.turn:
		for h in _hoses():
			if _hose_fires(h, prev.turn):
				_start_spray(h, _hose_cells(n, h), t)
	var froze := Events.has(events, "freeze") or (not _is_frozen(prev) and _is_frozen(n))
	var thawed := Events.has(events, "thaw") or (_is_frozen(prev) and not _is_frozen(n))
	var pc := _center(Vector2i(n.px, n.py))
	if froze:
		_freeze_t = t + 120.0
		_later(140, func():
			_sfx("wash")
			_ring(pc - Vector2(0, S * 0.3), ICE_EDGE, S * 0.2, S * 0.7, 260)
			_burst(pc - Vector2(0, S * 0.2), ICE_EDGE, 8, 160, S * 0.05, 500))
	if thawed:
		_thaw_t = t
		_later(160, func():
			_sfx("splash_in")
			_burst(pc - Vector2(0, S * 0.3), ICE_TINT, 10, 220, S * 0.06, 900)
			_burst(pc - Vector2(0, S * 0.1), ICE_EDGE, 5, 140, S * 0.04, 700))


func _start_spray(h: Dictionary, cells: Array, t: float) -> void:
	_spray.append({"hose": h, "cells": cells, "start": t})
	_busy_until = maxf(_busy_until, t + SPRAY_MS + 100.0)
	_later(10, func(): _sfx("splash"))
	if not cells.is_empty():
		var endp := _center(cells[-1])
		_later(SPRAY_MS * 0.35, func():
			_burst(endp, Color("#cdefff"), 8, 200, S * 0.05, 600)
			_shake = maxf(_shake, 1.5))
