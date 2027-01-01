# 퇴근 사수

Godot 4.8로 만드는 카드 전투 게임의 시험판입니다. 갑작스러운 회의와 야근 요청을 카드로 받아치며 정시에 퇴근하는 게임입니다.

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
| 카드 그림 | `assets/cards` (같은 이름의 PNG로 교체). `python3 tools/make_cards.py 카드이름`으로 다시 촬영할 수 있음 |
| 아이콘 | `assets/icons` |
| 등장인물 3D 모델 | `assets/characters`. 만드는 법은 `tools/make_characters.py` |
| 등장인물 동작과 표정 | `scripts/actor.gd` |
| 공격 동작 고르기 | `data/cards.json`, `data/enemies.json`의 `motion`(dash, slam, throw, breath, stare)과 `item` |
| 카메라 구도 | `scripts/office.gd`의 `shot` |
| 사무실 소품 | `assets/models` (glb 파일). 배치는 `scripts/office.gd`의 `_place_props` |
| 소리 | `assets/sfx` (같은 이름의 파일로 교체) |

## 코드 구조
- `scripts/battle.gd`: 전투 규칙. 화면과 분리되어 있습니다.
- `scripts/battle_view.gd`: 전투 화면, 입력, 연출.
- `scripts/boot.gd`: 켤 때 새 버전을 확인하고 받아서 덮어씌웁니다.
- `scripts/office.gd`: 3D 사무실, 조명, 카메라 연출, 그래픽 품질.
- `scripts/actor.gd`: 관절과 표정이 있는 3D 등장인물.
- `scripts/main.gd`: 제목, 전투, 보상, 결과로 이어지는 흐름.

## 시험하기
```
godot --headless --path . --import
godot --headless --path . -s tests/sim.gd -- 400
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-method gl_compatibility --fixed-fps 60 --audio-driver Dummy --resolution 1920x1080 -s tests/ui_test.gd -- /tmp/shots win
```
`sim.gd`는 규칙을 검사하고 자동 플레이로 승률을 잽니다. `ui_test.gd`는 실제 마우스 입력으로 한 판을 합니다 (`win` 또는 `lose`).

모델과 카드 그림을 다시 만들려면 `pip install bpy`가 필요합니다 (Blender를 파이썬에서 쓰는 도구).

## 새 버전 내기
1. `build.json`의 숫자를 1 올리고 커밋해서 올립니다.
2. `tools/publish.sh`를 실행합니다. 시험을 통과하면 `play` 브랜치에 배포 파일이 올라갑니다.

이미 설치한 사람은 게임을 다시 켜기만 하면 새 버전을 받습니다. 단, `scripts/boot.gd`, `project.godot`, Godot 엔진 버전을 바꾼 경우에는 실행 파일을 새로 받아야 합니다.

쓴 도구와 소재의 라이선스는 [CREDITS.md](CREDITS.md)에 있습니다.
