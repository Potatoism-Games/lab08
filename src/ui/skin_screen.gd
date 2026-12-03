# 스킨 고르기 화면 (제목 화면 → "스킨"). 격자 카드: 미리보기 · 이름 · 상태 · 버튼.
# 스킨 값은 src/game/skin_table.gd, 그림은 src/game/skins.gd (tex, draw_props, draw_preview).
# 스킨이 100개여도 화면 근처 카드만 만든다 (_update_cards): 칸(slot)은 전부 두되 속은 보일 때 채우고 멀어지면 비운다.
# 상태: 사용 중 / 보유(사용하기) / 잠김(다이아 N개 · 광고 보기 · 방 클리어 시)
# 과금은 아직 가짜: 다이아 구매는 "준비 중", 광고는 힌트 광고 stub 과 같은 방식 (hint_wallet.gd)
extends Control

const Skins = preload("res://src/game/skins.gd")
const Icons = preload("res://src/ui/icons.gd")
const Board = preload("res://src/render/board.gd")
const TouchScroll = preload("res://src/ui/touch_scroll.gd")
const PUDDLE_TEX := preload("res://assets/sprites/octo_px/puddle.png")  # SKIN_FX·idle_anim·웅덩이 무늬 (정적 함수·상수만 읽는다)

var m  # main.gd (글꼴·팔레트·버튼 도우미·저장·지갑을 빌려 쓴다)
var column: VBoxContainer
var grid: GridContainer
var note: Label
var touch  # TouchScroll: 스킨 목록 끌기·관성


func setup(main_) -> void:
	m = main_
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	column.add_child(head)
	head.add_child(m._round("left", "", "paper", func(): m._show_title(), 20.0))
	head.add_child(m._label("스킨", 28, m.f_black))
	note = m._label("", 13, m.f_bold)
	note.modulate.a = 0.6
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	touch = TouchScroll.attach(scroll)  # 손가락 끌기·튕기기 스크롤
	column.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)


func layout(pos: Vector2, sz: Vector2) -> void:
	column.position = pos
	column.size = sz


func entries() -> Array:
	return Skins.LIST


## 고른 스킨 id. 고른 적 없으면 목록 첫 스킨(Skins.LIST[0], 무료 기본)
static func current(store) -> String:
	return String(store.get_setting("skin", Skins.LIST[0]["id"]))


## 쓸 수 있는 스킨인가: 무료 / 지갑에 있음 / 정해진 방을 깼음
func is_owned(e: Dictionary) -> bool:
	var id := String(e.get("id", ""))
	if m.dev_all():  # 개발자 모드: 전부 써 보기
		return true
	match String(e.get("unlock", "free")):
		"free":
			return true
		"clear":
			return _room_cleared(e) or m.wallet.owns_skin(id)
	return m.wallet.owns_skin(id)


func _room_index(e: Dictionary) -> int:
	var r = e.get("room", "")
	if typeof(r) == TYPE_INT:
		return r
	for i in m.levels.size():
		if m.levels[i]["id"] == String(r):
			return i
	return -1


func _room_cleared(e: Dictionary) -> bool:
	var i := _room_index(e)
	return i >= 0 and m.store.best(m.levels[i]["id"]) > 0


# ---------- 카드 꾸미기: 등급 · 움직이는 미리보기 · 가격표 (2026-12-01 "사고 싶게") ----------
# 등급: 기본(무료·광고·방 클리어) / 레어(다이아 250 미만) / 에픽(250 이상) / 전설(rare 표시)
# 잠긴 스킨도 어둡게 가리지 않고 제 색 그대로 보여 준다 (갖고 싶어야 하니까). 자물쇠는 귀퉁이에 작게.
const TIER := {
	"basic": {"name": "기본", "col": Color("#5fa7a2"), "bg": Color("#22383a")},
	"rare": {"name": "레어", "col": Color("#4c9bff"), "bg": Color("#1c2c4a")},
	"epic": {"name": "에픽", "col": Color("#b06cff"), "bg": Color("#2c1f48")},
	"legend": {"name": "전설", "col": Color("#ffd166"), "bg": Color("#40311a")},
}
const CARD_H := 265.0     # 아직 안 채운 칸의 높이. 진짜 카드(약 271)보다 작아야 카드가 늘어나지 않는다
const PER_FRAME := 1      # 한 프레임에 새로 만드는 카드 수 (한꺼번에 만들면 멈칫한다)
const MARGIN := 1.0       # 화면 위아래로 이만큼(화면 높이의 배수) 더 만들어 둔다
var _cards := {}          # 칸 번호 -> {"pv": 미리보기 Control, "card": Control, "sig": 상태}
var _detail: Control
var _detail_pv: Control
var _detail_e := {}


