# 게임판 렌더러 + 게임 주스. 상태를 읽기만 한다 (규칙은 src/core 에만).
# 스케치북·픽셀 두 스타일을 옵션으로 유지한다 (docs/05-ART-AUDIO.md).
extends Control

signal swiped(dir: int)
signal tapped  # 판을 짧게 한 번 톡: 대기 (먹물 조준 중엔 옆 칸이면 그쪽으로 뿜기)

const Rules = preload("res://src/core/rules.gd")
const Palette = preload("res://src/render/palette.gd")
const PX = preload("res://src/render/px_draw.gd")
const PixelArt = preload("res://src/render/pixel_art.gd")
const RisoArt = preload("res://src/render/riso_art.gd")
const Events = preload("res://src/game/events.gd")
const Skins = preload("res://src/game/skins.gd")
const OCTO_INK := Color("#1b1626")  # 먹물 (테마와 상관없이 짙게)

const SWIPE_MIN := 22.0

var sfx: Node
var font: Font
var pal: Dictionary = Palette.make(false)
var style := "sketch"
var skin := "classic"  # 문어 스킨 id (src/game/skins.gd). UI가 정해 준다

## 비싼·희귀 스킨의 이펙트 색 (2026-12-01 사용자: "희귀하고 좋은 스킨은 특성에 따라 이펙트가 살짝씩",
## 이어서 "물웅덩이도 바꾸고 좀 더 화려하게, 과해도 되니까 사고 싶게"). puddle = 물웅덩이 무늬 종류
## 새 이펙트를 더하지 않고 원래 있는 것의 색만 바꾼다: 물자국·착지 물방울·물 채우기·소용돌이·클리어 고리·폭죽·꽃가루,
## 그리고 spark 가 있으면 몸 둘레에 가끔 반짝 한 번. 무료·싼 스킨은 표에 없음 = 기본 그대로.
## water = 물자국·물방울 색, win = 클리어 폭죽 세 색, spark = 가끔 반짝이는 점 색 (없으면 반짝임 없음)
const SKIN_FX := {
	"golden": {"water": Color("#ffd166"), "win": [Color("#ffd166"), Color("#fff4c2"), Color("#e0952c")], "spark": Color("#fff4c2"), "puddle": "glint"},
	"patched": {"water": Color("#8fd06a"), "win": [Color("#8fd06a"), Color("#f4efe3"), Color("#b06cff")], "spark": Color("#b8f08f"), "puddle": "bubbles"},
	"king": {"water": Color("#c08cff"), "win": [Color("#ffd166"), Color("#b06cff"), Color("#e0453b")], "spark": Color("#ffd166"), "puddle": "gems"},
	"astronaut": {"water": Color("#7f9cff"), "win": [Color("#ffffff"), Color("#5ad6f2"), Color("#ffd166")], "spark": Color("#ffffff"), "puddle": "stars"},
	"ninja": {"water": Color("#8a8299"), "win": [Color("#c9c0d4"), Color("#e0453b"), Color("#4a4458")], "spark": Color("#e0453b"), "puddle": "smoke"},
	"glow": {"water": Color("#5af0ff"), "win": [Color("#5af0ff"), Color("#2a7fa0"), Color("#ffffff")], "spark": Color("#5af0ff"), "puddle": "glow"},
	"glass": {"water": Color("#eafcff"), "win": [Color("#ffffff"), Color("#bfe9f2"), Color("#f4a7b9")], "spark": Color("#ffffff"), "puddle": "glint"},
	"blue_ring": {"water": Color("#1f8bff"), "win": [Color("#1f8bff"), Color("#e8c97a"), Color("#16234a")], "spark": Color("#7ec3ff"), "puddle": "rings"},
	"mimic": {"water": Color("#d9b98a"), "win": [Color("#5a3a22"), Color("#f2e2c4"), Color("#d9b98a")], "puddle": "glint"},
	"pirate": {"water": Color("#2a9d8f"), "win": [Color("#ffd166"), Color("#e0453b"), Color("#f4efe3")], "spark": Color("#ffd166"), "puddle": "gems"},
	"takoyaki": {"water": Color("#a0602a"), "win": [Color("#b5702e"), Color("#fff6dc"), Color("#3f7a2a")], "spark": Color("#fff6dc"), "puddle": "glint"},
	"dumbo": {"water": Color("#f4a7b9"), "win": [Color("#f4a7b9"), Color("#ffffff"), Color("#b06cff")], "spark": Color("#ffe3ea"), "puddle": "bubbles"},
	"party": {"water": Color("#ff7ab6"), "win": [Color("#ff5a54"), Color("#ffd166"), Color("#5ad6f2")], "spark": Color("#ffd166"), "puddle": "confetti"},
	"chef": {"win": [Color("#ffffff"), Color("#b5702e"), Color("#ffd166")], "spark": Color("#ffffff")},
}


func _fx(key: String, default):
	return SKIN_FX.get(skin, {}).get(key, default)


## 클리어 꽃가루 색 (UI 결과 창이 쓴다). 스킨 표에 없으면 빈 배열 = 기본 색
func confetti_colors() -> Array:
	var w = _fx("win", null)
	return w if w != null else []


var _tint_cache := {}

# ---------- 좋은 스킨의 맞춤 애니메이션 (2026-12-01 "좋은 애들은 맞춤 애니메이션도 조금씩만") ----------
# 모두 12fps 계단, 도트 단위 이동만 (회전·확대 없음). 가만히 있을 때만 몇 초에 한 번, 아주 짧게.
#  astronaut · dumbo : 둥실 (한 도트 위로 떴다 내려옴, 2초 주기)
#  king    : 3.2초마다 뿌듯하게 두 번 깡총 (한 도트)
#  patched : 3초마다 움찔 (좌우 한 도트)
#  ninja   : 2.6초마다 한 박자 사라졌다가(연기 세 점) 나타남
#  golden · glass : 2.4초·3초마다 몸 위로 빛줄기가 비스듬히 지나감 (몸 도트 위에만)
#  glow    : 몸의 발광점이 박자마다 반씩 번갈아 하얗게
#  chef    : 움직일 때마다 머리 위로 타코야끼 하나가 퐁 튀었다 떨어짐
#  party   : 움직일 때마다 고깔 끝에서 꽃가루 네 점
const IDLE_ANIM := ["astronaut", "dumbo", "king", "patched", "ninja"]
const GLINT := {"golden": [2400.0, Color("#fff8dc")], "glass": [3000.0, Color("#ffffff")]}


## 가만히 있을 때 스킨 움직임: off = 도트 단위 이동, hide = 이 박자엔 몸을 안 그림 (닌자). 상점 미리보기도 쓴다
static func idle_anim(id: String, ms: float) -> Dictionary:
	var off := Vector2i.ZERO
	var hide := false
	var beat := int(ms / FX_STEP)
	match id:
		"astronaut", "dumbo":
			var ph := int(fmod(ms, 2000.0) / 500.0)  # 0 1 2 3 → 0 -1 -1 0
			off.y = -1 if ph == 1 or ph == 2 else 0
		"king":
			var k := int(fmod(ms, 3200.0) / FX_STEP)
			if k in [0, 1, 3, 4]:
				off.y = -1
		"patched":
			var k2 := int(fmod(ms, 3000.0) / FX_STEP)
			off.x = 1 if k2 == 0 else (-1 if k2 == 1 else 0)
		"ninja":
			var k3 := int(fmod(ms, 2600.0) / FX_STEP)
			hide = k3 == 0 or k3 == 1
	return {"off": off, "hide": hide, "beat": beat}


var _mask_cache := {}


func _tex_image(t: Texture2D) -> Image:
	var key := t.get_rid()
	if _mask_cache.has(key):
		return _mask_cache[key]
	var img := t.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	_mask_cache[key] = img
	return img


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
		var d0 := k * 3 - 4  # 대각선 x + y 가 [d0, d0+2] 인 도트
		for y in h:
			for x in w:
				var dd := x + (h - 1 - y)
				if dd < d0 or dd > d0 + 1:
					continue
				var c := img.get_pixel(x, y)
				if c.a > 0.5 and c.v > 0.3:
					_sprite_cell(t, bot, hb, flip, x, y, col)
	elif skin == "glow":
		var beat := int(ts_ms / 330.0)
		for y in h:
			for x in w:
				var c := img.get_pixel(x, y)
				# 밝은 하늘색 발광점만
				if c.a > 0.5 and c.b > 0.75 and c.g > 0.7 and c.r < 0.6 and (x + y + beat) % 2 == 0:
					_sprite_cell(t, bot, hb, flip, x, y, Color("#e8ffff"))


## 물웅덩이 무늬 (스킨 표의 puddle). 물웅덩이 그림의 물 도트 위에만, 12fps 계단으로 깜빡인다.
## 물 모양·외곽선·밝은 테는 그대로라 한눈에 물로 읽힌다 (물자국·바닥과 다름)
func _puddle_fx(c: Vector2, tx: int, ty: int, ts_ms: float) -> void:
	var style = _fx("puddle", null)
	if style == null:
		return
	var t := _tinted("octo/puddle")
	if t == null:
		return
	var img := _tex_image(t)
	var w := img.get_width()
	var h := img.get_height()
	var k := t.get_size()
	var kk := S * 0.96 / maxf(k.x, k.y)
	var psz := _px_size(k, kk)
	var r := _px_snap_rect(k, kk, c - psz / 2.0)
	var cell := psz / k
	var beat := int(ts_ms / FX_STEP) if not reduce_motion else 0
	draw_puddle_fx(self, img, r.position, cell, String(style), _fx("water", Color.WHITE), beat, tx * 7 + ty * 13)


## 웅덩이 무늬 그리기 (판·상점 공용). img = 웅덩이 그림, pos·cell = 그려진 자리와 도트 크기
static func draw_puddle_fx(ci: CanvasItem, img: Image, pos: Vector2, cell: Vector2, style: String, water: Color, beat: int, seed: int) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var hi := water.lightened(0.6)
	var draw_at := func(x: int, y: int, col: Color) -> void:
		if x >= 0 and y >= 0 and x < w and y < h and img.get_pixel(x, y).a > 0.5 and img.get_pixel(x, y).v > 0.3:
			ci.draw_rect(Rect2(pos + Vector2(x, y) * cell, cell), col)
	match style:
		"glint":
			# 비스듬한 빛줄기가 웅덩이를 지나감 (칸마다 엇박) + 반짝 한 점
			var period := (w + h) + 18
			var d0 := (beat + seed) % period - 6
			for y in h:
				for x in w:
					var dd := x + (h - 1 - y)
					if dd >= d0 and dd <= d0 + 2:
						draw_at.call(x, y, hi if dd != d0 + 1 else Color.WHITE)
			var sp := (beat / 4 + seed) % 5
			draw_at.call(4 + sp * 4, 4 + (sp % 3) * 4, Color.WHITE)
		"glow", "rings", "bubbles", "confetti", "gems", "stars", "smoke":
			# 웅덩이 안 몇 자리에서 점이 박자마다 번갈아 켜진다 (자리는 칸마다 다르게)
			var cols: Array = {
				"glow": [Color("#e8ffff"), Color("#5af0ff")], "rings": [Color("#1f8bff"), Color("#16234a")],
				"bubbles": [Color("#ffffff"), hi], "confetti": [Color("#ff5a54"), Color("#ffd166"), Color("#5ad6f2"), Color("#b06cff")],
				"gems": [Color("#ffd166"), Color("#ffffff"), Color("#e0453b")], "stars": [Color("#ffffff"), Color("#ffd166")],
				"smoke": [Color("#d4cee0"), Color("#6b6480")]}[style]
			for i in 7:
				var hx := (seed * 31 + i * 17) % maxi(1, w - 6) + 3
				var hy := (seed * 11 + i * 23) % maxi(1, h - 6) + 3
				var on := (beat / 2 + i * 3 + seed) % 5
				if on > 2:
					continue
				var col: Color = cols[(i + beat / 6) % cols.size()]
				draw_at.call(hx, hy, col)
				if on == 1:  # 십자로 커짐
					if style == "rings":
						for d in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
							draw_at.call(hx + d.x, hy + d.y, col)
					else:
						for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
							draw_at.call(hx + d.x, hy + d.y, col)
			if style == "bubbles":
				# 거품 하나가 위로 올라와 터짐
				var bp := (beat + seed) % 12
				if bp < 6:
					draw_at.call((seed * 5) % maxi(1, w - 4) + 2, h - 3 - bp, Color.WHITE)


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


