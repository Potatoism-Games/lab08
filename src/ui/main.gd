# 화면 구성과 입력. 규칙은 src/core, 연출은 src/render 에 맡긴다.
# UI 방향 (docs/05-ART-AUDIO.md 4절): 판이 주인공. 글자 버튼 대신 큰 원형 버튼,
# 상태는 칩 세 개, 첫 화면은 키 아트 한 장 위에 로고.
# 문어 버전(실험체 08): 판은 F 픽셀 저녁 스타일(octo), UI는 Palette.make_ui 팔레트
# (타일 베이지 + 청록 벽 + 문어 빨강, 버튼 아래 딱딱한 그림자).
extends Control

const Rules = preload("res://src/core/rules.gd")
const Levels = preload("res://src/levels/index.gd")
const Session = preload("res://src/game/session.gd")
const Palette = preload("res://src/render/palette.gd")
const PixelArt = preload("res://src/render/pixel_art.gd")
const RisoArt = preload("res://src/render/riso_art.gd")
const Board = preload("res://src/render/board.gd")
const ArtView = preload("res://src/render/art_view.gd")
const Sfx = preload("res://src/audio/sfx.gd")
const SaveStore = preload("res://src/ui/save_store.gd")
const InkButton = preload("res://src/ui/ink_button.gd")
const HudBar = preload("res://src/ui/hud_bar.gd")
const LevelThumb = preload("res://src/ui/level_thumb.gd")
const Icons = preload("res://src/ui/icons.gd")
const PixelFrame = preload("res://src/ui/pixel_frame.gd")
const GuideArrows = preload("res://src/ui/guide_arrows.gd")
const Confetti = preload("res://src/ui/confetti.gd")
const Hints = preload("res://src/game/hints.gd")
const HintWallet = preload("res://src/ui/hint_wallet.gd")
const Story = preload("res://src/game/story.gd")
const Cutscene = preload("res://src/ui/cutscene.gd")
const TalkBox = preload("res://src/ui/talk_box.gd")
const SkinScreen = preload("res://src/ui/skin_screen.gd")

# 잡혔을 때 한마디. aide = 연구원, guard = 감시 카메라
const LINES := {
	"aide": ["\"어? 08번이 왜 수조 밖에 있지?\"", "\"바닥이 왜 이렇게 젖어 있어…\"", "\"수조 뚜껑 누가 안 닫았어!\""],
	"guard": ["삐— 움직임 감지. 경보등이 켜진다.", "\"관제실입니다. 복도에 뭔가 지나갔어요.\""],
}
const COL_MAX := 520.0
# 첫 화면 키 아트. 미대 버전 원본(keyart.jpg)은 남겨 두고 문어용 파일이 생기면 여기만 바꾼다
const KEYART := "res://assets/art/keyart_octo.png"

var levels: Array = Levels.all()
var session := Session.new()
var store := SaveStore.new()
var wallet  # HintWallet: 힌트 토큰·광고·다이아 자리 (docs/octopus/03-HINTS.md)
var hint_panel: Control
var hint_box: VBoxContainer
var _hint_until := -1  # 1단계 힌트 표시를 지울 이동 수
# 힌트 권하기: 오래 멈춰 있거나 같은 방에서 여러 번 실패하면 힌트 버튼을 흔든다
const HINT_IDLE_SEC := 30.0
const HINT_FAILS := 2
const HINT_NUDGE_EVERY := 4.0
var hint_btn: InkButton
var _idle_t := 0.0
var _room_fails := 0
var _fails_room := -1
var _nudge_t := 0.0
var sfx: Node
var pal: Dictionary
var theme_mode := "auto"
var sound_on := true
var show_pad := false
var aiming := false

var f_regular: Font
var f_bold: Font
var f_black: Font

var bg: ColorRect
var grain: TextureRect
var title_screen: Control
var game_screen: Control
var rooms_screen: Control
var column: VBoxContainer
# 게임 화면
var floor_badge: InkButton
var room_label: Label
var room_sub: Label
var hud: HudBar
var board: Board
var swipe_hint: Label
var guide_ov: GuideArrows  # 다음 행동 안내 화살표 (레벨의 "guide": 풀이와 같은 행동 문자열)
var _guide: Array[int] = []  # 이 방의 안내 행동 (Rules.parse_path, 먹물은 5~8)
var _acts: Array[int] = []   # 이 방에서 실제로 한 행동 (되돌리기와 같이 줄어든다)
var _guide_k := -1           # 지금 안내 중인 칸 번호 (바뀌면 화살표를 다시 띄운다)
var _guide_override = null   # 개발용 --guide=… (레벨 값 대신)
var _pulse_t := 0.0
var pad_box: GridContainer
var undo_btn: InkButton
var wait_btn: InkButton
var throw_btn: InkButton
var tip_card: PanelContainer
var tip_text: Label
var toast: Label
var toast_tw: Tween
# 덧창
var overlay: Control
var ov_card: PanelContainer
var ov_stamp: Label
var ov_title: Label
var ov_line: Label
var ov_art: ArtView
var ov_stars: Control
var ov_main: InkButton
var ov_alt: InkButton
var menu: Control
var menu_box: VBoxContainer
# 첫 화면
var continue_btn: InkButton
var title_settings: HBoxContainer
var title_fade: Gradient
var title_logo: Label
var skin_screen: SkinScreen
var rooms_list: VBoxContainer

var _want_h := 0.0
var _want_w := 0.0
var _replay_gen := 0
var _overlay_gen := 0
var _px := PixelArt.new()
var _ri := RisoArt.new()
var _stars_shown := 0
var _stars_got := 0
var confetti: Control  # 클리어 꽃가루 (결과 창 맨 위)
var _perfect_t := -100.0  # 별 3개를 다 찍은 시각 (마스코트 점프)
var _pulse_tw: Tween  # "다음 방" 버튼 숨쉬기
var _mascot: Texture2D
var _star_t: Array[float] = [0.0, 0.0, 0.0]  # 별마다 찍힌 시각 (쾅 애니메이션)
var vibrate_on := true
var cutscene: Cutscene
var talk_box: TalkBox
var _no_story := false     # 개발용 실행(--level 등)에서는 인트로·대화창을 띄우지 않는다 (--story/--talk로 보기)
var _talk_override = null  # 개발용 --talk=줄1|줄2


func _ready() -> void:
	sound_on = store.get_setting("sound", true)
	theme_mode = store.get_setting("theme", "auto")
	show_pad = store.get_setting("pad", false)
	vibrate_on = store.get_setting("vibrate", true)
	sfx = Sfx.new()
	sfx.enabled = sound_on
	add_child(sfx)
	_make_fonts()
	pal = Palette.make_ui(_is_dark())
	_build()
	_build_story()
	_apply_theme()
	resized.connect(_layout)
	_layout()
	_show_title()
	_handle_cmdline.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and theme_mode == "auto" and pal and pal["dark"] != DisplayServer.is_dark_mode():
		_apply_theme()


# ---------- 글꼴과 색 ----------

## 문어 버전: 갈무리9 픽셀 글꼴 (SIL OFL 1.1, assets/fonts/Galmuri9-LICENSE.md).
## 굵기 차이 없이 한 벌. 없는 글자는 Noto로
func _make_fonts() -> void:
	var noto: FontFile = load("res://assets/fonts/NotoSansKR-VF.ttf")
	var px: FontFile = load("res://assets/fonts/Galmuri9.ttf")
	px.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	px.hinting = TextServer.HINTING_NONE
	px.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	px.fallbacks = [noto]
	f_regular = px
	f_bold = px
	f_black = px


## 픽셀 글꼴 크기: 5 단위로 맞춰 글자 픽셀이 고르게 (최소 15)
static func _fs(sz: int) -> int:
	return maxi(15, roundi(sz / 5.0) * 5)


static func _weight(base: Font, tag: int, w: int) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = base
	fv.variation_opentype = {tag: w}
	return fv


## 테마는 어두운 쪽으로 고정 (2026-12-01 사용자 결정: 라이트·다크 구분 없이 밤 연구소 하나로)
func _is_dark() -> bool:
	return true


