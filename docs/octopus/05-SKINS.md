# 스킨 넣는 법

스킨 하나는 **표 한 항목 + 그림 세 장**이다.

1. **그림 세 장**을 `assets/sprites/octo_px/skins/`에 넣는다: `<id>_front.png`, `<id>_side.png`(오른쪽을 봄), `<id>_back.png`.
   기본 문어(`octo_px/octo_*.png`, 약 28×26 도트)와 같은 도트 크기로, 발이 그림 맨 아래·가운데에 오게. 모자가 있으면 위로만 커진다.
2. **`src/game/skin_table.gd`의 `LIST`에 한 항목**을 넣는다. 칸마다 무슨 뜻인지는 그 파일 맨 위에 있다.
   `fx`(이펙트 색)는 없어도 된다.
3. **굽기**를 한 번 돌린다.

```powershell
godot --headless --path . -s res://tools/bake_skins.gd
```

가만히 있을 때 연기를 넣고 싶으면 `src/game/skin_idle.gd`의 `draw()`에 같은 id 갈래를 더한다. 없으면 숨쉬기만 한다.
연기가 몸 그림의 픽셀을 읽으면(`c.solid`, `c.pix`) 표에 `"pixels": true`를 넣고 다시 굽는다.

## 굽기가 하는 일

픽셀을 하나하나 훑어야 하는 것(마른 몸, 스킨 물 색으로 물들인 웅덩이·물자국, 촉수 색)을 미리 계산해
`assets/sprites/octo_px/skins_baked/`와 `src/game/skin_baked.gd`에 둔다. 둘 다 손으로 고치지 않는다.
그림이나 물 색을 바꾸면 다시 굽는다. 안 구운 새 스킨도 똑같이 보이지만, 처음 나올 때 그 자리에서 계산하느라 살짝 멈칫한다.
구운 것이 최신인지는 끝에 `-- --check`를 붙여 확인한다.

## 스킨이 많아져도 느려지지 않는 까닭

- 게임 중에는 고른 스킨 그림만 들고 있다. 스킨 화면을 닫으면 나머지는 놓아준다 (`Skins.keep_only`).
- 스킨 화면은 화면 근처 카드만 만든다 (`skin_screen.gd`의 `_update_cards`).
- 재 보려면 `tools/skin_bench/`: `setup.py`가 가짜 스킨을 채운 임시 복사본을 만들고, 거기서 `skin_bench.gd`가 프레임 시간을 출력한다.
  `dump.gd`는 모든 스킨을 그림으로 떠서, 코드를 고친 뒤에도 픽셀까지 같은지 비교하게 해 준다.