## 물자국 그림을 스킨 물 색으로 (밝기는 그대로, 색상·채도만 바꿈)
func _tinted(name: String) -> Texture2D:
	var col = _fx("water", null)
	var base := _sprite(name)
	if col == null or base == null:
		return base
	var key := name + "|" + skin
	if _tint_cache.has(key):
		return _tint_cache[key]
	var out := tint_texture(base, col)
	_tint_cache[key] = out
	return out


## 물 그림(물자국·웅덩이)을 다른 물 색으로: 밝기는 두고 색상·채도만, 어두운 외곽선은 그대로 (상점도 씀)
static func tint_texture(base: Texture2D, tc: Color) -> Texture2D:
	var img := base.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.05:
				continue
			# 어두운 외곽선은 두고, 물 색 부분만 새 색으로 (밝기 비율 유지)
			if c.v < 0.25:
				continue
			img.set_pixel(x, y, Color.from_hsv(tc.h, tc.s * clampf(c.s * 1.3, 0.0, 1.0), clampf(tc.v * (c.v / 0.85), 0.0, 1.0), c.a))
	return ImageTexture.create_from_image(img)
var reduce_motion := false
var aiming := false

var L
var cur

var S := 40.0
var _origin := Vector2.ZERO
var _base := Transform2D.IDENTITY
var _px := PixelArt.new()
var _ri := RisoArt.new()
var _void := {}  # 리소: 방 바깥의 빈 벽 칸
var _rng := RandomNumberGenerator.new()

# 연출 상태
var _anim := {}
var _particles: Array = []
var _pops: Array = []
var _shake := 0.0
var _flash := 0.0
var _projectile := {}
var _stamp := {}
var _badge_pop := {}
var _claw_hit := -100000.0  # 집게가 맞은 시각 (흔들림·스파크)
var _claw_down := -100000.0  # 집게가 쓰러진 시각 (떨어짐)
var _shock := {}  # {"cells": [...], "start": ms} 감전 번개
var _eye_pop := {}  # 연구원 번호 -> 눈 표시가 튀어나온 시각
var _wipe := {}  # 연구원·카메라 번호 -> 먹물이 닦여 떨어지기 시작한 시각
# 새 요소 소개 (레벨 "teach" 키). 방에 들어오면 켜지고, 첫 행동을 하면 사라진다
# 게임 주스 (2026-12-01): 히트스톱용 연출 시계, 방향 있는 흔들림, 고리·임팩트·스파크·빨려 들어가기
var _vt := 1000.0  # 연출 시계 (ms). 히트스톱 동안 멈춘다. 모든 연출 시각은 이 시계로 잰다
var _freeze := 0.0  # 남은 히트스톱 (실제 ms)
var _kick := Vector2.ZERO  # 방향 있는 흔들림 (맞은 쪽으로 밀렸다 돌아옴)
var _zoom := {}  # {"at": 판 좌표, "start": ms} 짧은 줌
var _rings: Array = []  # 충격파 고리 {"p", "start", "dur", "col", "r0", "r1"}
var _impact := {}  # 먹물 명중 임팩트 프레임 {"p", "start"}
var _sparks := -100000.0  # 합선 큰 스파크 시작 시각
var _win_t := -1.0  # 배수구로 빨려 들어가기 시작 시각
## 힌트 1단계 표시: {"target": Vector2i, "key": String, "dir": int}. 비면 안 그린다 (main이 넣고 지운다)
var hint := {}
var _push := {}  # 카트 밀기 {"i", "d": Vector2, "start"}
var _bump := {}  # 벽에 부딪힘 {"d": Vector2, "start"}
var _last_dir := -1  # 마지막 스와이프 방향 (부딪힌 방향 추정)
var _last_dir_t := -100000.0
var _p_spin := 0.0  # 빨려 들어갈 때 문어 회전·크기
var _p_scale := 1.0
var _p_stretch := Vector2.ONE  # 빨려 들어갈 때 늘어남 (가로, 세로)
var _death := {}  # 보스에게 잡힌 순간 다시 보기: {"kind": "zap"|"grab", "start": ms, "path": [...]}
var _p_flash := Color(0, 0, 0, 0)  # 문어 몸에 겹칠 경고색 (a = 세기)
var _p_lift := 0.0  # 집게에 집혀 들린 높이
var _teach := ""
var _teach_t0 := 0.0
var _teach_out := -1.0  # 사라지기 시작한 시각 (-1 = 아직 보임)
var _gen := 0
var _drag_from = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_layout)
	# 개발용: --skin=id 로 판 위 문어 스킨을 바로 본다
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--skin="):
			skin = a.trim_prefix("--skin=")
	# 부딪힌 방향을 알려고 스와이프만 엿듣는다 (입력 코드는 건드리지 않음)
	swiped.connect(func(d: int):
		_last_dir = d
		_last_dir_t = _now())


func set_level(level, state) -> void:
	L = level
	cur = state
	_void = _find_void(level)
	_player_facing = 2
	_teach = String(level.def.get("teach", "")) if level.octo else ""
	clear_fx()
	_teach_arm()
	_layout()
	_start_flourish()


## 좋은 스킨: 방이 열릴 때 문어 자리에서 스킨 색 고리 + 반짝이 (짧은 등장 연출)
func _start_flourish() -> void:
	if not SKIN_FX.has(skin) or reduce_motion or cur == null or L == null or not L.octo:
		return
	var pc := _center(Vector2i(cur.px, cur.py))
	var cols: Array = _fx("win", [pal["yellow"], Color.WHITE, pal["blue"]])
	_later(280, func():
		_ring(pc, cols[0], S * 0.1, S * 1.3, 420)
		_ring(pc, cols[1], S * 0.1, S * 0.8, 320)
		_burst(pc - Vector2(0, S * 0.2), cols[0], 14, 260, S * 0.07, 500)
		_burst(pc - Vector2(0, S * 0.2), cols[2], 8, 220, S * 0.06, 500))


func set_state(state) -> void:
	cur = state
	clear_fx()
	if state != null and state.moves == 0:
		_teach_arm()  # 처음부터 다시: 소개를 다시 보여 준다


func _teach_arm() -> void:
	_teach_t0 = _now()
	_teach_out = -1.0


## 소개 연출이 지금 보이는지 (0..1, 사라지는 중이면 줄어듦)
func _teach_alpha(ts: float) -> float:
	if _teach == "" or cur == null or cur.status != "play":
		return 0.0
	var a := clampf((ts - _teach_t0) / 400.0, 0.0, 1.0)
	if _teach_out >= 0.0:
		a *= 1.0 - clampf((ts - _teach_out) / 250.0, 0.0, 1.0)
	return a


func set_style(s: String) -> void:
	style = s
	_layout()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if s == "pixel" or s == "octo" else CanvasItem.TEXTURE_FILTER_LINEAR
	queue_redraw()


func clear_fx() -> void:
	_gen += 1
	_anim = {}
	_particles = []
	_pops = []
	_shake = 0.0
	_flash = 0.0
	_projectile = {}
	_stamp = {}
	_badge_pop = {}
	_claw_hit = -100000.0
	_claw_down = -100000.0
	_shock = {}
	_eye_pop = {}
	_wipe = {}
	_death = {}
	_freeze = 0.0
	_kick = Vector2.ZERO
	_zoom = {}
	_rings = []
	_impact = {}
	_sparks = -100000.0
	_win_t = -1.0
	clip_contents = false
	_push = {}
	_bump = {}
	_p_spin = 0.0
	_p_scale = 1.0
	_p_flash = Color(0, 0, 0, 0)
	_p_lift = 0.0
	queue_redraw()


func _layout() -> void:
	if L == null:
		return
	var pad := 32.0 if style == "riso" else (20.0 if style == "octo" else 0.0)  # 리소: 종이 여백과 맞춤표 자리
	S = floorf(minf(minf((size.x - pad) / L.w, (size.y - pad) / L.h), 64.0))
	S = maxf(S, 8.0)
	_origin = ((size - Vector2(L.w, L.h) * S) / 2.0).floor()
	if style == "octo":
		_layout_integer_dots()
	queue_redraw()


## 도트 한 칸이 실제 화면(물리 픽셀)에서 정수 픽셀이 되게 칸 크기 S 와 판 위치를 맞춘다.
## 화면은 canvas_items 로 늘어나므로(폰은 약 2.7배) 논리 좌표의 1.5px 도트는 화면에서 1px·2px 이 섞여 뭉개진다.
## 물리 도트가 2px 이상 나올 수 있으면 그 정수(내림)로 맞추고, 판 왼쪽 위도 물리 픽셀에 붙인다.
## 창이 작아 정수 2px 도 안 나오면(작은 데스크톱 창) 예전처럼 둔다.
func _layout_integer_dots() -> void:
	var sc := get_global_transform_with_canvas().get_scale().x * get_viewport().get_final_transform().get_scale().x
	if sc <= 0.0:
		return
	var dot_phys := floorf(S * sc / GRID)
	# 한 단계 큰 도트가 화면 폭 안에 들어가면 그걸 쓴다 (판이 양옆 여백까지 조금 넓어져도 됨).
	# 데스크톱 창(배율 약 1.15)에서 7칸 방이 1.5px 대신 정확히 2px 도트로 보이게
	var vp_w := get_viewport_rect().size.x
	var up := dot_phys + 1.0
	if up * GRID / sc * L.w <= vp_w - 8.0 and up * GRID / sc * L.h <= size.y:
		dot_phys = up
	if dot_phys < 2.0:
		return
	S = dot_phys * GRID / sc
	var gp := get_global_transform_with_canvas().origin * get_viewport().get_final_transform().get_scale().x
	var want := (size - Vector2(L.w, L.h) * S) / 2.0
	# 물리 픽셀 격자에 맞춘 판 원점 (전역 물리 좌표가 정수가 되게)
	_origin = (((gp + want * sc) ).round() - gp) / sc


