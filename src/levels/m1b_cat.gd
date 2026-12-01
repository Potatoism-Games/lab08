extends RefCounted

# 어시장 2: 복습: 고양이(연구원 규칙) + 물자국 미끼.
# 생성기(seed=382 need=lure guards=1 look=cat w=7 h=8 noback=1)로 뽑은 방.
const DEF := {
	"id": "m1b-cat",
	"rules": "octopus",
	"theme": "market",
	"floor": "M1",
	"title": "고양이 골목",
	"tip": "자국으로 고양이를 꾀어 내요.",
	"talk": ["고, 고양이다… 연구원보다 무서워.", "내 발자국 냄새 맡고 따라오겠지? 그럼 딴 데로 데려가 줘야지."],
	"map": [
		"#######",
		"#....##",
		"#...E##",
		"#~.####",
		"#~.####",
		"#.....#",
		"#.S####",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[2, 3], [2, 2], [2, 1]], "look": "cat"},
	],
	"requires": ["water", "lure"],
	"par": 8,
	"solution": "↑←↑↑↑→→→",
}