## 카드: 계단 모서리 픽셀 상자. border 가 빨강(강조)이면 테두리를 빨강으로, 아니면 어두운 그림자 색
func _card_box(fill: Color, border: Color, _shadow: Color, _radius := 18) -> StyleBox:
	var edge: Color = pal["red"] if border == pal["red"] else pal["shade"]
	return PixelFrame.box(fill, edge, 2, 1, true, 18).duplicate()


## 판은 항상 문어 픽셀 스타일(octo). UI는 그 위에 맞춘 make_ui 팔레트
## 판 그림은 라이트·다크와 상관없이 늘 어두운(밤) 팔레트로 고정 (2026-12-01 사용자 결정)
func _apply_board_style() -> void:
	board.pal = Palette.make(true, "octo")
	board.font = f_bold
	board.set_style("octo")
	if ov_art:
		ov_art.pal = board.pal
	_apply_skin()


## 고른 스킨을 판에 적용 (board.skin 은 시각 세션이 만든다. 아직 없으면 저장만)
func _apply_skin() -> void:
	if board and "skin" in board:
		board.skin = SkinScreen.current(store)
		board.queue_redraw()


func _apply_theme() -> void:
	pal = Palette.make_ui(_is_dark())
	var th := Theme.new()
	th.default_font = f_regular
	th.default_font_size = 15
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	th.set_color("font_color", "Label", pal["ink"])
	th.set_stylebox("panel", "PanelContainer", _card_box(pal["paper"], pal["blue"], pal["shade"]))
	var sb_v := StyleBoxFlat.new()
	sb_v.bg_color = Color(pal["blue"], 0.35)
	th.set_stylebox("grabber", "VScrollBar", sb_v)
	th.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	theme = th
	bg.color = pal["bg"] if pal["dark"] else pal["paper"]
	grain.modulate = Color(pal["ink"], 0.05)
	RenderingServer.set_default_clear_color(bg.color)
	_apply_board_style()
	hud.pal = pal
	hud.font = f_regular
	hud.font_bold = f_black
	ov_art.pal = board.pal
	for b in _all_ink_buttons(self):
		_paint_button(b)
	toast.add_theme_stylebox_override("normal", _pill(pal["shade"] if not pal["dark"] else pal["blue"]))
	toast.add_theme_color_override("font_color", pal["on_fill"])
	_style_title()
	_style_tip()
	_update_hud()
	_refresh_settings()
	_style_story()
	queue_redraw()


func _pill(col: Color) -> StyleBox:
	var sb: StyleBoxTexture = PixelFrame.box(col, pal["shade"], 1, 1, false, 10).duplicate()
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	return sb


func _all_ink_buttons(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is InkButton:
			out.append(c)
		out.append_array(_all_ink_buttons(c))
	return out


## 버튼 역할(meta "role")에 따라 잉크를 입힌다
func _paint_button(b: InkButton) -> void:
	var role: String = b.get_meta("role", "primary")
	var light: Color = pal["on_fill"]
	b.font = f_bold
	b.outline = Color(0, 0, 0, 0)
	b.edge = pal["shade"]
	match role:
		"primary":
			b.fill = pal["red"]
			b.shade = pal["shade"]
			b.fg = light
		"blue":
			b.fill = pal["blue"]
			b.shade = pal["shade"]
			b.fg = light
		"paper":
			b.fill = pal["paper"]
			b.shade = pal["shade"]
			b.fg = pal["blue"] if not pal["dark"] else pal["ink"]
			b.outline = pal["blue"]
		"badge":
			b.fill = pal["blue"]
			b.shade = pal["shade"]
			b.fg = light
			b.font = f_black
		"ghost":
			b.fill = Color(pal["paper"], 0.0)
			b.shade = Color(0, 0, 0, 0)
			b.fg = pal["blue"] if not pal["dark"] else pal["ink"]
	b.update_minimum_size()
	b.queue_redraw()


# ---------- 만들기 도우미 ----------

func _label(text: String, sz := 15, f: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", _fs(sz))
	if f:
		l.add_theme_font_override("font", f)
	return l


func _ink(text: String, icon: String, role: String, cb: Callable, fs := 17, icon_size := 22.0) -> InkButton:
	var b := InkButton.new()
	b.text = text
	b.icon_name = icon
	b.font_size = _fs(fs)
	b.icon_size = icon_size
	b.font = f_bold
	b.set_meta("role", role)
	b.pressed.connect(func():
		sfx.play("tap")
		cb.call())
	return b


func _round(icon: String, label: String, role: String, cb: Callable, r := 30.0) -> InkButton:
	var b := _ink(label, icon, role, cb, 13, r)
	b.is_round = true
	b.label_below = label != ""
	return b


func _full(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0


func _gap(h: float, w := 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _build() -> void:
	bg = ColorRect.new()
	_full(bg)
	add_child(bg)
	grain = TextureRect.new()
	grain.texture = _ri.grain()
	grain.stretch_mode = TextureRect.STRETCH_TILE
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(grain)
	add_child(grain)

	_build_title()
	_build_game()
	_build_rooms()
	skin_screen = SkinScreen.new()
	_full(skin_screen)
	add_child(skin_screen)
	skin_screen.setup(self)
	skin_screen.visible = false
	_build_overlay()
	_build_menu()
	wallet = HintWallet.new(store)
	if not store.readonly and wallet.claim_daily():
		_after(1500, func(): _toast("오늘의 공짜 힌트 +1"))
	_build_hint_panel()

	toast = Label.new()
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_override("font", f_bold)
	toast.add_theme_font_size_override("font_size", 15)
	toast.modulate.a = 0.0
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast)


# ---------- 첫 화면: 키 아트 + 로고 ----------

func _build_title() -> void:
	title_screen = Control.new()
	_full(title_screen)
	add_child(title_screen)
	var art := TextureRect.new()
	art.texture = load(KEYART)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_full(art)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_screen.add_child(art)
	# 아래쪽을 바탕색으로 덮어 버튼이 읽히게 (색은 _style_title 에서 테마마다)
	var fade := TextureRect.new()
	title_fade = Gradient.new()
	var gt := GradientTexture2D.new()
	gt.gradient = title_fade
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	fade.texture = gt
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.anchor_left = 0
	fade.anchor_right = 1
	fade.anchor_top = 0.55
	fade.anchor_bottom = 1
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_screen.add_child(fade)

	var v := VBoxContainer.new()
	v.name = "TitleColumn"
	v.add_theme_constant_override("separation", 2)
	title_screen.add_child(v)
	title_logo = _label("실험체 08", 70, f_black)
	title_logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_logo.add_theme_constant_override("shadow_offset_y", 5)
	title_logo.add_theme_constant_override("shadow_offset_x", 5)
	title_logo.add_theme_constant_override("shadow_outline_size", 0)
	v.add_child(title_logo)
	# 제목을 7번 연달아 톡 = 개발자 모드 켜기/끄기 (스킨 전부 열림)
	title_logo.mouse_filter = Control.MOUSE_FILTER_STOP
	title_logo.gui_input.connect(_on_title_tap)

	var bottom := VBoxContainer.new()
	bottom.name = "TitleBottom"
	bottom.add_theme_constant_override("separation", 12)
	title_screen.add_child(bottom)
	continue_btn = _ink("시작하기", "play", "primary", func(): _start(_last_room()), 20, 20)
	continue_btn.custom_minimum_size = Vector2(0, 62)
	bottom.add_child(continue_btn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bottom.add_child(row)
	var rooms_btn := _ink("방 고르기", "grid", "paper", _show_rooms, 17, 18)
	rooms_btn.custom_minimum_size = Vector2(0, 54)
	rooms_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rooms_btn)
	var skins_btn := _ink("스킨", "", "paper", _show_skins, 17, 18)
	skins_btn.custom_minimum_size = Vector2(110, 54)
	row.add_child(skins_btn)
	title_settings = HBoxContainer.new()
	title_settings.alignment = BoxContainer.ALIGNMENT_CENTER
	title_settings.add_theme_constant_override("separation", 8)
	bottom.add_child(title_settings)


func _style_title() -> void:
	if title_fade == null:
		return
	# 키 아트가 저녁 실험실이라 라이트 테마에서도 어두운 바닥색으로 덮는다
	var b: Color = Palette.OCTO_UI_DARK["bg"]
	title_fade.set_color(0, Color(b, 0.0))
	title_fade.set_color(1, Color(b, 0.97))
	title_logo.add_theme_color_override("font_color", pal["on_fill"])
	title_logo.add_theme_color_override("font_shadow_color", pal["red"])


func _refresh_settings() -> void:
	if title_settings == null:
		return
	for c in title_settings.get_children():
		c.queue_free()
	for item in _setting_items():
		var b := _ink(item[0], "", "paper", item[1], 13)
		b.custom_minimum_size = Vector2(0, 42)
		title_settings.add_child(b)
		_paint_button(b)
	if menu_box and menu.visible:
		_fill_menu()


func _setting_items() -> Array:
	return [
		["소리 " + ("켬" if sound_on else "끔"), _toggle_sound],
	]


# ---------- 게임 화면 ----------

func _build_game() -> void:
	game_screen = Control.new()
	_full(game_screen)
	add_child(game_screen)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	game_screen.add_child(column)

	# 머리: 층 도장 + 방 이름 + 아이콘
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	column.add_child(head)
	floor_badge = _round("", "", "badge", func(): pass, 24.0)
	floor_badge.font_size = 15
	floor_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(floor_badge)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -4)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(names)
	room_label = _label("", 26, f_black)
	room_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(room_label)
	room_sub = _label("", 13, f_bold)
	room_sub.modulate.a = 0.6
	names.add_child(room_sub)
	hint_btn = _round("hint", "", "paper", func(): _show_hint(), 20.0)
	head.add_child(hint_btn)
	head.add_child(_round("help", "", "paper", func(): _show_tip(), 20.0))
	head.add_child(_round("menu", "", "paper", _show_menu, 20.0))

	hud = HudBar.new()
	column.add_child(hud)

	# 판 + 팁 카드
	var stage := Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(0, 260)
	column.add_child(stage)
	board = Board.new()
	board.sfx = sfx
	_full(board)
	board.swiped.connect(_act)
	board.tapped.connect(func(): _act(Rules.WAIT))
	stage.add_child(board)
	guide_ov = GuideArrows.new()
	guide_ov.visible = false
	_full(guide_ov)
	stage.add_child(guide_ov)
	_build_tip(stage)

	swipe_hint = _label("밀어서 이동 · 톡 치면 대기", 12, f_bold)
	swipe_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	swipe_hint.modulate.a = 0.5
	column.add_child(swipe_hint)

	# 아래: 원형 버튼 줄 (+ 선택: 방향 버튼)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 16)
	column.add_child(bar)
	pad_box = GridContainer.new()
	pad_box.columns = 3
	pad_box.add_theme_constant_override("h_separation", 2)
	pad_box.add_theme_constant_override("v_separation", 2)
	for item in [["", -1], ["up", 0], ["", -1], ["left", 3], ["", -1], ["right", 1], ["", -1], ["down", 2], ["", -1]]:
		if item[1] < 0:
			pad_box.add_child(_gap(34, 34))
		else:
			var a: int = item[1]
			pad_box.add_child(_round(item[0], "", "paper", func(): _act(a), 16.0))
	bar.add_child(pad_box)
	undo_btn = _round("undo", "되돌리기", "paper", _undo, 27.0)
	# 대기는 판을 톡 치면 된다. 버튼은 작게 남겨 둔다 (마우스·찾는 사람용)
	wait_btn = _round("wait", "대기", "paper", func(): _act(Rules.WAIT), 22.0)
	throw_btn = _round("ink", "먹물", "primary", func(): _set_aim(not aiming), 27.0)
	var restart_btn := _round("restart", "다시", "paper", _restart, 27.0)
	bar.add_child(undo_btn)
	bar.add_child(wait_btn)
	bar.add_child(throw_btn)
	bar.add_child(restart_btn)


func _build_tip(stage: Control) -> void:
	tip_card = PanelContainer.new()
	tip_card.anchor_left = 0
	tip_card.anchor_right = 1
	tip_card.anchor_top = 1
	tip_card.anchor_bottom = 1
	tip_card.offset_left = 6
	tip_card.offset_right = -10
	tip_card.offset_top = 0
	tip_card.offset_bottom = -8
	tip_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tip_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	stage.add_child(tip_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_card.add_child(v)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	var tag := _label("TIP", 13, f_black)
	tag.set_meta("tag", true)
	h.add_child(tag)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sp)
	var ok := _label("탭해서 닫기", 12, f_bold)
	ok.modulate.a = 0.5
	h.add_child(ok)
	tip_text = _label("", 15, f_regular)
	tip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tip_text)
	tip_card.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			tip_card.visible = false)