func board_rect() -> Rect2:
	return Rect2(_origin, Vector2(L.w, L.h) * S) if L else Rect2()


## 연출 시계 (히트스톱 동안 멈춤). 규칙과는 상관없다
func _now() -> float:
	return _vt


## 히트스톱: 판 연출을 ms 동안 멈춘다 (움직임 줄이기면 안 멈춤)
func _hitstop(ms: float) -> void:
	if not reduce_motion:
		_freeze = maxf(_freeze, ms)


## 방향 있는 흔들림: d 쪽으로 판이 밀렸다가 돌아온다
func _punch(d: Vector2, amt: float) -> void:
	if d.length() < 0.001:
		return
	_kick += d.normalized() * amt * (0.3 if reduce_motion else 1.0)


func _ring(p: Vector2, col: Color, r0: float, r1: float, dur: float) -> void:
	_rings.append({"p": p, "col": col, "r0": r0, "r1": r1, "dur": dur, "start": _now()})


# ---------- 픽셀 이펙트 도구 (문어 버전) ----------
# 판의 그림은 16×16 픽셀 스프라이트인데 이펙트만 매끈한 원·선·반투명이라 따로 놀았다.
# 픽셀 게임(Celeste, Shovel Knight, Into the Breach 류)의 이펙트 원칙을 따른다:
#  1) 모든 이펙트는 판의 픽셀 격자(한 칸 = S/16) 위에만 찍는다. 안티에일리어싱 원·선 금지
#  2) 반투명으로 흐려지지 않고 4×4 바이어 디더(점 빼기)로 사라진다. 색은 늘 불투명 팔레트 색
#  3) 짧은 번쩍임은 1~2 프레임, 사라짐은 깜빡임으로. 크기·회전은 계단식(정수 칸, 90도)
#  4) 화면 흔들림도 칸 단위로
const BAYER4 := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const FX_STEP := 1000.0 / 12.0  # 이펙트 깜빡임 박자 (12fps)


## 판 한 칸 = 32 도트. 바닥·벽·스프라이트·이펙트가 모두 이 격자를 쓴다
const GRID := 32.0


func _q() -> float:
	return S / GRID


## 12fps 로 끊은 박자 번호 (깜빡임용)
func _fx_tick(ts: float) -> int:
	return int(ts / FX_STEP)


## 격자 한 칸. 색의 알파는 디더 문턱으로만 쓴다 (그려지면 불투명)
func _cell(ix: int, iy: int, col: Color) -> void:
	if col.a <= 0.0:
		return
	var q0 := _q()
	if ix < -16 or iy < -16 or ix * q0 > (L.w + 1) * S or iy * q0 > (L.h + 1) * S:
		return  # 판 밖 한 칸 넘게는 그리지 않는다 (큰 고리가 UI 위로 새지 않게)
	if col.a < 1.0 and col.a * 16.0 <= float(BAYER4[(iy & 3) * 4 + (ix & 3)]) + 0.5:
		return
	var q := _q()
	draw_rect(Rect2(Vector2(ix, iy) * q, Vector2(q, q)), Color(col, 1.0))


func _cells_w(w: float) -> int:
	return maxi(1, roundi(w / _q())) if w > 0.0 else 1


## 픽셀 원 (꽉 찬)
func _pdisc(c: Vector2, r: float, col: Color, _filled := true, _w := -1.0, _aa := false) -> void:
	var q := _q()
	r = maxf(r, q * 0.5)
	for iy in range(floori((c.y - r) / q), floori((c.y + r) / q) + 1):
		for ix in range(floori((c.x - r) / q), floori((c.x + r) / q) + 1):
			if ((Vector2(ix, iy) + Vector2(0.5, 0.5)) * q).distance_squared_to(c) <= r * r:
				_cell(ix, iy, col)


## 픽셀 고리 (두께는 칸 수로 반올림)
func _pring(c: Vector2, r: float, w: float, col: Color) -> void:
	_parc(c, r, 0.0, TAU, 0, col, w)


## 픽셀 호. draw_arc 와 같은 인자 순서 (segs 무시)
func _parc(c: Vector2, r: float, a0: float, a1: float, _segs: int, col: Color, w := -1.0, _aa := false) -> void:
	var q := _q()
	var cw := _cells_w(w) * q
	var ro := r + cw / 2.0
	var ri := maxf(0.0, r - cw / 2.0)
	var full := absf(a1 - a0) >= TAU - 0.001
	var span := a1 - a0
	for iy in range(floori((c.y - ro) / q), floori((c.y + ro) / q) + 1):
		for ix in range(floori((c.x - ro) / q), floori((c.x + ro) / q) + 1):
			var d := (Vector2(ix, iy) + Vector2(0.5, 0.5)) * q - c
			var l2 := d.length_squared()
			if l2 > ro * ro or l2 < ri * ri:
				continue
			if not full:
				var ang := fposmod(d.angle() - a0, TAU)
				if span >= 0.0 and ang > span:
					continue
			_cell(ix, iy, col)


## 픽셀 선 (Bresenham 처럼 칸을 밟는다). draw_line 과 같은 인자 순서
func _pline(a: Vector2, b: Vector2, col: Color, w := -1.0, _aa := false) -> void:
	var q := _q()
	var n := _cells_w(w)
	var seen := {}
	var steps := maxi(1, ceili(a.distance_to(b) / (q * 0.5)))
	for k in steps + 1:
		var p := a.lerp(b, float(k) / steps)
		var base := Vector2i(floori(p.x / q), floori(p.y / q))
		for oy in n:
			for ox in n:
				var cc := base + Vector2i(ox - n / 2, oy - n / 2)
				if not seen.has(cc):
					seen[cc] = true
					_cell(cc.x, cc.y, col)


func _ppoly(pts: PackedVector2Array, col: Color, w := -1.0, _aa := false) -> void:
	for i in range(1, pts.size()):
		_pline(pts[i - 1], pts[i], col, w)


## 픽셀 다각형 채우기 (칸 가운데가 안에 있으면)
func _pfill_poly(pts: PackedVector2Array, col: Color, _uvs := PackedVector2Array(), _tex = null) -> void:
	if pts.size() < 3:
		return
	var q := _q()
	var bb := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		bb = bb.expand(p)
	for iy in range(floori(bb.position.y / q), floori(bb.end.y / q) + 1):
		for ix in range(floori(bb.position.x / q), floori(bb.end.x / q) + 1):
			if Geometry2D.is_point_in_polygon((Vector2(ix, iy) + Vector2(0.5, 0.5)) * q, pts):
				_cell(ix, iy, col)


## 픽셀 타원 (그림자·웅덩이). 반투명 그림자는 디더 대신 그대로 반투명 칸으로
## 격자에 맞춘 사각형 (filled=false 면 한 칸 테두리)
func _prect(r: Rect2, col: Color, filled := true, _w := 1.0) -> void:
	PX.rect(self, _q(), r, col, filled)


func _pellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var q := _q()
	rx = maxf(rx, q * 0.5)
	ry = maxf(ry, q * 0.5)
	for iy in range(floori((c.y - ry) / q), floori((c.y + ry) / q) + 1):
		var cy := (iy + 0.5) * q - c.y
		var t := 1.0 - (cy * cy) / (ry * ry)
		if t < 0.0:
			continue
		var hx := rx * sqrt(t)
		var x0 := roundi((c.x - hx) / q)
		var x1 := roundi((c.x + hx) / q)
		if x1 > x0:
			draw_rect(Rect2(Vector2(x0, iy) * q, Vector2(x1 - x0, 1) * q), col)


## 픽셀 글자: 갈무리 글꼴 크기를 10의 배수로, 테두리는 글자 픽셀 한 칸짜리 딱딱한 외곽선
func _text_px(text: String, c: Vector2, sz: float, col: Color, edge: Color) -> void:
	var fs := PX.font_size(_q(), sz)  # 글자 도트 = 판 도트의 정수 배
	var u := fs / 10.0
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := (Vector2(c.x - w / 2.0, c.y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0) / u).round() * u
	for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 2), Vector2(1, 2), Vector2(-1, 2)]:
		draw_string(font, pos + d * u, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, edge)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)


func _center(p: Vector2i) -> Vector2:
	return Vector2(p.x * S + S / 2.0, p.y * S + S / 2.0)


func _later(ms: float, fn: Callable) -> void:
	var g := _gen
	get_tree().create_timer(0.0 if reduce_motion else ms / 1000.0).timeout.connect(func():
		if g == _gen:
			fn.call())


func _sfx(name: String, v := -1) -> void:
	if sfx:
		sfx.play(name, v)


func _burst(at: Vector2, col: Color, n: int, speed: float, sz: float, grav := 900.0) -> void:
	if reduce_motion:
		n = ceili(n / 4.0)
	for i in n:
		var a := _rng.randf() * TAU
		var v := speed * (0.4 + _rng.randf() * 0.8)
		_particles.append({"p": at, "v": Vector2(cos(a) * v, sin(a) * v - speed * 0.3), "g": grav,
			"life": 0.0, "max": 0.35 + _rng.randf() * 0.35, "r": sz * (0.5 + _rng.randf() * 0.7), "col": col})


func pop(text: String, at: Vector2, col: Color, sz: float, dur := 900.0) -> void:
	_pops.append({"text": text, "p": at, "col": col, "size": sz, "start": _now(), "dur": dur})


func paint_col(c: String) -> Color:
	return Palette.paint(pal, c)


## 잘못된 행동: 판을 살짝 흔든다
func nudge(dir := -1) -> void:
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
	if _teach != "" and _teach_out < 0.0:
		_teach_out = t
	var g_delay := 320.0 if (not n.last_throw.is_empty() and not reduce_motion) else 0.0
	_anim = {"start": t, "dur": 1.0 if reduce_motion else 150.0, "g_delay": g_delay, "prev": prev,
		"moved": prev.px != n.px or prev.py != n.py}
	var pc := _center(Vector2i(n.px, n.py))
	for e in events:
		match e["type"]:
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
	queue_redraw()


# ---------- 입력 (스와이프 = 이동, 탭 = 대기) ----------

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


# ---------- 그리기 도우미 ----------

var _cur_xf := Transform2D.IDENTITY  # 지금 걸린 그리기 변환 (좌우 뒤집기에 씀)


func _xf(pos: Vector2, rot := 0.0, sc := Vector2.ONE) -> void:
	_cur_xf = _base * Transform2D(rot, sc, 0.0, pos)
	draw_set_transform_matrix(_cur_xf)


func _reset_xf() -> void:
	_cur_xf = _base
	draw_set_transform_matrix(_base)


func _ellipse_pts(c: Vector2, rx: float, ry: float, rot := 0.0, segs := 22) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segs:
		var a := TAU * i / segs
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


func _ellipse(c: Vector2, rx: float, ry: float, col: Color, rot := 0.0) -> void:
	if style == "octo" and rot == 0.0:
		_pellipse(c, rx, ry, col)
		return
	if rx <= 0.0 or ry <= 0.0:
		return
	draw_colored_polygon(_ellipse_pts(c, rx, ry, rot), col)


