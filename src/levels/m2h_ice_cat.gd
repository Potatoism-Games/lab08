extends RefCounted

# 어시장 M2: 얼음 + 고양이.
# 생성기(seed=3204 need=ice,enemy guards=1 look=cat ice=1 pools=1-2 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m2h-ice-cat",
	"rules": "octopus",
	"theme": "market",
	"floor": "M2",
	"title": "고양이와 얼음",
	"tip": "고양이가 등을 돌렸을 때 얼어요.",
	"talk": ["창고에도 고양이가?!"],
	"map": [
		"#######",
		"#S~#.##",
		"#.....#",
		"#~##..#",
		"#.##I.#",
		"#..E..#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 4]], "facing": 3, "look": "cat"},
	],
	"requires": ["ice", "enemy"],
	"par": 9,
	"solution": "↓→→→↓↓·↓←",
}
