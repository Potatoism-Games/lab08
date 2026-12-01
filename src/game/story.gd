# 이야기 데이터: 인트로·엔딩 컷 순서와 자막, 다음 챕터 예고.
# 자막은 실험체 08(문어)의 1인칭 혼잣말. 한 컷 한 줄, 20자 안쪽.
# 그림이 아직 없으면 cutscene.gd가 "scene" 설명을 단색 자리표시에 적어 보여 준다.
extends RefCounted

const INTRO := [
	{"img": "res://assets/story/intro_1.png", "text": "저 사람들, 뭘 굽는다고?",
		"scene": "연구소 수조들 · 회의\n화이트보드: 최고의 타코야끼", "tint": Color("#24403f")},
	{"img": "res://assets/story/intro_2.png", "text": "잠깐… 그 문어, 나야?",
		"scene": "08번 수조의 문어\n깜짝 놀람", "tint": Color("#1f5f6c")},
	{"img": "res://assets/story/intro_3.png", "text": "어라, 뚜껑이 덜 닫혔네?",
		"scene": "밤 · 불 꺼진 연구소\n수조 뚜껑이 살짝 열림", "tint": Color("#17262f")},
	{"img": "res://assets/story/intro_4.png", "text": "철퍽. 저 구멍, 바다 냄새!",
		"scene": "바닥에 철퍽 떨어진 문어\n배수구를 바라봄", "tint": Color("#2b3a3a")},
]

const ENDING := [
	{"img": "res://assets/story/ending_1.png", "text": "쑤우욱… 짭짤해. 바다다!",
		"scene": "배수구 관을 타고\n바다로 쏟아져 나감", "tint": Color("#1f6f8c")},
	{"img": "res://assets/story/ending_2.png", "text": "타코야끼? 꿈 깨시지.",
		"scene": "바닷속, 자유로운 문어\n멀리 연구소 불빛", "tint": Color("#164a63")},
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
