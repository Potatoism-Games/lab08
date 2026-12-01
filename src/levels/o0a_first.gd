extends RefCounted

# 문어 버전 첫 방: 움직이는 법과 배수구(출구)만. 수분은 넉넉하다.
const DEF := {
	"id": "o0a-first",
	"rules": "octopus",
	"floor": "B1",
	"title": "깨진 수조",
	"tip": "쭉 밀면 움직여요. 배수구까지!",
	"talk": ["…여기 어디야? 수조가 깨졌어.", "연구원: 08번 상태 확인하고 와!", "타코야끼는 싫어. 배수구로 튀자!"],
	"teach": "move",
	"map": [
		"######",
		"#S...#",
		"####.#",
		"####E#",
		"######",
	],
	"guards": [],
	"tutorial": true,
	"par": 5,
	"guide": "→→→↓↓",
	"solution": "→→→↓↓",
}