var _last_beat := -1


func _ready() -> void:
	set_process(true)
	visibility_changed.connect(_on_visibility)


## 화면을 닫으면 카드와 그림을 놓아준다 (지금 고른 스킨만 남김)
func _on_visibility() -> void:
	if visible or m == null:
		return
	for i in _cards.keys():
		_drop_card(i)
	_puddle_cache.clear()
	Skins.keep_only(current(m.store))


## 미리보기 애니메이션은 모두 12fps 계단이라 박자가 바뀔 때만, 화면에 보이는 카드만 다시 그린다
func _process(_dt: float) -> void:
	if not visible:
		return
	_update_cards()
	var beat := int(Time.get_ticks_msec() / 83)
	if beat == _last_beat:
		return
	_last_beat = beat
	var view := get_viewport_rect()
	for i in _cards:
		var pv: Control = _cards[i]["pv"]
		if view.intersects(pv.get_global_rect()):
			pv.queue_redraw()
	if _detail and _detail.visible:
		_detail_pv.queue_redraw()


## 화면 근처 칸은 채우고(프레임당 PER_FRAME 장, 보이는 칸 먼저), 멀어진 칸은 비운다
func _update_cards() -> void:
	var sc: ScrollContainer = grid.get_parent()
	var top := float(sc.scroll_vertical)
	var h := sc.size.y
	var near: Array = []
	var budget := PER_FRAME
	for i in range(_first_at(top - h * MARGIN), grid.get_child_count()):
		var slot: Control = grid.get_child(i)
		var y := slot.position.y
		if y > top + h * (1.0 + MARGIN):
			break
		near.append(i)
		if not _cards.has(i) and budget > 0 and y < top + h and y + slot.size.y > top:
			_fill_card(i)
			budget -= 1
	for i in near:
		if budget > 0 and not _cards.has(i):
			_fill_card(i)
			budget -= 1
	for i in _cards.keys():
		if not near.has(i):
			_drop_card(i)


## 아래 끝이 y 보다 아래인 첫 칸 (이분 탐색: 칸이 많아도 값이 같다)
func _first_at(y: float) -> int:
	var lo := 0
	var hi := grid.get_child_count()
	while lo < hi:
		var mid := (lo + hi) / 2
		var slot: Control = grid.get_child(mid - mid % grid.columns)
		if slot.position.y + slot.size.y < y:
			lo = mid + 1
		else:
			hi = mid
	return lo - lo % grid.columns


func _fill_card(i: int) -> void:
	var e: Dictionary = entries()[i]
	var d := _card(e)
	d["sig"] = _signature(e)
	_cards[i] = d
	grid.get_child(i).add_child(d["card"])


func _drop_card(i: int) -> void:
	var slot: Control = grid.get_child(i)
	slot.custom_minimum_size.y = maxf(CARD_H, slot.size.y)  # 비워도 높이 그대로 (스크롤이 튀지 않게)
	_cards[i]["card"].queue_free()
	_cards.erase(i)


## 카드 모양을 정하는 상태. 같으면 다시 만들지 않는다
func _signature(e: Dictionary) -> Array:
	var sel: bool = current(m.store) == String(e.get("id", ""))
	var owned := is_owned(e)
	var ad = m.wallet.ad_status() if not owned and String(e.get("unlock", "")) == "ad" else null
	return [sel, owned, str(ad), m.pal["paper"]]


func tier_of(e: Dictionary) -> String:
	if e.get("rare", false):
		return "legend"
	if String(e.get("unlock", "")) == "gems":
		return "epic" if int(e.get("price", 0)) >= 250 else "rare"
	return "basic"


