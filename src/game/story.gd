# 이야기 데이터: 인트로·엔딩 컷 순서와 자막, 다음 챕터 예고.
# 자막은 실험체 08(문어)의 1인칭 혼잣말. 한 컷 한 줄, 20자 안쪽.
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
	{"img": "res://assets/story/ending_1.png", "text": "푸하! 바다다! 타코야끼 안녕~",
		"scene": "관에서 바다로 튀어나옴\n노을, 절벽 위 연구소", "tint": Color("#1f6f8c")},
]

## 마지막 카드 (엔딩 뒤)
const NEXT_CHAPTER := {"card": true, "kicker": "다음 챕터", "title": "바다에서 살아남기", "sub": "준비 중"}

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