func _ellipse_line(c: Vector2, rx: float, ry: float, col: Color, w: float, rot := 0.0) -> void:
	var pts := _ellipse_pts(c, rx, ry, rot, 28)
	pts.append(pts[0])
	draw_polyline(pts, col, w, true)


func _text(text: String, c: Vector2, sz: float, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 0.0, outline_col := Color.WHITE) -> void:
	if style == "octo":
		# 판 글자도 같은 도트: 갈무리 글자 도트 하나 = 판 도트(q)의 정수 배, 위치도 그 격자에
		var fs2 := PX.font_size(_q(), sz)
		var u2 := fs2 / 10.0
		var w2 := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
		var x2 := c.x - w2 / 2.0 if align != HORIZONTAL_ALIGNMENT_RIGHT else c.x - w2
		var pos2 := (Vector2(x2, c.y + (font.get_ascent(fs2) - font.get_descent(fs2)) / 2.0) / u2).round() * u2
		if outline > 0.0:
			for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				draw_string(font, pos2 + d * u2, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(outline_col, 1.0 if outline_col.a > 0.5 else outline_col.a))
		draw_string(font, pos2, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, col)
		return
	var fs := maxi(6, roundi(sz))
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := c.x - w / 2.0
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		x = c.x - w
	var y := c.y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0
	if outline > 0.0:
		draw_string_outline(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, roundi(outline), outline_col)
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _tex(tex: Texture2D, pos: Vector2, sz: float, mod := Color.WHITE) -> void:
	draw_texture_rect(tex, Rect2(pos.round(), Vector2(ceilf(sz), ceilf(sz))), false, mod)


func _hatch(x: float, y: float, s: float, col: Color) -> void:
	var i := -s
	while i < s:
		var u0 := maxf(0.0, -i)
		var u1 := minf(s, s - i)
		if u1 > u0:
			draw_line(Vector2(x + i + u0, y + s - u0), Vector2(x + i + u1, y + s - u1), col, 1.0, true)
		i += 6.0


func _bezier(p0: Vector2, c: Vector2, p1: Vector2, out: PackedVector2Array, steps := 8) -> void:
	for k in range(1, steps + 1):
		var t := float(k) / steps
		out.append(p0.lerp(c, t).lerp(c.lerp(p1, t), t))


# 스케치 발자국 (두 발)
func _foot(c: Vector2, dir: int, col: Color, alpha: float, sc: float) -> void:
	var ang: float = [0.0, PI / 2, PI, -PI / 2][clampi(dir, 0, 3)]
	_xf(c, ang, Vector2(sc, sc))
	var cc := Color(col, col.a * alpha)
	var w := S * 0.11
	var h := S * 0.2
	for side in [-1, 1]:
		var o := Vector2(side * S * 0.13, side * S * 0.07)
		_ellipse(o, w, h, cc)
		_ellipse(o + Vector2(0, h * 1.2), w * 0.75, w * 0.6, cc)
	_reset_xf()


func _splat(c: Vector2, col: Color, alpha: float, sc: float) -> void:
	_xf(c, 0.0, Vector2(sc, sc))
	var cc := Color(col, col.a * alpha)
	draw_circle(Vector2.ZERO, S * 0.24, cc)
	for i in 7:
		var ang := i * 0.9 + 0.4
		var d := S * (0.28 + (i % 3) * 0.05)
		draw_circle(Vector2(cos(ang), sin(ang)) * d, S * (0.05 + (i % 2) * 0.03), cc)
	_reset_xf()


# ---------- 그리기 ----------

func _draw() -> void:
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
	elif octo:
		_octo_sheet()
	elif not pixel:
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
				_octo_tile(x, y, t, p0, ts)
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
				var q := S / 8.0
				var col: Color = pal["sight_px"]
				col.a *= v_alpha
				for yy in 8:
					for xx in 8:
						if (xx + yy) % 2 == 0:
							draw_rect(Rect2(Vector2(v.x * S + xx * q, v.y * S + yy * q).round(), Vector2(ceilf(q), ceilf(q))), col)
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

	if octo:
		_octo_intent(v_alpha, ts)
	if riso or octo:
		if cur.has_boss:
			_boss_player_fx(ts)
		_juice_under(ts)
		_riso_actors(prev, e, prev_g, e_g, g_raw, raw, ts)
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


# ---------- 리소 판화 스타일 ----------
# 잉크 세 가지(빨강·노랑·파랑) + 종이. 망점, 판 어긋남(mis), 거친 종이 결.

func _mis() -> Vector2:
	return Vector2(S, S * 0.7) * 0.04


func _riso_tile(x: int, y: int, t: String, p0: Vector2, ts: float) -> void:
	var paper: Color = pal["paper"]
	var blue: Color = pal["blue"]
	if t == "#":
		_riso_wall(x, y, p0)
		return
	# 바닥: 키 아트처럼 따뜻한 종이 타일 + 가는 파랑 줄눈, 한 칸 걸러 노랑 망점
	draw_rect(Rect2(p0, Vector2(S, S)), RISO_FLOOR)
	if (x + y) % 2 == 0:
		_tex(_ri.halftone(10, 0.3), p0, S, Color(pal["yellow"], 0.16))
	_tex(_ri.grain(), p0, S, Color(blue, 0.1))
	# 벽이 바닥에 드리운 망점 그림자 (위·왼쪽 벽)
	if _is_wall(x, y - 1):
		_tex_rect(_ri.halftone(12, 0.42), Rect2(p0, Vector2(S, S * 0.2)), Color(blue, 0.34))
	if _is_wall(x - 1, y):
		_tex_rect(_ri.halftone(12, 0.42), Rect2(p0, Vector2(S * 0.1, S)), Color(blue, 0.22))
	var gl := Color(blue, 0.38)
	draw_line(p0 + Vector2(0, S - 0.5), p0 + Vector2(S, S - 0.5), gl, 1.0)
	draw_line(p0 + Vector2(S - 0.5, 0), p0 + Vector2(S - 0.5, S), gl, 1.0)
	var c := p0 + Vector2(S / 2, S / 2)
	var mis := _mis()
	if t == Rules.WATER:
		_water_tile(p0, x, y, ts)
	elif Rules.POOLS.contains(t):
		var wob := 1.0 + sin(ts / 500.0 + x + y) * 0.03
		_tex_c(_sprite("pool_" + t.to_lower()), c + Vector2(0, S * 0.04), S * 0.98 * wob, Color.WHITE)
	elif t == "W":
		_tex_bottom(_sprite("sink"), c + Vector2(0, S * 0.46), S * 0.98, Color.WHITE)
	elif t == "E":
		draw_rect(Rect2(p0 + Vector2(S * 0.12, S * 0.55), Vector2(S * 0.76, S * 0.45)), Color(pal["yellow"], 0.35))
		_tex_bottom(_sprite("door"), c + Vector2(0, S * 0.5), S * 1.2, Color.WHITE)


# ---------- 보스: 포획 로봇팔 ----------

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


# ---------- 문어 버전 픽셀 스타일 ----------
# 바닥·벽은 픽셀 단위로 직접 그리고, 인물·소품은 assets/sprites/octo/ 스프라이트를 쓴다.

func _octo_sheet() -> void:
	var m := 8.0
	draw_rect(Rect2(Vector2(-m, -m), Vector2(L.w * S + m * 2, L.h * S + m * 2)), pal["wall_dark"])


## 32 도트 격자 사각형 (타일 안 좌표)
func _px2(p0: Vector2, x: int, y: int, w: int, h: int, col: Color) -> void:
	var q := S / GRID
	draw_rect(Rect2(p0 + Vector2(x * q, y * q), Vector2(w * q, h * q)).abs(), col)


static func _hash(x: int, y: int, k: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663) ^ (k * 83492791)) % 1000


func _px_rect(p0: Vector2, x: int, y: int, w: int, h: int, col: Color) -> void:
	var q := S / 16.0
	draw_rect(Rect2(p0 + Vector2(x * q, y * q), Vector2(w * q, h * q)).abs(), col)


## 문어 버전 타일 (32×32 도트). 콘셉트(F 픽셀 저녁): 큰 베이지 타일 + 짙은 줄눈, 청록 금속 벽판
func _octo_tile(x: int, y: int, t: String, p0: Vector2, ts: float) -> void:
	if t == "#":
		_octo_wall(x, y, p0)
		return
	var base: Color = pal["floor_a"] if (x + y) % 2 == 0 else pal["floor_b"]
	var hi := base.lightened(0.09)
	var lo := base.darkened(0.07)
	var grout: Color = pal["grout"]
	draw_rect(Rect2(p0, Vector2(S, S)), base)
	# 타일 모서리: 위·왼쪽 밝은 테, 아래·오른쪽 줄눈 (한 칸이 한 장의 큰 타일)
	_px2(p0, 1, 1, 30, 1, hi)
	_px2(p0, 1, 1, 1, 30, hi)
	_px2(p0, 1, 30, 30, 1, lo)
	_px2(p0, 30, 1, 1, 30, lo)
	_px2(p0, 0, 31, 32, 1, grout)
	_px2(p0, 31, 0, 1, 32, grout)
	_px2(p0, 0, 0, 32, 1, grout.lightened(0.05))
	_px2(p0, 0, 0, 1, 32, grout.lightened(0.05))
	# 얼룩 점 몇 개 (칸마다 다른 자리)
	for k in 5:
		var h := _hash(x, y, k)
		_px2(p0, 4 + h % 24, 4 + (h / 24) % 24, 1 + int(h % 3 == 0), 1, lo)
	if _hash(x, y, 9) % 7 == 0:
		# 금 간 타일
		var cx := 6 + _hash(x, y, 10) % 14
		for k in 6:
			_px2(p0, cx + k, 8 + k + (k / 3), 1, 1, grout)
	if Rules.tile_at(L, x, y - 1) == "#":
		# 위쪽 벽 그림자: 4줄 진하게 + 1줄 체커 디더
		_px2(p0, 0, 0, 32, 4, Color(0, 0, 0, 0.28))
		for k in 16:
			_px2(p0, k * 2 + (y % 2), 4, 1, 1, Color(0, 0, 0, 0.28))
	if Rules.tile_at(L, x - 1, y) == "#":
		_px2(p0, 0, 0, 2, 32, Color(0, 0, 0, 0.18))
	var c := p0 + Vector2(S / 2, S / 2)
	if t == Rules.WATER or (cur != null and t != "#" and Rules.is_water(L, cur, x, y)):
		_tex_c(_tinted("octo/puddle"), c, S * 0.96, Color.WHITE)
		_puddle_fx(c, x, y, ts)
	elif t == Rules.TANK:
		# 안 깨진 유리 수조 (보스 방). 깨지면 위에서 물 칸으로 그린다
		_tex_bottom(_sprite("octo/tank"), c + Vector2(0, S * 0.48), S * 1.05, Color.WHITE)
	elif t == "E":
		_tex_c(_sprite("octo/drain"), c, S * 0.92, Color.WHITE)
		if cur != null and cur.has_boss and cur.bhp > 0:
			# 잠긴 배수구: 빨간 X (픽셀 선 두 줄)
			var lc: Color = pal["red"]
			_pline(p0 + Vector2(S * 0.2, S * 0.2), p0 + Vector2(S * 0.8, S * 0.8), lc, S * 0.09)
			_pline(p0 + Vector2(S * 0.8, S * 0.2), p0 + Vector2(S * 0.2, S * 0.8), lc, S * 0.09)