func refresh() -> void:
	note.text = "카드를 누르면 크게 돌려 볼 수 있어요"
	var n := entries().size()
	if grid.get_child_count() != n:
		for i in _cards.keys():
			_drop_card(i)
		for c in grid.get_children():
			grid.remove_child(c)
			c.queue_free()
		for i in n:
			var slot := MarginContainer.new()
			slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slot.custom_minimum_size.y = CARD_H
			grid.add_child(slot)
	for i in _cards.keys():
		if _cards[i]["sig"] != _signature(entries()[i]):
			_drop_card(i)
			_fill_card(i)  # 바로 바꿔 끼운다 (깜빡이지 않게)
	# 개발용: --skin_detail=id 로 상세 창 바로 열기 (스크린샷)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--skin_detail="):
			var want := a.trim_prefix("--skin_detail=")
			for e in entries():
				if String(e.get("id", "")) == want:
					open_detail(e)


func _card(e: Dictionary) -> Dictionary:
	var id := String(e.get("id", ""))
	var sel := current(m.store) == id
	var owned := is_owned(e)
	var tk := tier_of(e)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box: StyleBox = m._card_box(m.pal["paper"], m.pal["red"] if sel else m.pal["blue"], m.pal["shade"], 14)
	box.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	card.add_child(v)
	# 미리보기 (눌러서 크게 보기)
	var pv := Control.new()
	pv.custom_minimum_size = Vector2(0, 150)  # 모자·헬멧 있는 스킨(37 도트)도 줄이지 않고 들어가게
	pv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pv.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pv.draw.connect(func(): _draw_card_preview(pv, e, owned, sel))
	pv.gui_input.connect(func(ev): _on_preview_input(ev, e))
	v.add_child(pv)
	var name_l: Label = m._label(String(e.get("name", id)), 15, m.f_black)
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.add_theme_color_override("font_color", TIER[tk]["col"] if tk != "basic" else m.pal["ink"])
	v.add_child(name_l)
	var st: Label = m._label(_status_text(e, sel, owned), 13, m.f_bold)
	st.modulate.a = 0.7
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(st)
	v.add_child(_action(e, sel, owned))
	return {"card": card, "pv": pv}


func _on_preview_input(ev: InputEvent, e: Dictionary) -> void:
	# 손을 뗄 때, 탭이었을 때만 (목록을 끌다가 열리지 않게)
	if ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and (touch == null or touch.tap_ok()):
		m.sfx.play("tap")
		open_detail(e)


func _status_text(e: Dictionary, sel: bool, owned: bool) -> String:
	if sel:
		return "사용 중"
	if owned:
		return "보유"
	match String(e.get("unlock", "free")):
		"gems":
			return "%s 스킨" % TIER[tier_of(e)]["name"]
		"ad":
			return "광고 보면 받아요"
		"clear":
			var i := _room_index(e)
			return "%d번 방 깨면 열려요" % (i + 1) if i >= 0 else "방 깨면 열려요"
	return "잠김"


func _action(e: Dictionary, sel: bool, owned: bool) -> Control:
	var id := String(e.get("id", ""))
	var b: Control
	if sel:
		b = m._ink("사용 중", "", "paper", func(): pass, 14)
		b.disabled = true
	elif owned:
		b = m._ink("사용하기", "", "primary", func(): _select(id), 14)
	else:
		match String(e.get("unlock", "free")):
			"gems":
				b = m._ink(str(int(e.get("price", 0))), "gem", "blue", func(): _buy(e), 15, 16.0)
			"ad":
				var ad: Dictionary = m.wallet.ad_status()
				b = m._ink("광고 보고 받기" if ad["ok"] else ad["why"], "tv", "blue", func(): _watch_ad(e), 14, 16.0)
				b.disabled = not ad["ok"]
			_:
				b = m._ink("잠김", "lock", "paper", func(): pass, 14, 14.0)
				b.disabled = true
	b.custom_minimum_size = Vector2(0, 40)
	m._paint_button(b)
	return b


## 스킨 한 마리를 정수 도트로 그린다. view = front|side|back, flip = 좌우 뒤집기
func _draw_skin(ci: CanvasItem, id: String, view: String, flip: bool, foot: Vector2, dot: float) -> void:
	var name := "octo/octo_" + view
	var t: Texture2D = Skins.SkinIdle.swap_tex(id, view, Skins.tex(name, id), Time.get_ticks_msec())  # 냥문어 귀 쫑긋
	if t == null:
		return
	var sz := t.get_size() * dot
	var pos := Vector2(foot.x - sz.x / 2.0, foot.y - sz.y).round()
	if flip:
		ci.draw_set_transform(Vector2(pos.x * 2.0 + sz.x, 0), 0.0, Vector2(-1, 1))
		ci.draw_texture_rect(t, Rect2(pos, sz), false)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		ci.draw_texture_rect(t, Rect2(pos, sz), false)
	Skins.draw_props(ci, id, name, sz.y, sz.x, flip, Time.get_ticks_msec(), 1.0, Vector2(pos.x + sz.x / 2.0, pos.y + sz.y))


