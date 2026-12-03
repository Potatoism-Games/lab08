# 이야기 데이터: 인트로·엔딩 컷 순서와 자막, 다음 챕터 예고.
# 자막은 실험체 08(문어)의 1인칭 혼잣말. 한 컷 한 줄, 25자 안쪽.
# 그림(assets/story/*.png, 864x1536)이 없으면 cutscene.gd가 "scene" 설명을 단색 자리표시에 적어 보여 준다.
extends RefCounted

const INTRO := [
	{"img": "res://assets/story/intro_1.png", "text": "저 동그란 거… 나로 만든다고?",
		"scene": "연구소 회의 · 화이트보드\n타코야끼 → 문어", "tint": Color("#24403f")},
	{"img": "res://assets/story/intro_2.png", "text": "싫어. 나 안 구워질래!",
		"scene": "08번 수조 안 문어가 깜짝\n밖엔 타코야끼 쟁반", "tint": Color("#1f5f6c")},
	{"img": "res://assets/story/intro_3.png", "text": "쉿… 당직 아저씨는 꿀잠 중.",
		"scene": "밤 · 빨간 비상등\n바닥의 문어, 조는 당직", "tint": Color("#17262f")},
	{"img": "res://assets/story/intro_4.png", "text": "철퍽! 저 배수구… 들키기 전에!",
		"scene": "젖은 바닥에 철퍽, 옆에 배수구\n뒤에 손전등 든 연구원", "tint": Color("#2b3a3a")},
]

const ENDING := [
	{"img": "res://assets/story/ending_1.png", "text": "푸하! 바다다! 이제 자유~",
		"scene": "관에서 바다로 튀어나옴\n노을, 절벽 위 연구소", "tint": Color("#1f6f8c")},
]

## 1부 끝 → 2부 예고 카드 (어시장 방이 있으면 도장 없이 바로 2부 인트로로 이어진다)
const NEXT_CHAPTER := {"card": true, "kicker": "2부", "title": "어시장", "sub": "준비 중"}

# ---------- 2부: 어시장 (명세 15절, 2026-12-02) ----------
# 바다에 나오자마자 어선 그물에 걸려 어시장 활어 수조로. 한 줄 25자 안쪽.
# 그림: assets/story/market_*.png (docs/octopus/art-concepts/story/pixelize_market.py 로 1부와 같은 도트 격자)
const MARKET_INTRO := [
	{"img": "res://assets/story/market_1.png", "text": "근데 저 통통배… 왜 이리 와?",
		"scene": "노을 바다, 헤엄치는 08\n다가오는 통통배 한 척", "tint": Color("#1f6f8c")},
	{"img": "res://assets/story/market_2.png", "text": "어? 이 그물 뭐야… 으악!",
		"scene": "물속, 위에서 내려오는 그물\n깜짝 놀란 08", "tint": Color("#173f55")},
	{"img": "res://assets/story/market_3.png", "text": "덜컹덜컹… 생선 냄새 가득.",
		"scene": "트럭 짐칸 스티로폼 상자\n생선들 사이에 낀 08", "tint": Color("#2a3a44")},
	{"img": "res://assets/story/market_4.png", "text": "또 수조야? 여긴… 어시장?!",
		"scene": "새벽 어시장 활어 수조\n백열등, 호스, 얼음 진열대", "tint": Color("#3a3328")},
]

## 어시장 챕터 마지막 방(theme "market"인 마지막 방) 클리어 뒤: 타코야끼 노점 주인에게 팔려 감 → 3부 예고
const MARKET_ENDING := [
	{"img": "res://assets/story/market_end_1.png", "text": "땡땡땡! 경매 끝… 날 샀다고?",
		"scene": "경매장 종, 팔 번쩍 든 아저씨\n봉지 속 08", "tint": Color("#4a3423")},
	{"img": "res://assets/story/market_end_2.png", "text": "간판에… 타코야끼?! 또야?!",
		"scene": "포장마차 간판 '타코야끼'\n동그란 철판, 놀란 08", "tint": Color("#5a2a1f")},
]

const CHAPTER_3 := {"card": true, "kicker": "다음 챕터", "title": "타코야끼 노점 거리", "sub": "준비 중"}

# ---------- 구역 끝 컷 (2026-12-04) ----------
## 떠나는 구역(레벨 "floor") → 다음 구역으로 넘어가는 장면 (src/ui/area_cut.gd). 챕터 마지막 구역은 엔딩이 있어서 없다.
## way: drop = 배수관으로 아래층, walk = 옆 칸으로. hint: 다음 구역에서 배울 것
const AREA_CUTS := {
	"B1": {"way": "drop", "hint": "researcher", "text": "어? 발소리… 누가 있어!"},
	"B2": {"way": "drop", "hint": "trail", "text": "내 물자국만 졸졸 따라가네?"},
	"B3": {"way": "drop", "hint": "cart", "text": "영차! 이거 밀리는데?"},
	"B4": {"way": "drop", "hint": "ink", "text": "퉤! 어… 나 먹물도 나와?"},
	"B5": {"way": "drop", "hint": "claw", "text": "저 집게… 나 잡으려는 거야?"},
	"M1": {"way": "walk", "hint": "ice", "text": "으, 추워! 온통 얼음이잖아."},
	"M2": {"way": "walk", "hint": "hose", "text": "앗, 물줄기다! 시원해~"},
	"M3": {"way": "walk", "hint": "freezer", "text": "하얀 김이… 저 안은 더 춥겠다."},
	"M4": {"way": "walk", "hint": "crowd", "text": "바다 냄새! 근데 눈이 너무 많아."},
}


## 방 from_id 다음이 to_i번 방이고 둘의 구역이 다르면 그 사이 컷, 아니면 {}.
## 방 번호가 아니라 레벨 데이터로 찾는다. 본편 순서에 없는 방(도전 방)은 늘 {}
static func area_cut(levels: Array, from_id: String, to_i: int) -> Dictionary:
	if to_i < 1 or to_i >= levels.size() or String(levels[to_i - 1]["id"]) != from_id:
		return {}
	var from := String(levels[to_i - 1]["floor"])
	var to := String(levels[to_i]["floor"])
	if from == to or from[0] != to[0] or not AREA_CUTS.has(from):
		return {}
	return AREA_CUTS[from].merged({"from": from, "to": to})


## 대화창 화자. 줄 앞에 "연구원:"이 붙으면 연구원, 아니면 문어
const SPEAKERS := {
	"octo": {"name": "실험체 08", "face": "res://assets/sprites/octo/octo_front.png"},
	"researcher": {"name": "연구원", "face": "res://assets/sprites/octo/researcher_front.png"},
}


## "연구원: 거기 서!" → {"who": "researcher", "text": "거기 서!"}
static func parse_line(line: String) -> Dictionary:
	for prefix in ["연구원:", "연구원 :"]:
		if line.begins_with(prefix):
			return {"who": "researcher", "text": line.substr(prefix.length()).strip_edges()}
	return {"who": "octo", "text": line.strip_edges()}
