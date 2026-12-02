extends RefCounted

# 어시장 9: 웅덩이 없음. 호스 + 먹물.
# 생성기(seed=451 need=hose,tube ink=1 guards=1 hoses=1 pools=0-0 w=7 h=7 noback=1 maxwait=2)로 뽑은 방.
# 2026-12-02: 한 칸에 서 있던 상인·고양이가 고장 난 것처럼 보여서 두세 칸을 오가게 고쳤다.
const DEF := {
	"id": "m3b-auction-back",
	"rules": "octopus",
	"theme": "market",
	"floor": "M3",
	"title": "경매장 뒷길",
	"tip": "먹물로 눈을 가리고 물줄기 줄을 지나가요.",
	"talk": ["연구소에서 아껴 둔 먹물, 여기서 쓴다.", "퉤! 미안해요 아저씨."],
	"map": [
		"#######",
		"#.E...#",
		"#.#####",
		"#.....#",
		"#.###.#",
		"#...S.#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 4], [1, 3], [1, 2]], "look": "merchant"},
	],
	"hoses": [
		{"x": 6, "y": 3, "dir": 3, "period": 4, "phase": 0},
	],
	"tubes": 1,
	"requires": ["hose", "tube"],
	"par": 11,
	"solution": "→↑↑←T←←←←↑↑→",
}