## 몸을 숨긴 박자(닌자 연기·흉내문어 변신)에 스킨 연기 그림만 (src/game/skin_idle.gd)
func _draw_idle_only(ci: CanvasItem, id: String, view: String, flip: bool, foot: Vector2, dot: float) -> void:
	var name := "octo/octo_" + view
	var t: Texture2D = Skins.tex(name, id)
	if t != null:
		Skins.draw_idle(ci, id, name, t.get_size().y * dot, flip, foot.round(), Time.get_ticks_msec())


## 등급색 무대: 계단식 띠 배경 + (에픽·전설) 반짝이는 별 + (전설) 지나가는 빛줄기
func _draw_stage(ci: CanvasItem, r: Rect2, tier_key: String, u: float) -> void:
	var tier: Dictionary = TIER[tier_key]
	var bg: Color = tier["bg"]
	var col: Color = tier["col"]
	var bands := 4
	var bh := floorf(r.size.y / bands / u) * u
	for i in bands:
		var y0 := r.position.y + bh * i
		var hh := bh if i < bands - 1 else r.end.y - y0
		ci.draw_rect(Rect2(Vector2(r.position.x, y0), Vector2(r.size.x, hh)), bg.lightened(0.06 * (bands - 1 - i)))
	# 바닥 띠
	ci.draw_rect(Rect2(Vector2(r.position.x, r.end.y - u * 6), Vector2(r.size.x, u * 6)), bg.darkened(0.3))
	ci.draw_rect(Rect2(Vector2(r.position.x, r.end.y - u * 6), Vector2(r.size.x, u)), Color(col, 0.6))
	var tick := int(Time.get_ticks_msec() / 160)
	if tier_key == "epic" or tier_key == "legend":
		var spots := [Vector2(0.12, 0.2), Vector2(0.85, 0.15), Vector2(0.2, 0.6), Vector2(0.9, 0.55), Vector2(0.5, 0.1)]
		for i in spots.size():
			var ph := (tick + i * 3) % 6
			if ph < 3:
				var p: Vector2 = ((r.position + r.size * spots[i]) / u).round() * u
				var sc: Color = col.lightened(0.35)
				ci.draw_rect(Rect2(p, Vector2(u, u)), sc)
				if ph == 1:  # 십자 반짝
					for d in [Vector2(-u, 0), Vector2(u, 0), Vector2(0, -u), Vector2(0, u)]:
						ci.draw_rect(Rect2(p + d, Vector2(u, u)), Color(sc, 0.7))
	if tier_key == "legend":
		# 2.4초마다 왼쪽에서 오른쪽으로 비스듬한 빛줄기 (도트 계단)
		var k := fmod(Time.get_ticks_msec() / 2400.0, 1.0)
		if k < 0.5:
			var x0 := r.position.x + (r.size.x + r.size.y) * (k / 0.5) - r.size.y
			var rows := int(r.size.y / u)
			for j in rows:
				var x := floorf((x0 + j * u) / u) * u
				if x >= r.position.x and x + u * 3 <= r.end.x:
					ci.draw_rect(Rect2(Vector2(x, r.position.y + j * u), Vector2(u * 3, u)), Color(1, 1, 0.85, 0.28))
	# 테두리 (등급색 한 도트)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, u)), col)
	ci.draw_rect(Rect2(Vector2(r.position.x, r.end.y - u), Vector2(r.size.x, u)), col)
	ci.draw_rect(Rect2(r.position, Vector2(u, r.size.y)), col)
	ci.draw_rect(Rect2(Vector2(r.end.x - u, r.position.y), Vector2(u, r.size.y)), col)


