extends RefCounted

# 어시장 5: 얼음 + 상인. 얼어 있는 턴에 상인 눈에 걸리지 않게 들어갈 때를 고른다.
# 생성기(seed=411 need=ice,enemy guards=1 ice=2 pools=0-1 w=7 h=7 noback=1 maxwait=2)로 뽑은 방.
const DEF := {
	"id": "m2b-ice-merchant",
	"rules": "octopus",
	"theme": "market",
	"floor": "M2",
	"title": "꽁꽁 생선",
	"tip": "얼어 있는 동안엔 못 피해요. 언제 얼지가 중요해요.",
	"talk": ["얼어 있을 때 아저씨가 오면 끝장이야.", "지나간 다음에 얼자."],
	"map": [
		"#######",
		"#...S.#",
		"#.....#",
		"#..I#.#",
		"#..I..#",
		"#E....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [1, 3]], "look": "merchant"},
	],
	"requires": ["ice", "enemy"],
	"par": 10,
	"solution": "↓→↓↓←←·↓←←",
}
