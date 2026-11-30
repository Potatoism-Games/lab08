# 미대 탈출 (가제)

물감 발자국을 관리하며 미대 건물을 빠져나가는 모바일 턴제 잠입 퍼즐. Godot 4.7로 만들고 있고, 현재 목표는 방 10개짜리 데모 (지금 6개).

## 실행

Godot 4.7이 필요하다. `run.ps1`이 Steam 설치 경로를 먼저 찾고, 없으면 환경 변수 `GODOT`을 쓴다.

```powershell
./run.ps1 play    # 게임
./run.ps1 test    # 규칙·솔버 테스트
./run.ps1 check   # 레벨 검증 (par, 필수 메카닉)
./run.ps1 edit    # 에디터
```

조작: 스와이프 또는 플레이어 옆 칸 탭, 화면 방향 패드. PC는 방향키·WASD 이동, 스페이스 대기, Z 되돌리기, T 던지기, R 다시, Esc 첫 화면.

## 문서

| 파일 | 내용 |
| --- | --- |
| `CLAUDE.md` | Claude Code 작업 지침 |
| `docs/01-GDD.md` | 콘셉트, 재미의 핵심, 데모 범위 |
| `docs/02-RULES-SPEC.md` | 턴 처리 규칙 명세 (구현 기준) |
| `docs/03-LEVELS.md` | 레벨 형식, 현재 방 6개, 추가할 방 4개, 검증 기준 |
| `docs/04-TECH.md` | 스택, 폴더 구조, 모듈 설계, 솔버, 빌드 |
| `docs/05-ART-AUDIO.md` | 아트 두 안, 게임 주스, 효과음 |
| `docs/06-ROADMAP.md` | 마일스톤 체크리스트 |

`reference/prototype/index.html`은 원본 웹 프로토타입이다. 규칙이 애매하면 이 동작이 정답.
