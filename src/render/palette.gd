# 색 팔레트 (docs/05-ART-AUDIO.md 1절). 라이트·다크 두 벌.
extends RefCounted

const COMMON := {
	"yellow": Color("#efbd25"),
	"red": Color("#e0453b"),
	"blue": Color("#2f7ee0"),
	"exit": Color("#3d7d58"),
	"aide": Color("#4f8a68"),
	"guard": Color("#2f4559"),
	"hero": Color("#f0c8a0"),
	"beret": Color("#2a2522"),
	"sight": Color(224 / 255.0, 69 / 255.0, 59 / 255.0, 0.24),
	"sight_px": Color(224 / 255.0, 69 / 255.0, 59 / 255.0, 0.38),
}

const LIGHT := {
	"bg": Color("#d9d6cf"),
	"card": Color("#fbf8f1"),
	"ink": Color("#22201c"),
	"ink_soft": Color("#6d675e"),
	"paper": Color("#fbf8f1"),
	"line": Color(40 / 255.0, 36 / 255.0, 30 / 255.0, 0.13),
	"wall": Color("#cbc6bb"),
	"wash": Color("#d9ecf8"),
	"plaster": Color("#f6f4ee"),
	"btn": Color("#ffffff"),
	"btn_line": Color("#bdb7ab"),
	"tape": Color(239 / 255.0, 189 / 255.0, 37 / 255.0, 0.55),
}

const DARK := {
	"bg": Color("#17181b"),
	"card": Color("#25272b"),
	"ink": Color("#f1eee8"),
	"ink_soft": Color("#a7a39b"),
	"paper": Color("#2a2c31"),
	"line": Color(1, 1, 1, 0.08),
	"wall": Color("#151619"),
	"wash": Color("#1d3446"),
	"plaster": Color("#e9e6de"),
	"btn": Color("#33363c"),
	"btn_line": Color("#4a4e55"),
	"tape": Color(239 / 255.0, 189 / 255.0, 37 / 255.0, 0.35),
}


# 리소 판화 스타일: 형광 빨강·노랑·파랑 잉크 세 가지와 종이색만 쓴다.
# 물감 삼원색이 곧 화면 팔레트. 시야는 빨강 망점(물감은 꽉 찬 덩어리)이라 구분된다.
const RISO_LIGHT := {
	"yellow": Color("#ffc21a"),
	"red": Color("#f2425f"),
	"blue": Color("#2b55c8"),
	"bg": Color("#d9d3c4"),
	"card": Color("#f5efe1"),
	"paper": Color("#f5efe1"),
	"ink": Color("#1d2a6b"),
	"ink_soft": Color("#5a6496"),
	"line": Color(43 / 255.0, 85 / 255.0, 200 / 255.0, 0.28),
	"wall": Color("#2b55c8"),
	"wash": Color("#dfe6f6"),
	"plaster": Color("#f5efe1"),
	"exit": Color("#f2425f"),
	"aide": Color("#2b55c8"),
	"guard": Color("#1d2a6b"),
	"hero": Color("#f5efe1"),
	"beret": Color("#f2425f"),
	"sight": Color(242 / 255.0, 66 / 255.0, 95 / 255.0, 0.9),
	"btn": Color("#fbf7ec"),
	"btn_line": Color("#2b55c8"),
	"tape": Color(1.0, 0.76, 0.1, 0.6),
}

const RISO_DARK := {
	"yellow": Color("#ffc93a"),
	"red": Color("#ff5a74"),
	"blue": Color("#5a7fe6"),
	"bg": Color("#14151d"),
	"card": Color("#22232d"),
	"paper": Color("#22232d"),
	"ink": Color("#e9e4f5"),
	"ink_soft": Color("#9aa0c8"),
	"line": Color(90 / 255.0, 127 / 255.0, 230 / 255.0, 0.3),
	"wall": Color("#5a7fe6"),
	"wash": Color("#26304f"),
	"plaster": Color("#e9e4dc"),
	"exit": Color("#ff5a74"),
	"aide": Color("#5a7fe6"),
	"guard": Color("#9fb3ff"),
	"hero": Color("#e9e4dc"),
	"beret": Color("#ff5a74"),
	"sight": Color(1.0, 90 / 255.0, 116 / 255.0, 0.9),
	"btn": Color("#2b2c38"),
	"btn_line": Color("#5a7fe6"),
	"tape": Color(1.0, 0.79, 0.23, 0.4),
}


