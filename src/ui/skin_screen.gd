# 스킨 고르기 화면 (제목 화면 → "스킨"). 격자 카드: 미리보기 · 이름 · 상태 · 버튼.
# 스킨 목록과 그림은 시각 세션이 만드는 src/game/skins.gd (Skins.LIST, get_skin, draw_preview) 를 쓴다.
# 그 파일이 아직 없으면 preload 대신 load 로 확인하고, 없으면 자리표시 카드만 보여 준다.
# 상태: 사용 중 / 보유(사용하기) / 잠김(다이아 N개 · 광고 보기 · 방 클리어 시)
# 과금은 아직 가짜: 다이아 구매는 "준비 중", 광고는 힌트 광고 stub 과 같은 방식 (hint_wallet.gd)
extends Control

const SKINS_PATH := "res://src/game/skins.gd"
const DEFAULT_SKIN := "default"
const Icons = preload("res://src/ui/icons.gd")

# Skins.LIST 가 아직 없을 때 화면 모양만 보이는 자리표시 (실제 목록 아님)
const PLACEHOLDER := [
	{"id": "default", "name": "기본 문어", "unlock": "free"},
	{"id": "_ph_gems", "name": "준비 중", "unlock": "gems", "price": 30},
	{"id": "_ph_ad", "name": "준비 중", "unlock": "ad"},
	{"id": "_ph_clear", "name": "준비 중", "unlock": "clear", "room": ""},
]

var m  # main.gd (글꼴·팔레트·버튼 도우미·저장·지갑을 빌려 쓴다)
var column: VBoxContainer
var grid: GridContainer
var note: Label
var _octo_tex: Texture2D


## skins.gd 스크립트 (없으면 null). 다른 화면(결과 창 마스코트)도 이걸 쓴다
static func skins_script():
	if ResourceLoader.exists(SKINS_PATH):
		return load(SKINS_PATH)
	return null


func setup(main_) -> void:
	m = main_
	_octo_tex = load("res://assets/sprites/octo_px/octo_front.png")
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
	var sk = skins_script()
	if sk != null:
		return sk.LIST
	return PLACEHOLDER


## 고른 스킨 id. 고른 적 없으면 목록 첫 스킨(Skins.LIST[0], 무료 기본)
static func current(store) -> String:
	var d := DEFAULT_SKIN
	var sk = skins_script()
	if sk != null and not sk.LIST.is_empty():
		d = String(sk.LIST[0]["id"])
	return String(store.get_setting("skin", d))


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


func refresh() -> void:
	for c in grid.get_children():
		c.queue_free()
	var placeholder := skins_script() == null
	note.text = "스킨 그림은 곧 들어와요. 지금은 자리만 보여요." if placeholder else ""
	note.visible = placeholder
	for e in entries():
		grid.add_child(_card(e, placeholder))


func _card(e: Dictionary, placeholder: bool) -> Control:
	var id := String(e.get("id", ""))
	var sel := current(m.store) == id
	var owned := is_owned(e)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box: StyleBox = m._card_box(m.pal["paper"], m.pal["red"] if sel else m.pal["blue"], m.pal["shade"], 14)
	box.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	# 미리보기
	var pv := Control.new()
	pv.custom_minimum_size = Vector2(0, 96)
	pv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pv.draw.connect(func(): _draw_preview(pv, e, owned, placeholder))
	v.add_child(pv)
	var name_l: Label = m._label(String(e.get("name", id)), 15, m.f_black)
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(name_l)
	var st: Label = m._label(_status_text(e, sel, owned), 13, m.f_bold)
	st.modulate.a = 0.7
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(st)
	v.add_child(_action(e, sel, owned, placeholder))
	return card


func _status_text(e: Dictionary, sel: bool, owned: bool) -> String:
	if sel:
		return "사용 중"
	if owned:
		return "보유"
	match String(e.get("unlock", "free")):
		"gems":
			return "다이아 %d개" % int(e.get("price", 0))
		"ad":
			return "광고 보면 받아요"
		"clear":
			var i := _room_index(e)
			return "%d번 방 깨면 열려요" % (i + 1) if i >= 0 else "방 깨면 열려요"
	return "잠김"


func _action(e: Dictionary, sel: bool, owned: bool, placeholder: bool) -> Control:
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
				b = m._ink("다이아로 사기", "", "blue", func(): _buy(e), 14)
			"ad":
				var ad: Dictionary = m.wallet.ad_status()
				b = m._ink("광고 보고 받기" if ad["ok"] else ad["why"], "", "blue", func(): _watch_ad(e), 14)
				b.disabled = not ad["ok"]
			_:
				b = m._ink("잠김", "", "paper", func(): pass, 14)
				b.disabled = true
	if placeholder and id.begins_with("_ph_"):
		b.disabled = true
	b.custom_minimum_size = Vector2(0, 40)
	m._paint_button(b)
	return b


func _select(id: String) -> void:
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


func _draw_preview(ci: Control, e: Dictionary, owned: bool, placeholder: bool) -> void:
	var c := ci.size / 2.0
	var sz := minf(ci.size.x, ci.size.y)
	# 바닥 타일 한 장 위에 세운다 (판과 같은 색)
	var floor_r := Rect2(c - Vector2(sz, sz) * 0.45, Vector2(sz, sz) * 0.9)
	ci.draw_rect(floor_r, Color("#3f3a30"))
	ci.draw_rect(floor_r, Color("#24403f"), false, 3.0)
	var sk = skins_script()
	if sk != null:
		sk.draw_preview(ci, String(e.get("id", "")), c, sz * 0.8, m.board._q() * 2.0)  # 판 도트의 2배 (카드에서 읽히게)
	elif _octo_tex:
		var th := sz * 0.62
		var tw := th * _octo_tex.get_width() / _octo_tex.get_height()
		var tint := Color.WHITE if String(e.get("id", "")) == DEFAULT_SKIN else Color(0.35, 0.4, 0.42)
		ci.draw_texture_rect(_octo_tex, Rect2(c - Vector2(tw, th) / 2.0, Vector2(tw, th)), false, tint)
	if not owned:
		# 잠김: 어둡게 덮고 자물쇠
		ci.draw_rect(floor_r, Color(0, 0, 0, 0.45))
		_lock(ci, c + Vector2(0, sz * 0.05), sz * 0.16)
	if placeholder and String(e.get("id", "")).begins_with("_ph_"):
		Icons.draw_bitmap(ci, ["..###..", ".#...#.", ".....#.", "....#..", "...#...", ".......", "...#..."], c - Vector2(0, sz * 0.18), 3.0, Color("#e8e4da"))


## 픽셀 자물쇠 (3px 도트)
func _lock(ci: Control, c: Vector2, _r: float) -> void:
	var rows := [".###.", "#...#", "#...#", "#####", "##.##", "##.##", "#####"]
	Icons.draw_bitmap(ci, rows, c, 3.0, Color("#ffd166"))
