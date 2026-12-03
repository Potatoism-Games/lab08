extends RefCounted

# 자국 세기 처음 만나기 (화살표 없이 스스로). 예전 첫 방 o3c(12수)가 어려워서 앞에 넣었다.
# 2026-12-03 연습 방 (1부가 요소를 너무 빨리 넘긴다는 플레이 테스트). 생성기로 뽑은 방.
const DEF := {
	"id": "o3e-fresh-foot",
	"rules": "octopus",
	"floor": "B3",
	"title": "갓 적신 발",
	"tip": "막 물에서 나온 발자국은 오래 가요.",
	"talk": ["물에서 막 나오니까 자국이 진하네.", "진할수록 오래 남는구나…"],
	"teach": "trail_strength",
	"map": [
		"######",
		"#.~..#",
		"##S.##",
		"##~..#",
		"###.E#",
		"######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 1], [3, 2], [3, 3], [3, 4]]},
	],
	"requires": ["water", "lure", "wet_timing"],
	"tutorial": true,
	"par": 8,
	"solution": "↑→←↓↓→→↓",
}
