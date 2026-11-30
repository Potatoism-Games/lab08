# 04. 기술 설계

## 1. 스택

| 영역 | 선택 | 이유 |
| --- | --- | --- |
| 엔진 | Godot 4.7 (GDScript) | 2026-11-28 사용자 결정. 모바일 내보내기, 에디터, 무료 |
| 렌더러 | `gl_compatibility` | 오래된 안드로이드 기기까지 지원 |
| 그리기 | `Control._draw()`로 직접 그림 | 격자 게임이라 노드·씬 트리 없이 프로토타입 Canvas 코드를 그대로 옮김 |
| 화면 | 세로 390×844 기준, `canvas_items` + `expand` | 휴대폰 세로, 데스크톱 창도 늘어남 |
| 테스트 | 헤드리스 Godot SceneTree 스크립트 | 규칙·솔버를 에디터 없이 명령줄에서 검증 |
| 저장 | `ConfigFile` (`user://save.cfg`) | 별점, 설정, 마지막 방 |
| 소리 | 실행 시 합성한 PCM (`AudioStreamWAV`) | 파일 없이 프로토타입과 같은 효과음. 나중에 녹음 파일로 교체 가능 |
| 글꼴 | `SystemFont` (Noto Sans KR → 맑은 고딕 → …) | 지금은 시스템 글꼴. 출시 전 Noto Sans KR·Gaegu를 `assets/fonts/`에 넣을 것 |

### 이전 기본안

TypeScript + Vite + Canvas 2D + Capacitor 안이 있었다. 웹 링크로 플레이테스트를 돌리고 싶으면 Godot 웹 내보내기를 먼저 검토한다.

프로토타입(`reference/prototype/logic.js`)은 그대로 두고 규칙의 기준으로 삼는다. GDScript 이식이 같은지는 6개 방에서 솔버 최소 수와 해답 경로가 문서(`03-LEVELS.md`)와 글자 하나까지 같은 것으로 확인했다. Node가 설치되면 `logic.js`의 `stateKey`와 `rules.gd`의 `state_key_text`를 같은 무작위 행동열로 비교하는 차분 테스트를 추가할 수 있다 (두 함수는 같은 문자열을 만들도록 짜여 있다).

## 2. 폴더 구조

```
project.godot
run.ps1                       # test / check / play / shot / edit
CLAUDE.md
docs/
reference/prototype/          # 원본 프로토타입 (수정하지 않음)
src/
  core/rules.gd               # 규칙 전부: parse_level, create_state, step, vision_tiles, state_key, prune_dry, solve
  levels/
    index.gd                  # 레벨 목록과 순서
    f5_painting.gd ...        # 방 하나에 파일 하나 (const DEF)
  game/
    session.gd                # 현재 레벨, 히스토리(undo), 별점 계산
    events.gd                 # diff(prev, next) → 연출 이벤트 목록
  render/
    board.gd                  # 게임판: 두 스타일 그리기, 보간, 흔들림, 파티클, 팝 글자, 투사체, 스와이프
    pixel_art.gd              # 16×16 스프라이트 → 텍스처 캐시
    palette.gd                # 라이트·다크 팔레트
    art_view.gd               # 클리어 작품 리플레이
  audio/sfx.gd                # 합성 효과음
  ui/
    main.gd                   # 첫 화면, 방 선택, HUD, 조작 버튼, 결과 창, 키보드
    save_store.gd             # 저장
  main.tscn
tools/levels_check.gd         # 레벨 검증 (./run.ps1 check)
tests/run_tests.gd            # 단위·회귀 테스트 (./run.ps1 test)
```

## 3. 모듈 설계

### core (`src/core/rules.gd`)

- `step(L, s, a, keep_art) → State | null` : 불가능한 행동이면 `null`. 상태는 `clone()`한 새 객체 (이전 상태 불변)
- 상태 필드와 처리 순서는 `02-RULES-SPEC.md`를 그대로 따름. 이름만 GDScript 식: `stepDir → step_dir`, `startColor null → ""`
- 발자국 `paint`는 `Vector2i → Paint` 사전. `Paint` 객체는 상태끼리 공유하고 절대 수정하지 않음 (덮어쓸 때는 새 객체)
- `last_throw`, `last_splash`, `caught_by`는 연출용 기록이며 규칙 판정에는 쓰지 않음

### game/events

이전 상태와 다음 상태를 비교해 연출 이벤트를 만든다. 렌더러와 소리는 이 이벤트만 본다.