func _style_tip() -> void:
	if tip_card == null:
		return
	tip_card.add_theme_stylebox_override("panel", _card_box(pal["paper"], pal["blue"], pal["shade"], 14))
	for c in tip_card.get_child(0).get_child(0).get_children():
		if c is Label and c.has_meta("tag"):
			c.add_theme_color_override("font_color", pal["red"])


func _show_tip() -> void:
	tip_card.visible = true
	tip_card.modulate.a = 0.0
	create_tween().tween_property(tip_card, "modulate:a", 1.0, 0.2)


# ---------- 방 고르기: 구역별 카드 ----------

func _build_rooms() -> void:
	rooms_screen = Control.new()
	_full(rooms_screen)
	add_child(rooms_screen)
	var v := VBoxContainer.new()
	v.name = "RoomsColumn"
	v.add_theme_constant_override("separation", 14)
	rooms_screen.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	head.add_child(_round("left", "", "paper", _show_title, 20.0))
	var t := _label("지하 지도", 28, f_black)
	head.add_child(t)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	rooms_list = VBoxContainer.new()
	rooms_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_list.add_theme_constant_override("separation", 10)
	scroll.add_child(rooms_list)


func _fill_rooms() -> void:
	for c in rooms_list.get_children():
		c.queue_free()
	var by_floor := {}
	var order: Array = []
	for i in levels.size():
		var fl: String = levels[i]["floor"]
		if not by_floor.has(fl):
			by_floor[fl] = []
			order.append(fl)
		by_floor[fl].append(i)
	for fl in order:
		var fh := HBoxContainer.new()
		fh.add_theme_constant_override("separation", 10)
		rooms_list.add_child(fh)
		var badge := _round("", "", "badge", func(): pass, 17.0)
		badge.text = String(fl)
		badge.font_size = 15
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fh.add_child(badge)
		_paint_button(badge)
		var fl_label := _label("%s 구역" % fl, 17, f_black)
		fl_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fh.add_child(fl_label)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		rooms_list.add_child(grid)
		for i in by_floor[fl]:
			var card := _room_card(i)
			grid.add_child(card)
			# 카드 등장: 차례로 톡톡 튀어나온다
			card.modulate.a = 0.0
			card.scale = Vector2(0.8, 0.8)
			var delay: float = 0.05 + i * 0.035
			card.resized.connect(func(): card.pivot_offset = card.size / 2)
			var tw := create_tween().set_parallel()
			tw.tween_property(card, "modulate:a", 1.0, 0.15).set_delay(delay)
			tw.tween_property(card, "scale", Vector2.ONE, 0.32).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if i < 8:
				tw.tween_callback(func(): sfx.play("card")).set_delay(delay)
		rooms_list.add_child(_gap(6))


func _room_card(i: int) -> Control:
	var d: Dictionary = levels[i]
	var st := store.best(d["id"])
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cur_i := _last_room()
	var box := _card_box(pal["paper"], pal["red"] if i == cur_i else pal["blue"], pal["shade"], 14)
	box.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", box)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var thumb := LevelThumb.new()
	thumb.custom_minimum_size = Vector2(0, 84)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb.setup(Rules.parse_level(d), Palette.make(pal["dark"], "octo"))
	v.add_child(thumb)
	var t := _label("%d. %s" % [i + 1, d["title"]], 15, f_black)
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var stars := Control.new()
	stars.custom_minimum_size = Vector2(0, 16)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars.draw.connect(func():
		for k in 3:
			Icons.draw_star(stars, Vector2(10 + k * 24, 8), 9.0, pal["yellow"] if k < st else Color(pal["blue"], 0.2)))
	v.add_child(stars)
	card.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			sfx.play("tap")
			_start(i))
	return card


# ---------- 결과 창 ----------

func _dim() -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.1, 0.11, 0.62)
	_full(dim)
	return dim


