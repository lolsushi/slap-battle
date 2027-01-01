# 밤의 등불지기 (임시 제목)

Godot 4.8로 만드는 카드 전투 게임의 첫 시험판입니다.

## 열어 보기
1. [Godot 4.8](https://godotengine.org/download/windows/) 일반판(.NET 아님)을 내려받아 실행합니다.
2. **가져오기**를 누르고 이 폴더의 `project.godot`을 고릅니다.
3. **F5**를 누르면 게임이 실행됩니다.

## 어디를 고치면 되나요
| 바꾸고 싶은 것 | 파일 |
| --- | --- |
| 카드 이름, 비용, 피해량 | `data/cards.json` |
| 적 체력과 행동 순서 | `data/enemies.json` |
| 시작 체력, 시작 덱, 전투 순서 | `data/run.json` |
| 그림 | `assets/art`, `assets/icons` (같은 이름의 파일로 교체) |
| 소리 | `assets/sfx` (같은 이름의 파일로 교체) |

## 코드 구조
- `scripts/battle.gd`: 전투 규칙. 화면과 분리되어 있습니다.
- `scripts/battle_view.gd`: 전투 화면, 입력, 연출.
- `scripts/main.gd`: 제목, 전투, 보상, 결과로 이어지는 흐름.

## 시험하기
```
godot --headless --path . --import
godot --headless --path . -s tests/sim.gd -- 400
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1920x1080 -s tests/ui_test.gd -- /tmp/shots win
```
`sim.gd`는 규칙을 검사하고 자동 플레이로 승률을 잽니다. `ui_test.gd`는 실제 마우스 입력으로 한 판을 합니다 (`win` 또는 `lose`).

글꼴은 Black Han Sans와 Noto Sans KR이며, 둘 다 SIL Open Font License입니다. 그림과 소리는 `tools`의 스크립트로 만든 임시 자료입니다.
