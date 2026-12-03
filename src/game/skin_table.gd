# 스킨 표: 스킨 하나에 관한 값은 모두 여기 한 항목에 있다 (그림은 assets/sprites/octo_px/skins/).
# 스킨을 새로 넣는 순서는 docs/octopus/05-SKINS.md.
#
# id·name·desc : 스킨 화면 글
# tier   : "basic" 기본 | "rare" 레어 | "epic" 에픽 | "legend" 전설
# need   : 여는 조건 (없으면 처음부터 있음). ["rooms", 깬 방 수] | ["stars", 모은 별 수] | ["room", 깰 방 id] | ["gems", 다이아 수] (준비 중)
#          계산은 progress.gd. 별은 줄지 않는다
# idle   : 가만히 있을 때 연기 [되풀이 간격 ms, 길이 ms] (그림은 skin_idle.gd 의 같은 id 갈래)
# fx     : (없어도 됨) 이펙트 색. water = 물자국·물방울·웅덩이, win = 클리어 폭죽 세 색, spark = 가끔 반짝이는 점,
#          puddle = 웅덩이 무늬 종류 (board_skin_fx.gd draw_puddle_fx)
# pixels : (없어도 됨) 연기·이펙트가 몸 그림의 픽셀을 읽는 스킨 (그래픽 카드에서 되읽으면 멈칫하므로 구워 둔다)
# glint  : (없어도 됨) 몸 위로 지나가는 빛줄기 [간격 ms, 색]
extends RefCounted