## 벽 (32×32 도트): 위에서 본 청록 금속판. 아래가 바닥이면 앞면(어두운 판 + 밝은 턱)이 보인다
func _octo_wall(x: int, y: int, p0: Vector2) -> void:
	var wall: Color = pal["wall"]
	var top: Color = pal["wall_top"]
	var dark: Color = pal["wall_dark"]
	var below_floor := Rules.tile_at(L, x, y + 1) != "#"
	var right_wall := Rules.tile_at(L, x + 1, y) == "#"
	var left_wall := Rules.tile_at(L, x - 1, y) == "#"
	draw_rect(Rect2(p0, Vector2(S, S)), wall)
	var face := 10 if below_floor else 0
	var h := 32 - face
	# 윗면 판: 테두리 밝게/어둡게, 이웃 벽과 이어지는 쪽은 이음매만
	_px2(p0, 0, 0, 32, 1, top)
	_px2(p0, 0, 1, 32, 1, top.lerp(wall, 0.5))
	if not left_wall:
		_px2(p0, 0, 0, 1, h, top)
	if not right_wall:
		_px2(p0, 31, 0, 1, h, dark)
	else:
		_px2(p0, 31, 2, 1, h - 3, dark.lerp(wall, 0.4))  # 판 이음매
	if not below_floor:
		_px2(p0, 0, 31, 32, 1, dark.lerp(wall, 0.4))
	# 리벳 네 개 (2×2, 밝은 점 하나)
	for rv in [Vector2i(4, 4), Vector2i(26, 4), Vector2i(4, h - 6), Vector2i(26, h - 6)]:
		if rv.y < 3:
			continue
		_px2(p0, rv.x, rv.y, 2, 2, dark)
		_px2(p0, rv.x, rv.y, 1, 1, top)
	# 가끔 환기구 (짧은 가로줄 세 개)
	if _hash(x, y, 3) % 5 == 0 and h >= 20:
		for k in 3:
			_px2(p0, 10, 8 + k * 3, 12, 1, dark)
			_px2(p0, 10, 9 + k * 3, 12, 1, top.lerp(wall, 0.6))
	if below_floor:
		# 앞면: 턱(밝은 줄) + 어두운 판 + 아래 그림자 줄
		_px2(p0, 0, h, 32, 1, top)
		_px2(p0, 0, h + 1, 32, face - 1, dark)
		_px2(p0, 0, h + 4, 32, 1, dark.darkened(0.25))
		_px2(p0, 0, 31, 32, 1, Color(0, 0, 0, 0.45))
		if _hash(x, y, 5) % 3 == 0:
			_px2(p0, 6, h + 2, 3, 1, Color(pal["red"], 0.9))  # 작은 경고등


func _water_tile(p0: Vector2, x: int, y: int, ts: float) -> void:
	var blue: Color = pal["blue"]
	var wob := sin(ts / 600.0 + x * 1.3 + y) * S * 0.03
	draw_rect(Rect2(p0 + Vector2(S * 0.06, S * 0.06), Vector2(S * 0.88, S * 0.88)), Color(blue, 0.55))
	draw_rect(Rect2(p0 + Vector2(S * 0.06, S * 0.06), Vector2(S * 0.88, S * 0.88)), blue, false, maxf(1.5, S * 0.04))
	for i in 2:
		var yy := p0.y + S * (0.38 + 0.26 * i) + wob * (1 - 2 * i)
		var pts := PackedVector2Array()
		for k in 9:
			var xx := p0.x + S * (0.18 + 0.64 * k / 8.0)
			pts.append(Vector2(xx, yy + sin(k * 1.2 + ts / 300.0) * S * 0.035))
		draw_polyline(pts, pal["paper"], maxf(1.2, S * 0.035), true)


const RISO_FLOOR := Color("#f4e2c6")
const RISO_WALL_TOP := Color("#1f3a8f")
const RISO_WALL_FACE := Color("#2b55c8")


func _is_wall(x: int, y: int) -> bool:
	return Rules.tile_at(L, x, y) == "#"


## 벽 덩어리: 윗면은 짙은 남색 + 거친 종이 결. 아래가 바닥이면 앞면(세로 벽)을 보여 줘 2.5D로 읽히게.
func _riso_wall(x: int, y: int, p0: Vector2) -> void:
	var paper: Color = pal["paper"]
	draw_rect(Rect2(p0, Vector2(S, S)), RISO_WALL_TOP)
	_tex(_ri.halftone(9, 0.2), p0 + Vector2(S * 0.03, S * 0.02), S, Color(pal["blue"], 0.55))
	_tex(_ri.grain(), p0, S, Color(paper, 0.3))
	if not _is_wall(x, y + 1) and y + 1 < L.h:
		var fh := S * 0.42
		var fr := Rect2(p0 + Vector2(0, S - fh), Vector2(S, fh))
		draw_rect(fr, RISO_WALL_FACE)
		# 아래로 갈수록 짙어지는 망점 + 위 모서리 밝은 선 + 걸레받이
		_tex_rect(_ri.halftone(10, 0.34), Rect2(fr.position + Vector2(0, fh * 0.45), Vector2(S, fh * 0.55)), Color(RISO_WALL_TOP, 0.6))
		_tex_rect(_ri.grain(), fr, Color(paper, 0.25))
		draw_line(fr.position + Vector2(0, 1), fr.position + Vector2(S, 1), Color(paper, 0.55), 1.5)
		draw_rect(Rect2(fr.end - Vector2(S, S * 0.07), Vector2(S, S * 0.07)), Color(pal["red"], 0.75))
	# 옆이 바닥이면 윗면 가장자리에 얇은 밝은 선 (벽 두께가 보이게)
	if not _is_wall(x - 1, y) and x > 0:
		draw_line(p0 + Vector2(1, 0), p0 + Vector2(1, S), Color(paper, 0.35), 1.5)
	if not _is_wall(x + 1, y) and x + 1 < L.w:
		draw_line(p0 + Vector2(S - 1, 0), p0 + Vector2(S - 1, S), Color(paper, 0.35), 1.5)


func _tex_rect(tex: Texture2D, r: Rect2, mod: Color) -> void:
	# 망점 크기가 칸마다 같도록 타일 반복
	draw_texture_rect_region(tex, r, Rect2(Vector2.ZERO, r.size / S * tex.get_size().x), mod)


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


## 판 가장자리에서 시작해, 바닥과 닿지 않는 벽만 따라 퍼진 칸 = 방 바깥 빈 공간
static func _find_void(level) -> Dictionary:
	var out := {}
	var is_edge := func(x: int, y: int) -> bool:
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if Rules.tile_at(level, x + dx, y + dy) != "#":
					return true
		return false
	var q: Array[Vector2i] = []
	for y in level.h:
		for x in level.w:
			if (x == 0 or y == 0 or x == level.w - 1 or y == level.h - 1) and Rules.tile_at(level, x, y) == "#" and not is_edge.call(x, y):
				out[Vector2i(x, y)] = true
				q.append(Vector2i(x, y))
	while not q.is_empty():
		var p: Vector2i = q.pop_back()
		for d in 4:
			var n := Vector2i(p.x + Rules.DX[d], p.y + Rules.DY[d])
			if out.has(n) or n.x < 0 or n.y < 0 or n.x >= level.w or n.y >= level.h:
				continue
			if Rules.tile_at(level, n.x, n.y) == "#" and not is_edge.call(n.x, n.y):
				out[n] = true
				q.append(n)
	return out


# ---------- 리소: 키 아트에서 뽑은 스프라이트 ----------

var _sprites := {}
var _player_facing := 2


func _sprite(name: String) -> Texture2D:
	if not _sprites.has(name):
		# 문어 스프라이트는 원래 도트 크기로 줄여 둔 octo_px 를 쓴다 (큰 원본을 최근접으로 줄이면 도트가 뭉개짐)
		var path := "res://assets/sprites/%s.png" % name
		if name.begins_with("octo/"):
			path = "res://assets/sprites/octo_px/%s.png" % name.trim_prefix("octo/")
		_sprites[name] = load(path)
	return _sprites[name]


## 가운데 기준, 긴 변을 max_side 에 맞춰 그린다
func _tex_c(tex: Texture2D, c: Vector2, max_side: float, mod: Color, flip := false) -> void:
	if tex == null:
		return
	var ts := tex.get_size()
	var k := max_side / maxf(ts.x, ts.y)
	var sz := ts * k
	var r := Rect2(c - sz / 2.0, sz)
	if style == "octo":
		r = _px_snap_rect(ts, k, c - _px_size(ts, k) / 2.0)
	if flip:
		var keep := _cur_xf
		draw_set_transform_matrix(keep * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2(c.x * 2.0, 0)))
		draw_texture_rect(tex, r, false, mod)
		draw_set_transform_matrix(keep)
		return
	draw_texture_rect(tex, r, false, mod)


## 발 기준(아래 가운데), 높이를 h 에 맞춰 그린다
func _tex_bottom(tex: Texture2D, bottom: Vector2, h: float, mod: Color, flip := false) -> void:
	if tex == null:
		return
	var ts := tex.get_size()
	var sz := ts * (h / ts.y)
	var r := Rect2(bottom - Vector2(sz.x / 2.0, sz.y), sz)
	if style == "octo":
		var psz := _px_size(ts, h / ts.y)
		r = _px_snap_rect(ts, h / ts.y, bottom - Vector2(psz.x / 2.0, psz.y))
	if flip:
		# 음수 크기 사각형은 뒤집히지 않고 자리만 밀리므로, 발 기준 세로선에 대해 변환으로 뒤집는다
		var keep := _cur_xf
		draw_set_transform_matrix(keep * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2(bottom.x * 2.0, 0)))
		draw_texture_rect(tex, r, false, mod)
		draw_set_transform_matrix(keep)
		return
	draw_texture_rect(tex, r, false, mod)


## 작은 도트 스프라이트(octo_px)는 한 도트 = 격자 한 칸(또는 정수 배)으로 그린다.
## 그리라는 크기와 가장 가까운 정수 배를 고르고, 위치도 격자에 붙인다 (도트 크기가 들쭉날쭉하지 않게)
func _px_size(ts: Vector2, k: float) -> Vector2:
	if ts.y > 64.0:
		return ts * k  # 큰 원본 그림은 그대로
	var q := _q()
	var m := maxf(1.0, roundf(k / q))
	if k < q * 0.75:
		m = maxf(0.25, roundf(k / q * 4.0) / 4.0)  # 작게 줄인 아이콘(힌트 말풍선 등)
	return ts * q * m


func _px_snap_rect(ts: Vector2, k: float, pos: Vector2) -> Rect2:
	var q := _q()
	return Rect2((pos / q).round() * q, _px_size(ts, k))


func _facing_sprite(prefix: String, facing: int) -> Array:
	match facing:
		0:
			return [prefix + "_back", false]
		1:
			return [prefix + "_side", false]
		3:
			return [prefix + "_side", true]
	return [prefix + "_front", false]