func _draw_card_preview(ci: Control, e: Dictionary, owned: bool, sel: bool) -> void:
	var id := String(e.get("id", ""))
	var u := 3.0  # UI 도트 (pixel_frame.gd U 와 같음)
	var r := Rect2(Vector2.ZERO, (ci.size / u).floor() * u)
	var tk := tier_of(e)
	_draw_stage(ci, r, tk, u)
	# 통통: 0.4초마다 한 도트 들썩
	var hop := u if int(Time.get_ticks_msec() / 400) % 2 == 0 else 0.0
	var foot := Vector2(r.get_center().x, r.end.y - u * 7 - hop)
	ci.draw_rect(Rect2(Vector2(r.get_center().x - u * 9, r.end.y - u * 7), Vector2(u * 18, u * 2)), Color(0, 0, 0, 0.35))
	var dot := u  # 모든 스킨 같은 도트 크기 (몸 크기가 같게). 큰 모자는 위로 더 올라갈 뿐
	var ia: Dictionary = Board.idle_anim(id, Time.get_ticks_msec())  # 판과 같은 맞춤 애니메이션
	foot += Vector2(ia["off"]) * dot
	_preview_puddle(ci, id, Vector2(r.get_center().x, r.end.y - u * 2), 2.0)  # 웅덩이는 한 단계 작은 정수 도트
	if not ia["hide"]:
		_draw_skin(ci, id, "front", false, foot, dot)
	else:
		_draw_idle_only(ci, id, "front", false, foot, dot)
	_preview_fx(ci, id, foot, dot, u)
	# 등급 꼬리표 (왼쪽 위)
	if tk != "basic":
		var tag: String = TIER[tk]["name"]
		var fs := 15
		var tw2: float = m.f_bold.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		ci.draw_rect(Rect2(r.position, Vector2(ceilf((tw2 + u * 4) / u) * u, u * 7)), TIER[tk]["col"])
		ci.draw_string(m.f_bold, r.position + Vector2(u * 2, u * 5 + 1), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#1a1420"))
	# 상태 표시 (오른쪽 위): 사용 중 체크 / 잠김 자물쇠
	var corner := Vector2(r.end.x - u * 6, r.position.y + u * 6)
	if sel:
		Icons.draw_bitmap(ci, ["......#", ".....##", "#...##.", "##.##..", ".###...", "..#...."], corner, u, Color("#7be08a"))
	elif not owned:
		Icons.draw_bitmap(ci, Icons.BITMAPS["lock"], corner, u, Color("#ffd166"))


var _puddle_cache := {}  # 스킨 id → 물 색 웅덩이 텍스처


## 스킨 물 색 웅덩이 (판의 물 칸과 같은 그림·무늬). 문어가 그 위에 서 있게 발밑에 깐다
func _preview_puddle(ci: CanvasItem, id: String, bottom: Vector2, dot: float) -> void:
	var fx: Dictionary = Board.SKIN_FX.get(id, {})
	if not fx.has("water"):
		return  # 웅덩이 무늬가 있는 스킨만
	if not _puddle_cache.has(id):
		_puddle_cache[id] = Board.skin_water(id, "puddle", PUDDLE_TEX)
	var t: Texture2D = _puddle_cache[id]
	var sz := t.get_size() * dot
	var pos := (bottom - Vector2(sz.x / 2.0, sz.y)).round()  # 바닥 줄에 붙여 문어 다리 뒤로
	ci.draw_texture_rect(t, Rect2(pos, sz), false)
	if fx.has("puddle") and fx.has("water"):
		var beat := int(Time.get_ticks_msec() / 83)
		Board.draw_puddle_fx(ci, Skins.SkinIdle._image(t), pos, Vector2(dot, dot), String(fx["puddle"]), fx["water"], beat, 3)


## 비싼 스킨의 이펙트 맛보기: 몸 둘레 반짝 등 (판 위와 같은 박자)
func _preview_fx(ci: CanvasItem, id: String, foot: Vector2, dot: float, u: float) -> void:
	var fx: Dictionary = Board.SKIN_FX.get(id, {})
	if fx.is_empty():
		return
	var now := Time.get_ticks_msec()
	if fx.has("spark"):
		var ph := int(fmod(now, 800.0) / 83.0)
		if ph <= 2:
			var spots := [Vector2(-10, -22), Vector2(10, -18), Vector2(-8, -9), Vector2(11, -8)]
			var o: Vector2 = spots[int(now / 800) % spots.size()]
			var p: Vector2 = ((foot + o * dot) / u).floor() * u
			var col: Color = fx["spark"]
			ci.draw_rect(Rect2(p, Vector2(u, u)), col)
			if ph == 1:
				for d in [Vector2(u, 0), Vector2(-u, 0), Vector2(0, u), Vector2(0, -u)]:
					ci.draw_rect(Rect2(p + d, Vector2(u, u)), col)


# ---------- 상세 창: 크게, 빙글빙글 돌려 보기 ----------

func open_detail(e: Dictionary) -> void:
	_detail_e = e
	if _detail == null:
		_detail = Control.new()
		_detail.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_detail)
		var dim := ColorRect.new()
		dim.color = Color(0.03, 0.05, 0.06, 0.78)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.gui_input.connect(_on_dim_input)
		_detail.add_child(dim)
	for c in _detail.get_children():
		if c is CenterContainer:
			c.queue_free()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(320, 0)
	var box: StyleBox = m._card_box(m.pal["paper"], m.pal["blue"], m.pal["shade"], 14)
	card.add_theme_stylebox_override("panel", box)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	_detail_pv = Control.new()
	_detail_pv.custom_minimum_size = Vector2(0, 258)
	_detail_pv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_detail_pv.draw.connect(_draw_detail)
	v.add_child(_detail_pv)
	var tk := tier_of(e)
	var t: Label = m._label(String(e.get("name", "")), 24, m.f_black)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_color_override("font_color", TIER[tk]["col"] if tk != "basic" else m.pal["ink"])
	v.add_child(t)
	var sub: Label = m._label("%s 스킨" % TIER[tk]["name"], 13, m.f_bold)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate.a = 0.7
	v.add_child(sub)
	var d: Label = m._label(String(e.get("desc", "")), 15, m.f_regular)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var id := String(e.get("id", ""))
	v.add_child(_action(e, current(m.store) == id, is_owned(e)))
	var close: Control = m._ink("닫기", "", "ghost", func(): _detail.visible = false, 15)
	m._paint_button(close)
	v.add_child(close)
	_detail.visible = true