func _build_overlay() -> void:
	overlay = Control.new()
	_full(overlay)
	overlay.visible = false
	add_child(overlay)
	overlay.add_child(_dim())
	var center := CenterContainer.new()
	_full(center)
	overlay.add_child(center)
	ov_card = PanelContainer.new()
	ov_card.custom_minimum_size = Vector2(330, 0)
	center.add_child(ov_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	ov_card.add_child(v)
	ov_stamp = _label("", 44, f_black)
	ov_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov_stamp.add_theme_constant_override("shadow_offset_x", 4)
	ov_stamp.add_theme_constant_override("shadow_offset_y", 4)
	ov_stamp.add_theme_constant_override("shadow_outline_size", 0)
	v.add_child(ov_stamp)
	ov_title = _label("", 17, f_black)
	ov_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ov_title)
	ov_line = _label("", 14, f_regular)
	ov_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ov_line.modulate.a = 0.75
	v.add_child(ov_line)
	ov_art = ArtView.new()
	ov_art.custom_minimum_size = Vector2(280, 230)
	v.add_child(ov_art)
	ov_stars = Control.new()
	ov_stars.custom_minimum_size = Vector2(0, 54)
	ov_stars.draw.connect(_draw_ov_stars)
	v.add_child(ov_stars)
	ov_main = _ink("", "", "primary", func(): pass, 18)
	ov_main.custom_minimum_size = Vector2(0, 58)
	ov_alt = _ink("", "", "paper", func(): pass, 16)
	ov_alt.custom_minimum_size = Vector2(0, 50)
	v.add_child(ov_main)
	v.add_child(ov_alt)
	confetti = Confetti.new()
	overlay.add_child(confetti)
	_mascot = load("res://assets/sprites/octo/octo_front.png")


func _draw_ov_stars() -> void:
	var w := ov_stars.size.x
	var now := Time.get_ticks_msec() / 1000.0
	for k in 3:
		var c := Vector2(w / 2 + (k - 1) * 60, 27)
		Icons.draw_star(ov_stars, c + Vector2(3, 4), 23.0, Color(pal["shade"], 0.35))
		if k >= _stars_shown:
			continue
		var got := k < _stars_got
		if not got:
			Icons.draw_star(ov_stars, c, 23.0, Color(pal["blue"], 0.3))
			continue
		# 마지막(세 번째) 별은 더 크게 찍힌다
		var big := 1.25 if k == 2 else 1.0
		# 쾅: 크게 떠 있다가 0.14초 만에 내려 찍히고, 찍힌 자리에서 고리가 퍼진다
		var u := clampf((now - _star_t[k]) / 0.14, 0.0, 1.0)
		var ring := clampf((now - _star_t[k] - 0.14) / 0.35, 0.0, 1.0)
		if ring > 0.0 and ring < 1.0:
			ov_stars.draw_arc(c, 23.0 + ring * 26.0, 0, TAU, 32, Color(pal["yellow"], 1.0 - ring), 4.0 * (1.0 - ring) + 1.0, true)
		var col: Color = pal["yellow"]
		col.a = minf(1.0, u * 3.0)
		Icons.draw_star(ov_stars, c, 23.0 * big * lerpf(2.6, 1.0, u * u), col)
	# 마스코트: 별 옆에서 통통 튄다. 별 3개면 높이 뛰며 빙글
	if _mascot and _stars_got > 0 and _stars_shown > 0:
		# 판과 같은 도트 크기(판 도트의 정수 배), 통통·회전도 도트·90도 계단으로
		var dot: float = board._q() if board else 1.5
		var hop := roundf(absf(sin(now * 7.0)) * 3.0) * dot
		var spin := 0.0
		var pt := now - _perfect_t
		if pt >= 0.0 and pt < 0.7:
			hop = roundf(sin(pt / 0.7 * PI) * 20.0 / dot) * dot
			spin = snappedf(pt / 0.7 * TAU, PI / 2.0)
		var mc := (Vector2(w / 2 + 128, 30 - hop) / dot).round() * dot
		var ms := 40.0
		ov_stars.draw_set_transform(mc, spin, Vector2.ONE)
		var sk = SkinScreen.skins_script()
		if sk != null:
			sk.draw_preview(ov_stars, SkinScreen.current(store), Vector2.ZERO, ms, dot)  # 고른 스킨으로
		else:
			ov_stars.draw_texture_rect(_mascot, Rect2(Vector2(-ms / 2, -ms / 2), Vector2(ms, ms * _mascot.get_height() / _mascot.get_width())), false)
		ov_stars.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------- 메뉴 (일시정지) ----------

# ---------- 힌트 ----------

## 오래 멈춰 있거나(30초) 이 방에서 두 번 넘게 실패하면 힌트 버튼을 4초마다 흔든다
func _hint_nudge(delta: float) -> void:
	if hint_btn == null or session.cur == null:
		return
	var busy: bool = overlay.visible or menu.visible or (hint_panel and hint_panel.visible) or session.cur.status != "play"
	if not busy:
		_idle_t += delta
	var want := not busy and (_idle_t >= HINT_IDLE_SEC or _room_fails >= HINT_FAILS)
	if not want:
		_nudge_t = 0.0
		return
	_nudge_t -= delta
	if _nudge_t > 0.0:
		return
	_nudge_t = HINT_NUDGE_EVERY
	hint_btn.pivot_offset = hint_btn.size / 2
	var tw := create_tween()
	for r in [0.35, -0.3, 0.22, -0.14, 0.0]:
		tw.tween_property(hint_btn, "rotation", r, 0.07)
	var sc := create_tween()
	sc.tween_property(hint_btn, "scale", Vector2(1.2, 1.2), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sc.tween_property(hint_btn, "scale", Vector2.ONE, 0.25)
	sfx.play("tap", 2)

func _build_hint_panel() -> void:
	hint_panel = Control.new()
	_full(hint_panel)
	hint_panel.visible = false
	add_child(hint_panel)
	var dim := _dim()
	dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			hint_panel.visible = false)
	hint_panel.add_child(dim)
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(310, 0)
	center.add_child(card)
	hint_box = VBoxContainer.new()
	hint_box.add_theme_constant_override("separation", 10)
	card.add_child(hint_box)


## 힌트 창. 지금 자리에서 솔버로 길을 찾는다. 막혔으면 몇 번 되돌리면 되는지 (무료)
func _show_hint() -> void:
	if session.cur == null or session.cur.status != "play" or overlay.visible:
		return
	_idle_t = 0.0
	_room_fails = 0
	for c in hint_box.get_children():
		c.queue_free()
	var t := _label("힌트", 24, f_black)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_box.add_child(t)
	var have := _label("힌트 %d개" % wallet.count(), 14, f_bold)
	have.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	have.modulate.a = 0.75
	hint_box.add_child(have)
	var p := Hints.plan(session.level, session.cur)
	var buttons: Array = []
	if not p["ok"]:
		var back := Hints.undo_to_solvable(session.level, session.hist)
		var msg := _label("여기선 못 빠져나가요.", 15, f_regular)
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint_box.add_child(msg)
		if back > 0:
			buttons.append(_ink("%d번 되돌리기 · 무료" % back, "undo", "primary", func():
				hint_panel.visible = false
				for k in back:
					_undo(), 16, 18))
		buttons.append(_ink("처음부터 다시", "restart", "paper", func():
			hint_panel.visible = false
			_restart(), 15))
	else:
		var path: Array = p["path"]
		var n1 := _ink("살짝 힌트  · 1개", "hint", "primary", func(): _use_hint(1, path), 16, 18)
		n1.disabled = wallet.count() < 1
		buttons.append(n1)
		var n2 := _ink("세 걸음 알려 주기  · 2개", "next", "paper", func(): _use_hint(2, path), 15)
		n2.disabled = wallet.count() < 2
		buttons.append(n2)
		if wallet.count() < 2:
			var ad: Dictionary = wallet.ad_status()
			var ad_text: String = "광고 보고 +1" if ad["ok"] else "광고 · " + String(ad["why"])
			var ab := _ink(ad_text, "play", "paper", func():
				wallet.show_rewarded(self, func(ok):
					if ok:
						_toast("힌트 +1")
						_show_hint()), 15)
			ab.disabled = not ad["ok"]
			buttons.append(ab)
			var gb := _ink("다이아 (준비 중)", "", "ghost", func(): pass, 14)
			gb.disabled = true
			buttons.append(gb)
	buttons.append(_ink("닫기", "close", "ghost", func(): hint_panel.visible = false, 14))
	for b in buttons:
		b.custom_minimum_size = Vector2(0, 48)
		hint_box.add_child(b)
	for b in _all_ink_buttons(hint_box):
		_paint_button(b)
	hint_panel.visible = true