func _riso_sheet() -> void:
	var m := 12.0
	var r := Rect2(Vector2(-m, -m), Vector2(L.w * S + m * 2, L.h * S + m * 2))
	draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(pal["red"], 0.55))
	draw_rect(r, pal["paper"].lightened(0.35))
	# 인쇄 맞춤표 (네 귀퉁이)
	var blue: Color = Color(pal["blue"], 0.8)
	for corner in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var cc: Vector2 = corner + (r.get_center() - corner).sign() * -4.0
		draw_line(cc - Vector2(7, 0), cc + Vector2(7, 0), blue, 1.0, true)
		draw_line(cc - Vector2(0, 7), cc + Vector2(0, 7), blue, 1.0, true)
		draw_arc(cc, 3.5, 0, TAU, 16, blue, 1.0, true)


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
				var spec := _facing_sprite("octo/researcher" if octo else kind, g.facing)
				var h := S * (1.08 if octo else (1.42 if kind == "aide" else 1.3))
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
					_ellipse(foot + Vector2(2, 0), S * 0.3, S * 0.09, shadow)
				var sq2: float = it["sq"]
				if octo and cur.water >= 0:
					_octo_player(foot, it["hop"], sq2, h2, spec2, ts)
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
	_ellipse(foot + Vector2(1, 0), S * (0.2 + 0.12 * frac), S * (0.07 + 0.03 * frac), Color(0, 0, 0, 0.22))
	if w > 0:
		_ellipse(foot, S * (0.12 + 0.16 * frac), S * (0.04 + 0.04 * frac), Color(water_c, 0.25 + 0.35 * frac))
	# 몸: 마를수록 탁한 살구색으로
	var dry_tint := Color(0.8, 0.7, 0.66)
	var tint := Color.WHITE.lerp(dry_tint, pow(1.0 - frac, 0.8))
	if _p_flash.a > 0.0:
		tint = tint.lerp(Color(_p_flash, 1.0), _p_flash.a)  # 감전 위험·감전: 노랗게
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
	var ia := {"off": Vector2i.ZERO, "hide": false}
	if not reduce_motion and hop == 0.0 and _win_t < 0.0 and skin in IDLE_ANIM:
		ia = idle_anim(skin, ts)
	foot += Vector2(ia["off"]) * _q()
	if ia["hide"]:
		# 닌자: 한 박자 사라짐 → 연기 세 점
		var q0 := _q()
		var c0 := ((foot - Vector2(0, h * 0.45)) / q0).floor()
		for d in [Vector2i(-3, 0), Vector2i(2, -2), Vector2i(0, 3)]:
			_cell(int(c0.x) + d.x, int(c0.y) + d.y, Color("#c9c0d4"))
		return
	_xf(foot - Vector2(0, hop + piv * sc_v.y) + shake, spin_px, sc_v)
	var bot := Vector2(0, piv)
	var body_tex := Skins.tex(spec[0], skin)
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
	if skin != "classic" and body_tex != null:
		# 실제로 그려진 크기(도트 격자에 맞춘 크기)와 발 자리(bot)를 넘겨야 소품 도트가 몸 도트와 맞는다
		var bsz := body_tex.get_size()
		var dsz := _px_size(bsz, h / bsz.y)
		Skins.draw_props(self, skin, spec[0], dsz.y, dsz.x, spec[1], ts, 1.0, bot)
	_reset_xf()
	_skin_spark(foot - Vector2(0, hop), h, ts)
	_flourish_head = foot - Vector2(0, hop + h * 0.95)  # 벽에 가리지 않게 _juice_over 에서 그린다
	if _p_scale < 1.0 or _win_t >= 0.0:
		return  # 빨려 들어가는 중엔 물방울 점을 숨긴다
	# 물방울 점 줄: 발밑 칸 아래 끝
	# 수분 방울은 벽 앞면에 가리지 않게 액터 다 그린 뒤 (_juice_over) 그린다
	_pip_req = {"foot": foot, "w": w, "mw": mw, "low": low, "water": water_c}


# ---------- 문어: 규칙을 그림으로 보여 주는 표시 (2026-12-01 친구 테스트 피드백) ----------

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


# ---------- 문어: 새 요소 소개 (레벨 "teach" 키) ----------
# 방에 들어오면 (1) 그 요소 주변만 밝게 하는 스포트라이트, (2) 물건 위 그림 말풍선,
# (3) 할 수 있는 일을 보여 주는 반투명 "유령" 연출을 한다. 첫 행동을 하면 사라진다.
# 유령은 0.6초 뒤 한 번 1.8초 동안 나오고, 손대지 않으면 4초마다 다시 나온다.
# 유령은 그림일 뿐이라 상태를 바꾸지 않는다 (규칙 함수는 읽기만).

const TEACH_GHOST_DELAY := 0.6
const TEACH_GHOST_LEN := 1.8
const TEACH_GHOST_EVERY := 4.0


func _teach_draw(ts: float) -> void:
	var ta := _teach_alpha(ts)
	if ta <= 0.0:
		return
	var plan := _teach_plan()
	if plan.is_empty():
		return
	var focus: Array = plan["focus"]
	_teach_spot(focus, ta, ts)
	# 유령 진행도 k (0..1), 쉬는 동안은 -1
	var u := (ts - _teach_t0) / 1000.0 - TEACH_GHOST_DELAY
	var k := -1.0
	if u >= 0.0:
		var m := fmod(u, TEACH_GHOST_EVERY)
		if m < TEACH_GHOST_LEN:
			k = m / TEACH_GHOST_LEN
	if reduce_motion and k >= 0.0:
		k = 0.7  # 움직임 줄이기: 유령은 멈춘 한 장면으로
	if k >= 0.0:
		var env := clampf(k / 0.12, 0.0, 1.0) * clampf((1.0 - k) / 0.15, 0.0, 1.0)
		_teach_ghost(plan, k, env * ta, ts)
	_teach_bubble(plan["anchor"], plan["icon"], String(plan.get("label", "")), ta, ts)


## 요소별로 비출 칸, 말풍선 자리, 아이콘, 유령 재료를 고른다. 대상이 방에 없으면 빈 사전.
func _teach_plan() -> Dictionary:
	var me := Vector2i(cur.px, cur.py)
	var aide := _teach_guard("aide")
	var cam := _teach_guard("guard")
	match _teach:
		"move":
			var d := _teach_free_dir(me)
			return {"focus": [me], "anchor": me, "icon": "move", "to": me + _dv(d) if d >= 0 else me}
		"water", "wait_water":
			var w := _teach_nearest_water(me)
			var f: Array = [me]
			if w != me and w.x >= 0:
				f.append(w)
			# wait_water: 글자 없이 물방울만 (톡 = 기다리기 손가락 안내는 조작 세션의 "hint"가 맡는다)
			return {"focus": f, "anchor": me, "icon": "drop" if _teach == "water" else "wait", "water": w}
		"camera":
			if cam < 0:
				return {}
			var g = cur.guards[cam]
			return {"focus": [Vector2i(g.x, g.y)], "anchor": Vector2i(g.x, g.y), "icon": "cam", "g": cam}
		"researcher":
			if aide < 0:
				return {}
			var g2 = cur.guards[aide]
			return {"focus": [Vector2i(g2.x, g2.y)], "anchor": Vector2i(g2.x, g2.y), "icon": "eye", "g": aide}
		"trail_lure", "ink_bait":
			if aide < 0:
				return {}
			var g3 = cur.guards[aide]
			var gp := Vector2i(g3.x, g3.y)
			var bait := _teach_bait_cell(aide)
			return {"focus": [gp, bait] if _teach == "trail_lure" else [gp, bait, me], "anchor": gp,
				"icon": "lure" if _teach == "trail_lure" else "bait", "g": aide, "bait": bait}
		"trail_strength":
			var d2 := _teach_free_dir(me)
			var c2 := me + _dv(d2) if d2 >= 0 else me
			return {"focus": [me, c2], "anchor": me, "icon": "strength", "cell": c2}
		"cart_push":
			var best := {}
			for i in cur.statues.size():
				var sp: Vector2i = cur.statues[i]
				for d3 in [1, 2, 3, 0]:
					if _teach_can_push(sp, d3):
						best = {"i": i, "d": d3}
						break
				if not best.is_empty():
					break
			if best.is_empty():
				if cur.statues.is_empty():
					return {}
				best = {"i": 0, "d": -1}
			var cp: Vector2i = cur.statues[best["i"]]
			return {"focus": [cp], "anchor": cp, "icon": "push", "cart": cp, "d": best["d"]}
		"cart_block":
			if cur.statues.is_empty():
				return {}
			var cp2: Vector2i = cur.statues[0]
			var gi := _teach_nearest_guard(cp2)
			var f2: Array = [cp2]
			var spot := Vector2i(-1, -1)
			if gi >= 0:
				var g4 = cur.guards[gi]
				f2.append(Vector2i(g4.x, g4.y))
				var vt := Rules.vision_tiles(L, cur, g4)
				if not vt.is_empty():
					spot = vt[0]
			return {"focus": f2, "anchor": cp2, "icon": "block", "g": gi, "spot": spot}
		"ink_blind":
			var t := aide if aide >= 0 else cam
			if t < 0:
				return {}
			var g5 = cur.guards[t]
			return {"focus": [Vector2i(g5.x, g5.y), me], "anchor": Vector2i(g5.x, g5.y), "icon": "ink_eye", "g": t}
		"claw":
			if not cur.has_boss:
				return {}
			var tgt := Vector2i(cur.btx, cur.bty)
			return {"focus": [Vector2i(cur.bx, cur.by), tgt], "anchor": tgt, "icon": "claw", "tgt": tgt}
		"shock":
			var cells: Array = []
			if cur.has_boss:
				cells = Rules.shock_cells(L, cur, cur.btx, cur.bty)
			if cells.is_empty():
				for y in L.h:
					for x in L.w:
						if Rules.is_water(L, cur, x, y):
							cells.append(Vector2i(x, y))
			if cells.is_empty():
				return {}
			return {"focus": cells, "anchor": cells[0], "icon": "bolt", "cells": cells}
	return {}


func _dv(d: int) -> Vector2i:
	return Vector2i(Rules.DX[d], Rules.DY[d])


func _teach_guard(type: String) -> int:
	var best := -1
	var bd := 1 << 20
	for i in cur.guards.size():
		var g = cur.guards[i]
		if g.type != type:
			continue
		var dd: int = absi(g.x - cur.px) + absi(g.y - cur.py)
		if dd < bd:
			bd = dd
			best = i
	return best


func _teach_nearest_guard(c: Vector2i) -> int:
	var best := -1
	var bd := 1 << 20
	for i in cur.guards.size():
		var g = cur.guards[i]
		var dd: int = absi(g.x - c.x) + absi(g.y - c.y)
		if dd < bd:
			bd = dd
			best = i
	return best


## 문어가 실제로 갈 수 있는 방향 (오른쪽 → 아래 → 왼쪽 → 위 순서로)
func _teach_free_dir(c: Vector2i) -> int:
	for d in [1, 2, 3, 0]:
		var n := c + _dv(d)
		if Rules.tile_at(L, n.x, n.y) == "." and Rules.statue_at(cur, n.x, n.y) < 0 and Rules.guard_at(cur, n.x, n.y, -1) < 0:
			return d
	return -1


