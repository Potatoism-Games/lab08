extends RefCounted

# 어시장 M4: 고양이 + 호스 + 얼음.
# 생성기(seed=3401 need=hose,ice,enemy guards=1 look=cat hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=2).
# 2026-12-02: 연구원도 카메라처럼 움직인 뒤에만 보게 바뀌면서(명세 5절) 배운 요소 없이도 풀려서
# 생성기(seed=6401 need=hose,ice,enemy guards=1 look=cat hoses=1 ice=1 pools=0-0 w=7 h=7 parmin=10 parmax=13 maxwait=2 market=1)로 다시 뽑았다.
const DEF := {
	"id": "m4c-cold-cat",
	"rules": "octopus",
	"theme": "market",
	"floor": "M4",
	"title": "냉동 고양이",
	"tip": "고양이가 등을 돌린 틈에 지나가요.",
	"talk": ["이 추운 데서 고양이가 뭘 해…"],
	"map": [
		"#######",
		"#.....#",
		"#...#I#",
		"#....S#",
		"#.....#",
		"#E....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[4, 5], [4, 4], [4, 3]], "look": "cat"},
	],
	"hoses": [
		{"x": 2, "y": 0, "dir": 2, "period": 4, "phase": 2},
	],
	"requires": ["hose", "ice", "enemy"],
	"par": 11,
	"solution": "↑·↑←←↓←↓↓↓←",
}
