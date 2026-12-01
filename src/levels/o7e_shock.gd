extends RefCounted

# 문어 버전: 감전 혼자 써 보기. 무작위 생성 + 솔버로 고른 방.
const DEF := {
	"id": "o7e-shock",
	"rules": "octopus",
	"floor": "B5",
	"title": "감전 주의",
	"tip": "집게가 칠 물엔 들어가지 마요.",
	"map": [
		"#######",
		"#....~#",
		"#.S~.~#",
		"#...T~#",
		"#..T..#",
		"#####E#",
		"#######",
	],
	"guards": [],
	"boss": {"x": 3, "y": 3, "hp": 2},
	"requires": ["lure", "shock"],
	"par": 14,
	"solution": "→↓←↓→↑↑→→→↓←↓↓",
}