const LIST := [
	{"id": "classic", "name": "기본 08", "tier": "basic",
		"desc": "수조를 나온 그 문어. 언제 봐도 귀엽다.",
		"idle": [8000.0, 1500.0]},
	{"id": "dumbo", "name": "덤보문어", "tier": "basic", "need": ["rooms", 5],
		"desc": "심해에서 귀를 팔랑이며 날아다니는 덤보문어.",
		"idle": [7800.0, 1500.0],
		"fx": {"water": Color("#f4a7b9"), "win": [Color("#f4a7b9"), Color("#ffffff"), Color("#b06cff")], "spark": Color("#ffe3ea"), "puddle": "bubbles"}},
	{"id": "lab", "name": "연구원 08", "tier": "basic", "need": ["rooms", 10],
		"desc": "연구원 가운으로 위장. 아무도 의심하지 않는다.",
		"idle": [8200.0, 1300.0]},
	{"id": "takoyaki", "name": "타코야끼", "tier": "basic", "need": ["rooms", 16],
		"desc": "고소한 냄새가 나는 기분이다.",
		"idle": [8000.0, 1700.0],
		"fx": {"water": Color("#a0602a"), "win": [Color("#b5702e"), Color("#fff6dc"), Color("#3f7a2a")], "spark": Color("#fff6dc"), "puddle": "glint"}},
	{"id": "painter", "name": "화가 08", "tier": "basic", "need": ["rooms", 23],
		"desc": "미대 건물에서 몰래 넘어온 화가.",
		"idle": [8200.0, 1600.0]},
	{"id": "chef", "name": "요리사 08", "tier": "basic", "need": ["rooms", 30],
		"desc": "오늘의 요리는 문어가 아니다. 아마도.",
		"idle": [7800.0, 1400.0],
		"fx": {"win": [Color("#ffffff"), Color("#b5702e"), Color("#ffd166")], "spark": Color("#ffffff")}},
	{"id": "cat", "name": "냥문어", "tier": "basic", "need": ["rooms", 38],
		"desc": "냥. 아니 문어. 아니 냥.",
		"idle": [8400.0, 600.0],
		"pixels": true},
	{"id": "party", "name": "파티 08", "tier": "basic", "need": ["rooms", 46],
		"desc": "탈출 기념 파티는 미리 해 둔다.",
		"idle": [8000.0, 1500.0],
		"fx": {"water": Color("#ff7ab6"), "win": [Color("#ff5a54"), Color("#ffd166"), Color("#5ad6f2")], "spark": Color("#ffd166"), "puddle": "confetti"}},
	{"id": "blue_ring", "name": "파란고리", "tier": "rare", "need": ["rooms", 54],
		"desc": "작지만 위험한 파란 고리. 연구원이 제일 무서워한다.",
		"idle": [7600.0, 1000.0],
		"pixels": true,
		"fx": {"water": Color("#1f8bff"), "win": [Color("#1f8bff"), Color("#e8c97a"), Color("#16234a")], "spark": Color("#7ec3ff"), "puddle": "rings"}},
	{"id": "mimic", "name": "흉내문어", "tier": "rare", "need": ["rooms", 62],
		"desc": "줄무늬로 뭐든 흉내 내는 흉내문어.",
		"idle": [8600.0, 1600.0],
		"fx": {"water": Color("#d9b98a"), "win": [Color("#5a3a22"), Color("#f2e2c4"), Color("#d9b98a")], "puddle": "glint"}},
	{"id": "pirate", "name": "해적 문어", "tier": "rare", "need": ["rooms", 70],
		"desc": "수조 일곱 개를 털어 온 전설의 해적.",
		"idle": [8400.0, 1800.0],
		"fx": {"water": Color("#2a9d8f"), "win": [Color("#ffd166"), Color("#e0453b"), Color("#f4efe3")], "spark": Color("#ffd166"), "puddle": "gems"}},
	{"id": "glass", "name": "유리문어", "tier": "rare", "need": ["rooms", 78],
		"desc": "속이 다 비치는 유리문어. 숨길 게 없다.",
		"idle": [7400.0, 1000.0],
		"pixels": true,
		"fx": {"water": Color("#eafcff"), "win": [Color("#ffffff"), Color("#bfe9f2"), Color("#f4a7b9")], "spark": Color("#ffffff"), "puddle": "glint"},
		"glint": [3000.0, Color("#ffffff")]},
	{"id": "glow", "name": "심해 발광", "tier": "rare", "need": ["rooms", 86],
		"desc": "깊은 바다의 빛. 어두운 복도에서 더 예쁘다.",
		"idle": [7000.0, 1300.0],
		"pixels": true,
		"fx": {"water": Color("#5af0ff"), "win": [Color("#5af0ff"), Color("#2a7fa0"), Color("#ffffff")], "spark": Color("#5af0ff"), "puddle": "glow"}},
	{"id": "astronaut", "name": "우주 문어", "tier": "epic", "need": ["stars", 75],
		"desc": "다음 목표는 우주 정거장 탈출.",
		"idle": [8600.0, 2000.0],
		"fx": {"water": Color("#7f9cff"), "win": [Color("#ffffff"), Color("#5ad6f2"), Color("#ffd166")], "spark": Color("#ffffff"), "puddle": "stars"}},
	{"id": "ninja", "name": "닌자 08", "tier": "epic", "need": ["stars", 135],
		"desc": "물자국도 안 남길 것 같은 닌자.",
		"idle": [8200.0, 1300.0],
		"fx": {"water": Color("#8a8299"), "win": [Color("#c9c0d4"), Color("#e0453b"), Color("#4a4458")], "spark": Color("#e0453b"), "puddle": "smoke"}},
	{"id": "king", "name": "왕 문어", "tier": "epic", "need": ["stars", 195],
		"desc": "실험실은 이제 내 왕국이다.",
		"idle": [8200.0, 1600.0],
		"fx": {"water": Color("#c08cff"), "win": [Color("#ffd166"), Color("#b06cff"), Color("#e0453b")], "spark": Color("#ffd166"), "puddle": "gems"}},
	{"id": "patched", "name": "실패작 08", "tier": "legend", "need": ["room", "o7b-boss"],
		"desc": "보스를 이기고 돌아온 실패작. 꿰맨 자국이 훈장.",
		"idle": [8400.0, 1900.0],
		"fx": {"water": Color("#8fd06a"), "win": [Color("#8fd06a"), Color("#f4efe3"), Color("#b06cff")], "spark": Color("#b8f08f"), "puddle": "bubbles"}},
	{"id": "golden", "name": "황금 문어", "tier": "legend", "need": ["gems", 500],
		"desc": "단 한 마리. 지나간 자리도 반짝인다.",
		"idle": [7200.0, 1200.0],
		"pixels": true,
		"fx": {"water": Color("#ffd166"), "win": [Color("#ffd166"), Color("#fff4c2"), Color("#e0952c")], "spark": Color("#fff4c2"), "puddle": "glint"},
		"glint": [2400.0, Color("#fff8dc")]},
]


## 한 열만 모은 사전 { id: 값 } (그 열이 있는 스킨만)
static func column(key: String) -> Dictionary:
	var out := {}
	for e in LIST:
		if e.has(key):
			out[e["id"]] = e[key]
	return out