## 힌트 쓰기. 1 = "어디로?" (목표 칸과 할 일), 2 = 다음 3수를 화살표로
func _use_hint(tier: int, path: Array) -> void:
	if not wallet.spend(tier):
		return
	hint_panel.visible = false
	var s = session.cur
	if tier == 1:
		var wp := Hints.waypoint(session.level, s, path)
		board.hint = wp
		_hint_until = s.moves + int(wp["steps"]) + 1
		board.queue_redraw()
	else:
		board.hint = {}
		_guide = _acts.duplicate()
		for k in mini(3, path.size()):
			_guide.append(int(path[k]))
		_guide_k = -1
		_update_guide()
	sfx.play("star", 0)


func _build_menu() -> void:
	menu = Control.new()
	_full(menu)
	menu.visible = false
	add_child(menu)
	var dim := _dim()
	dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			menu.visible = false)
	menu.add_child(dim)
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(300, 0)
	center.add_child(card)
	menu_box = VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 10)
	card.add_child(menu_box)


func _fill_menu() -> void:
	for c in menu_box.get_children():
		c.queue_free()
	var t := _label("잠깐 멈춤", 24, f_black)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_box.add_child(t)
	var items: Array = [
		_ink("계속하기", "play", "primary", func(): menu.visible = false, 17, 18),
		_ink("방 고르기", "grid", "paper", func():
			menu.visible = false
			_show_rooms(), 16, 18),
		_ink("첫 화면", "", "paper", func():
			menu.visible = false
			_show_title(), 16),
		_ink("처음 이야기 다시 보기", "", "paper", func():
			menu.visible = false
			cutscene.play(Story.INTRO), 16),
	]
	for b in items:
		b.custom_minimum_size = Vector2(0, 52)
		menu_box.add_child(b)
	menu_box.add_child(_gap(4))
	var settings: Array = _setting_items()
	settings.append(["방향 버튼 " + ("보임" if show_pad else "숨김"), _toggle_pad])
	settings.append(["진동 " + ("켬" if vibrate_on else "끔"), _toggle_vibrate])
	for item in settings:
		var b2 := _ink(item[0], "", "ghost", item[1], 15)
		b2.custom_minimum_size = Vector2(0, 38)
		menu_box.add_child(b2)
	for b in _all_ink_buttons(menu_box):
		_paint_button(b)


func _show_menu() -> void:
	_fill_menu()
	menu.visible = true


# ---------- 배치 ----------

func _layout() -> void:
	var margin := 16.0
	var top := margin
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x > 0 and safe.position.y > 0 and DisplayServer.window_get_size().y > 0:
		top += safe.position.y * size.y / DisplayServer.window_get_size().y
	var w := minf(size.x - margin * 2, COL_MAX)
	var x := floorf((size.x - w) / 2)
	_want_h = size.y - top - margin
	_want_w = w
	column.position = Vector2(x, top)
	column.size = Vector2(w, _want_h)
	var tc: Control = title_screen.get_node("TitleColumn")
	tc.position = Vector2(x, size.y * 0.07)  # 부제가 빠진 만큼 로고를 조금 내려 키 아트 윗부분 빈 곳 가운데에
	tc.size = Vector2(w, 0)
	var tb: Control = title_screen.get_node("TitleBottom")
	tb.size = Vector2(minf(w, 360), 0)
	tb.position = Vector2(floorf((size.x - tb.size.x) / 2), size.y - 196 - margin)
	var rc: Control = rooms_screen.get_node("RoomsColumn")
	rc.position = Vector2(x, top)
	rc.size = Vector2(w, _want_h)
	if skin_screen:
		skin_screen.layout(Vector2(x, top), Vector2(w, _want_h))


func _process(delta: float) -> void:
	if overlay and overlay.visible and ov_stars.visible:
		ov_stars.queue_redraw()
	if game_screen and game_screen.visible and guide_ov:
		_update_guide()
		_hint_nudge(delta)
		if throw_btn.get_meta("pulse", false):
			_pulse_t += delta
			var p := absf(sin(_pulse_t * 4.0))
			throw_btn.pivot_offset = throw_btn.size / 2
			throw_btn.scale = Vector2.ONE * (1.0 + 0.12 * p)
			throw_btn.modulate = Color(1.0 + 0.35 * p, 1.0 + 0.35 * p, 1.0 + 0.35 * p)
	# 자동 줄바꿈 라벨 때문에 열이 커지면 다시 맞춘다
	var want := Vector2(_want_w, _want_h)
	if column and _want_h > 0 and not column.size.is_equal_approx(want):
		column.size = want
		var rc: Control = rooms_screen.get_node("RoomsColumn")
		rc.size = want


# ---------- 화면 전환 ----------

