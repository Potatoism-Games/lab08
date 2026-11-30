extends RefCounted

const DEF := {
	"id": "f4-sculpture",
	"floor": "4층",
	"title": "조소실",
	"tip": "석고상은 밀 수 있어요. 석고상은 시야를 가려요.",
	"startColor": null,
	"map": [
		"#######",
		"#E....#",
		"##.O.##",
		"#.....#",
		"#..S..#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[5, 1]], "facing": 3},
	],
	"par": 5,
	"tutorial": true,
	"solution": "↑↑←↑←",
}
