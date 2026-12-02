extends RefCounted

# 어시장 M1: 좌판 주인(카메라) + 먹물 눈가림 복습. 먹물은 1부에서 배웠으니 다시 가르치지 않는다.
# 생성기(seed=1102 need=ink_blind,tube cams=1 ink=1 pools=1-2 w=7 h=7 noback=1 maxwait=1).
const DEF := {
	"id": "m1e-stall-ink",
	"rules": "octopus",
	"theme": "market",
	"floor": "M1",
	"title": "먹물 한 방울",
	"tip": "좌판 주인 눈에 먹물을 쏘고 지나가요.",
	"talk": ["연구소에서 배운 거, 먹물 발사!"],
	"map": [
		"#######",
		"#...S.#",
		"#.#~#.#",
		"#~...##",
		"#...###",
		"#E....#",
		"#######",
	],
	"guards": [
		{"type": "guard", "x": 2, "y": 1, "facing": 0, "look": "stall"},
	],
	"tubes": 1,
	"requires": ["water", "tube", "ink_blind"],
	"par": 8,
	"solution": "T←←↓↓↓↓←←",
}
