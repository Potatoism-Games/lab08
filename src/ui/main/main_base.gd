# main.gd 의 일부: 공통 상태(모든 화면이 함께 쓰는 변수·상수)와 만들기 도우미: 글꼴, 카드·알약 상자, 버튼 칠하기, 라벨·버튼 만들기, 토스트, 지연 실행, 개발자 모드.
# 같은 노드의 상속 단계라 변수·함수를 그대로 함께 쓴다 (main_base.gd 에 상태가 모여 있다).


extends Control


const Rules = preload("res://src/core/rules.gd")
const Levels = preload("res://src/levels/index.gd")
const Session = preload("res://src/game/session.gd")
const Palette = preload("res://src/render/palette.gd")
const PixelArt = preload("res://src/render/pixel_art.gd")
const RisoArt = preload("res://src/render/riso_art.gd")
const Board = preload("res://src/render/board.gd")
const ArtView = preload("res://src/ui/skin_art_view.gd")
const Sfx = preload("res://src/audio/sfx.gd")
const SaveStore = preload("res://src/ui/save_store.gd")
const OldOrder = preload("res://src/ui/old_order.gd")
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
const CaughtCut = preload("res://src/ui/caught_cut.gd")
const TouchScroll = preload("res://src/ui/touch_scroll.gd")
const Progress = preload("res://src/game/progress.gd")
const UnlockBanner = preload("res://src/ui/unlock_banner.gd")
const InkTip = preload("res://src/ui/ink_tip.gd")
const TalkBox = preload("res://src/ui/talk_box.gd")
const SkinScreen = preload("res://src/ui/skin_screen.gd")
# 잡혔을 때 한마디. aide = 연구원, guard = 감시 카메라
const LINES := {
	"aide": ["\"어? 08번이 왜 수조 밖에 있지?\"", "\"바닥이 왜 이렇게 젖어 있어…\"", "\"수조 뚜껑 누가 안 닫았어!\""],
	"guard": ["삐— 움직임 감지. 경보등이 켜진다.", "\"관제실입니다. 복도에 뭔가 지나갔어요.\""],
}
# 2부 어시장 (레벨 theme "market"): 적의 look 별 제목·한마디. look이 없으면 aide=상인, guard=좌판 주인
const MARKET_CAUGHT := {
	"merchant": {"title": "상인에게 들켰다", "lines": [
		"\"이 문어 어디서 나왔어? 한 접시 각이네\"",
		"\"어이쿠, 문어가 바닥을 기어 다니네!\"",
		"\"오늘 문어 시세 좋다~ 이리 와라\"",
		"\"타코야끼 집 사장님 오늘 오시던데…\"",
	]},
	"cat": {"title": "고양이에게 들켰다", "lines": [
		"냐옹! (생선 냄새…)",
		"냥! 오늘 아침은 문어다냥.",
		"골골골… 앞발이 08을 꾹 누른다.",
		"꼬리가 바짝. 눈이 반짝. 끝이다.",
	]},
	"stall": {"title": "좌판 주인에게 들켰다", "lines": [
		"\"거기 문어 도망간다!\"",
		"\"싱싱 문어 한 마리요~ 떨이!\"",
		"\"우리 좌판 물건이 왜 걸어 다녀?\"",
		"\"이건 딱 타코야끼감인데?\"",
	]},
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
var _acts: Array[int] = []   # 이 방에서 실제로 한 행동
var _guide_k := -1           # 지금 안내 중인 칸 번호 (바뀌면 화살표를 다시 띄운다)
var _guide_override = null   # 개발용 --guide=… (레벨 값 대신)
var _pulse_t := 0.0
var pad_box: GridContainer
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
var ov_unlock: UnlockBanner  # 탈출 화면: 새 스킨·도전 방, 다음 해금
var ov_menu: InkButton  # 탈출 화면에만: 메뉴로 돌아가기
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
var _star_t: Array[float] = [0.0, 0.0, 0.0]  # 별마다 찍힌 시각 (쾅 애니메이션)
var vibrate_on := true
var cutscene: Cutscene
var ink_tip: InkTip  # 먹물 = 수분 -1 안내 (툴팁·첫 사용·조준)
var caught_cut: CaughtCut  # 잡혔을 때 실패 화면 앞 짧은 픽셀 컷
var _no_caught_cut := false  # 개발용 --play 자동 재생 등
var _caught_cut_seen := {}  # "방 id|모습" → 이번 실행에서 이미 봄 (다시 하기를 늦추지 않게 두 번째부터는 바로 실패 화면)
var talk_box: TalkBox
var _no_story := false     # 개발용 실행(--level 등)에서는 인트로·대화창을 띄우지 않는다 (--story/--talk로 보기)
var _talk_override = null  # 개발용 --talk=줄1|줄2
var _title_taps := 0
var _title_tap_t := 0


# ---------- 위 단계에서 채우는 함수 (아래 단계에서 부르므로 이름만 미리) ----------

func _update_hud() -> void:
	pass


func _vibrate(ms: int) -> void:
	pass


func _fill_menu() -> void:
	pass


func _show_caught() -> void:
	pass


func _show_dried() -> void:
	pass


func _show_menu() -> void:
	pass


func _show_win() -> void:
	pass


func _show_hint() -> void:
	pass


func _play_ending(_i := -1) -> void:
	pass


func _apply_skin() -> void:
	pass


func _apply_theme() -> void:
	pass


func _load(i: int) -> void:
	pass


func _show_rooms(_to_hard := false) -> void:
	pass


func _show_skins() -> void:
	pass


func _show_title() -> void:
	pass


func _start(i: int) -> void:
	pass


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


## 테마는 어두운 쪽으로 고정 (2026-12-01 사용자 결정: 라이트·다크 구분 없이 밤 연구소 하나로)
func _is_dark() -> bool:
	return true


## 카드: 계단 모서리 픽셀 상자. border 가 빨강(강조)이면 테두리를 빨강으로, 아니면 어두운 그림자 색
func _card_box(fill: Color, border: Color, _shadow: Color, _radius := 18) -> StyleBox:
	var edge: Color = pal["red"] if border == pal["red"] else pal["shade"]
	return PixelFrame.box(fill, edge, 2, 1, true, 18).duplicate()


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


func _after(ms: int, fn: Callable) -> void:
	var g := _overlay_gen
	get_tree().create_timer(ms / 1000.0).timeout.connect(func():
		if g == _overlay_gen:
			fn.call())


# ---------- 도전 방 (Levels.hard()). 방 번호는 levels 뒤에 이어 붙인 것처럼 쓴다: levels.size() + k ----------
# 이어하기·다음 방·챕터는 levels 만 본다. 도전 방은 지도의 따로 된 칸에서만 들어간다

func _is_hard(i: int) -> bool:
	return i >= levels.size()


func _room_def(i: int) -> Dictionary:
	return Progress.hard_rooms()[i - levels.size()] if _is_hard(i) else levels[i]


## 저장된 마지막 방의 번호. 방 id 로 저장해서 방을 끼워 넣거나 순서를 바꿔도 같은 방을 가리킨다.
## 번호로 저장하던 예전 저장은 예전 순서로 풀어 준다 (old_order.gd). 없어진 방이면 0
func _last_room() -> int:
	var id := String(store.get_setting("last_id", ""))
	if id == "":
		id = OldOrder.resume_id(int(store.get_setting("last", 0)), store.best)
	id = OldOrder.current(id)
	for i in levels.size():
		if levels[i]["id"] == id:
			return i
	return 0


## 다음에 할 방: 마지막에 연 방을 이미 깼으면 그다음 방
## 챕터: 1 = 연구소 지하(B1~B6), 2 = 어시장(M1~M5, 레벨 theme "market"). 명세 15절
func _chapter_of(i: int) -> int:
	if i < 0 or i >= levels.size():
		return 0
	var d: Dictionary = levels[i]
	return 2 if String(d.get("theme", "")) == "market" or String(d["floor"]).begins_with("M") else 1


## 구역 이름: 레벨의 "area" 키가 먼저, 없으면 아는 이름표(AREA_FALLBACK), 그것도 없으면 "M4 구역".
## 새 구역(M4, M5 …)은 레벨에 "area"만 적으면 지도·방 머리에 바로 나온다
const AREA_FALLBACK := {"M1": "활어 골목", "M2": "얼음 창고", "M3": "경매장", "M4": "냉동 창고", "M5": "위판장"}


func _area_name_of(i: int) -> String:
	var fl := String(levels[i]["floor"])
	for k in range(i, levels.size()):  # 같은 구역의 방 중 하나라도 "area"를 적었으면 그 이름
		if String(levels[k]["floor"]) != fl:
			break
		if levels[k].has("area"):
			return String(levels[k]["area"])
	return String(AREA_FALLBACK.get(fl, "%s 구역" % fl))


## 이 방이 챕터의 마지막 방인가 (다음 방이 없거나 다음 방부터 다른 챕터)
func _chapter_end(i: int) -> bool:
	return i >= levels.size() - 1 or _chapter_of(i + 1) != _chapter_of(i)


## 이 방이 챕터의 첫 방인가 (1번 방 제외: 1부 인트로는 따로 있다)
func _chapter_start(i: int) -> bool:
	return i > 0 and i < levels.size() and _chapter_of(i - 1) != _chapter_of(i)


func _next_room() -> int:
	var i := _last_room()
	if store.best(levels[i]["id"]) == 0:
		return i
	# 마지막 방을 깼으면 그 뒤에서 아직 못 깬 첫 방 (순서가 바뀌어 이미 깬 방이 뒤에 와도 되돌려 보내지 않게)
	for k in range(i + 1, levels.size()):
		if store.best(levels[k]["id"]) == 0:
			return k
	return mini(i + 1, levels.size() - 1)


# ---------- 실수 대기 막기 (2026-12-02 플레이테스트: 팁을 닫으려다 스페이스·탭이 대기로 새서 카메라가 돎) ----------
const INPUT_LOCK_MS := 300
var _input_lock_until := 0  # 이 시각(ms)까지 이동·대기 입력을 무시 (방에 들어온 직후, 글 상자가 닫힌 직후)
var _press_pos := Vector2(-1, -1)  # 판을 누른 자리 (판 밖 빈 곳 탭은 대기가 아님)
var _dev_frozen := false  # 개발용 --frozen: 얼음 규칙이 들어오기 전에 "꽁꽁" 입력 처리를 스크린샷으로 확인


func _lock_input() -> void:
	_input_lock_until = Time.get_ticks_msec() + INPUT_LOCK_MS


func _input_locked() -> bool:
	return Time.get_ticks_msec() < _input_lock_until