func _show_only(c: Control) -> void:
	var was := c.visible
	for s in [title_screen, game_screen, rooms_screen, skin_screen]:
		s.visible = s == c
	if not was:
		# 화면 전환: 살짝 아래에서 올라오며 나타남
		c.modulate.a = 0.0
		c.position.y = 14
		var tw := create_tween().set_parallel()
		tw.tween_property(c, "modulate:a", 1.0, 0.18)
		tw.tween_property(c, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	overlay.visible = false
	menu.visible = false


## 저장된 마지막 방 번호. 방 목록이 줄었을 때(예: 미대 방 제거) 범위 밖이면 0
func _last_room() -> int:
	var i := int(store.get_setting("last", 0))
	return i if i >= 0 and i < levels.size() else 0


func _show_title() -> void:
	_set_aim(false)
	_overlay_gen += 1
	_show_only(title_screen)
	var last := _last_room()
	continue_btn.set_text("이어하기 · %d. %s" % [last + 1, levels[last]["title"]] if last > 0 else "시작하기")
	_refresh_settings()


func _show_skins() -> void:
	_overlay_gen += 1
	skin_screen.refresh()
	_show_only(skin_screen)


func _show_rooms() -> void:
	_overlay_gen += 1
	_fill_rooms()
	_show_only(rooms_screen)


func _start(i: int) -> void:
	# 새 게임(첫 방, 인트로를 아직 안 봄)이면 이야기 컷부터
	if i == 0 and not _no_story and not store.get_setting("intro_seen", false):
		cutscene.play(Story.INTRO, func():
			store.set_setting("intro_seen", true)
			_start(0))
		return
	_show_only(game_screen)
	_load(clampi(i, 0, levels.size() - 1))


func _load(i: int) -> void:
	_set_aim(false)
	_idle_t = 0.0
	if i != _fails_room:  # 다른 방으로 가면 실패 횟수를 새로 센다 (다시 하기는 이어서 셈)
		_room_fails = 0
		_fails_room = i
	if board:
		board.hint = {}
	if hint_panel:
		hint_panel.visible = false
	_overlay_gen += 1
	_replay_gen += 1
	overlay.visible = false
	var d: Dictionary = levels[i]
	session.load_level(i, d)
	_apply_board_style()
	store.set_setting("last", i)
	floor_badge.set_text(String(d["floor"]))
	room_label.text = d["title"]
	room_sub.text = "%s 구역 · 방 %d / %d" % [d["floor"], i + 1, levels.size()]
	tip_text.text = d["tip"]
	_guide = Rules.parse_path(String(_guide_override if _guide_override != null else d.get("guide", "")))
	_acts.clear()
	_guide_k = -1
	board.set_level(session.level, session.cur)
	_show_tip()
	_update_hud()
	_room_intro()
	_maybe_talk(d)


## 방 시작: 판이 살짝 작게 떴다가 탁 자리 잡고, 방 이름이 옆에서 미끄러져 들어온다
func _room_intro() -> void:
	var stage: Control = board.get_parent()
	stage.pivot_offset = stage.size / 2
	stage.scale = Vector2(0.92, 0.92)
	stage.modulate.a = 0.0
	room_label.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(stage, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(stage, "modulate:a", 1.0, 0.2)
	tw.tween_property(room_label, "modulate:a", 1.0, 0.3).set_delay(0.08)
	sfx.play("sting_in")


func _update_hud() -> void:
	if session.cur == null or hud == null:
		return
	var s = session.cur
	# 1단계 힌트 표시: 목표에 닿았거나 정해진 수를 넘기면 지운다
	if not board.hint.is_empty():
		var reached: bool = Vector2i(s.px, s.py) == board.hint["target"] and board.hint["key"] in ["move", "water", "exit"]
		if s.moves >= _hint_until or reached or s.status != "play":
			board.hint = {}
	var has_tubes := int(session.def.get("tubes", 0)) > 0
	# 화면 위에는 수만 둔다. 수분은 판 위 문어 몸(board._octo_player), 먹물 개수는 먹물 버튼에
	hud.set_data(s.moves, session.par(), "", 0, 0, false)
	hud.set_water(-1, 0, 0)
	hud.compact = true
	throw_btn.visible = has_tubes
	if not aiming:
		throw_btn.set_text(_ink_label())
	throw_btn.disabled = s.tubes <= 0 or s.status != "play"
	undo_btn.disabled = not session.can_undo()
	pad_box.visible = show_pad
	# 조작 안내는 첫 방, 첫 수 전까지만
	# 글 안내는 첫 방, 첫 수 전까지만 (나머지는 화살표가 보여 준다)
	swipe_hint.visible = not show_pad and session.index == 0 and not _guide.is_empty() and _acts.is_empty()
	_update_guide()
	undo_btn.queue_redraw()
	throw_btn.queue_redraw()
	if s.tubes <= 0 and aiming:
		_set_aim(false)


# ---------- 행동 ----------

func _act(a: int) -> void:
	if not game_screen.visible or overlay.visible or menu.visible:
		return
	if session.cur == null or session.cur.status != "play":
		return
	if talk_box.is_open():
		talk_box.advance()
		return
	tip_card.visible = false
	if aiming and a < 4:
		a += 5
		_set_aim(false)
	elif aiming and a == 4:
		_set_aim(false)
		return
	var r := session.act(a)
	if r.is_empty():
		board.nudge()
		if a >= 5:
			_toast("그쪽은 막혀 있어요")
		elif a < 4 and session.cur != null:
			var c = session.cur
			var tx: int = c.px + Rules.DX[a]
			var ty: int = c.py + Rules.DY[a]
			if Rules.tank_intact(session.level, c, tx, ty):
				_toast("집게가 옆에 있어야 깨져요")
			elif Rules.tile_at(session.level, tx, ty) == "E" and c.has_boss and c.bhp > 0:
				_toast("집게부터 멈춰야 해요")
		return
	sfx.set_turn(r, session.level.max_water)
	board.play(r)
	_acts.append(a)
	_idle_t = 0.0
	_feel_turn(r)
	var n = r["next"]
	var g_delay := 320 if not n.last_throw.is_empty() else 0
	if n.status == "caught" or n.status == "dried":
		_room_fails += 1
	if n.status == "caught":
		_after(650 + g_delay, _show_caught)
	elif n.status == "dried":
		_after(700, _show_dried)
	elif n.status == "win":
		_after(1050, _show_win)  # 판 위 물기둥·"탈출!"을 볼 틈
	_update_hud()


## 다음 행동 안내. 지금까지 한 행동이 guide의 앞부분과 같을 때만 다음 칸을 보여 준다.
## 다르게 움직이면 멈추고, 되돌리기로 갈림길에 돌아오면 다시 보인다. 끝까지 따라가면 사라진다.
func _guide_next() -> int:
	var k := _acts.size()
	if _guide.is_empty() or k >= _guide.size() or session.cur == null or session.cur.status != "play":
		return -1
	for i in k:
		if _acts[i] != _guide[i]:
			return -1
	return _guide[k]


func _update_guide() -> void:
	if guide_ov == null:
		return
	var g := _guide_next()
	if g < 0 or overlay.visible:
		guide_ov.clear()
		_guide_k = -1
		_set_ink_pulse(false)
		return
	var s = session.cur
	var r := board.board_rect()
	var pos := r.position + (Vector2(s.px, s.py) + Vector2(0.5, 0.5)) * board.S
	var k := _acts.size()
	guide_ov.show_action(g, pos, board.S, aiming, k != _guide_k)
	_guide_k = k
	# 먹물 차례인데 아직 조준 전이면 먹물 버튼을 깜빡여 누르게 한다
	_set_ink_pulse(g >= 5 and not aiming)


func _set_ink_pulse(on: bool) -> void:
	if throw_btn == null:
		return
	throw_btn.set_meta("pulse", on)
	if not on:
		throw_btn.scale = Vector2.ONE
		throw_btn.modulate = Color.WHITE


func _after(ms: int, fn: Callable) -> void:
	var g := _overlay_gen
	get_tree().create_timer(ms / 1000.0).timeout.connect(func():
		if g == _overlay_gen:
			fn.call())


func _undo() -> void:
	if not game_screen.visible:
		return
	if session.undo():
		sfx.play("undo")
		_overlay_gen += 1
		_replay_gen += 1
		overlay.visible = false
		if not _acts.is_empty():
			_acts.pop_back()
		_set_aim(false)
		board.set_state(session.cur)
		_update_hud()


func _restart() -> void:
	if game_screen.visible:
		_load(session.index)
		tip_card.visible = false


func _set_aim(on: bool) -> void:
	aiming = on and session.cur != null and session.cur.tubes > 0 and session.cur.status == "play"
	if board:
		board.aiming = aiming
		board.queue_redraw()
	if throw_btn:
		throw_btn.set_meta("role", "blue" if aiming else "primary")
		_paint_button(throw_btn)
		throw_btn.set_text("방향은?" if aiming else _ink_label())
	_update_guide()
	if aiming:
		_toast("쏠 방향으로 밀어요")


func _ink_label() -> String:
	var n: int = session.cur.tubes if session.cur else 0
	return "먹물 %d" % n


## 개발자 모드: 스킨을 전부 써 볼 수 있다. 에디터·로컬 실행(디버그 빌드)은 항상 켜짐,
## 내보낸 웹·APK 에서는 제목을 7번 톡 해서 켠다 (저장 파일 settings/dev_all)
func dev_all() -> bool:
	return OS.is_debug_build() or bool(store.get_setting("dev_all", false))


var _title_taps := 0
var _title_tap_t := 0


func _on_title_tap(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	var now := Time.get_ticks_msec()
	_title_taps = _title_taps + 1 if now - _title_tap_t < 600 else 1
	_title_tap_t = now
	if _title_taps >= 7:
		_title_taps = 0
		var on := not bool(store.get_setting("dev_all", false))
		store.set_setting("dev_all", on)
		_toast("개발자 모드 켬: 스킨 전부 열림" if on else "개발자 모드 끔")


func _toast(msg: String) -> void:
	toast.text = msg
	toast.reset_size()
	toast.position = Vector2((size.x - toast.size.x) / 2, column.position.y + 116)
	if toast_tw:
		toast_tw.kill()
	toast.modulate.a = 1.0
	toast_tw = create_tween()
	toast_tw.tween_interval(1.6)
	toast_tw.tween_property(toast, "modulate:a", 0.0, 0.25)


# ---------- 결과 창 ----------

## 결과 창 등장. win: 위에서 떨어져 통 튀고 도장이 찍힘. fail: 화면이 붉게 번쩍, 카드가 쾅 박히고 좌우로 흔들림
func _open_overlay(kind := "win") -> void:
	overlay.visible = true
	ov_card.modulate.a = 0.0
	ov_stamp.modulate.a = 0.0
	var dim: ColorRect = overlay.get_child(0)
	var dim_col := Color(0.07, 0.1, 0.11, 0.62)
	await get_tree().process_frame
	ov_card.pivot_offset = ov_card.size / 2
	ov_stamp.pivot_offset = ov_stamp.size / 2
	var base_y := ov_card.position.y
	var tw := create_tween().set_parallel()
	if kind == "fail":
		dim.color = Color(pal["red"], 0.55)
		tw.tween_property(dim, "color", dim_col, 0.35)
		ov_card.scale = Vector2(1.25, 1.25)
		ov_card.rotation = 0.06
		tw.tween_property(ov_card, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(ov_card, "rotation", 0.0, 0.16)
		tw.tween_property(ov_card, "modulate:a", 1.0, 0.08)
		var x0 := ov_card.position.x
		var sh := create_tween()
		sh.tween_interval(0.16)
		for k in [14.0, -11.0, 7.0, -4.0, 0.0]:
			sh.tween_property(ov_card, "position:x", x0 + k, 0.045)
	else:
		dim.color = Color(dim_col, 0.0)
		tw.tween_property(dim, "color", dim_col, 0.25)
		ov_card.scale = Vector2(0.9, 0.9)
		ov_card.position.y = base_y - 60
		tw.tween_property(ov_card, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(ov_card, "position:y", base_y, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(ov_card, "modulate:a", 1.0, 0.15)
	sfx.play("sting_in")
	# 도장: 크게 기울어져 있다가 쾅 찍힌다
	ov_stamp.scale = Vector2(2.4, 2.4)
	ov_stamp.rotation = -0.25
	var st := create_tween().set_parallel()
	st.tween_property(ov_stamp, "modulate:a", 1.0, 0.06).set_delay(0.18)
	st.tween_property(ov_stamp, "scale", Vector2.ONE, 0.16).set_delay(0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	st.tween_property(ov_stamp, "rotation", -0.06, 0.16).set_delay(0.18)
	st.chain().tween_callback(func():
		if kind == "win":
			sfx.play("star", 0)
		else:
			sfx.play("bump")
		_nudge_card(5.0))


## 결과 카드를 아래로 툭 (도장·별이 찍힐 때)
func _nudge_card(px: float) -> void:
	var y0 := ov_card.position.y
	var tw := create_tween()
	tw.tween_property(ov_card, "position:y", y0 + px, 0.04)
	tw.tween_property(ov_card, "position:y", y0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 행동 결과에 맞춘 진동 (안드로이드·모바일 웹). 판 흔들림·파티클은 board.gd 담당
func _feel_turn(r: Dictionary) -> void:
	var n = r["next"]
	var g_ms := 320 if not n.last_throw.is_empty() else 0
	for e in r["events"]:
		match e["type"]:
			"caught":
				_after(150 + g_ms, func(): _vibrate(140))
			"dried":
				_after(150, func(): _vibrate(120))
			"shock", "boss_hit":
				_after(160 + g_ms, func(): _vibrate(70))
			"tank_break":
				_after(100, func(): _vibrate(40))
			"boss_slam":
				_after(180 + g_ms, func(): _vibrate(35))
			"win":
				_after(150, func(): _vibrate(60))


func _vibrate(ms: int) -> void:
	if vibrate_on:
		Input.vibrate_handheld(ms)


func _show_caught() -> void:
	var s = session.cur
	if s.status != "caught":
		return
	var g = s.guards[s.caught_by] if s.caught_by >= 0 else null
	var kind: String = g.type if g else "aide"
	ov_stamp.text = "들켰다!"
	ov_stamp.add_theme_color_override("font_color", pal["red"])
	ov_stamp.add_theme_color_override("font_shadow_color", pal["shade"])
	ov_title.text = "감시 카메라에 찍혔다" if kind == "guard" else "연구원에게 들켰다"
	var arr: Array = LINES.get(kind, LINES["aide"])
	ov_line.text = arr[(s.moves + session.index) % arr.size()]
	if s.caught_by == Rules.CAUGHT_BY_BOSS:
		ov_stamp.text = "잡혔다!"
		ov_title.text = "집게에 잡혔다"
		ov_line.text = "빨간 X 칸이 다음에 내리칠 곳."
	elif s.caught_by == Rules.CAUGHT_BY_SHOCK:
		ov_stamp.text = "찌릿!"
		ov_title.text = "감전됐다"
		ov_line.text = "노랗게 깜빡이는 물엔 곧 전기가 흘러요."
	ov_art.visible = false
	ov_stars.visible = false
	_set_ov_buttons("한 수 되돌리기", "undo", _undo, "처음부터", _restart)
	_open_overlay("fail")


## 문어 규칙: 수분 0
func _show_dried() -> void:
	var s = session.cur
	if s.status != "dried":
		return
	ov_stamp.text = "말라 버렸다"
	ov_stamp.add_theme_color_override("font_color", pal["red"])
	ov_stamp.add_theme_color_override("font_shadow_color", pal["shade"])
	ov_title.text = "바싹 말라 버렸다"
	ov_line.text = "물에서 나오면 다섯 걸음이 한계. 여섯 걸음째엔 물이나 배수구에 닿아야 해요."
	ov_art.visible = false
	ov_stars.visible = false
	_set_ov_buttons("한 수 되돌리기", "undo", _undo, "처음부터", _restart)
	_open_overlay("fail")


func _show_win() -> void:
	var s = session.cur
	if s.status != "win":
		return
	var st := Session.stars_for(s.moves, session.par())
	store.set_best(session.def["id"], st)
	ov_stamp.text = "탈출!"
	ov_stamp.add_theme_color_override("font_color", pal["blue"])
	ov_stamp.add_theme_color_override("font_shadow_color", pal["shade"])
	ov_title.text = session.def["title"]
	# 최소 수는 숫자로 알려 주지 않는다. 별을 다 못 받았을 때만 더 줄일 수 있다는 것만
	ov_line.text = "%d걸음 만에 탈출" % s.moves
	if st < 3:
		ov_line.text += "
더 짧은 길이 있어요"
	ov_art.visible = true
	ov_art.setup(session.level, s.art, "octo", board.pal, _px)
	ov_stars.visible = true
	_stars_shown = 0
	_stars_got = st
	_perfect_t = -100.0
	confetti.clear_all()
	var full_line := ov_line.text
	ov_line.text = "이동 0"
	ov_stars.queue_redraw()
	var last := session.index >= levels.size() - 1
	var next_i := 0 if last else session.index + 1
	if last:
		_set_ov_buttons("이야기 계속", "next", _play_ending, "이 방 다시", _restart)
	else:
		_set_ov_buttons("다음 방", "next", func(): _load(next_i), "이 방 다시", _restart)
	_open_overlay()
	# 리플레이: 발자국을 순서대로 다시 찍고 별을 하나씩
	_replay_gen += 1
	var gen := _replay_gen
	var total: int = s.art.size()
	var step_ms := clampf(1500.0 / total, 45.0, 110.0)
	for k in range(1, total + 1):
		var kk := k
		get_tree().create_timer(step_ms * k / 1000.0).timeout.connect(func():
			if gen != _replay_gen:
				return
			ov_art.set_count(kk)
			var a: Dictionary = s.art[kk - 1]
			if a["c"] != "":
				sfx.play("paint")
			# 이동 수를 한 칸씩 세어 올린다 (숫자가 그냥 뜨지 않고 째깍째깍)
			ov_line.text = "이동 %d" % mini(kk - 1, s.moves)
			if kk > 1:
				sfx.play("tick", mini(kk - 2, 7))
			if kk == total:
				ov_line.text = full_line
				for i in 3:
					var idx := i
					get_tree().create_timer((180 + i * 260) / 1000.0).timeout.connect(func():
						if gen != _replay_gen:
							return
						_stars_shown = idx + 1
						_star_t[idx] = Time.get_ticks_msec() / 1000.0
						if idx < st:
							sfx.play("star", idx)
							_nudge_card(3.0 + idx * 2.0)
							_vibrate(20 + idx * 10)
							var sp := ov_stars.global_position + Vector2(ov_stars.size.x / 2 + (idx - 1) * 60, 27) - overlay.global_position
							confetti.burst(sp, 10 + idx * 6, 380.0 + idx * 60.0, TAU)
						if idx == 2:
							_after_stars(st)))


## 별을 다 찍은 뒤: 별 3개면 큰 꽃가루·"완벽!"·마스코트 점프, 그리고 "다음 방" 버튼이 숨쉰다
func _after_stars(st: int) -> void:
	if st == 3:
		_perfect_t = Time.get_ticks_msec() / 1000.0 + 0.15
		var sz := overlay.size
		confetti.burst(Vector2(sz.x * 0.08, sz.y * 0.95), 75, 1050.0, 0.8, -PI / 2 + 0.45)
		confetti.burst(Vector2(sz.x * 0.92, sz.y * 0.95), 75, 1050.0, 0.8, -PI / 2 - 0.45)
		sfx.play("perfect")
		_vibrate(70)
		_nudge_card(10.0)
		ov_stamp.text = "완벽!"
		ov_stamp.add_theme_color_override("font_color", pal["yellow"])
		ov_stamp.scale = Vector2(1.8, 1.8)
		var tw := create_tween()
		tw.tween_property(ov_stamp, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _pulse_tw:
		_pulse_tw.kill()
	ov_main.pivot_offset = ov_main.size / 2
	_pulse_tw = create_tween().set_loops()
	_pulse_tw.tween_property(ov_main, "scale", Vector2(1.05, 1.05), 0.45).set_trans(Tween.TRANS_SINE)
	_pulse_tw.tween_property(ov_main, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)


func _set_ov_buttons(main_text: String, main_icon: String, main_cb: Callable, alt_text: String, alt_cb: Callable) -> void:
	if _pulse_tw:
		_pulse_tw.kill()
		_pulse_tw = null
	ov_main.scale = Vector2.ONE
	for b in [ov_main, ov_alt]:
		for c in b.pressed.get_connections():
			b.pressed.disconnect(c["callable"])
	ov_main.icon_name = main_icon
	ov_main.set_text(main_text)
	ov_alt.set_text(alt_text)
	ov_main.pressed.connect(main_cb)
	ov_alt.pressed.connect(alt_cb)
	_paint_button(ov_main)
	_paint_button(ov_alt)


# ---------- 이야기: 컷씬·대화창 (데이터는 src/game/story.gd) ----------

func _build_story() -> void:
	var stage: Control = board.get_parent()
	talk_box = TalkBox.new()
	talk_box.sfx = sfx
	_full(talk_box)
	stage.add_child(talk_box)
	talk_box.finished.connect(_on_talk_done)
	cutscene = Cutscene.new()
	cutscene.sfx = sfx
	_full(cutscene)
	add_child(cutscene)  # 모든 화면 위


func _style_story() -> void:
	for n in [talk_box, cutscene]:
		if n:
			n.pal = pal
			n.font = f_regular
			n.font_bold = f_black


## 방에 "talk" 대사가 있고 처음 들어온 방이면 대화창부터 (TIP 카드는 대화가 끝난 뒤)
func _maybe_talk(d: Dictionary) -> void:
	var lines: Array = d.get("talk", [])
	if _talk_override != null:
		lines = _talk_override
	if lines.is_empty() or (_talk_override == null and (_no_story or _talk_seen(String(d["id"])))):
		return
	tip_card.visible = false
	talk_box.dot = board._q()  # 대화창 얼굴도 판과 같은 도트 크기로
	talk_box.play(lines)


func _talk_seen(id: String) -> bool:
	return id in store.get_setting("talked", [])


func _on_talk_done() -> void:
	var seen: Array = store.get_setting("talked", [])
	var id := String(session.def.get("id", ""))
	if id != "" and not seen.has(id):
		seen.append(id)
		store.set_setting("talked", seen)
	if game_screen.visible:
		_show_tip()


## 마지막 방(보스) 클리어 뒤: 엔딩 컷 → 다음 챕터 예고 → 첫 화면
func _play_ending() -> void:
	overlay.visible = false
	var cuts: Array = Story.ENDING.duplicate()
	cuts.append(Story.NEXT_CHAPTER)
	cutscene.play(cuts, _show_title)


# ---------- 설정 ----------

func _toggle_sound() -> void:
	sound_on = not sound_on
	sfx.enabled = sound_on
	store.set_setting("sound", sound_on)
	if sound_on:
		sfx.play("star", 0)
	_refresh_settings()


func _toggle_theme() -> void:
	theme_mode = {"auto": "light", "light": "dark", "dark": "auto"}[theme_mode]
	store.set_setting("theme", theme_mode)
	_apply_theme()


func _toggle_vibrate() -> void:
	vibrate_on = not vibrate_on
	store.set_setting("vibrate", vibrate_on)
	_vibrate(40)
	_fill_menu()


func _toggle_pad() -> void:
	show_pad = not show_pad
	store.set_setting("pad", show_pad)
	_update_hud()
	_fill_menu()


# ---------- 키보드 ----------

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.keycode
	if menu.visible:
		if k == KEY_ESCAPE:
			menu.visible = false
		get_viewport().set_input_as_handled()
		return
	if rooms_screen.visible or skin_screen.visible:
		if k == KEY_ESCAPE:
			_show_title()
		return
	if title_screen.visible:
		if k == KEY_ENTER or k == KEY_SPACE:
			continue_btn.pressed.emit()
		return
	if overlay.visible:
		if k == KEY_ENTER or k == KEY_SPACE:
			ov_main.pressed.emit()
		elif k == KEY_Z or k == KEY_BACKSPACE:
			_undo()
		elif k == KEY_R:
			_restart()
		get_viewport().set_input_as_handled()
		return
	var map := {KEY_UP: 0, KEY_W: 0, KEY_RIGHT: 1, KEY_D: 1, KEY_DOWN: 2, KEY_S: 2, KEY_LEFT: 3, KEY_A: 3, KEY_SPACE: 4, KEY_PERIOD: 4}
	if map.has(k):
		_act(map[k])
	elif k == KEY_Z or k == KEY_BACKSPACE:
		_undo()
	elif k == KEY_R:
		_restart()
	elif k == KEY_T or k == KEY_F:
		_set_aim(not aiming)
	elif k == KEY_ESCAPE:
		if aiming:
			_set_aim(false)
		else:
			_show_menu()
	else:
		return
	get_viewport().set_input_as_handled()


# ---------- 개발용: 명령줄 ----------
# godot --path . -- --level=4 --theme=dark --play=solution --guide=→→· --aim --story=intro:2 --talk=줄1|연구원: 줄2 --rooms --skins --skin=id --menu --tip --pad --shot=out.png

func _handle_cmdline() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.is_empty():
		return
	if args.has("shot"):
		store.readonly = true
	_no_story = true
	if args.has("talk"):
		_talk_override = Array(args["talk"].split("|"))
	if args.has("theme"):
		theme_mode = args["theme"]
	if args.has("pad"):
		show_pad = true
	_apply_theme()
	if args.has("guide"):
		_guide_override = args["guide"]
	if args.has("level"):
		_start(int(args["level"]) - 1)
		if not args.has("tip"):
			tip_card.visible = false
	if args.has("play") and game_screen.visible:
		var path: Array = Rules.parse_path(session.def["solution"]) if args["play"] == "solution" else Rules.parse_path(args["play"])
		for a in path:
			_act(a)
			await get_tree().create_timer(0.05).timeout
	if args.has("aim") and game_screen.visible:
		_set_aim(true)
	if args.has("hint") and game_screen.visible:
		# 개발용: --hint=panel 은 힌트 창, --hint=1|2 는 그 힌트를 바로 적용 (토큰을 먼저 채워 줌)
		if args["hint"] == "panel":
			_show_hint()
		else:
			wallet.grant(2, "dev")
			_use_hint(int(args["hint"]), Hints.plan(session.level, session.cur)["path"])
	if args.has("story"):
		# --story=intro | intro:3 | ending | next  (컷 하나를 자막까지 다 보인 상태로)
		var kv: PackedStringArray = args["story"].split(":")
		var cuts: Array = Story.INTRO
		if kv[0] == "ending" or kv[0] == "next":
			cuts = Story.ENDING.duplicate()
			cuts.append(Story.NEXT_CHAPTER)
		var idx := int(kv[1]) - 1 if kv.size() > 1 else 0
		if kv[0] == "next":
			idx = cuts.size() - 1
		cutscene.show_cut(cuts, idx)
	if args.has("skin"):
		store.set_setting("skin", args["skin"])  # 개발용: 이 스킨으로 시작 (스크린샷 땐 저장 안 됨)
		_apply_skin()
	if args.has("rooms"):
		_show_rooms()
	if args.has("skins"):
		_show_skins()
	if args.has("menu"):
		_show_menu()
	if args.has("shot"):
		await get_tree().create_timer(float(args.get("wait", "1.0"))).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(args["shot"])
		print("screenshot: ", args["shot"])
		get_tree().quit()
