extends RefCounted

# 어시장 M2: 얼음 + 좌판 주인. 얼어 있는 턴에 시야가 안 오게.
# 생성기(seed=1202 need=ice,enemy cams=1 ice=1 pools=0-1 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m2f-ice-stall",
	"rules": "octopus",
	"theme": "market",
	"floor": "M2",
	"title": "얼음과 두리번",
	"tip": "얼기 전에 주인이 어디를 볼지 봐요.",
	"talk": ["얼어 있을 땐 숨을 수가 없어."],
	"map": [
		"#######",
		"#...S~#",
		"#..#.I#",
		"#.##.##",
		"#.##.##",
		"#.E..##",
		"#######",
	],
	"guards": [
		{"type": "guard", "x": 1, "y": 5, "facing": 0, "look": "stall"},
	],
	"requires": ["ice", "enemy"],
	"par": 9,
	"solution": "↓→·←↓↓↓←←",
}