func _on_dim_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		_detail.visible = false


func _draw_detail() -> void:
	var ci := _detail_pv
	var e := _detail_e
	var u := 3.0
	var r := Rect2(Vector2.ZERO, (ci.size / u).floor() * u)
	_draw_stage(ci, r, tier_of(e), u)
	# 0.7초마다 앞 → 옆 → 뒤 → 반대 옆 으로 돈다
	var step := int(Time.get_ticks_msec() / 700) % 4
	var view: String = ["front", "side", "back", "side"][step]
	var flip := step == 3
	var hop := u if int(Time.get_ticks_msec() / 350) % 2 == 0 else 0.0
	var foot := Vector2(r.get_center().x, r.end.y - u * 9 - hop)
	var dot := u * 2.0  # 모든 스킨 같은 도트 크기
	ci.draw_rect(Rect2(Vector2(r.get_center().x - dot * 9, r.end.y - u * 9), Vector2(dot * 18, dot * 2)), Color(0, 0, 0, 0.35))
	var ia: Dictionary = Board.idle_anim(String(e.get("id", "")), Time.get_ticks_msec())
	foot += Vector2(ia["off"]) * dot
	_preview_puddle(ci, String(e.get("id", "")), Vector2(r.get_center().x, r.end.y - u * 2), 4.0)
	if not ia["hide"]:
		_draw_skin(ci, String(e.get("id", "")), view, flip, foot, dot)
	else:
		_draw_idle_only(ci, String(e.get("id", "")), view, flip, foot, dot)
	_preview_fx(ci, String(e.get("id", "")), foot, dot, u)


func _select(id: String) -> void:
	if _detail:
		_detail.visible = false
	m.store.set_setting("skin", id)
	m._apply_skin()
	refresh()
	m._toast("스킨을 바꿨어요")


func _buy(e: Dictionary) -> void:
	# TODO(BM): 다이아 결제가 생기면 purchase_skin_with_gems 가 true 를 돌려준다
	if m.wallet.purchase_skin_with_gems(String(e.get("id", "")), int(e.get("price", 0))):
		refresh()
		return
	m._toast("다이아 상점은 준비 중이에요")


func _watch_ad(e: Dictionary) -> void:
	var id := String(e.get("id", ""))
	m._toast("광고 보는 중…")
	# 보상(스킨 지급)은 시청 완료 콜백에서만
	var reward := func(): m.wallet.grant_skin(id, "ad")
	var done := func(ok):
		if ok:
			m._toast("스킨을 받았어요")
		else:
			m._toast("광고를 끝까지 봐야 받을 수 있어요")
		refresh()
	m.wallet.show_rewarded(self, done, reward)