# 문어 버전 픽셀 스타일 (docs/octopus/art-concepts/f-pixel-evening-*.png 기준):
# 따뜻한 베이지 회색 타일, 청록 벽, 노란 조명, 청록 물. 다크는 같은 방의 더 늦은 밤.
const OCTO_LIGHT := {
	"bg": Color("#2a3438"),
	"card": Color("#e9e0cf"),
	"paper": Color("#cfc3ab"),
	"ink": Color("#1f2a2e"),
	"ink_soft": Color("#5d6b6c"),
	"line": Color(31 / 255.0, 42 / 255.0, 46 / 255.0, 0.22),
	"wall": Color("#3f6b6a"),
	"wall_top": Color("#5f9290"),
	"wall_dark": Color("#24403f"),
	"floor_a": Color("#c9bc9f"),
	"floor_b": Color("#bfb193"),
	"grout": Color("#9c8f74"),
	"blue": Color("#2fa8c9"),
	"water": Color("#45c3e0"),
	"red": Color("#e0453b"),
	"yellow": Color("#f2c14e"),
	"exit": Color("#3f6b6a"),
	"sight_px": Color(242 / 255.0, 193 / 255.0, 78 / 255.0, 0.55),
	"sight": Color(242 / 255.0, 193 / 255.0, 78 / 255.0, 0.55),
}

const OCTO_DARK := {
	"bg": Color("#12191c"),
	"card": Color("#2a3236"),
	"paper": Color("#3a4246"),
	"ink": Color("#e8e4da"),
	"ink_soft": Color("#9aa6a8"),
	"line": Color(1, 1, 1, 0.1),
	"wall": Color("#24403f"),
	"wall_top": Color("#3a6463"),
	"wall_dark": Color("#132423"),
	"floor_a": Color("#6f6858"),
	"floor_b": Color("#655e4f"),
	"grout": Color("#4c4639"),
	"blue": Color("#3cc4e6"),
	"water": Color("#5ad6f2"),
	"red": Color("#ff5a54"),
	"yellow": Color("#ffd166"),
	"exit": Color("#3a6463"),
	"sight_px": Color(1.0, 209 / 255.0, 102 / 255.0, 0.5),
	"sight": Color(1.0, 209 / 255.0, 102 / 255.0, 0.5),
}


# 문어 버전 판 밖 UI (버튼·칩·카드). 판 팔레트(OCTO_*) 위에 덮어쓰는 UI 전용 값.
# 판 렌더러는 이 사전을 보지 않는다. 키 이름은 리소 UI와 같다 (blue = 주 강조, red = 경보).
# 라이트: 저녁 실험실 타일 베이지 종이 + 청록 벽 잉크. 다크: 불 꺼진 실험실 + 수조 불빛.
const OCTO_UI_LIGHT := {
	"bg": Color("#d6ccb6"),
	"card": Color("#efe8d8"),
	"paper": Color("#efe8d8"),
	"ink": Color("#1f2a2e"),
	"ink_soft": Color("#56666a"),
	"line": Color(31 / 255.0, 42 / 255.0, 46 / 255.0, 0.2),
	"blue": Color("#1f7c8c"),  # 청록 강조 (버튼 면, 칩 테두리)
	"red": Color("#d8473c"),  # 문어 빨강·경보등
	"yellow": Color("#e6a92c"),  # 조명 노랑 (별, 시야)
	"water": Color("#2fa8c9"),
	"shade": Color("#24403f"),  # 버튼 아래 딱딱한 픽셀 그림자
	"on_fill": Color("#f4efe3"),  # 색 면 위 글자
	"dim": Color(18 / 255.0, 25 / 255.0, 28 / 255.0, 0.62),
}

const OCTO_UI_DARK := {
	"bg": Color("#11181b"),
	"card": Color("#1e282c"),
	"paper": Color("#1e282c"),
	"ink": Color("#e8e4da"),
	"ink_soft": Color("#9aa6a8"),
	"line": Color(1, 1, 1, 0.1),
	"blue": Color("#2b9bb0"),
	"red": Color("#f0564c"),
	"yellow": Color("#ffd166"),
	"water": Color("#5ad6f2"),
	"shade": Color("#060a0b"),
	"on_fill": Color("#f4efe3"),
	"dim": Color(4 / 255.0, 8 / 255.0, 10 / 255.0, 0.7),
}


## 문어 버전 UI 팔레트: 판 팔레트(octo) + UI 덮어쓰기
static func make_ui(dark: bool) -> Dictionary:
	var p := make(dark, "octo")
	p.merge(OCTO_UI_DARK if dark else OCTO_UI_LIGHT, true)
	return p


static func make(dark: bool, style := "sketch") -> Dictionary:
	var p := COMMON.duplicate()
	p.merge(DARK if dark else LIGHT)
	if style == "riso":
		p.merge(RISO_DARK if dark else RISO_LIGHT, true)
	elif style == "octo":
		p.merge(OCTO_DARK if dark else OCTO_LIGHT, true)
	p["dark"] = dark
	p["style"] = style
	return p


static func paint(p: Dictionary, c: String) -> Color:
	match c:
		"Y":
			return p["yellow"]
		"R":
			return p["red"]
		"K":  # 문어 먹물
			return p["ink"]
		_:
			return p["blue"]