| 이벤트 | 조건 |
| --- | --- |
| `move` / `wait` | 위치 변화 / 제자리 (`bump`는 세션이 `null`을 받을 때 UI가 처리) |
| `stamp` | 새 발자국 |
| `pool` / `wash` | 웅덩이 / 세면대 진입 |
| `push` | 석고상 위치 변화 |
| `dry` | 이번 턴에 마른 발자국 |
| `throw` | 튜브 던짐 (착지·퍼짐 칸 포함) |
| `spotted` | 조교가 `approach` 또는 `patrol→track`으로 바뀜 |
| `lost` | 조교가 `lost`로 바뀜 ("따돌림!") |
| `color` | 신발 색 바뀜 (안내 문구) |
| `caught` / `win` | 상태 종료 |

### render

- 한 번 행동할 때 이전·다음 상태를 들고 150ms 동안 보간한다 (플레이어 통통 튀기, 적 이동)
- 튜브를 던진 턴은 적 보간을 320ms 늦춰서, 물감이 떨어진 뒤에 조교가 반응하는 것처럼 보이게 한다
- 입력이 들어오면 진행 중인 애니메이션은 바로 다음 것으로 교체 (빠른 연속 입력 허용)
- 지연 연출은 세대 번호(`_gen`)로 묶어서, 되돌리기·다시 시작하면 남은 연출이 버려진다
- 매 프레임 다시 그린다 (판이 작아서 비용이 작음). 배터리가 문제 되면 애니메이션·웅덩이·젖은 발자국이 있을 때만 그리도록 바꿀 것
- `reduce_motion` 옵션 자리는 있음 (아직 설정 화면에 노출 안 함)

### 입력

- 터치: 보드 위 스와이프 (22px 이상), 플레이어 상하좌우 칸 탭. 버튼: 방향 패드, 대기, 던지기(조준 모드 → 방향), 되돌리기, 다시
- 키보드: 방향키·WASD, 스페이스 대기, Z 되돌리기, T 던지기, R 다시 시작, Esc 조준 취소/첫 화면
- 버튼은 `focus_mode = NONE` (방향키가 포커스 이동에 쓰이지 않게)

## 4. 솔버

- BFS, 행동 `0~4` (+ 튜브가 남아 있으면 `5~8`)
- BFS라서 처음 찾은 해가 곧 최소 수(par)다. 최소를 따로 찾는 단계는 없다
- 상태 키는 `02-RULES-SPEC.md` 10절. `state_key`는 같은 정보를 `PackedInt32Array`로 만든다 (문자열보다 빠르고, Dictionary 키로 내용 비교됨). `logic.js`의 `stateKey`와 같은 문자열이 필요하면 `state_key_text`
- 솔버는 상태마다 `prune_dry`로 마른 자국을 지운다. 규칙은 마른 자국을 보지 않는데, 예외인 접근 중 조교의 목표 칸만 남긴다. 게임 화면용 상태에는 쓰지 않는다
- `step`은 벽·못 미는 석고상 쪽 이동을 상태 복제 전에 거르고, `seen_by`는 배열을 만들지 않고 시선을 본다. 순찰 경로는 `parse_level`에서 `Vector2i` 배열로 미리 바꿔 둔다
- 시간 대부분은 '안 풀림' 증명(변형 검사)에 든다. 풀리는 방은 해를 찾는 순간 멈추지만 안 풀리는 방은 상태를 다 돌아야 한다
- 8개 방 검증 전체 약 1.5초 (판화실이 가장 느림 ~0.7초, 상태 5687개). 2026-11-30 최적화 전에는 약 2.4초·1.2초였고 상태 수와 해답은 같다
- 회귀 테스트: 6개 방의 par `[22, 11, 5, 22, 13, 16]`, 문서 해답 경로 재생 → `win`

## 5. 빌드와 배포

1. `./run.ps1 edit`로 에디터를 열고 프로젝트 → 내보내기에서 Android 프리셋 추가 (Android SDK, 디버그 키스토어 필요)
2. 세로 고정은 `project.godot`에 이미 설정 (`window/handheld/orientation=1`)
3. 데모 단계에서는 디버그 APK를 직접 배포하거나, Web 내보내기로 링크 공유

## 6. 프로토타입에서 옮긴 것

| 프로토타입 파일 | 옮긴 곳 |
| --- | --- |
| `logic.js` | `src/core/rules.gd` |
| `levels.js` | `src/levels/*.gd` (방마다 파일, `id`·`par`·`requires`·`solution` 추가) |
| `test.js` | `tools/levels_check.gd` + `tests/run_tests.gd` |
| `ui.js`의 draw, fx | `src/render/board.gd`, `src/render/art_view.gd` |
| `ui.js`의 소리 | `src/audio/sfx.gd` |
| `ui.js`의 화면·입력 | `src/ui/main.gd` |
| `pixel.js` | `src/render/pixel_art.gd` |
| `template.html`의 CSS 색 | `src/render/palette.gd`, `main.gd`의 테마 |