func _teach_nearest_water(c: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var bd := 1 << 20
	for y in L.h:
		for x in L.w:
			if Rules.tile_at(L, x, y) != "#" and Rules.is_water(L, cur, x, y):
				var dd: int = absi(x - c.x) + absi(y - c.y)
				if dd < bd:
					bd = dd
					best = Vector2i(x, y)
	return best


## 카트를 d 쪽으로 밀 수 있는 자리인지 (뒤에 문어가 설 칸, 앞에 빈 바닥)
func _teach_can_push(sp: Vector2i, d: int) -> bool:
	var back := sp - _dv(d)
	var front := sp + _dv(d)
	if Rules.tile_at(L, back.x, back.y) == "#" or Rules.statue_at(cur, back.x, back.y) >= 0:
		return false
	return Rules.tile_at(L, front.x, front.y) == "." and Rules.statue_at(cur, front.x, front.y) < 0 and Rules.guard_at(cur, front.x, front.y, -1) < 0


## 미끼 자국을 놓을 칸: 연구원 시야의 가장 먼 칸 (없으면 바로 옆 빈 칸)
func _teach_bait_cell(gi: int) -> Vector2i:
	var g = cur.guards[gi]
	var vt := Rules.vision_tiles(L, cur, g)
	if not vt.is_empty():
		return vt[vt.size() - 1]
	var d := _teach_free_dir(Vector2i(g.x, g.y))
	return Vector2i(g.x, g.y) + _dv(d) if d >= 0 else Vector2i(g.x, g.y)


## 스포트라이트: 비출 칸에서 멀수록 어둡게 (칸 단위 그러데이션이라 픽셀 판과 어울림) + 맥박 고리
func _teach_spot(focus: Array, ta: float, ts: float) -> void:
	for y in L.h:
		for x in L.w:
			var dmin := 1e9
			for f in focus:
				dmin = minf(dmin, Vector2(x - f.x, y - f.y).length())
			var a := clampf((dmin - 0.8) * 0.32, 0.0, 0.62) * ta
			if a > 0.01:
				draw_rect(Rect2(Vector2(x * S, y * S), Vector2(S, S)), Color(0.02, 0.04, 0.06, a))
	var pulse := 0.0 if reduce_motion else 0.5 + 0.5 * sin(ts / 260.0)
	var f0: Vector2i = focus[0]
	var col: Color = pal["yellow"]
	_parc(_center(f0), S * (0.62 + 0.06 * pulse), 0, TAU, 32, Color(OCTO_INK, 0.5 * ta), maxf(4.0, S * 0.1), true)
	_parc(_center(f0), S * (0.62 + 0.06 * pulse), 0, TAU, 32, Color(col, (0.65 + 0.3 * pulse) * ta), maxf(2.0, S * 0.05), true)


## 그림 말풍선: 대상 칸 위 (판 위쪽 끝이면 아래). 글자는 짧은 label 하나만
func _teach_bubble(anchor: Vector2i, icon: String, label: String, ta: float, ts: float) -> void:
	var c := _center(anchor)
	var r := S * 0.4
	var up := anchor.y >= 1 and c.y - S * 1.0 - r > -S * 0.1
	var bob := 0.0 if reduce_motion else sin(ts / 300.0) * S * 0.04
	var at := c + Vector2(0, (-S * 1.02 if up else S * 1.0) + bob)
	var half_w := r + (S * 0.3 if label != "" else 0.0)
	at.x = clampf(at.x, half_w + 2.0, L.w * S - half_w - 2.0)
	var fill := Color("#fbf6ea") if not pal["dark"] else Color("#f0eadc")
	var ink := Color(OCTO_INK, ta)
	# 꼬리
	var tip := c + Vector2(0, -S * 0.42 if up else S * 0.42)
	var tail_y := at.y + (r * 0.8 if up else -r * 0.8)
	var tail := PackedVector2Array([Vector2(at.x - r * 0.3, tail_y), Vector2(at.x + r * 0.3, tail_y), tip.lerp(Vector2(at.x, tail_y), 0.35)])
	_pfill_poly(tail, Color(fill, ta))
	_ppoly(PackedVector2Array([tail[0], tail[2], tail[1]]), ink, maxf(1.5, S * 0.04), true)
	# 몸통 (알약)
	var body := Rect2(at - Vector2(half_w, r), Vector2(half_w * 2.0, r * 2.0))
	_prect(Rect2(body.position + Vector2(2, 3), body.size).grow(-r * 0.0), Color(0, 0, 0, 0.3 * ta))
	_pdisc(at - Vector2(half_w - r, 0), r, Color(fill, ta))
	_pdisc(at + Vector2(half_w - r, 0), r, Color(fill, ta))
	_prect(Rect2(at - Vector2(half_w - r, r), Vector2((half_w - r) * 2.0, r * 2.0)), Color(fill, ta))
	_parc(at - Vector2(half_w - r, 0), r, PI / 2, PI * 1.5, 16, ink, maxf(1.5, S * 0.04), true)
	_parc(at + Vector2(half_w - r, 0), r, -PI / 2, PI / 2, 16, ink, maxf(1.5, S * 0.04), true)
	_pline(at + Vector2(-(half_w - r), -r), at + Vector2(half_w - r, -r), ink, maxf(1.5, S * 0.04), true)
	_pline(at + Vector2(-(half_w - r), r), at + Vector2(half_w - r, r), ink, maxf(1.5, S * 0.04), true)
	# 꼬리 이음새 가리기
	_pline(Vector2(at.x - r * 0.26, tail_y), Vector2(at.x + r * 0.26, tail_y), Color(fill, ta), maxf(2.0, S * 0.06))
	var ic := at - Vector2(S * 0.3 if label != "" else 0.0, 0)
	_teach_icon(icon, ic, r * 0.78, ta, ts)
	if label != "":
		_text(label, at + Vector2(S * 0.28, 0), S * 0.3, ink)


func _teach_icon(icon: String, c: Vector2, r: float, ta: float, ts: float) -> void:
	var water_c: Color = pal.get("water", pal["blue"])
	match icon:
		"move":
			for d in 4:
				_chevron(c + Vector2(Rules.DX[d], Rules.DY[d]) * r * 0.62, d, r * 0.36, Color(pal["yellow"], ta))
			_pdisc(c, r * 0.18, Color(OCTO_INK, ta))
		"drop", "wait":
			_drop(c + Vector2(0, r * 0.08), r * 0.72, Color(water_c, ta), ta)
		"cam":
			_tex_c(_sprite("octo/camera_down"), c + Vector2(0, r * 0.08), r * 1.25, Color(1, 1, 1, ta))
			var a0 := -PI * 0.15 if reduce_motion else fmod(ts / 500.0, TAU)
			_parc(c, r * 0.95, a0, a0 + PI * 1.2, 18, Color(pal["red"], ta), maxf(2.0, r * 0.14), true)
			var tip := c + Vector2(cos(a0 + PI * 1.2), sin(a0 + PI * 1.2)) * r * 0.95
			_pdisc(tip, r * 0.16, Color(pal["red"], ta))
		"eye":
			_eye_icon(c, r * 0.85, pal["yellow"], ta, false)
		"lure", "bait":
			var spr := "octo/trail_big" if icon == "lure" else "octo/ink"
			_tex_c(_sprite(spr), c + Vector2(-r * 0.3, r * 0.25), r * 1.2, Color(1, 1, 1, ta))
			_eye_icon(c + Vector2(r * 0.35, -r * 0.35), r * 0.5, pal["red"], ta, false)
		"strength":
			_tex_c(_sprite("octo/trail_big"), c + Vector2(-r * 0.5, 0), r * 0.95, Color(1, 1, 1, ta))
			_tex_c(_sprite("octo/trail_small"), c + Vector2(r * 0.6, r * 0.1), r * 0.55, Color(1, 1, 1, ta * 0.8))
			_chevron(c + Vector2(r * 0.05, 0), 1, r * 0.2, Color(OCTO_INK, ta))
		"push":
			_tex_c(_sprite("octo/cart"), c + Vector2(-r * 0.2, 0), r * 1.2, Color(1, 1, 1, ta))
			var nudge := 0.0 if reduce_motion else (0.5 + 0.5 * sin(ts / 170.0)) * r * 0.2
			_chevron(c + Vector2(r * 0.65 + nudge, 0), 1, r * 0.32, Color(pal["yellow"], ta))
		"block":
			_eye_icon(c, r * 0.85, pal["yellow"], ta, true)
		"ink_eye":
			_drop(c + Vector2(-r * 0.4, -r * 0.1), r * 0.5, Color(OCTO_INK, ta), ta)
			_parc(c + Vector2(r * 0.35, -r * 0.05), r * 0.42, PI * 0.15, PI * 0.85, 10, Color(OCTO_INK, ta), maxf(1.5, r * 0.16), true)
		"claw":
			_chevron(c + Vector2(0, -r * 0.2), 2, r * 0.45, Color(pal["red"], ta))
			_pline(c + Vector2(-r * 0.6, r * 0.55), c + Vector2(r * 0.6, r * 0.55), Color(OCTO_INK, ta), maxf(2.0, r * 0.16), true)
		"bolt":
			_bolt(c, r, ta)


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


## 반투명 유령 그림 (스프라이트를 옅고 푸르스름하게)
func _ghost(name: String, foot: Vector2, h: float, a: float, flip := false) -> void:
	_tex_bottom(_sprite(name), foot, h, Color(0.75, 0.92, 1.0, 0.55 * a), flip)


func _ghost_octo(cell_pos: Vector2, facing: int, a: float, hop := 0.0) -> void:
	var spec := _facing_sprite("octo/octo", facing)
	_ghost(spec[0], cell_pos * S + Vector2(S / 2, S * 0.86 - hop), S * 0.82, a, spec[1])


func _ghost_guard(cell_pos: Vector2, facing: int, a: float) -> void:
	var spec := _facing_sprite("octo/researcher", facing)
	_ghost(spec[0], cell_pos * S + Vector2(S / 2, S * 0.86), S * 1.08, a, spec[1])


## 점선 (흐르는 점), from → to
func _teach_dots(a: Vector2, b: Vector2, col: Color, k: float, alpha: float) -> void:
	var d := b - a
	var n := maxi(2, int(d.length() / (S * 0.2)))
	for i in n:
		var t := float(i) / float(n)
		if t > k:
			break
		var p := a + d * t
		_pdisc(p, S * 0.05 + 1.5, Color(OCTO_INK, 0.6 * alpha))
		_pdisc(p, S * 0.05, Color(col, alpha))


func _teach_ghost(plan: Dictionary, k: float, a: float, ts: float) -> void:
	var me := Vector2(cur.px, cur.py)
	match _teach:
		"move":
			var to := Vector2(plan["to"])
			if to != me:
				var d := Rules.dir_to_v(Vector2i(me), Vector2i(to))
				var t := _ease(clampf((k - 0.15) / 0.5, 0.0, 1.0))
				_ghost_octo(me.lerp(to, t), d, a, sin(PI * t) * S * 0.2)
		"water", "wait_water":
			var w: Vector2i = plan["water"]
			if w.x < 0:
				return
			var wc := _center(w)
			if _teach == "wait_water":
				# 톡: 물 위에서 기다리면 물방울이 다시 찬다 → 퍼지는 물결 + 차오르는 방울
				for i in 2:
					var rk := fmod(k * 2.0 + i * 0.5, 1.0)
					_parc(_center(Vector2i(me)), S * (0.2 + 0.45 * rk), 0, TAU, 24, Color(1, 1, 1, (1.0 - rk) * a), maxf(2.0, S * 0.05), true)
			for i in 3:
				var dk := clampf(k * 1.4 - i * 0.18, 0.0, 1.0)
				if dk <= 0.0 or dk >= 1.0:
					continue
				var p := wc + Vector2((i - 1) * S * 0.22, -S * 0.1 - dk * S * 0.45)
				_drop(p, S * 0.12, Color(pal.get("water", pal["blue"]), a * (1.0 - dk)), a * (1.0 - dk))
			if Vector2(w) != me and _teach == "water":
				_teach_dots(_center(Vector2i(me)), wc, Color.WHITE, clampf(k * 1.6, 0.0, 1.0), a)
				_ghost_octo(Vector2(w), 2, a * clampf((k - 0.5) * 3.0, 0.0, 1.0))
		"camera":
			var g = cur.guards[plan["g"]]
			# 도는 화살만: 지금 보는 방향 → 다음 방향 (다음 시야 칸은 미리 그리지 않는다. 헷갈린다는 피드백, 2026-12-01)
			var lf: int = g.facing
			var nf: int = Rules.cam_look(g)
			var c := _center(Vector2i(g.x, g.y)) - Vector2(0, S * 0.36)
			var a0 := atan2(Rules.DY[lf], Rules.DX[lf])
			var a1 := a0 + PI / 2 * _ease(clampf(k * 1.5, 0.0, 1.0))
			_parc(c, S * 0.55, a0, a1, 16, Color(pal["red"], a), maxf(2.5, S * 0.07), true)
			_chevron(c + Vector2(cos(a1), sin(a1)) * S * 0.55, nf if a1 - a0 > PI / 4 else lf, S * 0.13, Color(pal["red"], a))
		"researcher":
			var gi: int = plan["g"]
			var g2 = cur.guards[gi]
			var path: Array = L.paths[gi]
			if path.size() >= 2:
				var ni: int = clampi(g2.idx + g2.step_dir, 0, path.size() - 1)
				if ni == g2.idx:
					ni = clampi(g2.idx - g2.step_dir, 0, path.size() - 1)
				var to2 := Vector2(path[ni])
				var t2 := _ease(clampf((k - 0.1) / 0.6, 0.0, 1.0))
				_ghost_guard(Vector2(g2.x, g2.y).lerp(to2, t2), Rules.dir_to_v(Vector2i(g2.x, g2.y), Vector2i(to2)), a)
			for v in Rules.vision_tiles(L, cur, g2):
				var pv := 0.5 + 0.5 * sin(k * TAU * 2.0)
				draw_rect(Rect2(Vector2(v.x * S + 3, v.y * S + 3), Vector2(S - 6, S - 6)), Color(pal["yellow"], 0.9 * a), false, maxf(2.0, S * 0.05 * (1.0 + pv)))
		"trail_lure", "ink_bait":
			var g3 = cur.guards[plan["g"]]
			var gp := Vector2(g3.x, g3.y)
			var bait: Vector2i = plan["bait"]
			var bc := _center(bait)
			var k0 := 0.0
			if _teach == "ink_bait":
				# 먹물을 뿜어 자국을 만든다 (포물선)
				k0 = 0.3
				var tp := clampf(k / k0, 0.0, 1.0)
				if tp < 1.0:
					var p0 := _center(Vector2i(me))
					var pp := p0.lerp(bc, tp) - Vector2(0, sin(PI * tp) * S * 0.8)
					_pdisc(pp, S * 0.1, Color(OCTO_INK, a))
			var appear := clampf((k - k0) / 0.12, 0.0, 1.0)
			if appear > 0.0:
				var spr := "octo/trail_big" if _teach == "trail_lure" else "octo/ink"
				_tex_c(_sprite(spr), bc, S * 0.8 * (0.6 + 0.4 * appear), Color(1, 1, 1, 0.8 * a))
			var walk := clampf((k - k0 - 0.12) / (0.85 - k0 - 0.12), 0.0, 1.0)
			if walk > 0.0:
				_teach_dots(_center(Vector2i(gp)) - Vector2(0, S * 0.25), bc, pal["red"], walk, a)
				var to3 := Vector2(bait)
				_ghost_guard(gp.lerp(to3, _ease(walk)), Rules.dir_to_v(Vector2i(gp), bait), a)
				if walk > 0.15:
					_eye_icon(bc - Vector2(0, S * 0.2), S * 0.22, pal["red"], a, false)
		"trail_strength":
			var cell: Vector2i = plan["cell"]
			var rem := 4 - int(clampf(k * 4.6, 0.0, 4.0))
			if rem > 0:
				var cc := _center(cell)
				var big := rem >= 3
				_tex_c(_sprite("octo/trail_big" if big else "octo/trail_small"), cc, S * 0.8 * (1.0 if big else (0.85 if rem == 2 else 0.62)), Color(1, 1, 1, a))
				var r := maxf(1.5, S * 0.05)
				var gap := r * 2.6
				var x0 := cc.x - gap * (rem - 1) / 2.0
				for i in rem:
					_pdisc(Vector2(x0 + gap * i, cc.y + S * 0.36), r + 1.0, Color(0, 0, 0, 0.45 * a))
					_pdisc(Vector2(x0 + gap * i, cc.y + S * 0.36), r, Color(pal.get("water", pal["blue"]), a))
		"cart_push":
			var d4: int = plan["d"]
			if d4 < 0:
				return
			var cp := Vector2(plan["cart"])
			var f := Vector2(_dv(d4))
			var t4 := _ease(clampf((k - 0.15) / 0.55, 0.0, 1.0))
			_ghost_octo(cp - f + f * t4, d4, a)
			_ghost("octo/cart", (cp + f * t4) * S + Vector2(S / 2, S * 0.92), S * 0.95, a)
			if t4 > 0.0:
				for i in 3:
					var puff := cp * S + Vector2(S / 2, S * 0.85) + f * S * t4 - f * S * (0.3 + 0.12 * i)
					_pdisc(puff, S * 0.05 * (1.0 + i * 0.3), Color(1, 1, 1, 0.5 * a * (1.0 - t4 * 0.5)))
		"cart_block":
			var spot: Vector2i = plan["spot"]
			var gi2: int = plan["g"]
			if spot.x < 0 or gi2 < 0:
				return
			var g4 = cur.guards[gi2]
			var f2 := Vector2(_dv(g4.facing))
			var cp2 := Vector2(plan["anchor"])
			var t5 := _ease(clampf((k - 0.1) / 0.45, 0.0, 1.0))
			_ghost("octo/cart", cp2.lerp(Vector2(spot), t5) * S + Vector2(S / 2, S * 0.92), S * 0.95, a)
			if t5 >= 1.0:
				var edge := _center(spot) - f2 * S * 0.5
				var side := Vector2(-f2.y, f2.x)
				_pline(edge - side * S * 0.36, edge + side * S * 0.36, Color(OCTO_INK, a), maxf(4.0, S * 0.14), true)
				_pline(edge - side * S * 0.33, edge + side * S * 0.33, Color(pal["yellow"], a), maxf(2.0, S * 0.08), true)
				_eye_icon(edge + f2 * S * 0.3 - Vector2(0, S * 0.1), S * 0.2, pal["yellow"], a, true)
		"ink_blind":
			var g5 = cur.guards[plan["g"]]
			var gc := _center(Vector2i(g5.x, g5.y))
			var head := gc - Vector2(0, S * (0.36 if g5.type == "aide" else 0.55))
			var tp2 := clampf(k / 0.35, 0.0, 1.0)
			if tp2 < 1.0:
				var p1 := _center(Vector2i(me))
				_pdisc(p1.lerp(head, tp2) - Vector2(0, sin(PI * tp2) * S * 0.8), S * 0.1, Color(OCTO_INK, a))
			else:
				_ink_face(head, S * 0.17, ts, a)
				_blind_bubble(head + Vector2(S * 0.42, -S * 0.2), 2)
		"claw":
			var tgt: Vector2i = plan["tgt"]
			var tc := _center(tgt)
			var drop := _ease(clampf(k / 0.5, 0.0, 1.0))
			_parc(tc, S * (0.9 - 0.5 * drop), 0, TAU, 24, Color(pal["red"], a), maxf(2.5, S * 0.07), true)
			if drop >= 1.0:
				var ring := clampf((k - 0.5) / 0.4, 0.0, 1.0)
				_parc(tc, S * (0.3 + 0.5 * ring), 0, TAU, 24, Color(Color.WHITE, a * (1.0 - ring)), maxf(2.0, S * 0.05), true)
		"shock":
			var cells: Array = plan["cells"]
			for i in cells.size():
				var lk := clampf(k * 1.3 - float(i) / maxf(1.0, cells.size()) * 0.3, 0.0, 1.0)
				if lk <= 0.0 or lk >= 1.0:
					continue
				var cc2 := _center(cells[i])
				var pts := PackedVector2Array()
				for j in 6:
					var fj := j / 5.0
					pts.append(cc2 + Vector2(lerpf(-S * 0.35, S * 0.35, fj), S * 0.16 * (1 if (j + int(ts / 90.0)) % 2 == 0 else -1)))
				_ppoly(pts, Color(Color.WHITE, a), maxf(3.0, S * 0.08))
				_ppoly(pts, Color(pal["yellow"], a), maxf(1.5, S * 0.04))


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
	if _pip_req.is_empty():
		return
	var foot: Vector2 = _pip_req["foot"]
	var w: int = _pip_req["w"]
	var mw: int = _pip_req["mw"]
	var low: bool = _pip_req["low"]
	var water_c: Color = _pip_req["water"]
	_pip_req = {}
	# 수분 = 발밑 물방울 (한 방울 5×6 도트, 검은 테두리). 띠 없이 방울만
	# (2026-12-01 사용자: 막대처럼 보여 이상함 → 하나하나 떨어진 방울로)
	const DROP := ["..#..", ".#f#.", "#fff#", "#hff#", "#fff#", ".###."]
	var q := _q()
	var dw := 6  # 방울 간격 (도트)
	var x0 := floori(foot.x / q) - (mw * dw - 1) / 2
	var y0 := floori((foot.y - S * 0.02) / q)  # 발 바로 아래
	var on := not low or _fx_tick(ts) % 4 != 0
	for i in mw:
		var full := i < w
		var fill: Color = (pal["red"] if low else water_c) if full else Color("#1a2326")
		if full and not on:
			fill = fill.darkened(0.45)
		for ry in 6:
			var row: String = DROP[ry]
			for rx in 5:
				var ch := row[rx]
				if ch == ".":
					continue
				var col: Color = OCTO_INK if ch == "#" else (fill.lightened(0.5) if ch == "h" and full else fill)
				draw_rect(Rect2(Vector2(x0 + i * dw + rx, y0 + ry) * q, Vector2(q, q)), col)
